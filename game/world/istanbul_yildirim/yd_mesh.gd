class_name YdMesh
extends RefCounted
## Small low-poly mesh builders for the Yildirim vista and street props, all on one SurfaceTool.
## Vertex encoding read by yd_vista.gdshader and yd_props.gdshader: COLOR = albedo, UV.x = self-lit share
## (lit windows, lamps, fridge glass), UV.y = 1 on floodlit surfaces. Normals are given, not derived from winding:
## both shaders are double-sided.


static func quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color, e: float = 0.0, f: float = 0.0) -> void:
	for v: Vector3 in [a, b, c, a, c, d]:
		st.set_color(col)
		st.set_uv(Vector2(e, f))
		st.set_normal(n)
		st.add_vertex(v)


static func tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, col: Color, e: float = 0.0, f: float = 0.0) -> void:
	for v: Vector3 in [a, b, c]:
		st.set_color(col)
		st.set_uv(Vector2(e, f))
		st.set_normal(n)
		st.add_vertex(v)


## Box standing on c (bottom centre). ax = width axis, az = depth axis (both unit, horizontal). No bottom face.
static func box(st: SurfaceTool, c: Vector3, ax: Vector3, az: Vector3, w: float, dd: float, h: float, col: Color, e: float = 0.0, f: float = 0.0) -> void:
	var x: Vector3 = ax * w * 0.5
	var z: Vector3 = az * dd * 0.5
	var up: Vector3 = Vector3.UP * h
	var p: Array[Vector3] = [c - x - z, c + x - z, c + x + z, c - x + z]
	for i: int in 4:
		var a: Vector3 = p[i]
		var b: Vector3 = p[(i + 1) % 4]
		var n: Vector3 = ((a + b) * 0.5 - c)
		n.y = 0.0
		quad(st, a, b, b + up, a + up, n.normalized(), col, e, f)
	quad(st, p[0] + up, p[1] + up, p[2] + up, p[3] + up, Vector3.UP, col, e, f)


## Hip roof over a w x dd box top at c (centre of the top face), ridge height rh.
static func hip_roof(st: SurfaceTool, c: Vector3, ax: Vector3, az: Vector3, w: float, dd: float, rh: float, col: Color) -> void:
	var x: Vector3 = ax * w * 0.5
	var z: Vector3 = az * dd * 0.5
	var p: Array[Vector3] = [c - x - z, c + x - z, c + x + z, c - x + z]
	var top: Vector3 = c + Vector3.UP * rh
	for i: int in 4:
		var a: Vector3 = p[i]
		var b: Vector3 = p[(i + 1) % 4]
		var out: Vector3 = (a + b) * 0.5 - c
		tri(st, a, b, top, (out.normalized() + Vector3.UP).normalized(), col)


## Upright cylinder (n sides) on c from height 0 to h, radius r, with a top cap.
static func cyl(st: SurfaceTool, c: Vector3, r: float, h: float, n: int, col: Color, e: float = 0.0, f: float = 0.0) -> void:
	for i: int in n:
		var a0: float = TAU * float(i) / float(n)
		var a1: float = TAU * float(i + 1) / float(n)
		var d0 := Vector3(cos(a0), 0.0, sin(a0))
		var d1 := Vector3(cos(a1), 0.0, sin(a1))
		quad(st, c + d0 * r, c + d1 * r, c + d1 * r + Vector3.UP * h, c + d0 * r + Vector3.UP * h, (d0 + d1).normalized(), col, e, f)
		tri(st, c + Vector3.UP * h, c + d0 * r + Vector3.UP * h, c + d1 * r + Vector3.UP * h, Vector3.UP, col, e, f)


static func cone(st: SurfaceTool, c: Vector3, r: float, h: float, n: int, col: Color, e: float = 0.0, f: float = 0.0) -> void:
	var top: Vector3 = c + Vector3.UP * h
	for i: int in n:
		var a0: float = TAU * float(i) / float(n)
		var a1: float = TAU * float(i + 1) / float(n)
		var d0 := Vector3(cos(a0), 0.0, sin(a0))
		var d1 := Vector3(cos(a1), 0.0, sin(a1))
		tri(st, c + d0 * r, c + d1 * r, top, ((d0 + d1).normalized() * h + Vector3.UP * r).normalized(), col, e, f)


## Hemisphere on c (centre of its base circle).
static func dome(st: SurfaceTool, c: Vector3, r: float, rings: int, n: int, col: Color, e: float = 0.0, f: float = 0.0) -> void:
	for j: int in rings:
		var t0: float = PI * 0.5 * float(j) / float(rings)
		var t1: float = PI * 0.5 * float(j + 1) / float(rings)
		for i: int in n:
			var a0: float = TAU * float(i) / float(n)
			var a1: float = TAU * float(i + 1) / float(n)
			var v: Array[Vector3] = [
				Vector3(cos(a0) * cos(t0), sin(t0), sin(a0) * cos(t0)), Vector3(cos(a1) * cos(t0), sin(t0), sin(a1) * cos(t0)),
				Vector3(cos(a1) * cos(t1), sin(t1), sin(a1) * cos(t1)), Vector3(cos(a0) * cos(t1), sin(t1), sin(a0) * cos(t1))]
			quad(st, c + v[0] * r, c + v[1] * r, c + v[2] * r, c + v[3] * r, (v[0] + v[2]).normalized(), col, e, f)
