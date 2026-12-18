class_name Track
extends Node3D
## Racing line, start grid and speed profile of one track (Track scene contract, ARCHITECTURE.md).
## RacingLine is a Path3D with a closed Curve3D: the last point repeats the first one.
## Samples are world space and are taken at _ready, so the Track must not move afterwards.
## Forward is the curve direction. Right of the race direction is +X when the car drives -Z.
## Offsets wrap around length. Lateral offsets are positive to the right.

const UNSET_HINT: float = -1.0  ## get_progress without a hint searches the whole line
const CURVATURE_FLOOR: float = 1e-4  ## 1/m, radius 10 km; keeps divisions finite
const GRAVITY: float = 9.81  ## m/s^2, for the grade terms of the speed profile (grade_profile)
const PROFILE_LAPS: int = 2  ## the closed-loop speed passes run this many laps around
var line_gain: float = 150.0  ## m of apex offset per 1/m of curvature (radius 50 m gives 3 m); a var so diag_rivals can sweep it
var line_look_m: float = 25.0  ## m, the outside entry and exit of a bend sit this far before and after its apex
const LINE_MARGIN_M: float = 1.5  ## m, the racing line keeps this far inside the road edges
const LINE_SMOOTH: int = 2  ## samples either side averaged before the line offset is taken (shortcut: fixed box, not a spline fit)

@export var width: float = 14.0  ## drivable width in m; AI lane offsets stay inside it
@export var sample_spacing: float = 4.0  ## m between line samples
@export var lateral_accel_limit: float = 8.5  ## m/s^2 allowed in corners: v = sqrt(a * r). Was 9.5: at 9.5 the AI drove the bends at the grip limit, ran wide and spun (docs/design/CAREER_PLAYTHROUGH.md defect 1); 7.5 slowed the solo test lap past its 5 % pace limit
@export var max_speed: float = 70.0  ## m/s, cap of the speed profile
@export var brake_decel: float = 11.0  ## m/s^2 that the backward pass assumes for braking
@export var accel_limit: float = 9.0  ## m/s^2 that the forward pass assumes for acceleration
@export var grade_profile: bool = false  ## hill tracks (Dolapdere): the braking and acceleration passes feel the grade, g * slope (a descent brakes later, a climb accelerates slower). Off: flat passes, as every track before
@export var search_window: float = 120.0  ## m around a progress hint that get_progress searches first

@export var finish_offset_m: float = 0.0  ## m along the line where laps start and end (the start/finish line). 0 = the line's own origin; Galata starts at its tower-square cobbles, 987 m in

var length: float = 0.0

var _ds: float = 0.0
var _count: int = 0
var _pos: PackedVector3Array = PackedVector3Array()
var _xz: PackedVector2Array = PackedVector2Array()
var _tan: PackedVector3Array = PackedVector3Array()
var _curv: PackedFloat32Array = PackedFloat32Array()  ## 1/m, positive = turning right
var _speed: PackedFloat32Array = PackedFloat32Array()  ## m/s target speed profile
var _grid: Array[Transform3D] = []
var _reversed: bool = false  ## true while the line and grid run the other way (set_reversed)
var _grid_forward: Array[Transform3D] = []  ## the grid in the authored direction, kept while reversed
var _line_off: PackedFloat32Array = PackedFloat32Array()  ## m, racing line offset per sample (positive = right)
var _near: NearestGrid = null  ## unhinted get_progress (_nearest_sample), built on first use
var _line_speed: PackedFloat32Array = PackedFloat32Array()  ## m/s, target speed profile along the racing line


func _ready() -> void:
	_build_line()
	_build_grid()


