extends "res://tests/test_case.gd"
## Galata street dressing (world/istanbul_galata/galata_props.gd, assets/world/props_real/galata/): the four Blender props
## load and fit their slots, the placement on a real house row puts lanterns, awnings and climbing cards, and the
## MultiMesh count stays inside the draw budget on High and Low (Low: lanterns only).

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
	props.setup(rows, false)
	for kind: String in ["galata_lantern_wall", "galata_awning", "galata_vine_card"]:
		check(int(props.placed.get(kind, 0)) > 0, "%s placed on High" % kind)
	var mm: int = _count_multimeshes(props)
	metric("galata_props_multimeshes_high", mm)
	check(mm <= 60, "High galata props use %d multimeshes over the lap (cell x kind)" % mm)
	props.free()
	rows.free()


func test_low_keeps_lanterns_only() -> void:
	var props := GalataProps.new()
	add(props)
	var rows := _row()
	props.setup(rows, true)
	check(int(props.placed.get("galata_lantern_wall", 0)) > 0, "lanterns placed on Low")
	check(int(props.placed.get("galata_awning", 0)) == 0 and int(props.placed.get("galata_vine_card", 0)) == 0, "Low places no awnings or vines")
	var mm: int = _count_multimeshes(props)
	metric("galata_props_multimeshes_low", mm)
	check(mm <= 20, "Low galata props use %d multimeshes (lantern cells only; Low draw cap is 250 in total)" % mm)
	props.free()
	rows.free()
