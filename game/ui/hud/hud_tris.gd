class_name HudTris
extends RefCounted
## Untextured HUD geometry gathered into one triangle array, flushed as ONE canvas command (one draw call).
## Why: Godot batches rects, but every draw_colored_polygon, draw_circle and wide draw_multiline is a polygon command
## of its own, one draw each (the HUD spent about 20 draws on them). Triangles keep their order inside the array, so
## overlapping shapes blend exactly as the separate commands did. Antialiased lines get a 1 px feather like Godot's.

const FEATHER_PX: float = 1.0
const CIRCLE_SEGMENTS: int = 64  ## a 150 px plate deviates under 0.2 px from a true circle

var points := PackedVector2Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()
var flushes: int = 0  ## draw commands emitted so far: the HUD draw-count test reads it


func _vert(p: Vector2, c: Color) -> int:
	points.append(p)
	colors.append(c)
	return points.size() - 1


func _tri(a: int, b: int, c: int) -> void:
	indices.append(a)
	indices.append(b)
	indices.append(c)


func _quad(a: int, b: int, c: int, d: int) -> void:
	_tri(a, b, c)
	_tri(a, c, d)


func rect(r: Rect2, col: Color) -> void:
	convex(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), col)


## A convex polygon, as a fan (draw_colored_polygon on a convex shape covers the same pixels).
func convex(pts: PackedVector2Array, col: Color) -> void:
	var base: int = points.size()
	for p: Vector2 in pts:
		_vert(p, col)
	for i: int in range(1, pts.size() - 1):
		_tri(base, base + i, base + i + 1)


