class_name GalataTrim
extends Node3D
## Real geometry over the painted facades of Karakoy - Galata: window surrounds (sill, lintel, hood, jambs, corbels),
## iron balconies, roll-out awnings, louvred shutters, wall air conditioners, pilasters and a roofline cornice.
## galata_windows.json holds the measured window grid of every picture (assets_src/world/kit_istanbul_ext/
## galata_windows_data.py); a house knows its picture and house number from GalataFronts. Everything is merged per
## 70 m cell into two meshes with vertex colour as the only material (galata_decor.gdshader): "basic" (sill, lintel,
## pilasters, cornice, awnings) is seen to BASIC_RANGE_M, "detail" (jambs, hoods, corbels, balconies, shutters, air
## conditioners, dentils) only to DETAIL_RANGE_M, so the street far away costs a third of the triangles.

const WINDOWS: String = "res://assets/world/kits/istanbul/galata_windows.json"
const SHADER: Shader = preload("res://world/istanbul_galata/galata_decor.gdshader")
const CELL_M: float = 70.0
const BASIC_RANGE_M: float = 90.0  ## 120 (round 1): sills past 90 m are a few pixels; draw budget, High night
const DETAIL_RANGE_M: float = 55.0
const LOW_BASIC_RANGE_M: float = 70.0
const SHOP_FRAC: float = 0.22
const BAY_SHARE: float = 0.012  ## of the upper windows get a projecting timber bay (cumba) on corbels
const BAY_PAINT: Array[Color] = [Color(0.42, 0.36, 0.27), Color(0.28, 0.36, 0.3), Color(0.5, 0.45, 0.36), Color(0.36, 0.2, 0.16)]
const GLASS := Color(0.0, 0.0, 0.031)  ## pure blue vertex colour marks window glass for the night shader
const STONE := Color(0.36, 0.33, 0.28)
const IRON := Color(0.035, 0.035, 0.04)
const SHUTTER_COLOURS: Array[Color] = [Color(0.16, 0.27, 0.2), Color(0.3, 0.2, 0.12), Color(0.13, 0.2, 0.3)]

var tris: Dictionary = {"basic": 0, "detail": 0}  ## triangle counts of the last build (tests, notes)
var counts: Dictionary = {}  ## kind -> placed count: window, balcony, awning, ac, shutter, pilaster, cornice

var _data: Dictionary = {}
var _cells: Dictionary = {}  ## Vector2i -> {"basic": SurfaceTool, "detail": SurfaceTool}
var _mat: ShaderMaterial = null
var _low: bool = false
var passage_lamps: Array[Transform3D] = []


func setup(night: float, low_preset: bool) -> void:
	_low = low_preset
	_data = JSON.parse_string(FileAccess.get_file_as_string(WINDOWS))
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("night", night)


## shop: {"xf", "w", "h", "atlas", "house", "flat"} of one placed house (xf: street face at z 0, facing -Z).
func add_house(shop: Dictionary) -> bool:
	var atlas: String = String(shop.get("atlas", ""))
	var rec: Dictionary = (_data[atlas] as Array)[int(shop["house"])] if _data.has(atlas) else {}
	if rec.is_empty() and not shop.has("kule_bay"):
		return false
	var xf: Transform3D = shop["xf"]
	var w: float = float(shop["w"])
	var h: float = float(shop["h"])
	var face: Basis = xf.basis * Basis(Vector3.UP, PI)  # asset +Z (out of the wall) -> the street, +X = the viewer's right
	var cell := Vector2i(floori(xf.origin.x / CELL_M), floori(xf.origin.z / CELL_M))
	var centre := Vector3((float(cell.x) + 0.5) * CELL_M, 0.0, (float(cell.y) + 0.5) * CELL_M)
	var to_cell := Transform3D(face, xf.origin - centre)
	if not _cells.has(cell):
		_cells[cell] = {"basic": _new_st(), "detail": _new_st()}
	var basic: SurfaceTool = _cells[cell]["basic"]
	var detail: SurfaceTool = _cells[cell]["detail"]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(roundi(xf.origin.x * 4.0), roundi(xf.origin.y * 4.0), roundi(xf.origin.z * 4.0))) + 311
	var tint: float = rng.randf_range(0.82, 1.06)
	var stone: Color = Color(STONE.r * tint, STONE.g * tint * rng.randf_range(0.95, 1.0), STONE.b * tint * rng.randf_range(0.9, 1.0))
	if shop.has("kule_bay"):
		_kule_front(basic, to_cell, shop, stone, rng)
		return true
	var m := Vector2(w / 500.0, h / 1000.0)  # metres per picture unit
	var cols: Array = rec.get("cols", [])
	var rows: Array = rec.get("rows", [])
	for r: Array in rows:
		for c: Array in cols:
			_window(basic, detail, to_cell, m, c, r, stone, rng, atlas.begins_with("market"))
	if not _low:
		for b: Array in rec.get("bal", []):
			_balcony(detail, to_cell, m, b)
	if rec.has("awn"):
		_awning(basic, to_cell, m, rec["awn"] as Array, rng)
	if bool(shop.get("flat", false)):
		_flat_frame(basic, detail, to_cell, w, h, stone)
	if not _low and not rows.is_empty() and rng.randf() < 0.55:
		_air_conditioners(detail, to_cell, m, cols, rows, rng)
	return not rows.is_empty()


