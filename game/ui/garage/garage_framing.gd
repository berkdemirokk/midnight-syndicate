class_name GarageFraming
extends RefCounted
## Garage camera framing (2026-12-12): the car's real silhouette, projected through the real pinhole camera, is fitted to
## the HUD's free rect (GarageHud.car_rect() with the safe area and the screen-edge margin taken out).
##   fit    per view (VIEW_FIT, technical director ruling): overview and rear 3/4 fill 75-85 % of the rect's width, the side
##          view 80-88 %, the front view 65-80 % of its HEIGHT. The other axis never passes CAP_OTHER; where the car's own
##          proportions make a target impossible inside that cap, the view keeps the cap (not a distorted lens) and the
##          pose reports it (`limited`).
##   limit  in free orbit the box is checked every frame: bigger than FILL_NEAR (92 % of the larger axis) pushes the camera
##          out, smaller than FILL_FAR (60 %) pulls it in; never nearer than near_dist (the car's own bounds).
## The silhouette is the visible meshes' sampled vertices in the car's rest frame (turntable at rest), reduced to the
## farthest point along 512 directions (a convex-hull stand-in) so a projection pass stays around five hundred points.

const FILL_NEAR: float = 0.98  ## 0.92 until round 5: the opening view fills the whole free rect now (R4-GAR-03 / B2)
const FILL_FAR: float = 0.60
const PITCH_FLOOR: float = -1.0  ## lowest view pitch (deg): the orbit's own limit is -2
## Last resort lens (vertical deg) when even the default lens needs more room than the garage has behind the car (a long car on a
## narrow free rect, which the wider English HUD makes common): a wider lens fits it without leaving the room.
const WIDE_FOV: float = 58.0
const CAP_OTHER: float = 0.90  ## the axis a view does not aim at stays under this share of the rect
const VOXEL_M: float = 0.06  ## sampling cell: thin parts (wing tips, mirrors) survive, which a vertex stride dropped
const SUPPORT_DIRS: int = 512
const SOLVE_STEPS: int = 20
const NEAR_PLANE_M: float = 0.1  ## a point nearer to the lens plane than this is behind the camera
const NEAR_AIR_M: float = 0.45  ## the lens stays this far outside the car's widest radius from the turntable axis
const EDGE_MARGIN: float = 0.05  ## of the viewport width: the free rect keeps this far from every screen edge
static var cache_cars: int = 32  ## silhouettes kept (LRU); the rest are sampled again when shown
## Per view: the yaws the fit may pick from (the one that reaches its target best), the pitch (deg), the lens (vertical fov,
## deg: front and rear use a long lens and a low camera, less floor and nose bulge), the axis the target is on ("w" width,
## "h" height), the accepted range and the aim inside it.
const VIEW_FIT: Dictionary = {
	"rear": {"yaws": [0.0], "pitch": 5.0, "fov": 30.0, "axis": "h", "lo": 0.65, "hi": 0.80, "want": 0.725},
	"top": {"yaws": [1.5707963], "pitch": 80.0, "fov": 46.0, "axis": "w", "lo": 0.65, "hi": 0.85, "want": 0.80},
	"front": {"yaws": [3.14159265], "pitch": 2.0, "fov": 30.0, "axis": "h", "lo": 0.65, "hi": 0.80, "want": 0.725},
	"side": {"yaws": [1.5707963], "pitch": 3.0, "fov": 46.0, "axis": "w", "lo": 0.80, "hi": 0.88, "want": 0.84},
	"rear34": {"yaws": [0.45, 0.65, 0.85, 1.05, 1.25], "pitch": 4.0, "fov": 34.0, "max_d": 7.5, "axis": "w", "lo": 0.75, "hi": 0.85, "want": 0.80},
	"overview": {"yaws": [-2.45, -2.3, -2.15, -2.0, -1.85], "pitch": 3.5, "fov": 40.0, "axis": "w", "lo": 0.75, "hi": 0.99, "want": 0.96},  ## 0.75-0.85 until round 5: the car is 60 % of the screen width, not 47 %
}

