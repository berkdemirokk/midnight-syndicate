extends "res://tests/test_case.gd"
## Galata street dressing (world/istanbul_galata/galata_props.gd, assets/world/props_real/galata/): the four Blender props
## load and fit their slots, the placement on a real house row puts lanterns, awnings and climbing blossom, and the
## MultiMesh count stays inside the draw budget on High and Low (Low: lanterns, barriers and the wall bougainvillea, no awnings or door ivy).

const KINDS: PackedStringArray = ["galata_lantern_wall", "galata_awning", "galata_vine_card", "galata_barrier_chevron"]


func test_props_load_and_fit() -> void:
	for kind: String in KINDS:
		var mesh: Mesh = GalataDecor._mesh_of(GalataProps.DIR + kind + ".glb")
		check(mesh != null, kind + " loads")
		if mesh == null:
			continue
		var size: Vector3 = mesh.get_aabb().size
		check(size.y < 3.0 and size.x < 4.0, "%s fits a street slot %s" % [kind, str(size)])
		check(mesh.get_surface_count() >= 1, kind + " has geometry")


func _row() -> Node:
	var rows := Node.new()
	var shops: Array = []
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GalataDecor.LAYOUT))
	for v: Variant in layout["instances"]:
		var d: Dictionary = v
		if String(d["kind"]) == "building" and float(d["height_m"]) >= 14.0:
			var p: Array = d["position"]
			var yaw: float = float(d["yaw"])
			shops.append({"xf": Transform3D(Basis(Vector3.UP, yaw + PI), Vector3(float(p[0]), 0.0, float(p[2]))), "w": 6.5})
	rows.set_script(load("res://tests/helpers/shop_info_holder.gd"))
	rows.set("_shop_info", shops)
	return rows


func _count_multimeshes(node: Node) -> int:
	return node.find_children("*", "MultiMeshInstance3D", true, false).size()


func test_high_places_all_kinds_within_budget() -> void:
	var props := GalataProps.new()
	add(props)
	var rows := _row()
	props.setup(rows, "night", false)
	for kind: String in ["galata_lantern_wall", "galata_awning", "galata_barrier_chevron"]:
		check(int(props.placed.get(kind, 0)) > 0, "%s placed on High" % kind)
	# red team CG4: the flat leaf cards beside the doors read as missing textures; the blossom card carries the green
	check(int(props.placed.get("galata_vine_card", 0)) == 0, "door ivy cards are back on High")
	var mm: int = _count_multimeshes(props)
	metric("galata_props_multimeshes_high", mm)
	check(mm <= 90, "High galata props use %d multimeshes over the lap (cell x kind x surface)" % mm)
	props.free()
	rows.free()


func test_low_keeps_lanterns_barriers_and_blossom() -> void:
	var props := GalataProps.new()
	add(props)
	var rows := _row()
	props.setup(rows, "night", true)
	check(int(props.placed.get("galata_lantern_wall", 0)) > 0, "lanterns placed on Low")
	check(int(props.placed.get("galata_barrier_chevron", 0)) > 0, "barriers placed on Low")
	check(int(props.placed.get(GalataProps.BLOSSOM, 0)) > 0, "wall bougainvillea placed on Low")
	check(int(props.placed.get("galata_vine_card", 0)) == 0, "no door ivy cards on Low")
	check(props.find_children("Props_galata_awning_*", "MultiMeshInstance3D", true, false).is_empty(), "no awnings drawn on Low")
	var mm: int = _count_multimeshes(props)
	metric("galata_props_multimeshes_low", mm)
	check(mm <= 60, "Low galata props use %d multimeshes (lanterns, barriers, blossom; Low draw cap is 250 in total)" % mm)
	props.free()
	rows.free()


