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


func _house(atlas: String, house: int, flat: bool) -> Dictionary:
	return {"xf": Transform3D(Basis(Vector3.UP, 0.3), Vector3(210.0, 0.0, -40.0)), "w": 6.6, "h": 17.6, "atlas": atlas, "house": house, "flat": flat}


func test_trim_models_windows_balconies_awnings_on_a_picture_house() -> void:
	var trim := GalataTrim.new()
	add(trim)
	trim.setup(0.0, false)
	check(trim.add_house(_house("market_row_01", 0, true)), "market house 0 is dressed")
	check(not trim.add_house(_house("neon_row_01", 0, true)), "a curtain-wall picture house gets nothing")
	check(not trim.add_house({"xf": Transform3D.IDENTITY, "w": 6.0}), "a house without picture info gets nothing")
	trim.build()
	check(int(trim.counts.get("window", 0)) == 9, "9 windows (3 x 3 grid): %s" % str(trim.counts.get("window")))
	check(int(trim.counts.get("balcony", 0)) == 1, "the painted balcony gets an iron one")
	check(int(trim.counts.get("awning", 0)) == 1, "the shop awning is modelled")
	check(int(trim.counts.get("cornice", 0)) == 1 and int(trim.counts.get("pilaster", 0)) == 2, "flat roof: cornice and two pilasters")
	metric("galata_trim_tris_basic_one_house", int(trim.tris["basic"]))
	metric("galata_trim_tris_detail_one_house", int(trim.tris["detail"]))
	check(int(trim.tris["basic"]) > 300 and int(trim.tris["detail"]) > 1000, "real geometry: %s" % str(trim.tris))
	check(int(trim.tris["detail"]) < 6000, "one house stays under 6000 detail triangles: %s" % str(trim.tris))
	var meshes: Array[Node] = trim.find_children("Trim_*", "MeshInstance3D", true, false)
	check(meshes.size() == 2, "one cell: a basic and a detail mesh")
	var ends: Array[float] = []
	for n: Node in meshes:
		var mi: MeshInstance3D = n as MeshInstance3D
		check(mi.visibility_range_end > 0.0, "%s has a LOD range" % mi.name)
		check(mi.mesh.get_surface_count() == 1, "%s is one draw" % mi.name)
		ends.append(mi.visibility_range_end)
	check(ends.min() < ends.max(), "detail is seen closer than the basic trim: %s" % str(ends))
	trim.free()


func test_trim_low_preset_drops_the_detail_mesh() -> void:
	var trim := GalataTrim.new()
	add(trim)
	trim.setup(0.0, true)
	check(trim.add_house(_house("facade_row_02", 0, false)), "timber house dressed")
	trim.build()
	check(trim.find_children("Trim_detail*", "MeshInstance3D", true, false).is_empty(), "Low: no detail mesh")
	check(not trim.find_children("Trim_basic*", "MeshInstance3D", true, false).is_empty(), "Low: sills, lintels and awning stay")
	check(int(trim.counts.get("balcony", 0)) == 0 and int(trim.counts.get("ac", 0)) == 0, "Low: no balconies or air conditioners")
	trim.free()


func test_window_data_is_sane() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GalataTrim.WINDOWS))
	for atlas: String in d:
		check((d[atlas] as Array).size() == 4, atlas + " has four houses")
		for rec: Dictionary in d[atlas]:
			for c: Array in rec.get("cols", []):
				check(float(c[0]) >= 0.0 and float(c[1]) <= 500.0 and float(c[1]) > float(c[0]), "%s col in house width %s" % [atlas, str(c)])
			for r: Array in rec.get("rows", []):
				check(float(r[0]) >= 0.0 and float(r[1]) <= 780.0 and float(r[1]) > float(r[0]), "%s row above the shop zone %s" % [atlas, str(r)])


func test_recessed_passages_keep_the_galata_sidewalk_clear() -> void:
	var trim := GalataTrim.new()
	trim.setup(0.0, true)
	trim.add_passages()
	trim.build()
	check(trim.counts.get("passage", 0) == 3, "two bank passages and the market arcade")
	check(trim.passage_lamps.size() == 6, "each passage has a pair of wall lanterns")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GalataProps.CENTRE_PATH))
	var meshes := trim.find_children("Trim_basic_*", "MeshInstance3D", true, false)
	check(meshes.size() == 3, "passages are batched into their three street cells")
	var margin := INF
	for node: Node in meshes:
		var mi := node as MeshInstance3D
		var verts: PackedVector3Array = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var footprint := PackedVector2Array()
		for point: Vector3 in verts:
			var pos := mi.position + point
			footprint.append(Vector2(pos.x, pos.z))
		var hull := Geometry2D.convex_hull(footprint)
		for sample: Dictionary in data["samples"]:
			var p: Array = sample["pos"]
			var road := Vector2(p[0], p[2])
			if road.distance_squared_to(hull[0]) > 30.0 * 30.0:
				continue
			for i in range(1, hull.size()):
				var edge := Geometry2D.get_closest_point_to_segment(road, hull[i - 1], hull[i])
				margin = minf(margin, road.distance_to(edge) - float(sample["width"]) * 0.5)
	metric("passage_min_kerb_clearance_m", margin)
	check(is_finite(margin) and margin >= 2.0, "clear path between arcade steps and kerb")
	check(int(trim.tris["basic"]) < 3000, "three passages share a 3000 triangle budget")
	trim.free()
