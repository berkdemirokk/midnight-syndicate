class_name YildirimVista
extends Node3D
## The concept's view down the start straight (docs/art/refs_local/districts/07_Yildirim.png), as real low-poly far
## geometry built in code: a hillside rising behind the street, covered in small houses with lit windows; on its crest
## an original mosque (one dome on a drum, four corner domes, two minarets with lit balconies) washed by floodlight
## after dark; and to the left, where the hill falls away, a suspension bridge drawn mostly by its light line.
## Everything is one mesh and one material (yd_vista.gdshader): one draw call.
## Frame: u = metres to the right of the start straight's axis, d = metres along it from s 60 (AXIS_S).
## The street canyon only shows about +-6 degrees around the axis above the far rooftops, so the hill is high and
## centred, and its left side drops so the bridge reads over it.

const SHADER: String = "res://world/istanbul_yildirim/yd_vista.gdshader"
const AXIS_S: Array[float] = [60.0, 320.0]
const D0: float = 400.0  ## hill foot: at 430-840 m and 123 m high it was a 40 px strip; at 360 m and 175 m its crest left the frame
const D1: float = 620.0  ## hill crest, about 10 degrees up from the car at 10 s
const U_HALF: float = 180.0
const GRID_M: float = 18.0
## The hill is a heightfield above the start line; the lap's later road (s 380-720) runs through its foot and flank, so by
## day the car drove inside the hill and saw its underside as a flat olive ceiling. Within CLEAR_NEAR_M of the road the
## ground sinks to SINK_M under the road surface; the full height returns at CLEAR_FAR_M. Houses and trees keep off it.
const CLEAR_NEAR_M: float = 34.0
const CLEAR_FAR_M: float = 80.0
const SINK_M: float = 4.0
const CLEAR_HOUSE: float = 0.4  ## houses and trees stand from about 52 m off the road (clear share 0.4): the cleared flank is dressed, not bare
const HOUSES: int = 900  ## round 2: the slope inside the canyon window read bare (a grey cone under the mosque)
const HOUSES_LOW: int = 620  ## Low preset: day Low drew 234k with 700 in an older build (budget 230k); 152k base in round 2
const CANYON_U: float = -40.0  ## where the street canyon looks at the hill: the houses crowd there, not off-screen
const TREES: int = 220  ## dark crowns between the houses (one 5-sided cone each)
const MOSQUE_AT: Vector2 = Vector2(-14.0, 600.0)  ## u, d: the canyon centre is near u -40; 26 m right keeps the dome off centre as in concept07 and inside the canyon (at u 0 the right facades hid the dome, at u 45 all of it)
const MOSQUE_SCALE: float = 1.4
const KNOLL_M: float = 52.0  ## round 4: the dome has to clear the far rooftops in the 10 s race view
## Round 2: at 900 m and 95 / 175 m the bridge stood behind the hill and the far left roofline (deck at y 448, tower tops at
## y 375 in the 10 s race frame, measured with unproject_position): never seen. The concept hangs it over the hillside left
## of the mosque, so it moves far out and up into the sky gap above the left roofline (deck about y 290, tops about y 240,
## towers at x 845 and 1015); far enough that it keeps its size on screen as the car runs the straight, and in the haze.
const BRIDGE_D: float = 1500.0
const BRIDGE_TOWERS_U: Array[float] = [-533.0, -212.0]  ## left of the mosque in the 10 s race view
## Fix round: at deck 455 / towers 550 the bridge hung in open sky above the mosque's base and its deck ended in mid-air
## (review). Now the deck sits just under the far left roofline and the mosque terrace (about y 340 at the right tower,
## about 0.57 px per metre at 1.5 km), the towers peek over the roofs, and the side spans fall away to land (BRIDGE_DROP).
const BRIDGE_DECK_Y: float = 360.0
const BRIDGE_TOWER_Y: float = 462.0
const BRIDGE_DROP: float = 80.0  ## the side spans fall this far to the deck ends: the ends hide behind the roofs and the hill
const BRIDGE_HAZE: float = 0.35  ## haze share on the bridge (vertex alpha) at dusk and night
const BRIDGE_HAZE_DAY: float = 0.85  ## 0.35 by day: two black pylons, a paper cut-out over the roofs (2026-12-14)
const LOOK: Dictionary = {
	"night": {"glow": 1.8, "flood": 1.0, "haze": Color(0.14, 0.09, 0.18), "lit": 0.6, "bridge": 1.0},
	"sunset": {"glow": 0.5, "flood": 0.0, "haze": Color(0.47, 0.47, 0.52), "lit": 0.1, "bridge": 0.0},  ## 2026-12-14: the day town in evening haze with a few lit windows; black houses with white dots read as noise
	"day": {"glow": 0.0, "flood": 0.0, "haze": Color(0.4, 0.5, 0.64), "lit": 0.0, "bridge": 0.0},
}
const PLASTER: Array[Color] = [Color(0.72, 0.64, 0.52), Color(0.66, 0.5, 0.4), Color(0.6, 0.58, 0.54), Color(0.74, 0.58, 0.46), Color(0.55, 0.5, 0.46), Color(0.7, 0.66, 0.6)]
const ROOF: Color = Color(0.42, 0.2, 0.14)
const GROUND: Color = Color(0.07, 0.1, 0.045)  ## round 2: 0.17 sunlit read as a pale bare cone under the mosque
const EARTH: Color = Color(0.15, 0.11, 0.07)
const STONE: Color = Color(0.8, 0.77, 0.7)
const STONE_DAY: float = 0.45  ## the noon sun lifted the floodlit stone's tone to paper white
const STONE_SUNSET: float = 0.75
const LEAD: Color = Color(0.34, 0.37, 0.42)  ## the domes: stone darkened 0.32 read as one pale blob with the walls by day (fix round review)
## The street does not end in a wall of houses: past the foot of the hill it bends left and climbs the slope toward the
## mosque, as in the concept. A dark ribbon on the hill with its street lamps, a few cars' lights on it, houses kept off
## it. (u, d) control points of a Catmull-Rom path; the first one sits on the axis where the canyon frames it.
const HILL_STREET: Array[Vector2] = [Vector2(-6.0, 370.0), Vector2(-22.0, 418.0), Vector2(-52.0, 450.0), Vector2(-40.0, 478.0), Vector2(-6.0, 502.0), Vector2(22.0, 530.0), Vector2(30.0, 562.0)]  ## a switchback: left, hairpin, then climbing right under the mosque, all inside the canyon window (u -90..10 around the centre u -40); at u 30-98 the right facades hid it
const HILL_STREET_W: float = 8.0
const HILL_STREET_STEP: float = 7.0
const HILL_LAMP_EVERY: float = 9.0  ## dense, so the lamp line draws the bend from the race camera
const HILL_CARS: Array = [[0.22, true], [0.48, false], [0.7, true]]  ## [path fraction, tail lights (away from the camera)]
const ASPHALT: Color = Color(0.07, 0.07, 0.075)
const DAY_GLASS: Color = Color(0.13, 0.14, 0.17)
const WINDOW: Array[Color] = [Color(1.0, 0.74, 0.42), Color(1.0, 0.82, 0.55), Color(0.95, 0.66, 0.36), Color(0.9, 0.88, 0.8)]

