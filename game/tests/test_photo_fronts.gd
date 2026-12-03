extends "res://tests/test_case.gd"
## Photo-textured row houses (PhotoFronts): rows replace the first-row kit buildings of the whole lap, stay out of the
## race corridor, cost a handful of triangles a house, and glow at night only.

const TRACK: String = "res://world/istanbul_bogaz/istanbul_bogaz.tscn"
const ROAD_HALF_WIDTH_M: float = 7.0
const HOUSE_MAX_TRIS: int = 130  ## 24 for the photo body plus about 100 for the 3D Storefront (frames, mullions, door, reveals)
const ROW_MAX_SURFACES: int = 5  ## up to 2 pictures, the storefront glass of each, and one stone/metal trim


func _populate(tod: String) -> Array:
	var track: Track = (load(TRACK) as PackedScene).instantiate() as Track
	add(track)
	await frames(2)
	var pf := PhotoFronts.new()
	pf.name = "StreetFronts"
	track.add_child(pf)
	pf.setup(track, tod)
	await frames(2)
	return [track, pf]


func test_houses_fill_the_frontages_outside_the_corridor() -> void:
	var made: Array = await _populate("day")
	var track: Track = made[0]
	var pf: PhotoFronts = made[1]
	check(pf._buildings.size() >= 60, "only %d rows placed" % pf._buildings.size())
	check(pf._replaced.size() == pf._buildings.size(), "rows %d and replaced kit buildings %d differ" % [pf._buildings.size(), pf._replaced.size()])
	var houses: int = 0
	for row: Node3D in pf._buildings:
		var mi := row as MeshInstance3D
		var tris: int = 0
		for s: int in mi.mesh.get_surface_count():
			tris += (mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
		houses += int(row.get_meta("houses"))
		check(tris <= HOUSE_MAX_TRIS * int(row.get_meta("houses")), "%s has %d triangles" % [row.name, tris])
		check(mi.mesh.get_surface_count() <= ROW_MAX_SURFACES, "%s has %d surfaces" % [row.name, mi.mesh.get_surface_count()])
		check(absf(track.get_lateral_offset(row.global_position)) >= ROAD_HALF_WIDTH_M,
				"%s stands in the race corridor" % row.name)
	metric("rows", pf._buildings.size())
	metric("houses", houses)
	await cleanup([track])


## Every row has a 3D ground floor: storefront glass (room behind it) and stone/metal trim, and the photo face starts
## above the shop band.
func test_rows_have_3d_storefronts() -> void:
	var made: Array = await _populate("day")
	var track: Track = made[0]
	var pf: PhotoFronts = made[1]
	var glass_rows: int = 0
	var trim_rows: int = 0
	for row: Node3D in pf._buildings:
		var mesh: Mesh = (row as MeshInstance3D).mesh
		for s: int in mesh.get_surface_count():
			var m: ShaderMaterial = mesh.surface_get_material(s) as ShaderMaterial
			if m != null and m.shader == PhotoFronts.GLASS_SHADER_3D:
				glass_rows += 1
				check((mesh.surface_get_arrays(s)[Mesh.ARRAY_TEX_UV2] as PackedVector2Array).size() > 0, "%s glass has no window size (UV2)" % row.name)
			elif m != null and m.shader == PhotoFronts.TRIM_SHADER:
				trim_rows += 1
	check(glass_rows >= pf._buildings.size(), "only %d glass surfaces for %d rows" % [glass_rows, pf._buildings.size()])
	check(trim_rows == pf._buildings.size(), "trim on %d of %d rows" % [trim_rows, pf._buildings.size()])
	for gl: ShaderMaterial in pf._shop_glass:
		check(is_equal_approx(float(gl.get_shader_parameter("night")), 0.0), "shop interiors use the night picture by day")
	await cleanup([track])


func test_glow_at_night_only() -> void:
	var day: Array = await _populate("day")
	var pf_day: PhotoFronts = day[1]
	check(not pf_day._facades.is_empty(), "no facade material")
	for m: ShaderMaterial in pf_day._facades:
		check(is_equal_approx(float(m.get_shader_parameter("night")), 0.0), "facade glows by day")
		check(m.get_shader_parameter("albedo_tex") is Texture2D, "facade picture missing")
	await cleanup([day[0]])
	var night: Array = await _populate("night")
	var pf_night: PhotoFronts = night[1]
	for m: ShaderMaterial in pf_night._facades:
		check(float(m.get_shader_parameter("night")) > 0.5, "facade does not glow at night")
		check(m.get_shader_parameter("night_tex") is Texture2D, "night picture missing")
	await cleanup([night[0]])


func test_city_tracks_get_rows() -> void:
	for scene_path: String in ["res://world/istanbul_maslak/istanbul_maslak.tscn", "res://world/city_01/city_01.tscn"]:
		if not PhotoFronts.has_set(scene_path):
			continue
		var track: Track = (load(scene_path) as PackedScene).instantiate() as Track
		add(track)
		await frames(2)
		var pf := PhotoFronts.new()
		track.add_child(pf)
		pf.setup(track, "night")
		await frames(2)
		check(pf._buildings.size() >= 20, "%s: only %d rows" % [scene_path, pf._buildings.size()])
		metric(scene_path.get_file() + "_rows", pf._buildings.size())
		await cleanup([track])


## Maslak office towers keep the tall tower picture (the 5beffe7b street canyon): every first-match group of a non-mid
## bld_mt_* layout asset is the tower group, and the mid-rise kit falls through to the street rows.
func test_maslak_towers_take_tower_picture() -> void:
	var groups: Array = (PhotoFronts.SETS["istanbul_maslak"] as Dictionary)["groups"]
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/istanbul_maslak/istanbul_maslak_layout.json"))
	var towers: int = 0
	for v: Variant in layout["instances"]:
		var a: String = String((v as Dictionary)["asset"])
		if String((v as Dictionary)["kind"]) != "building" or not a.begins_with("bld_mt_"):
			continue
		var hit: int = -1
		for g: int in groups.size():
			var pre: Array = (groups[g] as Dictionary)["match"]
			if pre.is_empty() or pre.any(func(p: Variant) -> bool: return a.begins_with(String(p))):
				hit = g
				break
		check(hit == (1 if a.begins_with("bld_mt_mid") else 0), "%s takes photo group %d" % [a, hit])
		towers += 1 if hit == 0 else 0
	check(towers >= 40, "only %d Maslak towers take the tower picture" % towers)
	metric("maslak_tower_fronts", towers)