static var _full_cache: Dictionary = {}  ## car id -> {"sig": geometry signature, "full": points, "hull": points}
static var _lru: Array[String] = []

var points: PackedVector3Array = PackedVector3Array()
var rect: Rect2 = Rect2()  ## the free rect in viewport px
var vs: Vector2 = Vector2(1920.0, 1080.0)
var fov_deg: float = 46.0
var target: Vector3 = Vector3(0.0, 0.7, 0.0)
var look_shift: float = 0.0
var near_dist: float = 2.5  ## the nearest the lens may stand to the turntable axis for this car
## Degrees added to every view's pitch (negative: lower camera). The garage sets it per screen; the result stays above PITCH_FLOOR.
var pitch_off: float = 0.0
var behind: bool = false  ## the last screen_rect() found a point at or behind the lens plane: that pose is invalid


func configure(pts: PackedVector3Array, viewport_size: Vector2, fov: float, aim: Vector3, look: float, free_rect: Rect2) -> void:
	points = pts
	vs = viewport_size
	fov_deg = fov
	target = aim
	look_shift = look
	rect = free_rect
	var r2: float = 0.0
	for p: Vector3 in pts:
		r2 = maxf(r2, Vector2(p.x - aim.x, p.z - aim.z).length_squared())
	near_dist = sqrt(r2) + NEAR_AIR_M


## Camera transform for an orbit pose plus an aim shift (per metre of distance, right and up).
static func pose_xform(aim: Vector3, look: float, yaw: float, pitch: float, dist: float, sh: Vector2) -> Transform3D:
	var p: float = deg_to_rad(pitch)
	var pos: Vector3 = aim + Vector3(sin(yaw) * cos(p), sin(p), cos(yaw) * cos(p)) * dist
	var right: Vector3 = (aim - pos).normalized().cross(Vector3.UP).normalized()
	# Near vertical, world-up moves the aim along the sight line and rolls the image.
	var up := Vector3.UP.slerp(right.cross((aim - pos).normalized()), smoothstep(40.0, 70.0, pitch))
	var at: Vector3 = aim + (right * (look + sh.x) + up * sh.y) * dist
	return Transform3D(Basis(), pos).looking_at(at, up)


## Aim shift (per metre of distance) that moves the image one pixel.
func shift_per_px() -> float:
	return 2.0 * tan(deg_to_rad(fov_deg) * 0.5) / maxf(vs.y, 1.0)


## Screen bounds (viewport px) of the silhouette seen from an orbit pose. yaw is relative to the car (the world yaw minus
## the stand's turn). Own pinhole, vertical fov, keep height. A point at or behind the lens plane is an invalid pose: `behind`
## is set and the box is the whole plane, never a guess from a clamped depth.
func screen_rect(yaw: float, pitch: float, d: float, sh: Vector2) -> Rect2:
	var k: float = vs.y * 0.5 / tan(deg_to_rad(fov_deg) * 0.5)
	var inv: Transform3D = pose_xform(target, look_shift, yaw, pitch, d, sh).affine_inverse()
	var half: Vector2 = vs * 0.5
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	behind = false
	for c: Vector3 in points:
		var q: Vector3 = inv * c
		if q.z > -NEAR_PLANE_M:
			behind = true
			return Rect2(-1.0e6, -1.0e6, 2.0e6, 2.0e6)
		var s: Vector2 = half + Vector2(q.x, -q.y) / -q.z * k
		lo = lo.min(s)
		hi = hi.max(s)
	return Rect2(lo, hi - lo)


## Share of the free rect the box fills: the larger axis.
func fill_of(r: Rect2) -> float:
	return maxf(r.size.x / maxf(rect.size.x, 1.0), r.size.y / maxf(rect.size.y, 1.0))


## Share of the rect on one axis ("w" or "h").
func axis_fill(r: Rect2, axis: String) -> float:
	return r.size.x / maxf(rect.size.x, 1.0) if axis == "w" else r.size.y / maxf(rect.size.y, 1.0)