var houses: int = 0
var minarets: int = 0
var bridge_lights: int = 0
var lit_windows: int = 0
var street_lamps: int = 0
var _street: PackedVector2Array = PackedVector2Array()  ## the hill street sampled every HILL_STREET_STEP m (u, d)
var _o: Vector3
var _r: Vector3
var _f: Vector3
var _road: PackedVector3Array = PackedVector3Array()  ## road points near the hill in (u, d, y over the start line)
var _done: bool = false
var _rng := RandomNumberGenerator.new()


func _physics_process(_delta: float) -> void:
	if CityBuilder.build_pending(self):  # a spread build is still adding the colliders this reads
		return
	if _done:
		return
	_done = true
	set_physics_process(false)
	await _go()
	CityBuilder.helper_end(self)  # the grid waits for this (CityBuilder.helpers_idle)


func _go() -> void:
	var track: Track = get_parent() as Track
	if track == null or track.length <= 0.0:
		return
	# the axis is the street as the race camera sees it (s 60 to s 320), not the tangent at the line: the start
	# straight bends a few degrees after the grid, and the tangent at s 0 put the hill beside the street's end
	_o = track.get_point_at(AXIS_S[0])
	_f = track.get_point_at(AXIS_S[1]) - _o
	_f.y = 0.0
	_f = _f.normalized()
	_r = _f.cross(Vector3.UP)
	_sample_road(track)
	var tod: String = String(track.get("time_of_day")) if track.get("time_of_day") != null else "night"
	var look: Dictionary = LOOK.get(tod, LOOK["night"])
	_rng.seed = 20261208
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_hill(st)
	await CityBuilder.helper_pause_physics(self)  # a spread load gives the frame back between the steps, a plain one never suspends
	_sample_street()
	_hill_street(st, float(look["bridge"]) > 0.0, float(look["bridge"]))
	await CityBuilder.helper_pause_physics(self)
	_houses(st, float(look["lit"]), tod == "night")
	await CityBuilder.helper_pause_physics(self)
	_trees(st)
	await CityBuilder.helper_pause_physics(self)
	_mosque(st, Color(STONE * ({"day": STONE_DAY, "sunset": STONE_SUNSET} as Dictionary).get(tod, 1.0), 1.0))
	_bridge(st, float(look["bridge"]))
	var mesh: ArrayMesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = load(SHADER) as Shader
	mat.set_shader_parameter("glow", float(look["glow"]))
	mat.set_shader_parameter("flood", float(look["flood"]))
	mat.set_shader_parameter("flood_height_m", 62.0 * MOSQUE_SCALE)  # the gradient spans the mosque to the minaret tips
	mat.set_shader_parameter("haze_colour", look["haze"])
	if tod != "night":
		mat.set_shader_parameter("haze_max", 0.72)  # the mosque (about 500 m) stood paper white on the haze: 0.72 over 110-900 m sets it into the hill
		mat.set_shader_parameter("haze_end_m", 900.0)
		mat.set_shader_parameter("haze_begin_m", 110.0)  # atmospheric perspective from the near flank on: the 80-200 m slope was the only unhazed mass
	mat.set_shader_parameter("flood_base_y", _w(MOSQUE_AT.x, MOSQUE_AT.y, _h(MOSQUE_AT.x, MOSQUE_AT.y)).y)
	var mi := MeshInstance3D.new()
	mi.name = "vista_far"
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = (mi.layers & ~1) | (1 << 4)  # not in the road mirror
	mi.transform = global_transform.affine_inverse()  # the mesh is built in world space
	add_child(mi)


