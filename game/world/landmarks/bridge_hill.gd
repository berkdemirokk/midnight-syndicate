extends MeshInstance3D
## The European landing of the Bogaz bridge: a wooded hill with a few streets of tiled houses behind the Ortakoy mosque.
## Until 2026-12-14 the deck and its cable ended in mid air beside the mosque's dome, the first thing a player sees; now
## both run into the crest. One mesh, one draw, unshaded: the sun of the hour, crown shade and haze are baked into the
## vertex colours as on the far mosque, and the same scene fog lies over both after noon.

const X0: float = -330.0
const X1: float = 300.0  ## the water side: the hill falls to the strait here
const Z0: float = 596.0  ## foot, behind the mosque (z 570)
const Z1: float = 770.0
const NX: int = 42
const NZ: int = 10
const TREES: int = 560
const TREES_LOW: int = 300
const HOUSES: int = 54
const SEED: int = 20261214
const GREENS: Array[Color] = [Color(0.035, 0.06, 0.02), Color(0.07, 0.1, 0.03), Color(0.12, 0.13, 0.04), Color(0.05, 0.075, 0.028)]
const PLASTER: Array[Color] = [Color(0.42, 0.39, 0.32), Color(0.36, 0.3, 0.2), Color(0.3, 0.21, 0.16), Color(0.27, 0.29, 0.28), Color(0.45, 0.42, 0.36)]
const TILE: Color = Color(0.22, 0.075, 0.045)
const PANE: Color = Color(0.05, 0.06, 0.07)
const PANE_LIT: Color = Color(1.0, 0.7, 0.36)
## per hour: [sky fill, sun, haze colour (linear), haze share, share of lit windows]
const LOOK: Dictionary = {
	"day": [Color(0.5, 0.54, 0.6), Color(1.15, 1.0, 0.78), Color(0.42, 0.52, 0.64), 0.1, 0.0],
	"sunset": [Color(0.4, 0.36, 0.38), Color(0.8, 0.5, 0.28), Color(0.5, 0.4, 0.38), 0.06, 0.3],
	"night": [Color(0.09, 0.1, 0.15), Color(0.06, 0.05, 0.05), Color(0.03, 0.04, 0.07), 0.25, 0.55]}

var _st := SurfaceTool.new()
var _look: Array = []
var _sun: Vector3 = Vector3.UP


func build(time_of_day_id: String, sun: Vector3, low: bool) -> void:
	name = "BridgeHill"
	_look = LOOK.get(time_of_day_id, LOOK["day"])
	_sun = sun.normalized()
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in NX:
		for j: int in NZ:
			var p: Array[Vector3] = []
			for c: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				p.append(_ground(lerpf(X0, X1, float(c.x) / float(NX)), lerpf(Z0, Z1, float(c.y) / float(NZ))))
			for k: int in [0, 1, 2, 0, 2, 3]:
				_vert(p[k], GREENS[3] * 0.45, _slope(p[k].x, p[k].z))
	var homes: Array[Vector2] = []
	for i: int in HOUSES * 6:
		if homes.size() >= HOUSES:
			break
		var at := Vector2(rng.randf_range(X0 + 60.0, X1 - 55.0), [606.0, 618.0, 631.0, 646.0, 662.0][rng.randi() % 5] + rng.randf_range(-2.0, 2.0))
		if homes.all(func(o: Vector2) -> bool: return absf(o.x - at.x) > 17.0 or absf(o.y - at.y) > 10.0) and height_at(at.x, at.y) > 3.0:
			homes.append(at)
			_house(at, rng)
			for side: float in [-1.0, 0.2, 1.0]:  # garden trees hide the foot of the wall on the downhill side
				var gx: float = at.x + side * rng.randf_range(5.0, 8.0)
				var gz: float = at.y - rng.randf_range(7.0, 9.5)
				_crown(_ground(gx, gz), rng, 0.75)
	for i: int in (TREES_LOW if low else TREES):
		var x: float = rng.randf_range(X0 + 10.0, X1 - 6.0)
		var z: float = lerpf(Z0 + 2.0, Z1 - 60.0, rng.randf())
		if height_at(x, z) > 1.5 and homes.all(func(o: Vector2) -> bool: return absf(o.x - x) > 10.0 or z < o.y - 11.0 or z > o.y + 8.0):
			_crown(_ground(x, z), rng)
	_st.index()
	mesh = _st.commit()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.disable_fog = time_of_day_id == "day"  # as the bridge and the mosque: the day fog bleached them
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Ground above the sea. The crest carries the deck's end (world 217, 650 at 75 m) and falls away inland.
static func height_at(x: float, z: float) -> float:
	var crest: float = lerpf(0.0, 100.0, smoothstep(X0, 190.0, x)) * smoothstep(X1, 222.0, x)
	crest *= 1.0 + 0.1 * sin(x * 0.031 + 0.6) + 0.06 * sin(x * 0.083)
	return crest * smoothstep(Z0, 662.0, z) * (1.0 - 0.6 * smoothstep(690.0, Z1, z))


static func _ground(x: float, z: float) -> Vector3:
	return Vector3(x, height_at(x, z) - 1.5, z)


static func _slope(x: float, z: float) -> Vector3:
	return Vector3(height_at(x - 4.0, z) - height_at(x + 4.0, z), 8.0, height_at(x, z - 4.0) - height_at(x, z + 4.0)).normalized()


