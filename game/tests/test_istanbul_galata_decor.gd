extends "res://tests/test_case.gd"
## Galata facade attachments (world/istanbul_galata/galata_decor.gd): the GLBs ship with vertex paint and a glass flag,
## the decor places cumba and balcony kinds on a fake photo row and stays inside its draw budget.

const KINDS: PackedStringArray = ["ist_cumba_a", "ist_cumba_b", "ist_cumba_c", "ist_balcony_a", "ist_balcony_b", "ist_cornice_1m", "ist_downpipe_1m"]


func test_decor_glbs_have_colour_and_glass() -> void:
	for kind: String in KINDS:
		var mesh: Mesh = GalataDecor._mesh_of(GalataDecor.DIR + kind + ".glb")
		check(mesh != null, kind + " loads")
		if mesh == null:
			continue
		check(mesh.get_surface_count() == 1, kind + " is one surface (one draw per MultiMesh)")
		var arr: Array = mesh.surface_get_arrays(0)
		check(arr[Mesh.ARRAY_COLOR] != null, kind + " carries vertex colour")
		var size: Vector3 = mesh.get_aabb().size
		check(size.x < 4.0 and size.y < 4.5 and size.z < 1.6, "%s fits a facade slot %s" % [kind, str(size)])
		if kind.begins_with("ist_cumba"):
			var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
			var glass: int = 0
			for c: Color in cols:
				if c.b > 0.015 and c.r < 0.006 and c.g < 0.006:
					glass += 1
			check(glass > 20, kind + " has window glass vertices flagged by colour")
			check(size.z > 0.7, kind + " projects from the wall (real depth)")


func test_decor_places_variety_on_a_row() -> void:
	var decor := GalataDecor.new()
	add(decor)
	var rows := Node.new()
	var shops: Array = []
	# a 400 m street of 6.5 m houses on the real layout position of the first building so the height lookup finds a house
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GalataDecor.LAYOUT))
	for v: Variant in layout["instances"]:
		var d: Dictionary = v
		if String(d["kind"]) == "building" and float(d["height_m"]) >= 14.0:
			var p: Array = d["position"]
			var yaw: float = float(d["yaw"])
			shops.append({"xf": Transform3D(Basis(Vector3.UP, yaw + PI), Vector3(float(p[0]), 0.0, float(p[2]))), "w": 6.5})
	rows.set_script(load("res://tests/helpers/shop_info_holder.gd"))
	rows.set("_shop_info", shops)
	var track: Track = null
	decor.setup(track, rows, "night", false)
	var kinds: int = 0
	for kind: String in KINDS:
		if int(decor.placed.get(kind, 0)) > 0:
			kinds += 1
	metric("galata_decor_kinds", kinds)
	metric("galata_decor_instances", decor.placed.values().reduce(func(a: int, b: int) -> int: return a + b, 0))
	check(kinds >= 4, "at least four different attachment kinds placed (3 cumba + downpipe): %d" % kinds)
	check(int(decor.placed.get("ist_downpipe_1m", 0)) > 20, "downpipes on the houses")
	var draws: int = decor.find_children("*", "MultiMeshInstance3D", true, false).size()
	metric("galata_decor_multimeshes", draws)
	check(draws <= 120, "decor multimeshes %d over the whole lap (cell x kind; about a third is in range at once)" % draws)
	decor.free()
	rows.free()