## World point of (u, d) at height y above the start line's height.
func _w(u: float, d: float, y: float) -> Vector3:
	return _o + _r * u + _f * d + Vector3.UP * y


## Road points (u, d, y) within reach of the hill's footprint, every 6 m.
func _sample_road(track: Track) -> void:
	var pad: float = CLEAR_FAR_M + 20.0
	var s: float = 0.0
	while s < track.length:
		var p: Vector3 = track.get_point_at(s) - _o
		var u: float = p.dot(_r)
		var d: float = p.dot(_f)
		if absf(u) < U_HALF + 60.0 + pad and d > D0 - 80.0 - pad and d < D1 + 40.0 + pad:
			_road.append(Vector3(u, d, p.y))
		s += 6.0


## 1 on the open hill, 0 on the road: x = share of the hill's height, y = road height over the start line there.
func _clear(u: float, d: float) -> Vector2:
	var best: float = CLEAR_FAR_M * CLEAR_FAR_M
	var y: float = 0.0
	for q: Vector3 in _road:
		var dd: float = (q.x - u) * (q.x - u) + (q.y - d) * (q.y - d)
		if dd < best:
			best = dd
			y = q.z
	return Vector2(smoothstep(CLEAR_NEAR_M, CLEAR_FAR_M, sqrt(best)), y)


func _h(u: float, d: float) -> float:
	var t: float = smoothstep(D0, D1, d)
	var side: float = 0.6 + 0.4 * smoothstep(-150.0, 100.0, u)
	var foot: float = smoothstep(D0 - 80.0, D0, d)
	var knoll: float = KNOLL_M * exp(-Vector2(u, d).distance_squared_to(MOSQUE_AT) / (55.0 * 55.0))  # the mosque's hilltop: the houses on the slope hid its dome
	var h: float = ((20.0 + 68.0 * t) * side + 6.0 * sin(u * 0.031 + d * 0.017) + 4.0 * sin(u * 0.07 - d * 0.05) + knoll) * foot
	var c: Vector2 = _clear(u, d)
	return lerpf(c.y - SINK_M, h, c.x) if c.x < 1.0 else h