func circle(centre: Vector2, radius: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i: int in CIRCLE_SEGMENTS:
		var a: float = TAU * float(i) / float(CIRCLE_SEGMENTS)
		pts.append(centre + Vector2(cos(a), sin(a)) * radius)
	convex(pts, col)


## A soft radial pool: rings of vertices whose alpha falls smoothly from the centre to nothing at the rim. The dark behind
## the countdown and the finish banner was nine stacked flat ellipses; their rims read as onion rings on a bright sky.
func pool(centre: Vector2, radii: Vector2, col: Color, rings: int = 8, segments: int = 48) -> void:
	var hub: int = _vert(centre, col)
	var prev: int = -1
	for r: int in range(1, rings + 1):
		var k: float = float(r) / float(rings)
		var c := Color(col.r, col.g, col.b, col.a * (1.0 - smoothstep(0.0, 1.0, k)))
		var base: int = points.size()
		for i: int in segments:
			var a: float = TAU * float(i) / float(segments)
			_vert(centre + Vector2(cos(a) * radii.x, sin(a) * radii.y) * k, c)
		for i: int in segments:
			var j: int = (i + 1) % segments
			if prev < 0:
				_tri(hub, base + i, base + j)
			else:
				_quad(prev + i, base + i, base + j, prev + j)
		prev = base


## An axis-aligned ellipse: a circle with independent x and y radii. Stacked with falling alpha it makes a soft
## radial pool (a vignette behind the countdown) out of the same one-draw triangle pass.
func ellipse(centre: Vector2, radii: Vector2, col: Color, segments: int = CIRCLE_SEGMENTS) -> void:
	var pts := PackedVector2Array()
	for i: int in segments:
		var a: float = TAU * float(i) / float(segments)
		pts.append(centre + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	convex(pts, col)


## A convex polygon with a FEATHER_PX soft edge: the touch buttons and HUD plates are large shapes on a moving scene,
## where the hard edge of convex() shows as steps. pts run clockwise on screen (y down).
func soft(pts: PackedVector2Array, col: Color, feather: float = FEATHER_PX) -> void:
	var n: int = pts.size()
	var clear: Color = Color(col.r, col.g, col.b, 0.0)
	var base: int = points.size()
	for p: Vector2 in pts:
		_vert(p, col)
	for i: int in range(1, n - 1):
		_tri(base, base + i, base + i + 1)
	for i: int in n:
		var a: Vector2 = (pts[i] - pts[posmod(i - 1, n)]).normalized()
		var b: Vector2 = (pts[(i + 1) % n] - pts[i]).normalized()
		var na := Vector2(a.y, -a.x)
		var nb := Vector2(b.y, -b.x)
		_vert(pts[i] + (na + nb) * (feather / maxf(1.0 + na.dot(nb), 0.3)), clear)
	for i: int in n:
		var j: int = (i + 1) % n
		_quad(base + n + i, base + n + j, base + j, base + i)


func disc(centre: Vector2, radius: float, col: Color, feather: float = FEATHER_PX) -> void:
	var pts := PackedVector2Array()
	for i: int in CIRCLE_SEGMENTS:
		pts.append(centre + Vector2.from_angle(TAU * float(i) / float(CIRCLE_SEGMENTS)) * radius)
	soft(pts, col, feather)


## A ring (or a part of one, from angle a0 over sweep) of the given width about radius, in one strip: no beads where
## segments meet, so it may be translucent.
func arc(centre: Vector2, radius: float, width: float, a0: float, sweep: float, col: Color) -> void:
	var steps: int = ceili(absf(sweep) / TAU * float(CIRCLE_SEGMENTS))
	var clear: Color = Color(col.r, col.g, col.b, 0.0)
	var h: float = width * 0.5
	var prev: int = -1
	for i: int in steps + 1:
		var d: Vector2 = Vector2.from_angle(a0 + sweep * float(i) / float(maxi(steps, 1)))
		var first: int = _vert(centre + d * (radius - h - FEATHER_PX), clear)
		_vert(centre + d * (radius - h), col)
		_vert(centre + d * (radius + h), col)
		_vert(centre + d * (radius + h + FEATHER_PX), clear)
		if prev >= 0:
			for k: int in 3:
				_quad(prev + k, prev + k + 1, first + k + 1, first + k)
		prev = first


## A rectangle leaning like the display face (the PLAY button's shape), skew px from bottom to top, with a soft edge.
func slant(r: Rect2, skew: float, col: Color) -> void:
	soft(slant_points(r, skew), col)


static func slant_points(r: Rect2, skew: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(r.position.x + skew, r.position.y), Vector2(r.end.x, r.position.y),
		Vector2(r.end.x - skew, r.end.y), Vector2(r.position.x, r.end.y)])


## Outline of a closed polygon as one line of the given width.
func outline(pts: PackedVector2Array, col: Color, width: float) -> void:
	var pairs := PackedVector2Array()
	for i: int in pts.size():
		pairs.append(pts[i])
		pairs.append(pts[(i + 1) % pts.size()])
	multiline(pairs, col, width, true)


## A grid of shaded cells: the columns xs carry the alphas ax, the rows ys the alphas ay, and a vertex has their
## product. A HUD backing that fades out where it ends instead of stopping in an edge.
func shade(xs: PackedFloat32Array, ax: PackedFloat32Array, ys: PackedFloat32Array, ay: PackedFloat32Array, col: Color) -> void:
	var base: int = points.size()
	for j: int in ys.size():
		for i: int in xs.size():
			_vert(Vector2(xs[i], ys[j]), Color(col.r, col.g, col.b, col.a * ax[i] * ay[j]))
	var w: int = xs.size()
	for j: int in ys.size() - 1:
		for i: int in w - 1:
			var v: int = base + j * w + i
			_quad(v, v + 1, v + w + 1, v + w)


## Same input as CanvasItem.draw_multiline(pts, col, width, antialiased): point pairs, one segment each.
func multiline(pts: PackedVector2Array, col: Color, width: float, antialiased: bool = true) -> void:
	var clear: Color = Color(col.r, col.g, col.b, 0.0)
	var h: float = width * 0.5
	var f: float = FEATHER_PX
	for i: int in range(0, pts.size() - 1, 2):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var d: Vector2 = (b - a).normalized()
		if d == Vector2.ZERO:
			continue
		var n: Vector2 = Vector2(-d.y, d.x)
		var i0: int = _vert(a + n * h, col)
		var i1: int = _vert(b + n * h, col)
		var i2: int = _vert(b - n * h, col)
		var i3: int = _vert(a - n * h, col)
		_quad(i0, i1, i2, i3)
		if not antialiased:
			continue
		# Feather ring: the core rectangle grown by FEATHER_PX on every side, fading to clear.
		var o0: int = _vert(a + n * (h + f) - d * f, clear)
		var o1: int = _vert(b + n * (h + f) + d * f, clear)
		var o2: int = _vert(b - n * (h + f) + d * f, clear)
		var o3: int = _vert(a - n * (h + f) - d * f, clear)
		_quad(o0, o1, i1, i0)
		_quad(o1, o2, i2, i1)
		_quad(o2, o3, i3, i2)
		_quad(o3, o0, i0, i3)


## Emits everything gathered so far as one command on ci (call inside ci's _draw), then empties the buffers.
func flush(ci: CanvasItem) -> void:
	if indices.is_empty():
		return
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), indices, points, colors)
	flushes += 1
	points = PackedVector2Array()
	colors = PackedColorArray()
	indices = PackedInt32Array()