## 1 when the box is exactly at the view's aim on its axis or at CAP_OTHER on the other, whichever is nearer the rect's edge.
func _norm(r: Rect2, axis: String, want: float) -> float:
	var a: float = axis_fill(r, axis)
	var o: float = axis_fill(r, "h" if axis == "w" else "w")
	return maxf(a / want, o / CAP_OTHER)


## Distance and centring shift (x = d, y/z = aim shift right/up) at which the box reaches `want` on `axis` without passing
## CAP_OTHER on the other. 1 / fill is near-linear in d (pinhole), so after one ratio step the distance follows a secant: the
## plain ratio step overshoots when the lens is close to a long car (front view) and rings instead of settling.
func solve(yaw: float, pitch: float, axis: String, want: float, d0: float, sh0: Vector2 = Vector2.ZERO) -> Vector3:
	var d: float = maxf(d0, near_dist)
	var sh: Vector2 = sh0
	var per_px: float = shift_per_px()
	var prev_d: float = 0.0
	var prev_inv: float = 0.0
	for _i: int in SOLVE_STEPS:
		var r: Rect2 = screen_rect(yaw, pitch, d, sh)
		if behind:
			d *= 1.5
			continue
		if r.size.x <= 0.0 or r.size.y <= 0.0:
			break
		var f: float = _norm(r, axis, want)
		var off: Vector2 = r.get_center() - rect.get_center()
		if absf(f - 1.0) < 0.003 and off.length() < 1.5:
			break
		var inv: float = 1.0 / f
		var nd: float = d * clampf(f, 0.5, 2.0)
		if prev_d > 0.0 and absf(d - prev_d) > 0.0001:
			var slope: float = (inv - prev_inv) / (d - prev_d)
			if slope > 0.0001:
				nd = d + (1.0 - inv) / slope
		prev_d = d
		prev_inv = inv
		d = maxf(clampf(nd, d * 0.5, d * 2.0), near_dist)
		sh += Vector2(off.x, -off.y) * per_px
	return Vector3(d, sh.x, sh.y)


## Fits one preset view: tries its yaws and keeps the one that reaches the view's aim best. Returns the pose (yaw, pitch,
## fov), the distance, the centring shift, the box's two axis fills and `limited` (the aim was not reachable inside CAP_OTHER
## with this car's proportions on this rect, so the view stopped at the cap).
func fit_view(view: String, turn: float, max_d: float = 10.5, d0: float = 6.0, inspecting: bool = false) -> Dictionary:
	var spec: Dictionary = VIEW_FIT[view]
	var axis: String = spec["axis"]
	var want: float = spec["want"]
	var pitch: float = maxf(float(spec["pitch"]) + pitch_off, PITCH_FLOOR) if pitch_off != 0.0 else float(spec["pitch"])
	if view == "top":
		pitch = float(spec["pitch"])
	max_d = minf(max_d, float(spec.get("max_d", max_d)))  # a view may keep the lens nearer than the room's limit: the rear 3/4 ring has lift posts further out
	var saved_fov: float = fov_deg
	var best: Dictionary = {}
	var best_score: float = -1.0
	# a long lens wants a long way back: a small rect (or a long car) that would push the lens past the room's depth falls
	# back to a shorter lens, down to the default
	for fov: float in [float(spec["fov"]), (float(spec["fov"]) + 46.0) * 0.5, 46.0, WIDE_FOV]:
		fov_deg = fov
		best = {}
		best_score = -1.0
		for yaw: float in spec["yaws"]:
			var fit: Vector3 = solve(yaw - turn, pitch, axis, want, d0)
			var r: Rect2 = screen_rect(yaw - turn, pitch, fit.x, Vector2(fit.y, fit.z))
			var a: float = axis_fill(r, axis)
			var score: float = minf(a, want) - 0.001 * axis_fill(r, "h" if axis == "w" else "w")
			if fit.x <= max_d and score > best_score:
				best_score = score
				best = {"yaw": yaw, "pitch": pitch, "fov": fov, "dist": fit.x, "shift": Vector2(fit.y, fit.z), "axis_fill": a, "limited": a < float(spec["lo"]) - 0.005}
				# A wide phone can lose another 5% to safe edges outside the HUD panels.
			var target_min: float = 0.80 if view == "overview" and not inspecting else float(spec["lo"])
			if a >= target_min and axis_fill(r, "h" if axis == "w" else "w") <= CAP_OTHER + 0.01:  # the yaws run from the 3/4 view towards the side: the first one that is wide enough wins, not the flattest
					break
		if not best.is_empty():
			break
	if best.is_empty():  # even the default lens is out of room: the nearest yaw at the limit (the governor keeps it in the rect)
		var yaw0: float = float(spec["yaws"][0])
		fov_deg = WIDE_FOV
		var fit0: Vector3 = solve(yaw0 - turn, pitch, axis, want, d0)
		best = {"yaw": yaw0, "pitch": pitch, "fov": WIDE_FOV, "dist": fit0.x, "shift": Vector2(fit0.y, fit0.z), "axis_fill": 0.0, "limited": true}
	fov_deg = saved_fov
	return best


