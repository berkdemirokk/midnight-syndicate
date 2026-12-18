extends "res://tests/test_case.gd"
## Istanbul photo rows (PhotoFronts, Ortakoy): walls and roofs carry metre UVs and tangents, roof planes use the roof
## alpha band, the eave has a fascia and a soffit and reaches EAVE_M out, and the bogaz group wires the plaster and tile.


func _group() -> Dictionary:
	return (PhotoFronts.SETS["istanbul_bogaz"]["groups"] as Array)[0]


func test_house_mesh_has_tangents_and_metre_uvs() -> void:
	var pf := PhotoFronts.new()
	var mesh: ArrayMesh = pf._house_mesh(0, _group())
	check((mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_TANGENT) != 0, "house mesh has no tangents")
	var arrays: Array = mesh.surface_get_arrays(0)
	var cols: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var walls: int = 0
	var face_bottom: bool = false
	for i: int in cols.size():
		if cols[i].a < 0.25:
			walls += 1
			check(uvs[i].length() > 0.0, "wall vertex %d has no metre UV" % i)
		if cols[i].a > 0.9 and verts[i].y <= 0.001:
			face_bottom = true
	check(walls > 0, "no wall vertices in the house mesh")
	check(face_bottom, "the street face does not reach the pavement (the shop LOD would leave a hole)")
	pf.free()


func test_roof_planes_eave_fascia_and_soffit() -> void:
	var pf := PhotoFronts.new()
	var mesh: ArrayMesh = pf._house_mesh(1, _group())
	var arrays: Array = mesh.surface_get_arrays(0)
	var cols: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var roof: int = 0
	var soffit: bool = false
	var front_z: float = 0.0
	for i: int in cols.size():
		if absf(cols[i].a - PhotoFronts.ROOF_ALPHA) < 0.02:  # vertex colours are stored as 8 bit
			roof += 1
		if normals[i].y < -0.9:
			soffit = true
		front_z = minf(front_z, verts[i].z)
	check(roof > 0, "no roof plane carries the roof alpha")
	check(soffit, "no soffit under the eave")
	check(is_equal_approx(front_z, -PhotoFronts.EAVE_M), "eave reaches %.3f, expected %.3f" % [front_z, -PhotoFronts.EAVE_M])
	pf.free()


func test_bogaz_group_wires_plaster_and_tile() -> void:
	var pf := PhotoFronts.new()
	pf._load_groups([_group()])
	check(pf._facades.size() > 0, "no facade material built for the bogaz rows")
	for m: ShaderMaterial in pf._facades:
		check(bool(m.get_shader_parameter("textured_walls")), "textured_walls is off on a bogaz facade")
		for p: String in ["wall_tex", "wall_nrm", "roof_tex"]:
			check(m.get_shader_parameter(p) is Texture2D, "%s is not set on a bogaz facade" % p)
	pf.free()


func test_plain_groups_keep_plain_roofs() -> void:
	var pf := PhotoFronts.new()
	var group: Dictionary = _group().duplicate()
	group["textured"] = false
	var cols: PackedColorArray = (pf._house_mesh(1, group).surface_get_arrays(0)[Mesh.ARRAY_COLOR])
	for i: int in cols.size():
		check(absf(cols[i].a - PhotoFronts.ROOF_ALPHA) > 0.02, "a plain group roof carries the roof alpha")
	pf.free()

## Bogaz party walls are dressed (wall_fx): the window grid is sized from the group (eave height, shop band, the group's
## storeys (WALL_STOREYS when it names none; the Ortakoy rows have three), half width);
## Maslak keeps plain textured walls; Ortakoy uses the modern style.
func test_party_wall_dressing_per_track() -> void:
	var group: Dictionary = _group()
	check(bool(group.get("wall_fx", false)), "the bogaz group does not ask for dressed walls")
	var pf := PhotoFronts.new()
	pf._load_groups([group])
	var h: float = float(group["h"])
	var shop_m: float = float(group["shop"]) * h
	var storeys: int = int(group.get("storeys", PhotoFronts.WALL_STOREYS))
	for m: ShaderMaterial in pf._facades:
		check(is_equal_approx(float(m.get_shader_parameter("wall_fx")), 1.0), "wall_fx is off on a bogaz facade")
		check(is_equal_approx(float(m.get_shader_parameter("wall_top_m")), h), "wall_top_m is not the eave height")
		check(is_equal_approx(float(m.get_shader_parameter("half_w")), float(group["w"]) / 2.0), "half_w is not half the house width")
		check(is_equal_approx(float(m.get_shader_parameter("storey_y0")), shop_m), "storey_y0 is not the top of the shop band")
		check(is_equal_approx(float(m.get_shader_parameter("storey_h")) * float(storeys), h - shop_m), "%d storeys do not fill the wall above the shop" % storeys)
		check(is_equal_approx(float(m.get_shader_parameter("wall_uv_m")), float(group["wall_uv"])), "wall_uv_m differs from the house mesh UV scale")
	pf.free()
	# Maslak's office rows stay plain; Ortakoy's brick rows are dressed in the modern style (no timber, shutters or
	# cumba), so they never borrow the Bosphorus look; Galata's brick market rows take the Istanbul style.
	for g: Variant in (PhotoFronts.SETS["istanbul_maslak"]["groups"] as Array):
		check(not bool((g as Dictionary).get("wall_fx", false)), "istanbul_maslak rows must not get the dressed window grid")
	var city_dressed: int = 0
	for g: Variant in (PhotoFronts.SETS["city_01"]["groups"] as Array):
		if bool((g as Dictionary).get("wall_fx", false)):
			city_dressed += 1
			check(is_equal_approx(float((g as Dictionary).get("wall_style", 0.0)), 1.0), "city_01 dressed rows must use the modern wall style")
	check(city_dressed >= 1, "city_01: the brick street rows lost their dressed party walls")

## Each placed Bogaz house carries its own id in UV2.x (the shader seeds paint, window module, shutters, bay windows and the
## lit level from it), and neighbours along a frontage never share one.
func test_bogaz_houses_carry_distinct_ids_in_uv2() -> void:
	var group: Dictionary = _group().duplicate()
	var pf := PhotoFronts.new()
	pf._load_groups([group])
	var loaded: Dictionary = pf._groups[0]
	check(loaded.has("id_meshes"), "the bogaz group builds no per-id bodies")
	var ids: Dictionary = {}
	for b: int in PhotoFronts.ID_BUCKETS:
		var arrays: Array = (loaded["id_meshes"][0][b] as ArrayMesh).surface_get_arrays(0)
		var uv2: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
		check(uv2.size() > 0 and uv2[0].x > 0.0 and uv2[0].x < 1.0, "body %d has no id in UV2" % b)
		ids[snappedf(uv2[0].x, 0.0001)] = true
	check(ids.size() == PhotoFronts.ID_BUCKETS, "ids are not distinct")
	var slots: Array[Dictionary] = pf._slots(loaded, 5.4 * 8.0, 1234)
	for i: int in range(1, slots.size()):
		check(int(slots[i]["bucket"]) != int(slots[i - 1]["bucket"]), "neighbouring houses %d and %d share an id" % [i - 1, i])
	pf.free()
