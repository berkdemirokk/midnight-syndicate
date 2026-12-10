class_name CityBackdrop
extends RefCounted
## Own vector art for the city map: a stylised Istanbul seen from above. Land with parks and street grids, the
## Bosphorus running north to south down to the Marmara Sea, the Golden Horn inlet, two bridges and faint hills. Everything is drawn
## with CanvasItem primitives from fractions of the panel, so it scales with any screen and needs no image or map data
## (no OpenStreetMap data is used, so there is no attribution to carry). Call paint() first in the panel's _draw().

const LAND: Color = Color(0.082, 0.092, 0.112)
const LAND_HILL: Color = Color(0.105, 0.118, 0.14)
const WATER: Color = Color(0.045, 0.105, 0.175)
const WATER_DEEP: Color = Color(0.06, 0.14, 0.225)
const SHORE: Color = Color(0.45, 0.62, 0.78, 0.38)
const PARK: Color = Color(0.085, 0.16, 0.115)
const STREET: Color = Color(0.82, 0.86, 0.95, 0.055)
const ARTERIAL: Color = Color(0.95, 0.66, 0.28, 0.2)
const BRIDGE: Color = Color(0.95, 0.8, 0.5, 0.75)
const LABEL: Color = Color(0.55, 0.68, 0.82, 0.5)

## Bosphorus centre line (fractions of the panel) and its half width in panel heights: it runs north (top, the Black Sea)
## to south (bottom, the Marmara Sea), as the real strait does, with a gentle S in it. The Golden Horn is an inlet that
## leaves the west bank (the old city side) and narrows to a point inland.
const STRAIT: Array[Vector3] = [
	Vector3(0.58, -0.06, 0.085), Vector3(0.55, 0.06, 0.055), Vector3(0.52, 0.22, 0.046), Vector3(0.545, 0.40, 0.050),
	Vector3(0.53, 0.58, 0.058), Vector3(0.50, 0.72, 0.068), Vector3(0.48, 0.80, 0.075),
]
const HORN: Array[Vector3] = [
	Vector3(0.53, 0.54, 0.030), Vector3(0.46, 0.545, 0.024), Vector3(0.37, 0.52, 0.018), Vector3(0.29, 0.47, 0.012),
	Vector3(0.22, 0.42, 0.005),
]
const MARMARA: Array[Vector2] = [
	Vector2(-0.06, 1.06), Vector2(-0.06, 0.90), Vector2(0.14, 0.87), Vector2(0.32, 0.84), Vector2(0.44, 0.80), Vector2(0.52, 0.80),
	Vector2(0.62, 0.83), Vector2(0.80, 0.87), Vector2(1.06, 0.89), Vector2(1.06, 1.06),
]
const BRIDGES: Array[float] = [0.46, 0.72]  ## where along the strait (0..1) the two bridges cross


static func paint(c: CanvasItem, size: Vector2, font: Font) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, size), LAND)
	_hills(c, size)
	_parks(c, size)
	_streets(c, size)
	var strait: PackedVector2Array = _ribbon(STRAIT, size, 36)
	var horn: PackedVector2Array = _ribbon(HORN, size, 24)
	var sea := PackedVector2Array()
	for p: Vector2 in MARMARA:
		sea.append(p * size)
	_fill_ribbon(c, strait, WATER)
	_fill_ribbon(c, horn, WATER)
	c.draw_colored_polygon(sea, WATER)
	# a deeper band down the middle of the strait: the water reads as depth, not a flat shape
	var deep: PackedVector2Array = _ribbon(_scaled(STRAIT, 0.55), size, 36)
	_fill_ribbon(c, deep, WATER_DEEP)
	for poly: PackedVector2Array in [strait, sea]:
		var line := PackedVector2Array(poly)
		line.append(poly[0])
		c.draw_polyline(line, SHORE, 1.6, true)
	# the Golden Horn's bank lines start where it leaves the strait (its first 24 samples lie inside the strait water)
	var hn: int = horn.size() / 2
	c.draw_polyline(horn.slice(24, hn), SHORE, 1.6, true)
	c.draw_polyline(horn.slice(hn, horn.size() - 24), SHORE, 1.6, true)
	_bridges(c, size)
	_labels(c, size, font)
	# vignette: the edges fall off so the nodes and the labels stay the brightest thing
	var edge: float = size.y * 0.16
	for i: int in 6:
		var a: float = 0.16 * (1.0 - float(i) / 6.0)
		var w: float = edge * float(i + 1) / 6.0
		c.draw_rect(Rect2(0, 0, size.x, w), Color(0, 0, 0, a * 0.5))
		c.draw_rect(Rect2(0, size.y - w, size.x, w), Color(0, 0, 0, a * 0.5))
		c.draw_rect(Rect2(0, 0, w, size.y), Color(0, 0, 0, a * 0.5))
		c.draw_rect(Rect2(size.x - w, 0, w, size.y), Color(0, 0, 0, a * 0.5))