## One per-frame check of a camera pose: centres the box in the rect and keeps its fill between FILL_FAR and FILL_NEAR, and
## the lens outside the car (near_dist, and a point behind the lens plane forces the camera back). Returns (d, shift.x,
## shift.y); d differs from the input only when the pose left its limits.
func govern(yaw: float, pitch: float, d0: float, sh0: Vector2, ease: float = 1.0) -> Vector3:
	var d: float = maxf(d0, near_dist)
	var sh: Vector2 = sh0
	var per_px: float = shift_per_px()
	for _i: int in 12:
		var r: Rect2 = screen_rect(yaw, pitch, d, sh)
		if behind:
			d *= 1.5
			continue
		if r.size.x <= 0.0 or r.size.y <= 0.0:
			break
		var f: float = fill_of(r)
		var off: Vector2 = r.get_center() - rect.get_center()
		var nd: float = d
		if f > FILL_NEAR:
			nd = d * minf(f / FILL_NEAR, 2.0)
		elif f < FILL_FAR:
			nd = maxf(d * maxf(f / FILL_FAR, 0.5), near_dist)
		else:
			sh += Vector2(off.x, -off.y) * per_px  # centre only once the distance is in range: far off it, the offset is perspective noise
		if nd == d and off.length() < 1.0:
			break
		d = nd
	if ease < 1.0 and d == d0:  # a pan (the free rect moved) glides while the box stays inside; a limit snaps
		var soft: Vector2 = sh0.lerp(sh, ease)
		var rs: Rect2 = screen_rect(yaw, pitch, d, soft)
		if not behind and rect.encloses(rs) and fill_of(rs) <= FILL_NEAR:
			sh = soft
	return Vector3(d, sh.x, sh.y)


## Keep the original silhouette centre and fill when room geometry limits camera distance.
## The lens alone cannot restore an off-centre HUD composition, especially at steep pitches.
func fit_closer(yaw: float, pitch: float, original: float, d: float, sh: Vector2) -> Vector3:
	var saved := fov_deg
	var wanted := screen_rect(yaw, pitch, original, sh)
	var fill := clampf(fill_of(wanted), 0.01, FILL_NEAR)
	var lens := tan(deg_to_rad(saved) * 0.5) * original / d
	var centre := vs * 0.5
	for i: int in 8:
		fov_deg = rad_to_deg(2.0 * atan(lens))
		var box := screen_rect(yaw, pitch, d, sh)
		var scale := fill_of(box) / fill
		if scale <= 0.0 or behind:
			break
		# Changing focal length scales the image about the viewport centre.
		var error := centre + (box.get_center() - centre) / scale - wanted.get_center()
		if absf(scale - 1.0) < 0.001 and error.length() < 0.5:
			break
		lens *= scale
		sh += Vector2(error.x, -error.y) * (2.0 * lens / vs.y)
	fov_deg = saved
	return Vector3(rad_to_deg(2.0 * atan(lens)), sh.x, sh.y)