func test_barriers_clear_the_kerb_and_collide() -> void:
	var props := GalataProps.new()
	add(props)
	var rows := _row()
	props.setup(rows, "night", false)
	var mesh := GalataDecor._mesh_of(GalataProps.DIR + "galata_barrier_chevron.glb")
	var bounds := mesh.get_aabb()
	check(is_zero_approx(bounds.position.y), "barrier base is grounded")
	var board: PackedVector3Array = mesh.surface_get_arrays(1)[Mesh.ARRAY_VERTEX]
	var arrows: PackedVector3Array = mesh.surface_get_arrays(2)[Mesh.ARRAY_VERTEX]
	var depth := 0.0
	for p in board:
		depth = maxf(depth, absf(p.z))
	for p in arrows:
		check(absf(p.z) > depth, "chevrons remain outside the black board")
	var count := 0
	for cell: Dictionary in props._cells.values():
		for xf: Transform3D in cell.get("galata_barrier_chevron", []):
			count += 1
			check(xf.basis.y.is_equal_approx(Vector3.UP), "both kerbs keep signs upright")
	metric("bend_boards", count)
	check(count > 0 and count < 60, "signs limited to bends")
	var face_m: float = props.barrier_offset_m - bounds.end.x * sin(GalataProps.BOARD_YAW) - bounds.end.z * cos(GalataProps.BOARD_YAW)
	check(face_m >= 7.5, "road-facing barrier face %.2f m from centre line, at least 0.5 m outside the 7.0 m kerb" % face_m)
	var bodies: int = props.find_children("BarrierColliders_*", "StaticBody3D", false, false).size()
	check(bodies > 0, "barrier colliders built (%d cell bodies)" % bodies)
	props.free()
	rows.free()


func test_lantern_glow_only_at_sunset_and_night() -> void:
	var day: Mesh = GalataProps._lantern_mesh(0.0)
	var night: Mesh = GalataProps._lantern_mesh(1.0)
	check(day != null and night != null, "lantern mesh copies load")
	if day == null or night == null:
		return
	var gd: StandardMaterial3D = day.surface_get_material(1) as StandardMaterial3D
	var gn: StandardMaterial3D = night.surface_get_material(1) as StandardMaterial3D
	check(not gd.emission_enabled, "day lanterns do not glow")
	check(gn.emission_enabled, "night lanterns glow")


func test_matte_end_walls_only_in_shadowless_galata_day() -> void:
	var original := Settings.get_preset_id()
	var autosave := Settings.autosave
	Settings.autosave = false
	var rows := GalataFronts.new()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://world/street_fronts/photo_facade.gdshader")
	rows._facades.append(mat)
	for preset: String in ["low", "medium", "high"]:
		Settings.set_preset(preset)
		for hour: String in ["day", "sunset", "night"]:
			rows._tod = hour
			rows._apply_time()
			check(mat.get_shader_parameter("matte_end_walls") == (preset == "low" and hour == "day"),
					"Galata end wall reflection at %s %s" % [preset, hour])
	Settings.set_preset(original)
	Settings.autosave = autosave
	rows.free()


func test_live_preset_switch_updates_galata_without_rebuilding_rows() -> void:
	var original := Settings.get_preset_id()
	var autosave := Settings.autosave
	Settings.autosave = false
	Settings.set_preset("low")
	var rows := GalataFronts.new()
	add(rows)
	var wall := ShaderMaterial.new()
	wall.shader = load("res://world/street_fronts/photo_facade.gdshader")
	rows._facades.append(wall)
	rows._tod = "day"
	rows._apply_time()
	for preset: String in ["low", "high", "low"]:
		Settings.set_preset(preset)
		check(wall.get_shader_parameter("matte_end_walls") == (preset == "low"), "live Galata day at " + preset)
	rows.get_parent().remove_child(rows)
	Settings.set_preset("high")
	check(wall.get_shader_parameter("matte_end_walls"), "detached rows still receive graphics changes")
	add(rows)
	check(not wall.get_shader_parameter("matte_end_walls"), "reattached rows kept stale Low preset")
	var sun := DirectionalLight3D.new()
	rows.add_child(sun)
	rows._sun = sun
	sun.shadow_enabled = false
	Settings.set_preset("low")
	Settings.set_preset("high")
	check(wall.get_shader_parameter("matte_end_walls"), "Low-built sun still has no shadows after switching to High")
	sun.shadow_enabled = true
	Settings.set_preset("medium")
	check(not wall.get_shader_parameter("matte_end_walls"), "shadowed wall stayed matte")
	rows._tod = "night"
	rows._apply_time()
	Settings.set_preset("low")
	check(not wall.get_shader_parameter("matte_end_walls"), "night reflection lost on live switch")
	rows.free()
	Settings.set_preset(original)
	Settings.autosave = autosave