func _hill(st: SurfaceTool) -> void:
	var u: float = -U_HALF - 60.0
	while u < U_HALF + 60.0:
		var d: float = D0 - 80.0
		while d < D1 + 40.0:
			var a: Vector3 = _w(u, d, _h(u, d))
			var b: Vector3 = _w(u + GRID_M, d, _h(u + GRID_M, d))
			var c: Vector3 = _w(u + GRID_M, d + GRID_M, _h(u + GRID_M, d + GRID_M))
			var e: Vector3 = _w(u, d + GRID_M, _h(u, d + GRID_M))
			var n: Vector3 = (c - a).cross(b - e).normalized()
			if n.y < 0.0:
				n = -n
			YdMesh.quad(st, a, b, c, e, n, _ground_col(u, d))
			d += GRID_M
		u += GRID_M


## Patchy turf and bare earth instead of one flat olive: the cleared flank by the road read as a bare slab from the race camera.
func _ground_col(u: float, d: float) -> Color:
	var k: float = 0.5 + 0.5 * sin(u * 0.11 + d * 0.07) * sin(u * 0.05 - d * 0.09)
	var j: float = 0.82 + 0.36 * fposmod(sin(u * 12.9898 + d * 78.233) * 43758.5453, 1.0)
	return GROUND.lerp(EARTH, k * 0.7) * j


func _houses(st: SurfaceTool, lit: float, dark: bool) -> void:
	var front: Vector3 = -_f
	# day and sunset use the Low set too: High day with an AI car beside the camera drew 514k (budget 450k)
	var base: int = HOUSES_LOW if Settings.get_preset_id() == "low" or not dark else HOUSES
	for i: int in base + base / 3:
		var x: float = _rng.randf_range(-1.0, 1.0)
		var u: float = CANYON_U + signf(x) * pow(absf(x), 1.3) * (U_HALF + 20.0)
		var d: float = _rng.randf_range(D0, D1 - 15.0)
		if i >= base and not _road.is_empty():  # the extra third stands on the cleared flank 56-100 m off the road
			var q: Vector3 = _road[_rng.randi() % _road.size()]
			var ang: float = _rng.randf() * TAU
			var rr: float = _rng.randf_range(56.0, 100.0)
			u = q.x + cos(ang) * rr
			d = q.y + sin(ang) * rr
			if d < D0 or d > D1 - 15.0 or absf(u) > U_HALF + 40.0:
				continue
		if Vector2(u, d).distance_to(MOSQUE_AT) < 30.0 * MOSQUE_SCALE or _near_street(Vector2(u, d), HILL_STREET_W * 0.5 + 9.0) or _clear(u, d).x < CLEAR_HOUSE:
			continue
		var w: float = _rng.randf_range(9.0, 16.0)
		var dd: float = _rng.randf_range(7.0, 10.0)
		var storeys: int = _rng.randi_range(3, 6)
		var h: float = float(storeys) * 3.0
		var yaw: float = _rng.randf_range(-0.25, 0.25)
		var az: Vector3 = (-front).rotated(Vector3.UP, yaw)
		var ax: Vector3 = az.cross(Vector3.UP)
		var c: Vector3 = _w(u, d, _h(u, d) - 2.0)
		h += 2.0
		var col: Color = PLASTER[_rng.randi() % PLASTER.size()]
		# after dark the walls go near-black so the windows carry the houses: lit plaster read as one brown slab
		YdMesh.box(st, c, ax, az, w, dd, h, col.darkened(0.7) if dark else col)
		YdMesh.hip_roof(st, c + Vector3.UP * h, ax, az, w + 0.6, dd + 0.6, 2.2, ROOF.darkened(0.6) if dark else ROOF)
		var house_lit: float = lit * _rng.randf_range(0.15, 1.5)  # per house: a regular grid of lit dots read as one tower facade
		houses += 1
		# lit windows on the face toward the street, a few on the side
		var fc: Vector3 = c - az * (dd * 0.5 + 0.06)
		var cols: int = maxi(1, int((w - 1.0) / 2.8))
		for k: int in storeys:
			for j: int in cols:
				var on: bool = _rng.randf() <= house_lit
				if not on and dark:
					continue
				var cx: float = (float(j) - float(cols - 1) * 0.5) * 2.8
				var y0: float = 2.0 + 3.0 * float(k) + 1.0
				var p: Vector3 = fc + ax * cx + Vector3.UP * y0
				# by day every window is dark glass: without them the slope read as pale blank boxes
				var wc: Color = WINDOW[_rng.randi() % WINDOW.size()] if on else DAY_GLASS
				YdMesh.quad(st, p - ax * 0.75, p + ax * 0.75, p + ax * 0.75 + Vector3.UP * 1.6, p - ax * 0.75 + Vector3.UP * 1.6, -az, wc, 1.0 if on else 0.0)
				lit_windows += 1 if on else 0