# Hand-built details for the two Galata rows. Local +Z faces the street, +X is the viewer's right.
const CANVAS: Array[Color] = [Color(0.39, 0.035, 0.038), Color(0.025, 0.16, 0.17), Color(0.06, 0.10, 0.19), Color(0.51, 0.21, 0.044)]
const LINEN := Color(0.84, 0.68, 0.43)
const BRASS := Color(0.59, 0.32, 0.084)


func _kule_front(st: SurfaceTool, xf: Transform3D, shop: Dictionary, stone: Color, rng: RandomNumberGenerator) -> void:
	var w: float = float(shop["w"])
	var h: float = float(shop["h"])
	var bay: Array = shop["kule_bay"]
	var x: float = (0.5 * (float(bay[5]) + float(bay[6])) - 0.5) * w
	var y: float = (1.0 - float(bay[4])) * h
	var span: float = (float(bay[6]) - float(bay[5])) * w
	var cloth: Color = CANVAS[rng.randi() % CANVAS.size()]
	# A stepped lintel below the timber bay, returning to the wall. The shutters and arched shop doors stay clear.
	box(st, xf, Vector3(x, y - 0.08, 0.32), Vector3(span + 0.25, 0.16, 0.64), stone)
	for side: float in [-1.0, 1.0]:
		box(st, xf, Vector3(x + side * span * 0.39, y - 0.29, 0.22), Vector3(0.15, 0.27, 0.46), stone * 0.68)
	if rng.randf() < 0.58:
		_flower_box(st, xf.translated_local(Vector3(x, y + 0.17, Storefront.BAY_OUT)), span, rng)
	# Cap the old racing banner backs with an actual moulding, interrupted at every property line.
	box(st, xf, Vector3(0, h - 0.06, 0.21), Vector3(w, 0.17, 0.42), stone)
	box(st, xf, Vector3(0, h - 0.23, 0.135), Vector3(w, 0.17, 0.27), stone * 0.67)
	if rng.randf() < 0.53:
		_striped_canopy(st, xf, w * 0.88, float(shop["shop_m"]) + 0.46, cloth)
	if bool(shop["clock_end"]):
		# The first right-hand building past the square exposes its end wall to the uphill approach.
		var end := xf * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(w * 0.5, 0, 0))
		_clock_wall(st, end, stone, rng)


static func _tri(st: SurfaceTool, xf: Transform3D, a: Vector3, b: Vector3, c: Vector3, colour: Color) -> void:
	st.set_color(colour)
	st.set_normal((xf.basis * (c - a).cross(b - a)).normalized())
	st.add_vertex(xf * a)
	st.add_vertex(xf * b)
	st.add_vertex(xf * c)


## A stitched outer canvas over selected awnings. Reuse the existing wall fixing, depth and drop.
static func _striped_canopy(st: SurfaceTool, xf: Transform3D, width: float, y: float, cloth: Color) -> void:
	var n: int = maxi(7, 2 * roundi(width / 1.04) + 1)
	var out_m: float = Storefront.AWNING_OUT + 0.045
	var lip: float = y - Storefront.AWNING_DROP
	for i: int in n:
		var dye: Color = cloth if i % 2 == 0 else LINEN
		var a := Vector3(width * (float(i) / n - 0.5), y + 0.04, 0.0)
		var b := a + Vector3.RIGHT * width / n
		var c := Vector3(a.x, lip, out_m)
		var d := Vector3(b.x, lip, out_m)
		var e := c - Vector3.UP * (Storefront.VALANCE_H + 0.03)
		var f := d - Vector3.UP * (Storefront.VALANCE_H + 0.03)
		_tri(st, xf, a, b, c, dye)
		_tri(st, xf, c, b, d, dye)
		_tri(st, xf, c, d, e, dye)
		_tri(st, xf, e, d, f, dye)
		_tri(st, xf, e, f, (e + f) * 0.5 - Vector3.UP * 0.07, dye)
	for side: float in [-1.0, 1.0]:
		var x: float = (width * 0.5 + 0.015) * side
		_tri(st, xf, Vector3(x, lip, 0), Vector3(x, y + 0.04, 0), Vector3(x, lip, out_m), cloth)
	box(st, xf, Vector3(0, lip, out_m), Vector3(width + 0.06, 0.052, 0.052), LINEN)


