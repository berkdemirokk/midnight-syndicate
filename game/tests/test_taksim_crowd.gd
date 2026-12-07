extends "res://tests/test_case.gd"
## Taksim sidewalk crowd (world/istanbul_taksim/taksim_crowd.gd): hundreds of people in a few MultiMesh draws, every
## person and both ends of every walk off the road, and the vista landmarks placed as skyline props off the road.

const TRACK: String = "res://world/istanbul_taksim/istanbul_taksim.tscn"


func test_crowd_placed_off_the_road() -> void:
	var track: Track = (load(TRACK) as PackedScene).instantiate() as Track
	add(track)
	await frames(3)
	var crowd: Node = track.get_node("Crowd")
	check(crowd != null, "Taksim has no Crowd node")
	if crowd == null:
		return
	metric("taksim_crowd_people", crowd.people)
	metric("taksim_crowd_chunks", crowd.chunks)
	check(crowd.people >= 300, "only %d people" % crowd.people)
	check(crowd.chunks <= 60, "%d crowd chunks" % crowd.chunks)  # far layer + the short-range near layer
	var half: float = track.width * 0.5
	var worst: float = 1e9
	for rec: Array in crowd.placed:
		var xf: Transform3D = rec[0]
		var walk: float = (rec[1] as Color).a
		for k: float in [-0.5, 0.0, 0.5]:
			var p: Vector3 = xf.origin + xf.basis.z.normalized() * walk * k
			worst = minf(worst, absf(track.get_lateral_offset(p, track.get_progress(p))) - half)
	metric("taksim_crowd_min_road_gap_m", worst)
	check(worst >= 0.5, "a person comes within %.2f m of the road edge" % worst)
	await cleanup([track])


func test_dressing_and_vistas() -> void:
	var track: Track = (load(TRACK) as PackedScene).instantiate() as Track
	add(track)
	await frames(3)
	var dr: Node = track.get_node("Dressing")
	check(dr != null, "Taksim has no Dressing node")
	if dr == null:
		return
	metric("taksim_garlands", dr.garlands.size())
	metric("taksim_flags", dr.flags.size())
	check(dr.garlands.size() >= 15, "only %d garlands" % dr.garlands.size())
	check(dr.flags.size() >= 15, "only %d flags" % dr.flags.size())
	check(dr.vistas == 2, "vista landmarks: %d" % dr.vistas)
	var half: float = track.width * 0.5
	for xf: Transform3D in dr.garlands:  # hung high over the road, hooks inside the facades
		check(xf.origin.y - track.get_point_at(track.get_progress(xf.origin)).y > 6.5, "garland hung too low")
	for xf: Transform3D in dr.flags:  # the pole and cloth stay over the sidewalk
		var tip: Vector3 = xf.origin + xf.basis.x * 1.6
		check(absf(track.get_lateral_offset(tip, track.get_progress(tip))) > half + 0.5, "a flag reaches over the road")
	await cleanup([track])