## Dark tree crowns between the houses and a ring of cypresses round the mosque terrace: the knoll read as bare ground.
func _trees(st: SurfaceTool) -> void:
	for i: int in TREES:
		var x: float = _rng.randf_range(-1.0, 1.0)
		var u: float = CANYON_U + signf(x) * pow(absf(x), 1.2) * U_HALF
		var d: float = _rng.randf_range(D0 - 20.0, D1)
		if Vector2(u, d).distance_to(MOSQUE_AT) < 27.0 * MOSQUE_SCALE or _near_street(Vector2(u, d), HILL_STREET_W * 0.5 + 2.0) or _clear(u, d).x < CLEAR_HOUSE:
			continue
		var r: float = _rng.randf_range(5.0, 8.0)  # 3-5.5 m crowns hid behind the 11-20 m houses: never seen from the car
		var col: Color = Color(0.06, 0.1, 0.045).lerp(Color(0.12, 0.15, 0.07), _rng.randf())
		YdMesh.cone(st, _w(u, d, _h(u, d) - 1.0), r, r * _rng.randf_range(2.0, 2.8), 5, col)
	for i: int in 14:  # cypresses: tall and thin, round the terrace
		var a: float = TAU * float(i) / 14.0 + _rng.randf_range(-0.1, 0.1)
		var p: Vector2 = MOSQUE_AT + Vector2(cos(a), sin(a)) * 28.0 * MOSQUE_SCALE
		YdMesh.cone(st, _w(p.x, p.y, _h(p.x, p.y) - 1.0), 2.6, _rng.randf_range(20.0, 26.0), 5, Color(0.05, 0.08, 0.04))  # 13-17 m stayed under the terrace and front houses


func _sample_street() -> void:
	var pts: Array[Vector2] = HILL_STREET
	var n: int = pts.size()
	for i: int in n - 1:
		var p0: Vector2 = pts[maxi(i - 1, 0)]
		var p1: Vector2 = pts[i]
		var p2: Vector2 = pts[i + 1]
		var p3: Vector2 = pts[mini(i + 2, n - 1)]
		var steps: int = maxi(1, int(p1.distance_to(p2) / HILL_STREET_STEP))
		for k: int in steps:
			var t: float = float(k) / float(steps)
			var t2: float = t * t
			_street.append(0.5 * ((2.0 * p1) + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (3.0 * p1 - p0 - 3.0 * p2 + p3) * t2 * t))
	_street.append(pts[n - 1])


func _near_street(p: Vector2, r: float) -> bool:
	for q: Vector2 in _street:
		if q.distance_squared_to(p) < r * r:
			return true
	return false


