extends Control
## STREET EMPIRE icon set: one family of line icons (round caps, one stroke weight on a 24 unit grid) drawn in code, no
## icon font and no image files. Every icon is described once as strokes, fills and dots; texture() rasterises that
## description with analytic anti-aliasing, and the Control draws the same texture tinted by `colour`, so a Button.icon
## and an inline icon are identical.
## kinds: speed accel grip nitro bottle brush rim upgrade engine tires weight flag wallet gear check back close career
## quick garage police globe pin trophy star lock coin rep play next profile power slashes.
## preload("res://ui/theme/ui_icon.gd").new("speed", 28.0, MSTheme.TITANIUM)

const GRID: float = 24.0
const STROKE: float = 1.9  ## stroke width on the 24 grid
const BAKE_SCALE: int = 2  ## the Control bakes at twice its size: a crisp edge after the linear downscale

static var _cache: Dictionary = {}

var kind: String = "speed"
var colour: Color = Color.WHITE
var px: float = 24.0


func _init(k: String = "speed", size_px: float = 24.0, col: Color = Color.WHITE) -> void:
	kind = k
	px = size_px
	colour = col
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(px * (1.6 if k == "slashes" else 1.0), px)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func set_colour(c: Color) -> void:
	colour = c
	queue_redraw()


func _draw() -> void:
	var w: float = px * (1.6 if kind == "slashes" else 1.0)
	draw_texture_rect(texture(kind, maxi(roundi(px) * BAKE_SCALE, 8), Color.WHITE), Rect2(0.0, 0.0, w, px), false, colour)


## The icon as a texture size_px square, drawn in col (the slashes mark is 1.6 times wider than tall).
static func texture(k: String, size_px: int, col: Color) -> ImageTexture:
	var key: String = "%s_%d_%s" % [k, size_px, col.to_html()]
	if _cache.has(key):
		return _cache[key] as ImageTexture
	var w: int = roundi(size_px * 1.6) if k == "slashes" else size_px
	var img := Image.create(w, size_px, false, Image.FORMAT_RGBA8)
	img.fill(Color(col.r, col.g, col.b, 0.0))
	var s: float = float(size_px) / GRID
	var def: Dictionary = shape(k)
	for poly: PackedVector2Array in def["fills"]:
		_fill(img, poly, s, col)
	var half: float = maxf(STROKE * s, 1.6) * 0.5
	for line: Array in def["strokes"]:
		var pts: PackedVector2Array = line[0]
		var closed: bool = line[1]
		for i: int in pts.size() - (0 if closed else 1):
			_stamp(img, pts[i] * s, pts[(i + 1) % pts.size()] * s, half, col)
	for d: Array in def["dots"]:
		_stamp(img, (d[0] as Vector2) * s, (d[0] as Vector2) * s, float(d[1]) * s, col)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## Max-coverage stamp of the capsule a-b (radius r) into img, touching only the pixels near it.
static func _stamp(img: Image, a: Vector2, b: Vector2, r: float, col: Color) -> void:
	var x0: int = maxi(floori(minf(a.x, b.x) - r - 1.0), 0)
	var x1: int = mini(ceili(maxf(a.x, b.x) + r + 1.0), img.get_width() - 1)
	var y0: int = maxi(floori(minf(a.y, b.y) - r - 1.0), 0)
	var y1: int = mini(ceili(maxf(a.y, b.y) + r + 1.0), img.get_height() - 1)
	var ab: Vector2 = b - a
	var len2: float = maxf(ab.length_squared(), 0.0001)
	for y: int in range(y0, y1 + 1):
		for x: int in range(x0, x1 + 1):
			var p := Vector2(float(x) + 0.5, float(y) + 0.5)
			var t: float = clampf((p - a).dot(ab) / len2, 0.0, 1.0)
			var cov: float = clampf(r + 0.5 - p.distance_to(a + ab * t), 0.0, 1.0)
			if cov > img.get_pixel(x, y).a:
				img.set_pixel(x, y, Color(col.r, col.g, col.b, col.a * cov))