func _build_line() -> void:
	var path: Path3D = get_node_or_null("RacingLine") as Path3D
	if path == null or path.curve == null or path.curve.point_count < 3:
		push_error("Track %s needs a RacingLine Path3D with a closed curve" % name)
		return
	var curve: Curve3D = path.curve
	length = curve.get_baked_length()
	_count = maxi(3, roundi(length / sample_spacing))
	_ds = length / float(_count)
	_pos.resize(_count)
	_xz.resize(_count)
	_tan.resize(_count)
	_curv.resize(_count)
	_speed.resize(_count)
	var xf: Transform3D = path.global_transform
	for i: int in _count:
		_pos[i] = xf * curve.sample_baked(float(i) * _ds, true)
		_xz[i] = Vector2(_pos[i].x, _pos[i].z)
	for i: int in _count:
		var d: Vector3 = _pos[(i + 1) % _count] - _pos[(i - 1 + _count) % _count]
		d.y = 0.0
		_tan[i] = d.normalized() if d.length_squared() > 0.0 else Vector3(0.0, 0.0, -1.0)
	for i: int in _count:
		var a: Vector3 = _tan[(i - 1 + _count) % _count]
		var b: Vector3 = _tan[(i + 1) % _count]
		_curv[i] = -a.signed_angle_to(b, Vector3.UP) / (2.0 * _ds)  # a right turn is a negative angle about UP
	_build_speed_profile()
	_build_apex_line()


func _build_speed_profile() -> void:
	_speed = _profile(_curv)


## Corner limit, then the braking and acceleration passes around the loop. Returns the speed per sample.
func _profile(curv: PackedFloat32Array) -> PackedFloat32Array:
	var speed: PackedFloat32Array = PackedFloat32Array()
	speed.resize(_count)
	for i: int in _count:
		speed[i] = minf(max_speed, sqrt(lateral_accel_limit / maxf(absf(curv[i]), CURVATURE_FLOOR)))
	var brake_step: float = 2.0 * brake_decel * _ds
	for k: int in _count * PROFILE_LAPS:
		var i: int = posmod(-k - 1, _count)
		var j: int = (i + 1) % _count
		speed[i] = minf(speed[i], sqrt(speed[j] * speed[j] + (2.0 * _grade_decel(i, j) * _ds if grade_profile else brake_step)))
	var accel_step: float = 2.0 * accel_limit * _ds
	for k: int in _count * PROFILE_LAPS:
		var i: int = k % _count
		var j: int = (i + 1) % _count
		speed[j] = minf(speed[j], sqrt(speed[i] * speed[i] + (2.0 * _grade_accel(i, j) * _ds if grade_profile else accel_step)))
	return speed


## Grade from sample i to the next sample j in the race direction (rise over run, positive uphill).
func _slope(i: int, j: int) -> float:
	return (_pos[j].y - _pos[i].y) / maxf(_ds, 0.01)


## Braking deceleration the backward pass may assume between i and j: gravity helps on a climb and works against the
## brakes on a descent (an 8 % descent takes 0.78 m/s^2 off 11). Never below half the flat value.
func _grade_decel(i: int, j: int) -> float:
	return maxf(brake_decel + GRAVITY * _slope(i, j), 0.5 * brake_decel)


## Acceleration the forward pass may assume between i and j: a climb takes g * slope off it. Never below a quarter.
func _grade_accel(i: int, j: int) -> float:
	return maxf(accel_limit - GRAVITY * _slope(i, j), 0.25 * accel_limit)


## Racing line: the centre line pushed to the inside of each bend, with the entry and exit pushed outside
## (outside, inside, outside). Kept LINE_MARGIN_M inside each kerb line (get_kerb_span, which must already answer
## with the real kerbs when this runs: CityBuilder loads its corridor before _build_line). Its own curvature gives the line speed profile.
func _build_apex_line() -> void:
	var k: PackedFloat32Array = PackedFloat32Array()
	k.resize(_count)
	for i: int in _count:
		var sum: float = 0.0
		for d: int in range(-LINE_SMOOTH, LINE_SMOOTH + 1):
			sum += _curv[posmod(i + d, _count)]
		k[i] = sum / float(2 * LINE_SMOOTH + 1)
	var m: int = maxi(1, roundi(line_look_m / _ds))
	var spans: PackedVector2Array = _line_kerb_spans()
	_line_off.resize(_count)
	for i: int in _count:
		var raw: float = line_gain * (k[i] - 0.5 * (k[posmod(i - m, _count)] + k[(i + m) % _count]))
		var span: Vector2 = spans[i]
		# A road narrower than twice the margin pins the line to its centre rather than past the far kerb.
		if span.y - span.x >= 2.0 * LINE_MARGIN_M:
			_line_off[i] = clampf(raw, span.x + LINE_MARGIN_M, span.y - LINE_MARGIN_M)
		else:
			_line_off[i] = 0.5 * (span.x + span.y)
	_build_line_speed()