## The ribbon follows the hill 0.4 m up; a pale kerb line on each edge, lamps on alternate sides, cars' lights on it.
func _hill_street(st: SurfaceTool, lamps_on: bool, light: float) -> void:
	var half: float = HILL_STREET_W * 0.5
	var along: float = 0.0
	var next_lamp: float = 0.0
	var side: float = 1.0
	for i: int in _street.size() - 1:
		var a: Vector2 = _street[i]
		var b: Vector2 = _street[i + 1]
		var t: Vector2 = (b - a).normalized()
		var nb: Vector2 = Vector2(-t.y, t.x)
		var tb: Vector2 = ((_street[i + 2] if i + 2 < _street.size() else b) - a).normalized()
		var nb2: Vector2 = Vector2(-tb.y, tb.x)
		var pa: Array[Vector3] = [_ws(a - nb * half), _ws(a + nb * half)]
		var pb: Array[Vector3] = [_ws(b - nb2 * half), _ws(b + nb2 * half)]
		YdMesh.quad(st, pa[0], pa[1], pb[1], pb[0], Vector3.UP, ASPHALT)
		for e: float in [-1.0, 1.0]:  # kerb lines: what draws the bend by day
			var ka: Vector3 = _ws(a + nb * e * half)
			var kb: Vector3 = _ws(b + nb2 * e * half)
			# lit at night (warm kerb glow): the line of the bend has to read from the race camera 400 m away
			YdMesh.quad(st, ka, kb, kb + Vector3.UP * 1.0, ka + Vector3.UP * 1.0, -_f, STONE.darkened(0.3) if light <= 0.0 else Color(1.0, 0.7, 0.38), 0.9 * light)
		var seg: float = a.distance_to(b)
		while lamps_on and next_lamp <= along + seg:
			var p: Vector2 = a.lerp(b, (next_lamp - along) / seg) + nb * side * (half + 0.8)
			_glow(st, _ws(p) + Vector3.UP * 5.5, 3.2, Color(1.0, 0.74, 0.42), light)
			_glow(st, _ws(p + nb * -side * 2.5) + Vector3.UP * 0.2, 3.5, Color(0.5, 0.36, 0.2), light * 0.6)  # pool on the road
			street_lamps += 1
			side = -side
			next_lamp += HILL_LAMP_EVERY
		along += seg
	if light <= 0.0:
		return
	for c: Array in HILL_CARS:
		var i: int = clampi(int(float(c[0]) * float(_street.size() - 1)), 0, _street.size() - 2)
		var t: Vector2 = (_street[i + 1] - _street[i]).normalized()
		var nb: Vector2 = Vector2(-t.y, t.x)
		var lane: Vector2 = _street[i] + nb * (1.8 if bool(c[1]) else -1.8)
		var col: Color = Color(1.0, 0.1, 0.06) if bool(c[1]) else Color(1.0, 0.92, 0.75)
		for e: float in [-0.75, 0.75]:
			_glow(st, _ws(lane + nb * e) + Vector3.UP * 0.8, 0.9, col, light * 1.3)


## One self-lit window slit: a quad centred at c, facing n.
func _slit(st: SurfaceTool, c: Vector3, n: Vector3, w: float, h: float, col: Color) -> void:
	var x: Vector3 = Vector3.UP.cross(n).normalized() * w * 0.5
	var y: Vector3 = Vector3.UP * h * 0.5
	YdMesh.quad(st, c - x - y, c + x - y, c + x + y, c - x + y, n, col, 1.4, 0.0)


## World point of (u, d) on the hill surface plus lift.
func _ws(p: Vector2) -> Vector3:
	return _w(p.x, p.y, _h(p.x, p.y) + 0.4)


func _glow(st: SurfaceTool, at: Vector3, size: float, col: Color, light: float) -> void:
	var x: Vector3 = _r * size * 0.5
	var y: Vector3 = Vector3.UP * size * 0.5
	YdMesh.quad(st, at - x - y, at + x - y, at + x + y, at - x + y, -_f, col, 1.4 * light)