## Timber boxes full of geraniums. Offset the overlapping leaf clusters so a side view has real depth.
static func _flower_box(st: SurfaceTool, xf: Transform3D, w: float, rng: RandomNumberGenerator) -> void:
	box(st, xf, Vector3(0, 0, 0.15), Vector3(w, 0.24, 0.32), Color(0.22, 0.079, 0.035))
	box(st, xf, Vector3(0, 0.1, 0.17), Vector3(w + 0.06, 0.055, 0.36), Color(0.4, 0.16, 0.064))
	var bloom := Color(0.72, 0.036, 0.09) if rng.randf() < 0.6 else LINEN
	for i: int in 5:
		var x: float = (float(i) - 2.0) * w * 0.19
		var pos := Vector3(x, rng.randf_range(0.19, 0.26), rng.randf_range(0.18, 0.29))
		var leaf := Color(0.052, rng.randf_range(0.14, 0.29), 0.033)
		var top := pos + Vector3(0.05, 0.21, 0.04)
		var base := pos + Vector3(0, -0.16, 0.11)
		for k: int in 6:
			var a: float = TAU * k / 6.0 + x
			var b: float = a + TAU / 6.0
			var p := pos + Vector3(cos(a) * w * 0.16, 0, sin(a) * 0.23)
			var q := pos + Vector3(cos(b) * w * 0.16, 0, sin(b) * 0.23)
			_tri(st, xf, p, q, top, leaf)
			_tri(st, xf, p, base, q, leaf * 0.70)
			_tri(st, xf, p.lerp(top, 0.6), q.lerp(top, 0.6), top + Vector3.UP * 0.08, bloom)


static func _clock_wall(st: SurfaceTool, xf: Transform3D, stone: Color, rng: RandomNumberGenerator) -> void:
	# Raised limestone piers and fluted brass clock case, visible from Kule Meydani.
	for x: float in [0.24, 3.6, 6.96]:
		box(st, xf, Vector3(x, 3.25, 0.11), Vector3(0.38, 6.5, 0.24), stone)
		box(st, xf, Vector3(x, 0.4, 0.16), Vector3(0.52, 0.8, 0.32), stone * 0.70)
		box(st, xf, Vector3(x, 6.34, 0.15), Vector3(0.56, 0.28, 0.31), stone)
	box(st, xf, Vector3(3.6, 6.58, 0.2), Vector3(7.2, 0.19, 0.4), stone)
	_flower_box(st, xf.translated_local(Vector3(5.28, 2.68, 0.0)), 2.34, rng)
	# Keep the 1.39 m dial below the minimap on the approach and above the shop vent.
	var dial := xf * Transform3D(Basis.from_scale(Vector3.ONE * 0.60), Vector3(1.92, 3.05, 0.0))
	var enamel := Color(0.012, 0.044, 0.054)
	for i: int in 36:
		var rot := Basis(Vector3.BACK, TAU * i / 36.0)
		var a := rot * Vector3.UP * 1.16
		var b := Basis(Vector3.BACK, TAU * (i + 1) / 36.0) * Vector3.UP * 1.16
		var z := Vector3.BACK * 0.35
		_tri(st, dial, a, a + z, b + z, IRON)
		_tri(st, dial, a, b + z, b, IRON)
		_tri(st, dial, z, b * 0.9 + z, a * 0.9 + z, enamel)
		_tri(st, dial, a + z, b + z, a * 0.9 + z, BRASS)
		_tri(st, dial, a * 0.9 + z, b + z, b * 0.9 + z, BRASS)
		if i % 3 == 0:
			box(st, dial, rot * Vector3(0, 0.88, 0.39), Vector3(0.076, 0.20, 0.055), LINEN, rot)
	for minutes: float in [-10.0, 9.2]:
		var rot := Basis(Vector3.BACK, TAU * minutes / 60.0)
		var length_m: float = 0.74 if minutes < 0.0 else 0.55
		box(st, dial, rot * Vector3(0, length_m * 0.5, 0.43), Vector3(0.09, length_m, 0.07), LINEN, rot)
	box(st, dial, Vector3(0, 0, 0.48), Vector3(0.13, 0.13, 0.04), BRASS)