func _vert(p: Vector3, albedo: Color, n: Vector3, lit: bool = false) -> void:
	var c: Color = albedo
	if not lit:
		c = albedo * ((_look[0] as Color) * (0.65 + 0.35 * n.y) + (_look[1] as Color) * maxf(n.dot(_sun), 0.0))
		c = c.lerp(_look[2], float(_look[3]))
	_st.set_color(Color(minf(c.r, 1.0), minf(c.g, 1.0), minf(c.b, 1.0)))
	_st.add_vertex(p)


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, albedo: Color, n: Vector3, lit: bool = false) -> void:
	for p: Vector3 in [a, b, c, a, c, d]:
		_vert(p, albedo, n, lit)


## Five-sided dome, dark at its foot: the crowns of a wood shade each other.
func _crown(at: Vector3, rng: RandomNumberGenerator, size: float = 1.0) -> void:
	var r: float = rng.randf_range(4.5, 8.0) * size
	var h: float = r * rng.randf_range(1.2, 1.9)
	var col: Color = GREENS[rng.randi() % GREENS.size()] * rng.randf_range(0.7, 1.4)
	var turn: float = rng.randf() * TAU
	var slope: Vector3 = _slope(at.x, at.z)
	for i: int in 5:
		var a0: float = turn + TAU * float(i) / 5.0
		var a1: float = turn + TAU * float(i + 1) / 5.0
		var d0 := Vector3(cos(a0), 0.0, sin(a0))
		var d1 := Vector3(cos(a1), 0.0, sin(a1))
		var low0: Vector3 = at + d0 * r
		var low1: Vector3 = at + d1 * r
		var mid0: Vector3 = at + d0 * r * 0.75 + Vector3.UP * h * 0.6
		var mid1: Vector3 = at + d1 * r * 0.75 + Vector3.UP * h * 0.6
		var n0: Vector3 = (d0 + slope * 0.5).normalized()
		var n1: Vector3 = (d1 + slope * 0.5).normalized()
		for v: Array in [[low0, n0, 0.3], [low1, n1, 0.3], [mid1, n1, 1.0], [low0, n0, 0.3], [mid1, n1, 1.0], [mid0, n0, 1.0],
				[mid0, n0, 1.0], [mid1, n1, 1.0], [at + Vector3.UP * h, Vector3.UP, 1.5]]:
			_vert(v[0], col * float(v[2]), v[1])


## A terrace with its eaves to the road: plaster box, tiled gable roof, two or three rows of windows on the road side.
func _house(at: Vector2, rng: RandomNumberGenerator) -> void:
	var w: float = rng.randf_range(10.0, 18.0) * 0.5
	var d: float = 4.2
	var h: float = rng.randf_range(6.5, 10.0)
	var b := Basis(Vector3.UP, rng.randf_range(-0.22, 0.22))
	var o := Vector3(at.x, height_at(at.x, at.y - d) - 1.0, at.y)  # the road side's ground line; the back digs into the slope
	var right: Vector3 = b.x
	var front: Vector3 = -b.z
	var up := Vector3.UP
	var wall: Color = PLASTER[rng.randi() % PLASTER.size()] * rng.randf_range(0.8, 1.1)
	var tile: Color = TILE * rng.randf_range(0.75, 1.15)
	var foot: Vector3 = up * -6.0
	_quad(o + front * d - right * w + foot, o + front * d + right * w + foot, o + front * d + right * w + up * h, o + front * d - right * w + up * h, wall, front)
	var gable: Color = wall * 0.72  # a side wall takes the full low sun and the sky fill: at the front's tone it clipped to white (first_minute 12 s, 2026-12-15 review)
	for s: float in [-1.0, 1.0]:
		var e: Vector3 = o + right * w * s
		_quad(e + front * d + foot, e - front * d + foot, e - front * d + up * h, e + front * d + up * h, gable, right * s)
		for f: int in int(h / 3.1):  # two windows a storey on the gable, as on the road side
			for k: float in [-0.45, 0.45]:
				var at_s: Vector3 = e + front * d * k + right * s * 0.08 + up * (1.9 + 3.0 * float(f))
				_quad(at_s - front * 0.55, at_s + front * 0.55, at_s + front * 0.55 + up * 1.4, at_s - front * 0.55 + up * 1.4, PANE, right * s)
		for p: Vector3 in [e + front * d + up * h, e - front * d + up * h, e + up * (h + 3.2)]:
			_vert(p, gable, right * s)
	for s: float in [-1.0, 1.0]:
		var eave: Vector3 = o + front * (d + 0.6) * s + up * (h - 0.3)
		_quad(eave - right * (w + 0.5), eave + right * (w + 0.5), o + right * (w + 0.5) + up * (h + 3.3), o - right * (w + 0.5) + up * (h + 3.3), tile, (front * s + up * 1.3).normalized())
	var cols: int = int(w * 2.0 / 3.0)
	for f: int in int(h / 3.1):
		for c: int in cols:
			var at_w: Vector3 = o + front * (d + 0.08) + right * ((float(c) + 0.5) / float(cols) * 2.0 - 1.0) * w + up * (1.9 + 3.0 * float(f))
			var lit: bool = rng.randf() < float(_look[4])
			_quad(at_w - right * 0.65, at_w + right * 0.65, at_w + right * 0.65 + up * 1.5, at_w - right * 0.65 + up * 1.5,
					PANE_LIT * rng.randf_range(0.45, 1.0) if lit else PANE, front, lit)