func _mosque(st: SurfaceTool, stone: Color) -> void:
	var k: float = MOSQUE_SCALE
	var base: Vector3 = _w(MOSQUE_AT.x, MOSQUE_AT.y, _h(MOSQUE_AT.x, MOSQUE_AT.y) - 3.0)
	var ax: Vector3 = _r
	var az: Vector3 = _f
	var dark: Color = stone.darkened(0.25)
	YdMesh.box(st, base, ax, az, 48.0 * k, 48.0 * k, 6.0 * k, dark, 0.0, 1.0)  # terrace wall
	var floor_y: Vector3 = base + Vector3.UP * 6.0 * k
	YdMesh.box(st, floor_y, ax, az, 34.0 * k, 30.0 * k, 14.0 * k, stone, 0.0, 1.0)
	YdMesh.cyl(st, floor_y + Vector3.UP * 14.0 * k, 12.0 * k, 5.0 * k, 16, stone, 0.0, 1.0)  # drum
	YdMesh.dome(st, floor_y + Vector3.UP * 19.0 * k, 12.5 * k, 6, 16, LEAD, 0.0, 0.55)  # lead domes: darker and less floodlit than the walls
	YdMesh.cone(st, floor_y + Vector3.UP * 31.5 * k, 0.7 * k, 5.0 * k, 6, Color(0.75, 0.62, 0.32), 0.0, 1.0)  # finial
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var cc: Vector3 = floor_y + ax * sx * 13.0 * k + az * sz * 11.0 * k + Vector3.UP * 14.0 * k
			YdMesh.cyl(st, cc, 3.6 * k, 1.6 * k, 10, stone, 0.0, 1.0)
			YdMesh.dome(st, cc + Vector3.UP * 1.6 * k, 3.8 * k, 3, 10, LEAD, 0.0, 0.55)
	# lit window slits: a row on the prayer hall front above the portico, a ring round the drum (self-lit, warm)
	var lit := Color(1.0, 0.76, 0.44)
	for i: int in 7:
		var c: Vector3 = floor_y - az * (15.0 * k + 0.15) + ax * (float(i) - 3.0) * 4.0 * k + Vector3.UP * 11.0 * k
		_slit(st, c, -az, 1.1 * k, 2.6 * k, lit)
	for i: int in 16:
		var ang: float = TAU * float(i) / 16.0
		var n: Vector3 = (ax * cos(ang) + az * sin(ang)).normalized()
		if n.dot(-az) < -0.2:
			continue  # the back of the drum does not show
		_slit(st, floor_y + Vector3.UP * 16.5 * k + n * (12.0 * k + 0.15), n, 1.0 * k, 2.2 * k, lit)
	# portico toward the street, under the half dome line
	YdMesh.box(st, floor_y - az * 19.0 * k, ax, az, 26.0 * k, 8.0 * k, 9.0 * k, stone, 0.0, 1.0)
	for sx: float in [-1.0, 1.0]:  # two minarets at the front corners
		var m: Vector3 = floor_y + ax * sx * 22.0 * k - az * 20.0 * k
		YdMesh.cyl(st, m, 2.0 * k, 4.0 * k, 10, stone, 0.0, 1.0)
		YdMesh.cyl(st, m + Vector3.UP * 4.0 * k, 1.5 * k, 44.0 * k, 10, stone, 0.0, 1.0)
		YdMesh.cyl(st, m + Vector3.UP * 46.0 * k, 2.4 * k, 1.2 * k, 12, Color(1.0, 0.82, 0.52), 1.6, 0.0)  # lit serefe balcony
		YdMesh.cyl(st, m + Vector3.UP * 47.2 * k, 1.3 * k, 12.0 * k, 10, stone, 0.0, 1.0)
		YdMesh.cyl(st, m + Vector3.UP * 56.0 * k, 1.9 * k, 0.9 * k, 12, Color(1.0, 0.82, 0.52), 1.6, 0.0)  # upper balcony
		YdMesh.cone(st, m + Vector3.UP * 59.2 * k, 1.6 * k, 11.0 * k, 10, Color(0.38, 0.4, 0.44), 0.0, 0.6)
		minarets += 1