## Kerb lines (get_kerb_span convention) at every line sample, for the apex clamp. A track whose kerbs come from a
## centreline file overrides it with a hinted nearest-sample walk instead of one full scan per sample.
func _line_kerb_spans() -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	out.resize(_count)
	for i: int in _count:
		out[i] = get_kerb_span(float(i) * _ds)
	return out


## Speed profile from the curvature of the racing line itself (its points are centre + right normal * offset).
func _build_line_speed() -> void:
	var pts: PackedVector3Array = PackedVector3Array()
	pts.resize(_count)
	for i: int in _count:
		var right: Vector3 = Vector3(-_tan[i].z, 0.0, _tan[i].x)
		pts[i] = Vector3(_xz[i].x, 0.0, _xz[i].y) + right * _line_off[i]
	var tans: PackedVector3Array = PackedVector3Array()
	tans.resize(_count)
	for i: int in _count:
		var d: Vector3 = pts[(i + 1) % _count] - pts[(i - 1 + _count) % _count]
		d.y = 0.0
		tans[i] = d.normalized() if d.length_squared() > 0.0 else Vector3(0.0, 0.0, -1.0)
	var curv: PackedFloat32Array = PackedFloat32Array()
	curv.resize(_count)
	for i: int in _count:
		curv[i] = -tans[(i - 1 + _count) % _count].signed_angle_to(tans[(i + 1) % _count], Vector3.UP) / (2.0 * _ds)
	_line_speed = _profile(curv)


func _build_grid() -> void:
	var grid_root: Node = get_node_or_null("StartGrid")
	if grid_root == null:
		return
	for c: Node in grid_root.get_children():
		if c is Marker3D:
			_grid.append((c as Marker3D).global_transform)


## Metres along the line of the closest point to world_pos. hint (a previous progress) narrows the search.
func get_progress(world_pos: Vector3, hint: float = UNSET_HINT) -> float:
	if _count == 0:
		return 0.0
	var p: Vector2 = Vector2(world_pos.x, world_pos.z)
	var best: int = _nearest_sample(p, hint)
	var best_d2: float = INF
	var best_prog: float = 0.0
	for step: int in 2:  # the two segments that touch the nearest sample: best-1 and best
		var k: int = posmod(best - 1 + step, _count)
		var a: Vector2 = _xz[k]
		var ab: Vector2 = _xz[(k + 1) % _count] - a
		var l2: float = ab.length_squared()
		var u: float = 0.0
		if l2 > 0.0:
			u = clampf((p - a).dot(ab) / l2, 0.0, 1.0)
		var d2: float = p.distance_squared_to(a + ab * u)
		if d2 < best_d2:
			best_d2 = d2
			best_prog = (float(k) + u) * _ds
	return fposmod(best_prog, length)


func get_point_at(offset: float) -> Vector3:
	if _count == 0:
		return Vector3.ZERO
	var f: float = fposmod(offset, length) / _ds
	var i: int = int(f)
	return _pos[i % _count].lerp(_pos[(i + 1) % _count], f - float(i))


func get_point_ahead(offset: float, distance: float) -> Vector3:
	return get_point_at(offset + distance)


func get_tangent_at(offset: float) -> Vector3:
	if _count == 0:
		return Vector3(0.0, 0.0, -1.0)
	return _tan[_index_of(offset)]


## Target speed in m/s from the profile at this offset.
func get_target_speed(offset: float) -> float:
	if _count == 0:
		return 0.0
	return _speed[_index_of(offset)]


## 1/m, positive = turning right, negative = left.
func get_curvature(offset: float) -> float:
	if _count == 0:
		return 0.0
	return _curv[_index_of(offset)]