## The outside of the market bend has a 13.4 m gap at s 1427. Side walls
## diverge behind the frontage. Return the coping into both walls 3 m back.
func _market_court(st: SurfaceTool, centre: Vector3) -> void:
	var court := Transform3D(Basis(Vector3.UP, 0.7435), Vector3(89.1, 0.15, -291.04) - centre)
	var timber := Color(0.072, 0.037, 0.022)
	for side: float in [-1.0, 1.0]:
		box(st, court, Vector3(side * 5.0, 1.01, 0), Vector3(6.4, 2.24, 0.4), STONE * 0.22)
		# Low-relief stone courses over recessed mortar, alternating the joints.
		for row in 5:
			for col in 9:
				var x := 2.12 + col * 0.68 + (row % 2) * 0.34
				var p := Vector3(side * x - 0.33, 0.54 + row * 0.314, 0.216)
				var w := Vector3.RIGHT * 0.66
				var h := Vector3.UP * 0.292
				var tint := STONE * (0.46 + 0.069 * ((row * 7 + col * 3) % 5))
				_tri(st, court, p, p + h, p + w + h, tint)
				_tri(st, court, p, p + w + h, p + w, tint)
		box(st, court, Vector3(side * 5.0, 0.23, 0), Vector3(6.4, 0.6, 0.5), STONE * 0.39)
		box(st, court, Vector3(side * 5.0, 2.18, 0), Vector3(6.4, 0.15, 0.57), STONE)
		for x: float in [1.97, 5.15]:
			var h := 3.32 if x < 2.0 else 2.43
			box(st, court, Vector3(side * x, h * 0.5 - 0.05, 0), Vector3(0.55, h + 0.1, 0.67), STONE * 0.84)
			box(st, court, Vector3(side * x, h, 0), Vector3(0.72, 0.18, 0.8), STONE)
			box(st, court, Vector3(side * x, h + 0.14, 0), Vector3(0.57, 0.12, 0.65), STONE * 0.68)
		var lantern := Vector3(side * 1.97, 2.55, 0.47)
		box(st, court, lantern, Vector3(0.23, 0.39, 0.29), Color(0.65, 0.36, 0.09))
		for y in [-0.23, 0.23]:
			box(st, court, lantern + Vector3.UP * y, Vector3(0.34, 0.09, 0.38), IRON)
		for j in 5:
			box(st, court, Vector3(side * (0.17 + 0.34 * j), 1.42, 0), Vector3(0.34, 3.02, 0.14), timber * (0.85 + 0.17 * (j % 3)))
		for y: float in [0.43, 2.53]:
			box(st, court, Vector3(side * 0.87, y, 0.085), Vector3(1.6, 0.11, 0.04), IRON)
		box(st, court, Vector3(side * 0.22, 1.34, 0.12), Vector3(0.1, 0.25, 0.14), Color(0.56, 0.34, 0.095))
	box(st, court, Vector3(0, 3.07, 0), Vector3(3.5, 0.3, 0.47), STONE * 0.84)
	box(st, court, Vector3(0, 3.25, 0), Vector3(3.6, 0.12, 0.59), STONE)
	var trees: Array[Transform3D] = []
	for v: Vector3 in [Vector3(-3.5, 0.84, -4.8), Vector3(3.1, 1.11, -5.6)]:
		trees.append(Transform3D(Basis(Vector3.UP, v.x).scaled(Vector3.ONE * v.y), centre + court * Vector3(v.x, -0.09, v.z)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1427
	var canopy := GalataDistrict._add_trees(self, "plane", trees, rng)
	canopy.name = "MarketCanopy"
	canopy.visibility_range_end = 120.0
	canopy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Surveyed openings between the kit frontage edges. Local +Z faces the road.
## Keep the furnished alleys, square and quay open. Each passage is recessed
## behind the sidewalk and shares the existing trim cell and material.
const PASSAGES := [
	Vector3(-64.532, 140.194, 2.52813),  # Bankalar, left at 898 m
	Vector3(-48.312, 125.210, 5.67392),  # Bankalar, right at 892 m
	Vector3(251.666, -278.653, 2.62131),  # Persembe Pazari at 110 m
]


func add_passages() -> void:
	for i in PASSAGES.size():
		var site: Vector3 = PASSAGES[i]
		var cell := Vector2i(floori(site.x / CELL_M), floori(site.y / CELL_M))
		var centre := Vector3((cell.x + 0.5) * CELL_M, 0.0, (cell.y + 0.5) * CELL_M)
		if not _cells.has(cell):
			_cells[cell] = {"basic": _new_st(), "detail": _new_st()}
		var st: SurfaceTool = _cells[cell]["basic"]
		var xf := Transform3D(Basis(Vector3.UP, site.z), Vector3(site.x, 0.15, site.y) - centre)
		xf = xf.translated_local(Vector3(0, 0, -2.6 if i == 0 else -1.95))
		# The 16 cm wide lantern rises 75 cm from its mount. Leave the outer piers clear of canvas.
		for side: float in [-1.0, 1.0]:
			var lamp := xf.translated_local(Vector3(side * 4.475, 1.87 if i == 2 else 2.23, 0.32))
			lamp.origin += centre
			passage_lamps.append(lamp)
		var bays := 2 if i == 1 else 3
		var step := 9.36 / bays
		var radius := step * 0.5 - 0.32
		var stone: Color = BAY_PAINT[[0, 2, 3][i]]
		var spring := 2.26 if i == 2 else 2.85
		var top := spring + radius + 0.44
		# The masonry extends into the adjoining walls as their rear corners diverge.
		box(st, xf, Vector3(0, top * 0.5 - 0.1, -0.68), Vector3(12.4, top + 0.2, 0.84), stone * 0.68)
		box(st, xf, Vector3(0, top, -0.08), Vector3(12.4, 0.24, 1.22), STONE)
		box(st, xf, Vector3(0, top - 0.24, 0.02), Vector3(12.4, 0.24, 0.68), stone)
		box(st, xf, Vector3(0, -0.06, 1.18), Vector3(11.2, 0.19, 3.0), STONE * 0.6)
		for j in bays:
			var bay := xf.translated_local(Vector3((j - (bays - 1) * 0.5) * step, 0, 0))
			_arcade_bay(st, bay, radius, spring, stone, j == 1 and i != 2)
			if i == 2:
				_striped_canopy(st, bay, step - 0.68, spring + 0.95, CANVAS[1])
		_count("passage")


static func _arcade_bay(st: SurfaceTool, xf: Transform3D, r: float, spring: float, stone: Color, door: bool) -> void:
	var timber := Color(0.095, 0.049, 0.025)
	var pane := timber if door else GLASS
	box(st, xf, Vector3(0, spring * 0.5, -0.21), Vector3(2.0 * r, spring, 0.12), pane)
	box(st, xf, Vector3(0, 0.23, -0.10), Vector3(2.0 * r, 0.46, 0.17), timber)
	for side: float in [-1.0, 1.0]:
		var x := side * (r + 0.115)
		box(st, xf, Vector3(x, spring * 0.5, 0), Vector3(0.23, spring, 0.52), stone)
		box(st, xf, Vector3(x, spring, 0.01), Vector3(0.36, 0.16, 0.62), STONE)
		box(st, xf, Vector3(x, 0.23, 0.01), Vector3(0.34, 0.46, 0.61), STONE * 0.66)
		if door:
			box(st, xf, Vector3(side * 0.16, 1.18, -0.04), Vector3(0.052, 0.42, 0.11), BRASS)
	for x: float in [-0.5, 0.0, 0.5]:
		box(st, xf, Vector3(x * r, spring * 0.5, -0.09), Vector3(0.065, spring, 0.13), IRON)
	box(st, xf, Vector3(0, spring, -0.08), Vector3(r * 2.0, 0.105, 0.13), IRON)
	var pivot := Vector3(0, spring, -0.15)
	const N := 12
	for j in N:
		var a := Vector3.RIGHT.rotated(Vector3.BACK, PI * j / N)
		var b := Vector3.RIGHT.rotated(Vector3.BACK, PI * (j + 1) / N)
		_tri(st, xf, pivot, pivot + b * r, pivot + a * r, GLASS)
		if j > 0 and j % 2 == 0:
			box(st, xf, pivot + a * (r * 0.5) + Vector3.BACK * 0.055, Vector3(r, 0.045, 0.065), IRON, Basis(Vector3.BACK, PI * j / N))
		var rot := Basis(Vector3.BACK, PI * (j + 0.5) / N)
		var mid := pivot + (a + b) * 0.5 * (r + 0.115) + Vector3.BACK * 0.15
		box(st, xf, mid, Vector3(0.23, (a - b).length() * (r + 0.115), 0.52), stone * (0.94 if j % 2 else 1.0), rot)


func build() -> void:
	for cell: Vector2i in _cells:
		var centre := Vector3((float(cell.x) + 0.5) * CELL_M, 0.0, (float(cell.y) + 0.5) * CELL_M)
		var by: Dictionary = _cells[cell]
		if cell == Vector2i(1, -5):
			_market_court(by["basic"], centre)
		for part: String in ["basic", "detail"]:
			if part == "detail" and _low:
				continue
			var st: SurfaceTool = by[part]
			var mesh: ArrayMesh = st.commit()
			if mesh == null or mesh.get_surface_count() == 0:
				continue
			tris[part] = int(tris[part]) + (mesh.surface_get_array_len(0) / 3)
			var mi := MeshInstance3D.new()
			mi.name = "Trim_%s_%d_%d" % [part, cell.x, cell.y]
			mi.mesh = mesh
			mi.material_override = _mat
			mi.position = centre
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = (LOW_BASIC_RANGE_M if _low else BASIC_RANGE_M) if part == "basic" else DETAIL_RANGE_M
			mi.visibility_range_end_margin = 10.0
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			add_child(mi)


func _new_st() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


func _count(kind: String, n: int = 1) -> void:
	counts[kind] = int(counts.get(kind, 0)) + n


## Box in the asset frame: size (x, y up, z out), centre in the asset frame, optional rotation. The back face (-Z) is
## left out, it sits in the wall.
static func box(st: SurfaceTool, xf: Transform3D, centre: Vector3, size: Vector3, col: Color, rot: Basis = Basis.IDENTITY) -> void:
	var t: Transform3D = xf * Transform3D(rot, centre)
	var hx: Vector3 = Vector3(size.x, 0.0, 0.0) * 0.5
	var hy: Vector3 = Vector3(0.0, size.y, 0.0) * 0.5
	var hz: Vector3 = Vector3(0.0, 0.0, size.z) * 0.5
	var faces: Array = [[hx, hy, hz], [-hx, hz, hy], [hy, hz, hx], [-hy, hx, hz], [hz, hx, hy]]
	for f: Array in faces:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		var nn: Vector3 = (t.basis * n).normalized()
		var p: Array[Vector3] = [t * (n - u - v), t * (n + u - v), t * (n + u + v), t * (n - u + v)]
		for i: int in [0, 2, 1, 0, 3, 2]:
			st.set_color(col)
			st.set_normal(nn)
			st.add_vertex(p[i])


func _z(m: Vector2, y: float, h_m: float) -> float:
	return h_m - y * m.y


func _window(basic: SurfaceTool, detail: SurfaceTool, xf: Transform3D, m: Vector2, c: Array, r: Array, stone: Color, rng: RandomNumberGenerator, shutters_ok: bool) -> void:
	var cx: float = ((float(c[0]) + float(c[1])) * 0.5 - 250.0) * m.x
	var w: float = (float(c[1]) - float(c[0])) * m.x
	var h: float = (float(r[1]) - float(r[0])) * m.y
	var z0: float = (1000.0 - float(r[1])) * m.y
	box(basic, xf, Vector3(cx, z0 - 0.035, 0.1), Vector3(w + 0.3, 0.07, 0.2), stone)  # sill
	box(basic, xf, Vector3(cx, z0 + h + 0.065, 0.1), Vector3(w + 0.34, 0.13, 0.2), stone)  # lintel
	_count("window")
	if _low:
		return
	_recess(detail, xf, cx, z0, w, h, stone)
	var dark: Color = stone * 0.82
	box(detail, xf, Vector3(cx, z0 + h + 0.16, 0.14), Vector3(w + 0.5, 0.06, 0.28), dark)  # hood
	if z0 > 3.3 and w > 0.8:  # its own hash, not the house's rng: the shutter draws below stay what they were
		var hv: int = absi(hash(Vector3i(roundi(xf.origin.x * 3.0) + roundi(cx * 10.0), roundi(z0 * 10.0), roundi(xf.origin.z * 3.0))))
		if float(hv % 1000) < BAY_SHARE * 1000.0:
			_cumba(detail, xf, cx, z0, w, h, hv)
	for s: float in [-1.0, 1.0]:
		box(detail, xf, Vector3(cx + s * (w * 0.5 + 0.045), z0 + h * 0.5, 0.06), Vector3(0.09, h, 0.12), stone)  # jamb
		box(detail, xf, Vector3(cx + s * (w * 0.5 - 0.06), z0 - 0.15, 0.09), Vector3(0.09, 0.2, 0.15), stone)  # corbel
	box(detail, xf, Vector3(cx, z0 - 0.13, 0.04), Vector3(w + 0.16, 0.12, 0.08), dark)  # apron
	if shutters_ok and rng.randf() < 0.16:
		var col: Color = SHUTTER_COLOURS[rng.randi() % SHUTTER_COLOURS.size()]
		var pw: float = w * 0.5
		var a: float = rng.randf_range(0.9, 1.25)
		for s: float in [-1.0, 1.0]:
			var hinge := Vector3(cx + s * (w * 0.5 + 0.1), 0.0, 0.12)
			var dir := Vector3(s * cos(a), 0.0, sin(a))
			var rot: Basis = Basis(Vector3.UP, -s * a)
			var mid: Vector3 = hinge + dir * pw * 0.5
			box(detail, xf, Vector3(mid.x, z0 + h * 0.5, mid.z), Vector3(pw, h, 0.04), col, rot)
			for k: int in range(1, 8):  # louvre slats
				box(detail, xf, Vector3(mid.x, z0 + h * float(k) / 8.0, mid.z + 0.02), Vector3(pw, 0.03, 0.06), col * 0.7, rot)
		_count("shutter", 2)


## The window opening as real depth: stone reveal on all four sides, a recessed glass pane and a cross
## frame (the upper-floor windows were painted on the picture before).
func _recess(detail: SurfaceTool, xf: Transform3D, cx: float, z0: float, w: float, h: float, stone: Color) -> void:
	if w < 0.45 or h < 0.6:
		return
	var depth: float = minf(0.16, w * 0.35)
	var rev: Color = stone * 0.72
	var t: float = 0.045
	box(detail, xf, Vector3(cx - w * 0.5 + t * 0.5, z0 + h * 0.5, depth * 0.5), Vector3(t, h, depth), rev)  # jambs
	box(detail, xf, Vector3(cx + w * 0.5 - t * 0.5, z0 + h * 0.5, depth * 0.5), Vector3(t, h, depth), rev)
	box(detail, xf, Vector3(cx, z0 + h - t * 0.5, depth * 0.5), Vector3(w, t, depth), rev)  # head
	box(detail, xf, Vector3(cx, z0 + t * 0.5, depth * 0.5), Vector3(w, t, depth), rev)  # stool
	var gw: float = w - 2.0 * t
	var gh: float = h - 2.0 * t
	quad(detail, xf, [Vector3(cx + gw * 0.5, z0 + t + gh, depth), Vector3(cx - gw * 0.5, z0 + t + gh, depth),
			Vector3(cx - gw * 0.5, z0 + t, depth), Vector3(cx + gw * 0.5, z0 + t, depth)], Vector3(0.0, 0.0, -1.0), GLASS)
	var fc: Color = stone * 0.55
	box(detail, xf, Vector3(cx, z0 + h * 0.5, depth - 0.02), Vector3(0.05, gh, 0.05), fc)  # mullion
	box(detail, xf, Vector3(cx, z0 + h * 0.66, depth - 0.02), Vector3(gw, 0.04, 0.05), fc)  # transom
	_count("recess")


## One quad, front face only: cheaper than a box for glass.
static func quad(st: SurfaceTool, xf: Transform3D, p: Array, normal: Vector3, col: Color) -> void:
	var n: Vector3 = (xf.basis * normal).normalized()
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.set_color(col)
		st.set_normal(n)
		st.add_vertex(xf * (p[i] as Vector3))


## Cumba: a timber bay that leaves the wall on three slanted corbels: painted frame, three glass panes (front and both sides), hipped cap.
func _cumba(detail: SurfaceTool, xf: Transform3D, cx: float, z0: float, w: float, h: float, hv: int) -> void:
	var paint: Color = BAY_PAINT[(hv / 1000) % BAY_PAINT.size()]
	var bw: float = w + 0.4
	var d: float = 0.7 + 0.25 * float((hv / 7000) % 10) / 10.0
	var bh: float = h + 0.25
	var zc: float = z0 + h * 0.5 - 0.02
	box(detail, xf, Vector3(cx, zc, d), Vector3(bw, bh, 0.07), paint)  # front frame
	box(detail, xf, Vector3(cx, zc, d + 0.04), Vector3(bw - 0.16, bh - 0.18, 0.02), GLASS)  # front pane
	for sg: float in [-1.0, 1.0]:
		box(detail, xf, Vector3(cx + sg * (bw * 0.5 - 0.03), zc, d * 0.5), Vector3(0.07, bh, d), paint)  # side frame (the glass is the shader's night window on the front only)
		box(detail, xf, Vector3(cx + sg * bw * 0.36, z0 - 0.3, d * 0.45), Vector3(0.1, 0.5, d * 0.85), paint * 0.7, Basis(Vector3.RIGHT, -0.55))  # corbel
	box(detail, xf, Vector3(cx, z0 - 0.1, d * 0.5), Vector3(bw, 0.08, d), paint * 0.85)  # floor
	box(detail, xf, Vector3(cx, zc + bh * 0.5 + 0.1, d * 0.5 + 0.02), Vector3(bw + 0.2, 0.06, d + 0.2), Color(0.3, 0.12, 0.08), Basis(Vector3.RIGHT, 0.18))  # cap
	_count("bay")


func _balcony(detail: SurfaceTool, xf: Transform3D, m: Vector2, b: Array) -> void:
	var cx: float = ((float(b[0]) + float(b[1])) * 0.5 - 250.0) * m.x
	var w: float = (float(b[1]) - float(b[0])) * m.x
	var h_m: float = 1000.0 * m.y
	var top: float = _z(m, float(b[2]), h_m)
	var slab_top: float = _z(m, float(b[3]) - 25.0, h_m)
	top = clampf(top, slab_top + 0.9, slab_top + 1.2)
	var d: float = 0.7
	var stone: Color = STONE * 0.95
	box(detail, xf, Vector3(cx, slab_top - 0.07, d * 0.5), Vector3(w + 0.16, 0.14, d), stone)  # slab
	for s: float in [-1.0, 1.0]:
		box(detail, xf, Vector3(cx + s * (w * 0.5 - 0.18), slab_top - 0.3, d * 0.4), Vector3(0.14, 0.3, d * 0.8), stone)  # console
	var rail_h: float = top - slab_top
	var zc: float = slab_top + rail_h * 0.5
	var fx: float = w * 0.5 - 0.04
	box(detail, xf, Vector3(cx, top, d - 0.04), Vector3(w, 0.05, 0.05), IRON)  # handrail front
	box(detail, xf, Vector3(cx, slab_top + 0.1, d - 0.04), Vector3(w, 0.03, 0.03), IRON)
	for s: float in [-1.0, 1.0]:
		box(detail, xf, Vector3(cx + s * fx, top, d * 0.5), Vector3(0.05, 0.05, d - 0.04), IRON)  # side handrail
		box(detail, xf, Vector3(cx + s * fx, zc, d - 0.04), Vector3(0.05, rail_h, 0.05), IRON)  # corner post
		box(detail, xf, Vector3(cx + s * fx, zc, d * 0.5), Vector3(0.022, rail_h - 0.1, 0.022), IRON)  # one side baluster
	var n: int = maxi(int(w / 0.15), 3)
	for i: int in n:
		var x: float = cx - w * 0.5 + 0.06 + (float(i) + 0.5) * (w - 0.12) / float(n)
		box(detail, xf, Vector3(x, zc, d - 0.04), Vector3(0.022, rail_h - 0.1, 0.022), IRON)
	_count("balcony")


func _awning(basic: SurfaceTool, xf: Transform3D, m: Vector2, a: Array, rng: RandomNumberGenerator) -> void:
	var h_m: float = 1000.0 * m.y
	var x0: float = (float(a[0]) - 250.0) * m.x
	var x1: float = (float(a[1]) - 250.0) * m.x
	var z_top: float = _z(m, float(a[2]), h_m)
	var z_bot: float = _z(m, float(a[3]), h_m)
	var proj: float = rng.randf_range(0.95, 1.3)
	var parts: PackedStringArray = String(a[4]).split("|")
	var ca: Color = Color(String(parts[0]))
	var cb: Color = Color(String(parts[parts.size() - 1])) if parts.size() > 1 else Color(String(parts[0])).darkened(0.16)  # plain canvas gets a faint fold stripe
	ca = Color(ca.r * ca.r, ca.g * ca.g, ca.b * ca.b)  # picture colours are sRGB, vertex colour is read as linear
	cb = Color(cb.r * cb.r, cb.g * cb.g, cb.b * cb.b)
	ca *= 0.8  # the picture colours are lit by the day sun twice over otherwise
	cb *= 0.8
	var n: int = maxi(int((x1 - x0) / 0.38), 4)
	var drop: float = z_top - z_bot
	var ang: float = atan2(drop, proj)
	var run: float = sqrt(proj * proj + drop * drop)
	var sw: float = (x1 - x0) / float(n)
	for i: int in n:
		var col: Color = ca if i % 2 == 0 else cb
		var x: float = x0 + (float(i) + 0.5) * sw
		# canvas slat: sloping plank from the wall (high) down to the valance (low)
		box(basic, xf, Vector3(x, z_bot + drop * 0.5, proj * 0.5), Vector3(sw, 0.03, run), col, Basis(Vector3.RIGHT, ang))
		box(basic, xf, Vector3(x, z_bot - 0.09, proj - 0.005), Vector3(sw, 0.2, 0.025), col)  # valance
	for s: float in [x0, x1]:  # iron arms
		box(basic, xf, Vector3(s, z_bot + drop * 0.5 - 0.04, proj * 0.5), Vector3(0.03, 0.03, run), IRON, Basis(Vector3.RIGHT, ang))
	_count("awning")


func _flat_frame(basic: SurfaceTool, detail: SurfaceTool, xf: Transform3D, w: float, h: float, stone: Color) -> void:
	box(basic, xf, Vector3(0.0, h - 0.1, 0.17), Vector3(w + 0.1, 0.16, 0.34), stone)  # cornice slab
	box(basic, xf, Vector3(0.0, h - 0.26, 0.11), Vector3(w - 0.1, 0.16, 0.22), stone * 0.85)  # cove under it
	box(basic, xf, Vector3(0.0, h + 0.25, 0.1), Vector3(w + 0.04, 0.5, 0.18), stone * 0.9)  # parapet
	var z0: float = h * SHOP_FRAC + 0.35
	for s: float in [-1.0, 1.0]:  # pilasters at the party walls
		box(basic, xf, Vector3(s * (w * 0.5 - 0.15), (z0 + h - 0.3) * 0.5, 0.06), Vector3(0.3, h - 0.3 - z0, 0.12), stone * 1.04)
	_count("cornice")
	_count("pilaster", 2)
	if _low:
		return
	var n: int = int(w / 0.24)
	for i: int in n:
		box(detail, xf, Vector3(-w * 0.5 + 0.12 + (float(i) + 0.5) * (w - 0.24) / float(n), h - 0.3, 0.12), Vector3(0.1, 0.12, 0.2), stone * 0.9)  # dentils


func _air_conditioners(detail: SurfaceTool, xf: Transform3D, m: Vector2, cols: Array, rows: Array, rng: RandomNumberGenerator) -> void:
	var h_m: float = 1000.0 * m.y
	var count: int = 1 + rng.randi() % 2
	for k: int in count:
		var r: int = rng.randi() % maxi(rows.size() - 1, 1)
		var c: Array = cols[rng.randi() % cols.size()]
		var cx: float = ((float(c[0]) + float(c[1])) * 0.5 - 250.0) * m.x + rng.randf_range(-0.2, 0.2)
		var z: float = _z(m, float(rows[r][1]), h_m) - 0.95
		var body := Color(0.62, 0.62, 0.6)
		box(detail, xf, Vector3(cx, z, 0.17), Vector3(0.78, 0.5, 0.3), body)
		box(detail, xf, Vector3(cx - 0.12, z - 0.02, 0.31), Vector3(0.38, 0.38, 0.02), Color(0.04, 0.04, 0.045))  # fan grille
		box(detail, xf, Vector3(cx, z - 0.3, 0.12), Vector3(0.7, 0.03, 0.22), IRON)  # bracket
		_count("ac")