func _bridge(st: SurfaceTool, light: float) -> void:
	var dark := Color(0.2, 0.21, 0.23, BRIDGE_HAZE) if light > 0.0 else Color(0.1, 0.11, 0.13, BRIDGE_HAZE_DAY)  # alpha = haze share (yd_vista.gdshader)
	var u0: float = BRIDGE_TOWERS_U[0]
	var u1: float = BRIDGE_TOWERS_U[1]
	var span: float = u1 - u0
	var ua: float = u0 - span * 0.45
	var ub: float = u1 + span * 0.45
	var d: float = BRIDGE_D
	_far_shore(st, ua - 120.0, ub + 120.0, light)
	for tu: float in BRIDGE_TOWERS_U:
		for side: float in [-1.0, 1.0]:
			var leg: Vector3 = _w(tu, d + side * 12.0, BRIDGE_DECK_Y - BRIDGE_DROP)
			YdMesh.box(st, leg, _r, _f, 8.5, 8.5, BRIDGE_TOWER_Y - BRIDGE_DECK_Y + BRIDGE_DROP, dark)
		YdMesh.box(st, _w(tu, d, BRIDGE_TOWER_Y - 10.0), _r, _f, 8.5, 29.0, 7.0, dark)
		_light(st, _w(tu, d - 14.0, BRIDGE_TOWER_Y + 2.0), 5.0, Color(1.0, 0.15, 0.1), light)
	# deck (flat between the towers, falling to land on the side spans), main cable and deck lamps, every 12 m
	var step: float = 12.0
	var u: float = ua
	var prev: Vector3 = Vector3.ZERO
	var prev_deck: Vector3 = Vector3.ZERO
	var has_prev: bool = false
	while u <= ub + 0.01:
		var y: float
		var dy: float = BRIDGE_DECK_Y - BRIDGE_DROP * ((1.0 - smoothstep(ua, u0, u)) + smoothstep(u1, ub, u))
		if u < u0:
			y = lerpf(dy + 4.0, BRIDGE_TOWER_Y, pow((u - ua) / (u0 - ua), 1.6))
		elif u > u1:
			y = lerpf(BRIDGE_TOWER_Y, dy + 4.0, pow((u - u1) / (ub - u1), 0.62))
		else:
			var t: float = (u - u0) / span
			y = BRIDGE_DECK_Y + 6.0 + (BRIDGE_TOWER_Y - BRIDGE_DECK_Y - 6.0) * pow(2.0 * t - 1.0, 2.0)
		var c: Vector3 = _w(u, d - 14.0, y)
		var dk: Vector3 = _w(u, d, dy)
		if has_prev:
			YdMesh.quad(st, prev_deck, dk, dk + Vector3.DOWN * 7.0, prev_deck + Vector3.DOWN * 7.0, -_f, dark)  # deck edge
			if light <= 0.0:  # by day the main cable is one continuous dark strip, 5 m: 2.4 m broke into dashes on Low
				YdMesh.quad(st, prev + Vector3.UP * 2.5, c + Vector3.UP * 2.5, c + Vector3.DOWN * 2.5, prev + Vector3.DOWN * 2.5, -_f, dark)
		if light > 0.0:
			_light(st, c, 4.0, Color(0.85, 0.9, 1.0), light)
			_light(st, _w(u, d - 14.0, dy + 1.0), 3.0, Color(1.0, 0.7, 0.35), light)
		prev = c
		prev_deck = dk
		has_prev = true
		u += step


## The far shore behind the bridge: a hazy ridge just under the deck, with a scatter of lit windows after dark.
## Without it the sky showed under the deck and the bridge read as hanging over the city (fix round review).
func _far_shore(st: SurfaceTool, u_from: float, u_to: float, light: float) -> void:
	var d: float = BRIDGE_D + 70.0
	var bottom: float = BRIDGE_DECK_Y - BRIDGE_DROP - 80.0
	var col := Color(0.2, 0.24, 0.22) if light <= 0.0 else Color(0.03, 0.03, 0.05)
	var step: float = 24.0
	var u: float = u_from
	while u < u_to:
		var t0: float = BRIDGE_DECK_Y - 16.0 + 9.0 * sin(u * 0.013) + 5.0 * sin(u * 0.041 + 1.3)
		var t1: float = BRIDGE_DECK_Y - 16.0 + 9.0 * sin((u + step) * 0.013) + 5.0 * sin((u + step) * 0.041 + 1.3)
		YdMesh.quad(st, _w(u, d, bottom), _w(u + step, d, bottom), _w(u + step, d, t1), _w(u, d, t0), -_f, col)
		for k: int in 3:
			var wu: float = u + _rng.randf() * step
			var at: Vector3 = _w(wu, d - 1.0, lerpf(bottom + 40.0, minf(t0, t1) - 4.0, _rng.randf()))
			if light > 0.0:
				_glow(st, at, 2.6, WINDOW[_rng.randi() % WINDOW.size()], light * 0.7)
			else:  # by day a speckle of pale far houses: one flat grey band read as a wall
				var hx: Vector3 = _r * 4.0
				var hy: Vector3 = Vector3.UP * 2.5
				YdMesh.quad(st, at - hx - hy, at + hx - hy, at + hx + hy, at - hx + hy, -_f, PLASTER[_rng.randi() % PLASTER.size()])
		u += step


func _light(st: SurfaceTool, at: Vector3, size: float, col: Color, light: float) -> void:
	var x: Vector3 = _r * size * 0.5
	var y: Vector3 = Vector3.UP * size * 0.5
	YdMesh.quad(st, at - x - y, at + x - y, at + x + y, at - x + y, -_f, col, 1.4 * light)
	bridge_lights += 1