## Even-odd fill of a polygon with 3x3 samples per pixel.
static func _fill(img: Image, poly: PackedVector2Array, s: float, col: Color) -> void:
	var p: PackedVector2Array = PackedVector2Array()
	var lo := Vector2(1e9, 1e9)
	var hi := Vector2(-1e9, -1e9)
	for v: Vector2 in poly:
		p.append(v * s)
		lo = lo.min(v * s)
		hi = hi.max(v * s)
	for y: int in range(maxi(floori(lo.y), 0), mini(ceili(hi.y), img.get_height() - 1) + 1):
		for x: int in range(maxi(floori(lo.x), 0), mini(ceili(hi.x), img.get_width() - 1) + 1):
			var hits: int = 0
			for sy: int in 3:
				for sx: int in 3:
					if Geometry2D.is_point_in_polygon(Vector2(float(x) + (float(sx) + 0.5) / 3.0, float(y) + (float(sy) + 0.5) / 3.0), p):
						hits += 1
			if hits > 0:
				var cov: float = float(hits) / 9.0
				if cov > img.get_pixel(x, y).a:
					img.set_pixel(x, y, Color(col.r, col.g, col.b, col.a * cov))


static func _arc(cx: float, cy: float, r: float, a0: float, a1: float, n: int = 24) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i: int in n + 1:
		var a: float = deg_to_rad(lerpf(a0, a1, float(i) / float(n)))
		out.append(Vector2(cx + cos(a) * r, cy + sin(a) * r))
	return out