## Points of the shown car's visible meshes (no collision or mirror-only copies) in the rest frame: `base` places the car's
## own frame (stand at rest, car turned as spawned). One point per VOXEL_M cell.
static func collect(car: Node3D, base: Transform3D, mirror_bit: int) -> PackedVector3Array:
	var to_local: Transform3D = car.global_transform.affine_inverse()
	var cells: Dictionary = {}
	for mi: MeshInstance3D in _meshes(car, mirror_bit):
		var xf: Transform3D = base * to_local * mi.global_transform
		for s: int in mi.mesh.get_surface_count():
			for v: Vector3 in mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
				var w: Vector3 = xf * v
				cells[Vector3i(w / VOXEL_M)] = w
	return PackedVector3Array(cells.values())


static func _meshes(car: Node3D, mirror_bit: int) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for n: Node in car.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree() or String(mi.name).begins_with("col") or (mi.layers & mirror_bit) != 0:
			continue
		out.append(mi)
	return out


## Geometry signature of the car as shown: which meshes are visible and their surface counts. A kit, a spoiler or a body swap
## changes it, a paint or rim colour does not. Mesh positions are left out on purpose: the idle body motion and the wheels move
## them every frame, which made the signature differ on every call and re-sampled the car each time (120+ ms).
static func signature(car: Node3D, mirror_bit: int) -> int:
	var h: int = 17
	for mi: MeshInstance3D in _meshes(car, mirror_bit):
		h = (h * 31 + mi.mesh.get_instance_id()) & 0x7fffffffffff
		h = (h * 31 + mi.mesh.get_surface_count()) & 0x7fffffffffff
	return h


## Farthest point along each of SUPPORT_DIRS evenly spread directions (a Fibonacci sphere): a convex-hull stand-in. The screen
## box of a hull is the box of its vertices, and 512 directions land within 1 % of the full set (measured on five cars;
## radial bins missed up to 7 %).
static func reduce(pts: PackedVector3Array) -> PackedVector3Array:
	if pts.is_empty():
		return pts
	var n: int = SUPPORT_DIRS
	var dirs := PackedVector3Array()
	for i: int in n:
		var y: float = 1.0 - 2.0 * (float(i) + 0.5) / float(n)
		var r: float = sqrt(1.0 - y * y)
		var a: float = 2.399963 * float(i)
		dirs.append(Vector3(cos(a) * r, y, sin(a) * r))
	var best := PackedVector3Array()
	best.resize(n)
	var score := PackedFloat32Array()
	score.resize(n)
	score.fill(-1e9)
	for p: Vector3 in pts:
		for i: int in n:
			var d: float = p.dot(dirs[i])
			if d > score[i]:
				score[i] = d
				best[i] = p
	var seen: Dictionary = {}
	for p: Vector3 in best:
		seen[p] = true
	return PackedVector3Array(seen.keys())


## Cached by car id and geometry signature, at most cache_cars cars (least recently used goes first); a changed geometry
## (kit, spoiler) is sampled again. The garage empties it on exit (clear_cache).
static func cached(id: String, car: Node3D, base: Transform3D, mirror_bit: int, reduced: bool = true) -> PackedVector3Array:
	var sig: int = signature(car, mirror_bit)
	var e: Dictionary = _full_cache.get(id, {})
	if e.is_empty() or int(e["sig"]) != sig:
		var full: PackedVector3Array = collect(car, base, mirror_bit)
		e = {"sig": sig, "full": full, "hull": reduce(full)}
		_full_cache[id] = e
	_lru.erase(id)
	_lru.append(id)
	while _lru.size() > cache_cars:
		_full_cache.erase(_lru.pop_front())
	return e["hull"] if reduced else e["full"]


static func clear_cache() -> void:
	_full_cache.clear()
	_lru.clear()