## Road edges at offset as signed metres from the line (x = left kerb, y = right kerb, positive = right). Default:
## the line is the road centre and the road is width wide. A track whose line is not the road centre overrides it.
func get_road_span(offset: float) -> Vector2:
	return Vector2(-width * 0.5, width * 0.5)


## Each kerb line on its own, same convention as get_road_span (TrackGuard builds its wall from this).
func get_kerb_span(offset: float) -> Vector2:
	return get_road_span(offset)


## Signed metres from the line, positive = right of the race direction.
func get_lateral_offset(world_pos: Vector3, hint: float = UNSET_HINT) -> float:
	if _count == 0:
		return 0.0
	var s: float = get_progress(world_pos, hint)
	var c: Vector3 = get_point_at(s)
	var t: Vector3 = get_tangent_at(s)
	return Vector3(world_pos.x - c.x, 0.0, world_pos.z - c.z).dot(Vector3(-t.z, 0.0, t.x))


## Racing line lateral offset at offset along the line, metres right of the centre line (0 without a line).
func get_line_offset(offset: float) -> float:
	if _count == 0:
		return 0.0
	return _line_off[_index_of(offset)]


## Target speed in m/s along the racing line at offset.
func get_line_speed(offset: float) -> float:
	if _count == 0:
		return 0.0
	return _line_speed[_index_of(offset)]


## Start grid slot, Grid0 first in child order. Index wraps.
func get_grid_transform(index: int) -> Transform3D:
	if _grid.is_empty():
		return Transform3D.IDENTITY
	return _grid[posmod(index, _grid.size())]


## x and z of every line sample (copy), for a minimap.
func get_minimap_points() -> PackedVector2Array:
	return _xz.duplicate()


func _index_of(offset: float) -> int:
	return posmod(roundi(fposmod(offset, length) / _ds), _count)


func _nearest_sample(p: Vector2, hint: float) -> int:
	if hint >= 0.0 and search_window * 2.0 < length:
		var half: int = ceili(search_window / _ds)
		var centre: int = _index_of(hint)
		var best: int = -1
		var best_d2: float = INF
		for k: int in range(-half, half + 1):
			var i: int = posmod(centre + k, _count)
			var d2: float = p.distance_squared_to(_xz[i])
			if d2 < best_d2:
				best_d2 = d2
				best = i
		if best_d2 <= width * width:
			return best
	if _near == null or _near.size() != _count:
		_near = NearestGrid.new(_xz)
	var hit: int = _near.nearest(p)
	return hit if hit >= 0 else _scan_nearest(p)


func _scan_nearest(p: Vector2) -> int:
	var nearest: int = 0
	var nearest_d2: float = INF
	for i: int in _count:
		var d2: float = p.distance_squared_to(_xz[i])
		if d2 < nearest_d2:
			nearest_d2 = d2
			nearest = i
	return nearest