## A ribbon polygon (left side, then the right side reversed) filled quad by quad: a bend tighter than the water is wide
## folds a single polygon over itself and the triangulation fails, a strip of quads does not.
static func _fill_ribbon(c: CanvasItem, ribbon: PackedVector2Array, col: Color) -> void:
	var n: int = ribbon.size() / 2
	for i: int in n - 1:
		var quad := PackedVector2Array([ribbon[i], ribbon[i + 1], ribbon[2 * n - 2 - i], ribbon[2 * n - 1 - i]])
		if Geometry2D.triangulate_polygon(quad).size() > 0:
			c.draw_colored_polygon(quad, col)
		else:
			c.draw_colored_polygon(PackedVector2Array([ribbon[i], ribbon[i + 1], ribbon[2 * n - 1 - i], ribbon[2 * n - 2 - i]]), col)


static func _scaled(pts: Array[Vector3], k: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for p: Vector3 in pts:
		out.append(Vector3(p.x, p.y, p.z * k))
	return out


## Catmull-Rom through the centre line, then offset both ways by the width: a closed polygon of the water ribbon.
static func _ribbon(pts: Array[Vector3], size: Vector2, steps: int) -> PackedVector2Array:
	var centre: Array[Vector2] = []
	var half: Array[float] = []
	for i: int in pts.size() - 1:
		var p0: Vector3 = pts[maxi(i - 1, 0)]
		var p1: Vector3 = pts[i]
		var p2: Vector3 = pts[i + 1]
		var p3: Vector3 = pts[mini(i + 2, pts.size() - 1)]
		for s: int in steps:
			var t: float = float(s) / float(steps)
			var q: Vector3 = p1.cubic_interpolate(p2, p0, p3, t)
			centre.append(Vector2(q.x, q.y) * size)
			half.append(q.z * size.y)
	centre.append(Vector2(pts[pts.size() - 1].x, pts[pts.size() - 1].y) * size)
	half.append(pts[pts.size() - 1].z * size.y)
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i: int in centre.size():
		var a: Vector2 = centre[maxi(i - 1, 0)]
		var b: Vector2 = centre[mini(i + 1, centre.size() - 1)]
		var n: Vector2 = (b - a).normalized().orthogonal()
		left.append(centre[i] + n * half[i])
		right.append(centre[i] - n * half[i])
	right.reverse()
	left.append_array(right)
	return left


## Point on the strait centre line at u in 0..1 (by sample index) and the unit direction of the water there.
static func _strait_at(size: Vector2, u: float) -> Array:
	var ribbon: PackedVector2Array = _ribbon(STRAIT, size, 36)
	var n: int = ribbon.size() / 2
	var i: int = clampi(int(u * float(n - 2)), 0, n - 2)
	var l0: Vector2 = ribbon[i]
	var r0: Vector2 = ribbon[ribbon.size() - 1 - i]
	var l1: Vector2 = ribbon[i + 1]
	var r1: Vector2 = ribbon[ribbon.size() - 2 - i]
	return [l0, r0, ((l1 + r1) - (l0 + r0)).normalized()]


static func _hills(c: CanvasItem, size: Vector2) -> void:
	# soft contour rings: three hills (the old city, the north ridge, the Asian heights)
	for h: Array in [[Vector2(0.20, 0.50), 0.30], [Vector2(0.12, 0.12), 0.22], [Vector2(0.76, 0.18), 0.24]]:
		var centre: Vector2 = (h[0] as Vector2) * size
		var r: float = float(h[1]) * size.y * 1.6
		for k: int in 4:
			c.draw_circle(centre, r * (1.0 - 0.22 * float(k)), Color(LAND_HILL, 0.22))


static func _parks(c: CanvasItem, size: Vector2) -> void:
	for p: Array in [[Vector2(0.10, 0.10), Vector2(0.09, 0.10)], [Vector2(0.64, 0.12), Vector2(0.05, 0.07)],
			[Vector2(0.30, 0.64), Vector2(0.06, 0.07)], [Vector2(0.90, 0.30), Vector2(0.07, 0.09)]]:
		var centre: Vector2 = (p[0] as Vector2) * size
		var rad: Vector2 = (p[1] as Vector2) * size
		var poly := PackedVector2Array()
		for i: int in 28:
			var a: float = TAU * float(i) / 28.0
			var wob: float = 1.0 + 0.16 * sin(a * 3.0 + centre.x) + 0.1 * sin(a * 5.0 + centre.y)
			poly.append(centre + Vector2(cos(a) * rad.x, sin(a) * rad.y) * wob)
		c.draw_colored_polygon(poly, Color(PARK, 0.85))


static func _streets(c: CanvasItem, size: Vector2) -> void:
	var step: float = size.y * 0.055
	if step < 1.0:
		return  # a panel laid out with no height yet: step 0 looped forever and filled memory (CI runners died, 2026-12-09)
	# three street grids at different angles, one per old quarter: the city is not a single plan
	for g: Array in [[Vector2(0.22, 0.52), 0.35], [Vector2(0.78, 0.32), -0.5], [Vector2(0.36, 0.14), 0.9]]:
		c.draw_set_transform(g[0] * size, float(g[1]))
		var span: float = size.x * 0.7
		var x: float = -span
		while x < span:
			c.draw_line(Vector2(x, -span), Vector2(x, span), STREET, 1.0)
			x += step * (1.0 + 0.25 * sin(x))
		var y: float = -span
		while y < span:
			c.draw_line(Vector2(-span, y), Vector2(span, y), STREET, 1.0)
			y += step * (1.0 + 0.2 * cos(y * 1.3))
	c.draw_set_transform(Vector2.ZERO, 0.0)
	# arterials: long gold roads that curve between the district centres and out to the edges
	for r: Array in [
			[Vector2(-0.02, 0.78), Vector2(0.16, 0.70), Vector2(0.28, 0.58), Vector2(0.40, 0.44), Vector2(0.38, 0.20), Vector2(0.36, -0.02)],
			[Vector2(0.16, 0.70), Vector2(0.30, 0.86), Vector2(0.42, 1.02)],
			[Vector2(0.24, 0.22), Vector2(0.14, 0.34), Vector2(0.04, 0.38)],
			[Vector2(0.66, 0.24), Vector2(0.78, 0.30), Vector2(0.90, 0.20), Vector2(1.02, 0.18)],
			[Vector2(0.66, 0.24), Vector2(0.70, 0.46), Vector2(0.84, 0.64), Vector2(1.02, 0.72)],
			[Vector2(0.24, 0.22), Vector2(0.36, 0.22), Vector2(0.48, 0.24)]]:
		var pts := PackedVector2Array()
		var pa: Array = r
		for i: int in pa.size():
			pts.append((pa[i] as Vector2) * size)
		var smooth := PackedVector2Array()
		for i: int in pts.size() - 1:
			var p0: Vector2 = pts[maxi(i - 1, 0)]
			var p3: Vector2 = pts[mini(i + 2, pts.size() - 1)]
			for s: int in 10:
				smooth.append(pts[i].cubic_interpolate(pts[i + 1], p0, p3, float(s) / 10.0))
		smooth.append(pts[pts.size() - 1])
		c.draw_polyline(smooth, ARTERIAL, 2.2, true)


static func _bridges(c: CanvasItem, size: Vector2) -> void:
	for u: float in BRIDGES:
		var s: Array = _strait_at(size, u)
		var a: Vector2 = (s[0] as Vector2) + ((s[0] as Vector2) - (s[1] as Vector2)).normalized() * size.y * 0.02
		var b: Vector2 = (s[1] as Vector2) + ((s[1] as Vector2) - (s[0] as Vector2)).normalized() * size.y * 0.02
		c.draw_line(a, b, Color(0, 0, 0, 0.5), 9.0, true)
		c.draw_line(a, b, BRIDGE, 4.0, true)
		for k: int in 9:  # deck lights along the span
			var p: Vector2 = a.lerp(b, (float(k) + 0.5) / 9.0)
			c.draw_circle(p, 1.8, Color(1.0, 0.9, 0.65, 0.9))


static func _labels(c: CanvasItem, size: Vector2, font: Font) -> void:
	var px: int = maxi(int(size.y * 0.034), 11)
	var s: Array = _strait_at(size, 0.3)
	var mid: Vector2 = ((s[0] as Vector2) + (s[1] as Vector2)) * 0.5
	var dir: Vector2 = s[2]
	var turn: float = dir.angle()
	if absf(turn) > PI * 0.5:
		turn += PI  # never upside down
	c.draw_set_transform(mid, turn)
	var text: String = I18n.t("place.bogaz")  # sea names follow the language (D1 2026-12-07: English in Turkish)
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	c.draw_string(font, Vector2(-w * 0.5, px * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, LABEL)
	c.draw_set_transform(Vector2.ZERO, 0.0)
	var sea: String = I18n.t("map.marmara")
	var sw: float = font.get_string_size(sea, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	c.draw_string(font, Vector2(size.x * 0.80 - sw * 0.5, size.y * 0.93), sea, HORIZONTAL_ALIGNMENT_LEFT, -1, px, LABEL)
	var black: String = I18n.t("map.black_sea")
	c.draw_string(font, Vector2(size.x * 0.60 - font.get_string_size(black, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * 0.5, size.y * 0.06), black, HORIZONTAL_ALIGNMENT_LEFT, -1, px, LABEL)