static func _ellipse(cx: float, cy: float, rx: float, ry: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i: int in 32:
		var a: float = TAU * float(i) / 32.0
		out.append(Vector2(cx + cos(a) * rx, cy + sin(a) * ry))
	return out


static func _pts(flat: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i: int in range(0, flat.size(), 2):
		out.append(Vector2(float(flat[i]), float(flat[i + 1])))
	return out


## Description of an icon on the 24 grid: {"strokes": [[points, closed]], "fills": [polygon], "dots": [[centre, radius]]}.
static func shape(k: String) -> Dictionary:
	var strokes: Array = []
	var fills: Array = []
	var dots: Array = []
	match k:
		"speed":
			strokes.append([_arc(12, 14, 9.0, 150.0, 390.0), false])
			strokes.append([_pts([12, 14, 16.8, 8.6]), false])
			dots.append([Vector2(12, 14), 1.7])
		"accel", "next":
			strokes.append([_pts([5, 5, 12, 12, 5, 19]), false])
			strokes.append([_pts([12, 5, 19, 12, 12, 19]), false])
		"tires":
			strokes.append([_ellipse(12, 12, 9.6, 9.6), true])
			strokes.append([_ellipse(12, 12, 5.4, 5.4), true])
			dots.append([Vector2(12, 12), 1.5])
		"grip":
			strokes.append([_ellipse(12, 12, 9.2, 9.2), true])
			strokes.append([_ellipse(12, 12, 3.2, 3.2), true])
			for a: float in [90.0, 210.0, 330.0]:
				strokes.append([PackedVector2Array([Vector2(12, 12) + Vector2.from_angle(deg_to_rad(a)) * 3.2, Vector2(12, 12) + Vector2.from_angle(deg_to_rad(a)) * 9.2]), false])
		"nitro":
			fills.append(_pts([13.8, 1.8, 5.0, 13.6, 11.0, 13.6, 9.6, 22.2, 19.0, 9.8, 13.0, 9.8]))
		"bottle":
			strokes.append([_pts([9.5, 2.5, 14.5, 2.5]), false])
			strokes.append([_pts([10.5, 2.5, 10.5, 6.5, 7.5, 9.5, 7.5, 21.5, 16.5, 21.5, 16.5, 9.5, 13.5, 6.5, 13.5, 2.5]), true])
			strokes.append([_pts([7.5, 14.5, 16.5, 14.5]), false])
		"brush":
			strokes.append([_pts([20.5, 3.5, 11.5, 12.5]), false])
			fills.append(_pts([10.0, 11.5, 13.0, 14.5, 9.5, 19.5, 4.0, 21.0, 5.2, 15.8]))
		"rim":
			strokes.append([_ellipse(12, 12, 9.6, 9.6), true])
			strokes.append([_ellipse(12, 12, 2.6, 2.6), true])
			for i: int in 5:
				var a: float = -90.0 + 72.0 * float(i)
				strokes.append([PackedVector2Array([Vector2(12, 12) + Vector2.from_angle(deg_to_rad(a)) * 2.6, Vector2(12, 12) + Vector2.from_angle(deg_to_rad(a)) * 9.6]), false])
		"upgrade":
			strokes.append([_pts([5, 12.5, 12, 5.5, 19, 12.5]), false])
			strokes.append([_pts([5, 19.5, 12, 12.5, 19, 19.5]), false])
		"engine":
			strokes.append([_pts([5, 9, 5, 18, 19, 18, 19, 9, 15.5, 9, 15.5, 6, 8.5, 6, 8.5, 9]), true])
			strokes.append([_pts([2, 12, 5, 12]), false])
			strokes.append([_pts([19, 12, 22, 12]), false])
			strokes.append([_pts([9, 13, 15, 13]), false])
		"weight":
			strokes.append([_pts([12, 3, 12, 15]), false])
			strokes.append([_pts([7, 10.5, 12, 15.5, 17, 10.5]), false])
			strokes.append([_pts([4, 21, 20, 21]), false])
		"flag":
			strokes.append([_pts([5, 3, 5, 21.5]), false])
			strokes.append([_pts([5, 4, 20.5, 4, 20.5, 14, 5, 14]), true])
			var cw: float = 15.5 / 4.0
			var ch: float = 5.0
			for cy: int in 2:
				for cx: int in 4:
					if (cx + cy) % 2 == 0:
						var x: float = 5.0 + cw * float(cx)
						var y: float = 4.0 + ch * float(cy)
						fills.append(PackedVector2Array([Vector2(x, y), Vector2(x + cw, y), Vector2(x + cw, y + ch), Vector2(x, y + ch)]))
		"wallet":
			strokes.append([_pts([3, 8, 21, 8, 21, 20.5, 3, 20.5]), true])
			strokes.append([_pts([3, 8, 15.5, 3.5, 15.5, 8]), false])
			strokes.append([_pts([21, 12.5, 16, 12.5, 16, 16.5, 21, 16.5]), false])
			dots.append([Vector2(18, 14.5), 1.0])
		"gear":
			var ring := PackedVector2Array()
			for i: int in 8:
				var a: float = 45.0 * float(i)
				for pair: Array in [[a - 13.0, 7.2], [a - 8.0, 9.8], [a + 8.0, 9.8], [a + 13.0, 7.2]]:
					ring.append(Vector2(12, 12) + Vector2.from_angle(deg_to_rad(float(pair[0]))) * float(pair[1]))
			strokes.append([ring, true])
			strokes.append([_ellipse(12, 12, 3.4, 3.4), true])
		"check":
			strokes.append([_pts([4, 12.5, 9.5, 18, 20, 6.5]), false])
		"back":
			strokes.append([_pts([15, 4, 7, 12, 15, 20]), false])
		"close":
			strokes.append([_pts([6, 6, 18, 18]), false])
			strokes.append([_pts([18, 6, 6, 18]), false])
		"career":
			strokes.append([_pts([8.5, 21.5, 10.5, 2.5]), false])
			strokes.append([_pts([15.5, 21.5, 13.5, 2.5]), false])
			strokes.append([_pts([12, 20, 12, 17]), false])
			strokes.append([_pts([12, 14, 12, 11]), false])
			strokes.append([_pts([12, 8, 12, 5.5]), false])
		"quick":
			strokes.append([_ellipse(12, 13.5, 8.2, 8.2), true])
			strokes.append([_pts([12, 13.5, 12, 8.5]), false])
			strokes.append([_pts([9.5, 2.5, 14.5, 2.5]), false])
			strokes.append([_pts([12, 2.5, 12, 5.3]), false])
			strokes.append([_pts([18.2, 7.2, 19.8, 5.6]), false])
		"garage":
			strokes.append([_pts([2.5, 10.5, 12, 3, 21.5, 10.5, 21.5, 21, 2.5, 21]), true])
			strokes.append([_pts([7, 21, 7, 13.5, 17, 13.5, 17, 21]), false])
			strokes.append([_pts([7, 17.2, 17, 17.2]), false])
		"police":
			strokes.append([_arc(12, 17, 6.5, 180.0, 360.0), false])
			strokes.append([_pts([3.5, 17, 20.5, 17, 20.5, 21, 3.5, 21]), true])
			strokes.append([_pts([12, 2.5, 12, 6]), false])
			strokes.append([_pts([4.8, 6, 7, 8.3]), false])
			strokes.append([_pts([19.2, 6, 17, 8.3]), false])
		"globe":
			strokes.append([_ellipse(12, 12, 9.6, 9.6), true])
			strokes.append([_ellipse(12, 12, 4.2, 9.6), true])
			strokes.append([_pts([2.4, 12, 21.6, 12]), false])
		"pin":
			var drop: PackedVector2Array = _arc(12, 9.2, 6.6, 125.0, 415.0, 28)
			drop.append(Vector2(12, 22))
			strokes.append([drop, true])
			strokes.append([_ellipse(12, 9.2, 2.4, 2.4), true])
		"trophy":
			strokes.append([_pts([7, 3.5, 17, 3.5, 16.6, 10, 12, 13.5, 7.4, 10]), true])
			strokes.append([_pts([7, 5.5, 3.6, 5.5, 3.8, 8.5, 7.3, 9.6]), false])
			strokes.append([_pts([17, 5.5, 20.4, 5.5, 20.2, 8.5, 16.7, 9.6]), false])
			strokes.append([_pts([12, 13.5, 12, 18]), false])
			strokes.append([_pts([8, 21, 16, 21]), false])
			strokes.append([_pts([9.5, 18, 14.5, 18]), false])
		"star":
			var star := PackedVector2Array()
			for i: int in 10:
				var r: float = 10.4 if i % 2 == 0 else 4.4
				star.append(Vector2(12, 12.8) + Vector2.from_angle(deg_to_rad(-90.0 + 36.0 * float(i))) * r)
			fills.append(star)
		"lock":
			strokes.append([_pts([5, 11, 19, 11, 19, 21.5, 5, 21.5]), true])
			var sh: PackedVector2Array = _arc(12, 8, 4.0, 180.0, 360.0, 12)
			sh.insert(0, Vector2(8, 11))
			sh.append(Vector2(16, 11))
			strokes.append([sh, false])
			dots.append([Vector2(12, 16), 1.3])
		"coin":
			strokes.append([_ellipse(12, 12, 9.4, 9.4), true])
			strokes.append([_pts([9.2, 8, 9.2, 16, 14.8, 16]), false])
			strokes.append([_pts([8, 12.2, 14.4, 10.6]), false])
		"rep":
			strokes.append([_pts([12, 2.5, 21.5, 12, 12, 21.5, 2.5, 12]), true])
			fills.append(_pts([12, 7.2, 16.8, 12, 12, 16.8, 7.2, 12]))
		"play":
			fills.append(_pts([7, 3.5, 20.5, 12, 7, 20.5]))
		"profile":
			strokes.append([_ellipse(12, 8, 4.2, 4.2), true])
			strokes.append([_arc(12, 22, 8.5, 190.0, 350.0, 16), false])
		"power":
			strokes.append([_arc(12, 13, 8.2, -50.0, 230.0, 22), false])
			strokes.append([_pts([12, 3, 12, 12]), false])
		"slashes":
			for i: int in 2:
				var x0: float = 3.0 + 10.0 * float(i)
				fills.append(_pts([x0 + 5.0, 3.5, x0 + 10.0, 3.5, x0 + 5.0, 20.5, x0, 20.5]))
	return {"strokes": strokes, "fills": fills, "dots": dots}
