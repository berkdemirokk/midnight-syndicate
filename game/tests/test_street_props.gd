extends "res://tests/test_case.gd"
## StreetProps: CC0 street furniture in front of the photo rows on every track, clear of the race corridor.

const TRACKS: Array[String] = ["res://world/istanbul_bogaz/istanbul_bogaz.tscn", "res://world/istanbul_maslak/istanbul_maslak.tscn", "res://world/city_01/city_01.tscn"]


func test_every_track_gets_props_outside_the_corridor() -> void:
	for path: String in TRACKS:
		var track: Track = (load(path) as PackedScene).instantiate() as Track
		add(track)
		await frames(2)
		var pf := PhotoFronts.new()
		track.add_child(pf)
		pf.setup(track, "day")
		await frames(2)
		var total: int = 0
		for k: String in pf.props.placed:
			total += int(pf.props.placed[k])
		metric(path.get_file() + "_props", total)
		metric(path.get_file() + "_kinds", pf.props.placed.keys().size())
		check(total >= 40, "%s: only %d props" % [path.get_file(), total])
		metric(path.get_file() + "_trees", pf.props.trees.size())
		if path.contains("bogaz"):
			check(pf.props.trees.size() >= 25, "Bogaz: only %d plane trees on the pavements" % pf.props.trees.size())
			check(pf.props.signs.size() >= 20, "Bogaz: only %d hanging shop signs known to the trees" % pf.props.signs.size())
			for t: Transform3D in pf.props.trees:
				for p: Vector3 in pf.props.signs:
					check(Vector2(p.x - t.origin.x, p.z - t.origin.z).length() >= StreetProps.TREE_SIGN_CLEAR_M, "a shop sign hangs inside the tree at %s" % t.origin)
		var nearest: float = INF
		for i: int in pf.props.trees.size():
			check(absf(track.get_lateral_offset(pf.props.trees[i].origin)) >= StreetProps.KERB_M + StreetProps.TREE_TRUNK_CLEAR_M - 0.01, "tree trunk at the kerb")
			for j: int in i:
				nearest = minf(nearest, pf.props.trees[i].origin.distance_to(pf.props.trees[j].origin))
		check(nearest >= StreetProps.TREE_GAP_M - 0.01, "%s: two trees %.1f m apart, the row gap is %.1f" % [path.get_file(), nearest, StreetProps.TREE_GAP_M])
		check(pf.props.get_child_count() > 0, "%s: no MultiMesh built" % path.get_file())
		var terrace_heights := {}
		var terrace_widths := {}
		for cell: Vector2i in pf.props._cells:  # the headless renderer keeps no MultiMesh data: check the placement list
			for prop: String in pf.props._cells[cell]:
				for xf: Transform3D in pf.props._cells[cell][prop]:
					var at: Vector3 = xf.origin
					check(absf(track.get_lateral_offset(at)) >= StreetProps.CLEAR_M - 0.01, "%s prop in the corridor at %s" % [path.get_file(), at])
					if prop in ["terrace_a", "terrace_b"]:
						var scale := xf.basis.get_scale()
						terrace_widths[snappedf(scale.x, 0.01)] = true
						terrace_heights[snappedf(scale.y, 0.01)] = true
						check(scale.x <= 1.001 and scale.z <= 1.001, "terrace must fit its original footprint")
						check(StreetProps.PARASOL_H_M * scale.y >= 2.1, "canopy rim clears pedestrians")
		if path.contains("bogaz"):
			check(terrace_heights.size() > 3 and terrace_widths.size() > 3, "vary umbrella heights and spacing between cafés")
		await cleanup([track])


## The Maslak kerb swings wider than the generic 7 m (it left a bench on the asphalt past the edge line): kerb props stand behind it.
func test_maslak_kerb_props_stand_behind_the_real_kerb() -> void:
	var track: Track = (load("res://world/istanbul_maslak/istanbul_maslak.tscn") as PackedScene).instantiate() as Track
	add(track)
	await frames(2)
	var pf := PhotoFronts.new()
	track.add_child(pf)
	pf.setup(track, "day")
	await frames(2)
	var seen: int = 0
	for cell: Vector2i in pf.props._cells:
		var by: Dictionary = pf.props._cells[cell]
		for kind: String in ["wooden_bench", "trash_can", "utility_box_b", "plastic_crate"]:
			for xf: Transform3D in by.get(kind, []):
				seen += 1
				var lat: float = track.get_lateral_offset(xf.origin)
				var span: Vector2 = track.get_kerb_span(track.get_progress(xf.origin))
				check(lat <= span.x or lat >= span.y, "%s stands at %.2f m, the kerbs are at %.2f and %.2f" % [kind, lat, span.x, span.y])
	check(seen > 0, "no Maslak kerb props placed")
	await cleanup([track])