## Exact nearest point of a fixed point list (the same index as a full scan, ties to the lower index) from a cell grid built
## once, so an unhinted lookup reads a few cells instead of every point. nearest() is -1 when the query is far from every
## point: the caller then scans. Rebuild it when the points move.
class NearestGrid:
	const CELL_M: float = 30.0
	const RINGS: int = 16  ## beyond this many cells from the points the plain scan is cheaper
	const KEY_SHIFT: int = 20  ## key = cell x << 20 + cell z

	var _pts: PackedVector2Array
	var _cells: Dictionary = {}  ## key -> PackedInt32Array of point indices, ascending
	var _lo: Vector2i = Vector2i(1 << 30, 1 << 30)
	var _hi: Vector2i = Vector2i(-(1 << 30), -(1 << 30))

	func _init(pts: PackedVector2Array) -> void:
		_pts = pts.duplicate()
		for i: int in _pts.size():
			var cx: int = floori(_pts[i].x / CELL_M)
			var cz: int = floori(_pts[i].y / CELL_M)
			_lo = Vector2i(mini(_lo.x, cx), mini(_lo.y, cz))
			_hi = Vector2i(maxi(_hi.x, cx), maxi(_hi.y, cz))
			var key: int = (cx << KEY_SHIFT) + cz
			var list: PackedInt32Array = _cells.get(key, PackedInt32Array())  # packed arrays are values: put it back after appending
			list.append(i)
			_cells[key] = list

	func size() -> int:
		return _pts.size()

	func nearest(p: Vector2) -> int:
		var cx: int = floori(p.x / CELL_M)
		var cz: int = floori(p.y / CELL_M)
		var far: int = maxi(maxi(absi(cx - _lo.x), absi(cx - _hi.x)), maxi(absi(cz - _lo.y), absi(cz - _hi.y)))
		var best: int = -1
		var best_d2: float = INF
		for r: int in mini(far, RINGS) + 1:
			for dx: int in range(-r, r + 1):
				var full: bool = dx == -r or dx == r  # the ring's left and right columns are whole, the rest is two cells per column
				for dz: int in range(-r, r + 1, 1 if full else maxi(2 * r, 1)):
					var idx: Variant = _cells.get(((cx + dx) << KEY_SHIFT) + cz + dz)
					if idx == null:
						continue
					for i: int in (idx as PackedInt32Array):
						var d2: float = p.distance_squared_to(_pts[i])
						if d2 < best_d2 or (d2 == best_d2 and i < best):
							best_d2 = d2
							best = i
			if best >= 0 and best_d2 < float(r * r) * CELL_M * CELL_M:  # whatever is unread lies at least r cells off
				return best
		return best if far <= RINGS else -1


## Runs the track the other way round (route variants, no new geometry): the racing line is flipped, the curvature
## sign follows, the speed profile is rebuilt and each grid slot moves to the mirror position behind the start line
## facing the new direction. Call after the Track is in the tree (its _ready has built the line). Idempotent.
func set_reversed(on: bool) -> void:
	if on == _reversed or _count == 0:
		_reversed = on
		return
	if on:
		_grid_forward = _grid.duplicate()
		var mirrored: Array[Transform3D] = []
		for xf: Transform3D in _grid:
			mirrored.append(_mirror_slot(xf))
		_grid = mirrored
	else:
		_grid = _grid_forward.duplicate()
	_flip_line()
	_reversed = on


func is_reversed() -> bool:
	return _reversed


## Progress (m along the current line direction) of the painted start/finish line; laps start and end here, also while reversed.
func get_finish_s() -> float:
	return fposmod(-finish_offset_m, length) if _reversed else finish_offset_m


## Grid slot xf moved to the mirror position of the line (same distance from progress 0 on the other side, same
## lateral position on the road) and turned to face the reversed tangent there.
func _mirror_slot(xf: Transform3D) -> Transform3D:
	var s: float = get_progress(xf.origin)
	var lat: float = get_lateral_offset(xf.origin)
	var d: float = fposmod(2.0 * finish_offset_m - s, length)  # mirrored about the painted start/finish line (finish_offset_m 0 = about progress 0)
	var c: Vector3 = get_point_at(d)
	var t: Vector3 = get_tangent_at(d)
	var origin: Vector3 = c + Vector3(-t.z, 0.0, t.x) * lat
	origin.y = c.y + (xf.origin.y - get_point_at(s).y)  # keep the slot's height above the line, not its absolute height
	return Transform3D(Basis.looking_at(-t, Vector3.UP), origin)


## Sample j takes the old sample (count - j) so index 0 stays on the start line; tangent and curvature flip sign.
func _flip_line() -> void:
	var old_pos: PackedVector3Array = _pos.duplicate()
	var old_xz: PackedVector2Array = _xz.duplicate()
	var old_tan: PackedVector3Array = _tan.duplicate()
	var old_curv: PackedFloat32Array = _curv.duplicate()
	var old_off: PackedFloat32Array = _line_off.duplicate()
	for j: int in _count:
		var src: int = (_count - j) % _count
		_pos[j] = old_pos[src]
		_xz[j] = old_xz[src]
		_tan[j] = -old_tan[src]
		_curv[j] = -old_curv[src]
		_line_off[j] = -old_off[src]
	_near = null  # the samples moved
	_build_speed_profile()
	_build_line_speed()
