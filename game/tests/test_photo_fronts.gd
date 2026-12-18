extends "res://tests/test_case.gd"
## Photo-textured row houses (PhotoFronts): rows replace the first-row kit buildings of the whole lap, stay out of the
## race corridor, cost a handful of triangles a house, and glow at night only.

const TRACK: String = "res://world/istanbul_bogaz/istanbul_bogaz.tscn"
const ROAD_HALF_WIDTH_M: float = 7.0
const HOUSE_MAX_TRIS: int = 165  ## the photo body (24) + stone depth (about 16) + the 3D Storefront (about 110: frames, mullions, door, reveals, step)
const BODY_TRIS: int = 18  ## one flat pitched-roof house body: face, three walls, two roof planes, fascia, soffit, two gables
const ROW_MAX_SURFACES: int = 5  ## up to 2 pictures + one stone depth surface on the row; the shop child keeps up to 3 (glass of each picture + trim)


func test_house_cycle_uses_the_whole_atlas_set() -> void:
	var fronts := PhotoFronts.new()
	for count in [1, 2, 3]:
		var group := {"w": 6.0, "id": 0, "mats": range(count)}
		for seed_value in 8:
			var seen := {}
			for slot in fronts._slots(group, 24.0 * count, seed_value):
				seen[Vector2i(slot.mat, slot.house)] = true
			check(seen.size() == count * 4, "early storefront repetition")
	fronts.free()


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
		var tris: int = 0
		for node: Node in row.find_children("*", "MeshInstance3D", true, false):
			var mi := node as MeshInstance3D
			for s: int in mi.mesh.get_surface_count():
				tris += (mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
			check(mi.mesh.get_surface_count() <= ROW_MAX_SURFACES, "%s has %d surfaces" % [mi.name, mi.mesh.get_surface_count()])
		houses += int(row.get_meta("houses"))
		check(tris <= HOUSE_MAX_TRIS * int(row.get_meta("houses")), "%s has %d triangles" % [row.name, tris])
		check(absf(track.get_lateral_offset(row.global_position)) >= ROAD_HALF_WIDTH_M,
				"%s stands in the race corridor" % row.name)
	metric("rows", pf._buildings.size())
	metric("houses", houses)
	await cleanup([track])


## Every row has a 3D ground floor on its shop child: storefront glass (room behind it) and stone/metal trim, and the
## photo face starts at the pavement behind it.
func test_rows_have_3d_storefronts() -> void:
	var made: Array = await _populate("day")
	var track: Track = made[0]
	var pf: PhotoFronts = made[1]
	var glass_rows: int = 0
	var trim_rows: int = 0
	for row: Node3D in pf._buildings:
		var meshes: Array[Node] = row.find_children("*", "MeshInstance3D", true, false)
		for node: Node in meshes:
			var mesh: Mesh = (node as MeshInstance3D).mesh
			for s: int in mesh.get_surface_count():
				var m: ShaderMaterial = mesh.surface_get_material(s) as ShaderMaterial
				if m != null and m.shader == PhotoFronts.GLASS_SHADER_3D:
					glass_rows += 1
					check((mesh.surface_get_arrays(s)[Mesh.ARRAY_TEX_UV2] as PackedVector2Array).size() > 0, "%s glass has no window size (UV2)" % row.name)
				elif m != null and m.shader == PhotoFronts.TRIM_SHADER:
					trim_rows += 1
	check(glass_rows >= pf._buildings.size(), "only %d glass surfaces for %d rows" % [glass_rows, pf._buildings.size()])
	check(trim_rows >= pf._buildings.size(), "trim on %d of %d rows" % [trim_rows, pf._buildings.size()])
	var shop_nodes: int = 0
	for row: Node3D in pf._buildings:
		for node: Node in row.find_children("Shops_*", "MeshInstance3D", true, false):
			shop_nodes += 1
			check(is_equal_approx((node as MeshInstance3D).visibility_range_end, PhotoFronts.SHOP_LOD_END_M),
					"%s shop LOD ends at %.1f m, not the near-field distance" % [row.name, (node as MeshInstance3D).visibility_range_end])
	check(shop_nodes == pf._buildings.size(), "%d shop LOD nodes for %d rows" % [shop_nodes, pf._buildings.size()])
	for gl: ShaderMaterial in pf._shop_glass:
		check(is_equal_approx(float(gl.get_shader_parameter("night")), 0.0), "shop interiors use the night picture by day")
	await cleanup([track])


## The Bogaz rows carry real depth above the shop front, merged into the row mesh and drawn at every distance (unlike
## the near-field shop LOD): the bays, railings and awnings of the picture itself (facade_relief.json, in the picture
## surface) and a stone slab under each balcony. The generic stone ledges are gone from relief houses (they floated).
func test_bogaz_rows_have_facade_depth() -> void:
	var made: Array = await _populate("night")
	var track: Track = made[0]
	var pf: PhotoFronts = made[1]
	var rows_with_depth: int = 0
	for row: Node3D in pf._buildings:
		var depth_tris: int = 0
		var face_tris: int = 0
		for s: int in (row as MeshInstance3D).mesh.get_surface_count():
			var m: ShaderMaterial = (row as MeshInstance3D).mesh.surface_get_material(s) as ShaderMaterial
			var n: int = ((row as MeshInstance3D).mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
			if m != null and m.shader == PhotoFronts.TRIM_SHADER:
				depth_tris += n
			else:
				face_tris += n
		if depth_tris > 0 or face_tris > BODY_TRIS * int(row.get_meta("houses")):
			rows_with_depth += 1
	check(rows_with_depth == pf._buildings.size(), "depth on %d of %d rows" % [rows_with_depth, pf._buildings.size()])
	metric("rows_with_depth", rows_with_depth)
	await cleanup([track])


## Ortakoy pilot: both Bogaz pictures ship the offline PBR set (roughness / opening / shade pack, relief, varied night
## lights) and a facade_relief.json entry, so their bays, balconies and awnings are built as geometry.
func test_bogaz_pictures_use_the_pbr_set() -> void:
	var made: Array = await _populate("night")
	var track: Track = made[0]
	var pf: PhotoFronts = made[1]
	for m: ShaderMaterial in pf._facades:
		check(m.get_shader_parameter("pbr") != null and is_equal_approx(float(m.get_shader_parameter("pbr")), 1.0), "a bogaz facade has no PBR set")
		for p: String in ["pbr_tex", "blade_tex", "night_tex", "normal_tex"]:
			check(m.get_shader_parameter(p) is Texture2D, "%s is not set on a bogaz facade" % p)
	check(pf._relief.size() == pf._facades.size(), "relief entries for %d of %d pictures" % [pf._relief.size(), pf._facades.size()])
	for k: Variant in pf._relief:
		check(((pf._relief[k] as Dictionary)["houses"] as Array).size() == PhotoFronts.HOUSES_PER_ATLAS, "a picture's relief does not list its four houses")
	metric("pbr_pictures", pf._relief.size())
	await cleanup([track])


## Ortakoy start: every kind of building nearer the start than the group's s_before takes the Ortakoy pictures (one
## coherent row from the grid), further on only its two kit kinds do; the house is 1:2 as its 512 x 1024 px picture, and
## the houses of one frontage share one eave line.
func test_bogaz_start_is_one_ortakoy_row() -> void:
	var ortakoy: Dictionary = ((PhotoFronts.SETS["istanbul_bogaz"] as Dictionary)["groups"] as Array)[0]
	check(is_equal_approx(float(ortakoy["h"]) / float(ortakoy["w"]), 2.0), "the Ortakoy house is not 1:2 like its picture")
	check(is_zero_approx(float(ortakoy.get("height_vary", 1.0))), "the Ortakoy houses of a frontage do not share one eave line (party walls show)")
	var made: Array = await _populate("day")
	var pf: PhotoFronts = made[1]
	for asset: String in ["bld_ahsap_row_a", "bld_ahsap_row_c", "bld_yali_c"]:
		check(int(pf._group_for(asset, 300.0)["id"]) == 0, "%s near the start is not an Ortakoy row" % asset)
		check(int(pf._group_for(asset, 1500.0)["id"]) == 1, "%s far from the start lost the older pictures" % asset)
	check(int(pf._group_for("bld_yali_b", 1500.0)["id"]) == 0, "bld_yali_b lost the Ortakoy pictures further on")
	var blades := pf.props.signs
	check(blades.size() > 100 and pf._sign_sites.size() == PhotoFronts.SIGN_ROWS, "keep a populated street and the full sign atlas")
	var blade_gap := _nearest_m(blades)
	var repeat_gap := INF
	for sites: Array in pf._sign_sites.values():
		repeat_gap = minf(repeat_gap, _nearest_m(sites))
	metric("blade_gap_m", blade_gap)
	metric("name_repeat_gap_m", repeat_gap)
	check(blade_gap >= 8.0, "overlapping hanging signs across frontage boundaries")
	check(repeat_gap >= 25.0, "same shop name on nearby buildings")
	await cleanup([made[0]])


func _nearest_m(points: Array) -> float:
	var gap := INF
	for i in points.size():
		for j in i:
			gap = minf(gap, points[i].distance_squared_to(points[j]))
	return sqrt(gap)


func test_glow_at_night_only() -> void:
	var day: Array = await _populate("day")
	var pf_day: PhotoFronts = day[1]
	check(not pf_day._facades.is_empty(), "no facade material")
	for m: ShaderMaterial in pf_day._facades:
		check(is_equal_approx(float(m.get_shader_parameter("night")), 0.0), "facade glows by day")
		check(m.get_shader_parameter("albedo_tex") is Texture2D, "facade picture missing")
		check(float(m.get_shader_parameter("wall_fill")) > 0.0, "shaded walls receive daylight")
	await cleanup([day[0]])
	var night: Array = await _populate("night")
	var pf_night: PhotoFronts = night[1]
	var lights := {}
	for gl in pf_night._shop_glass:
		lights[gl.get_shader_parameter("night_light")] = true
	check(lights.size() > 1, "shop lighting varies between elevations")
	for m: ShaderMaterial in pf_night._facades:
		check(float(m.get_shader_parameter("night")) > 0.5, "facade does not glow at night")
		check(m.get_shader_parameter("night_tex") is Texture2D, "night picture missing")
		check(is_zero_approx(float(m.get_shader_parameter("wall_fill"))), "no daylight on night walls")
	await cleanup([night[0]])


func test_city_tracks_get_rows() -> void:
	for scene_path: String in ["res://world/istanbul_maslak/istanbul_maslak.tscn", "res://world/istanbul_yildirim/istanbul_yildirim.tscn", "res://world/city_01/city_01.tscn"]:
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
		if scene_path.contains("maslak"):
			var boutiques := 0
			for node: Node in pf.find_children("Shops_*", "MeshInstance3D", true, false):
				var mesh := (node as MeshInstance3D).mesh
				for i in mesh.get_surface_count():
					var glass := mesh.surface_get_material(i) as ShaderMaterial
					if glass and glass.shader == PhotoFronts.INTERIOR_SHADER and glass.get_shader_parameter("room_atlas") == load("res://assets/world/interiors/boutique.png"):
						boutiques += 1
			check(boutiques > 0, "Maslak needs boutique glass on a built shop surface")
			var original := Settings.get_preset_id()
			var autosave := Settings.autosave
			Settings.autosave = false
			for preset: String in ["low", "high"]:
				Settings.set_preset(preset)
				for glass: ShaderMaterial in pf._shop_glass:
					if glass.shader == PhotoFronts.INTERIOR_SHADER:
						check(glass.get_shader_parameter("parallax") == (0.0 if preset == "low" else 1.0), "live boutique glass on " + preset)
			Settings.set_preset(original)
			Settings.autosave = autosave
		if scene_path.contains("yildirim"):
			check(pf._kept == 0, "Yildirim: %d old kit buildings left between the rows" % pf._kept)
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


## Maslak glass towers: no stone podium bay 8 m up (it ended in mid-air on the glass) and a flat relief; the other tracks keep
## the podium and the full relief, which are the defaults when a group does not set the keys.
func test_maslak_glass_towers_have_no_podium_and_flat_relief() -> void:
	for key: String in PhotoFronts.SETS:
		for g: Variant in (PhotoFronts.SETS[key] as Dictionary)["groups"]:
			var group: Dictionary = g
			if key == "istanbul_maslak":
				check(float(group.get("relief", 1.0)) <= 0.25, "Maslak group %s keeps relief %s" % [str(group["atlases"]), str(group.get("relief", 1.0))])
			else:
				check(not group.has("relief") and not group.has("no_podium"), "%s must keep the shared defaults" % key)
	check(bool(((PhotoFronts.SETS["istanbul_maslak"] as Dictionary)["groups"][0] as Dictionary).get("no_podium", false)), "the Maslak tower group skips the podium")
	var shop := {"xf": Transform3D(Basis(), Vector3.ZERO), "w": 25.0, "top_m": 66.0, "rise_m": 0.0, "depth_m": 20.0, "shop_m": 8.0}
	var plain := StreetDetail.new()
	plain._dress(shop)
	var glass := StreetDetail.new()
	glass._dress(shop.merged({"no_podium": true}))
	check(int(plain.placed.get("ist_podium_bay", 0)) > 0, "a tower without the flag gets its podium")
	check(int(glass.placed.get("ist_podium_bay", 0)) == 0, "a glass tower gets none")
	plain.free()
	glass.free()


## Hidden MultiMesh instances (kit wall units on a relief frontage, back-row impostors a row replaced) are taken out of
## the draw by compaction, not by a zero-scale transform: a singular matrix reached the renderer from photo_fronts.gd.
## Headless read-back of a built track is identity, so the determinant count here is weak; the exact behaviour is pinned
## in test_photo_fronts_compaction.gd.
func test_hidden_instances_are_compacted_out_of_the_draw() -> void:
	var made: Array = await _populate("day")
	var track: Track = made[0]
	var pf: PhotoFronts = made[1]
	var hidden: Variant = pf.get("_hidden_instances")
	check(hidden != null, "PhotoFronts keeps no count of the instances it takes out of the draw")
	if hidden != null:
		var drawn_out: int = 0
		var singular: int = 0
		var drawn: int = 0
		for node: Node in track.find_children("*", "MultiMeshInstance3D", true, false):
			var mm: MultiMesh = (node as MultiMeshInstance3D).multimesh
			var visible: int = mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count
			if node.name.begins_with("prop_street_ac_") or "sign_box_" in String(node.name) or node.get_parent().name == "SecondRow":
				drawn_out += mm.instance_count - visible  # other systems trim their own batches
			for i: int in visible:
				drawn += 1
				if absf(mm.get_instance_transform(i).basis.determinant()) <= 1e-9:
					singular += 1
		check(singular == 0, "%d drawn MultiMesh instances have a singular basis" % singular)
		check(int(hidden) > 0 and int(hidden) >= pf._back_rows, "%d instances hidden for %d back rows" % [int(hidden), pf._back_rows])
		check(drawn_out == int(hidden), "%d instances left out of the draw, %d hidden by PhotoFronts" % [drawn_out, int(hidden)])
		metric("hidden_instances", int(hidden))
		metric("drawn_multimesh_instances", drawn)
	await cleanup([track])
