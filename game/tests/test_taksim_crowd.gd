extends "res://tests/test_case.gd"
## Taksim sidewalk crowd (world/istanbul_taksim/taksim_crowd.gd): hundreds of people in a few MultiMesh draws, every
## person and both ends of every walk off the road, the vista landmarks placed as skyline props off the road, and the
## parked tram beside the racing line with its rails.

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
	check(dr.vistas == 3, "vista landmarks: %d" % dr.vistas)  # watch tower, Galata-type tower, gateway arch
	var half: float = track.width * 0.5
	for xf: Transform3D in dr.garlands:  # hung high over the road, hooks inside the facades
		check(xf.origin.y - track.get_point_at(track.get_progress(xf.origin)).y > 6.5, "garland hung too low")
	for xf: Transform3D in dr.flags:  # the pole and cloth stay over the sidewalk
		var tip: Vector3 = xf.origin + xf.basis.x * 1.6
		check(absf(track.get_lateral_offset(tip, track.get_progress(tip))) > half + 0.5, "a flag reaches over the road")
	await cleanup([track])


func test_tram_beside_the_line() -> void:
	var track: Track = (load(TRACK) as PackedScene).instantiate() as Track
	add(track)
	await frames(3)
	var tram: Node = track.get_node_or_null("Tram")
	check(tram != null, "Taksim has no Tram node")
	if tram == null:
		return
	check(tram.lods == 2, "tram LODs: %d" % tram.lods)
	check(tram.rail_length_m >= 1500.0, "rails only %.0f m" % tram.rail_length_m)
	var xf: Transform3D = tram.tram_xf
	var half: float = track.width * 0.5
	var crowd: Node = track.get_node("Crowd")
	# the car body (2.4 m wide) stands behind the kerb (out of the traffic lane) and in front of the facades
	for k: float in [-6.5, 0.0, 6.5]:
		var p: Vector3 = xf.origin + xf.basis.x * k
		var lat: float = absf(track.get_lateral_offset(p, track.get_progress(p)))
		check(lat - 1.2 >= half + 0.4, "tram body %.2f m from the road edge" % (lat - 1.2 - half))
		check(lat + 1.2 <= 8.8, "tram body reaches %.2f m out (fronts at 9.05)" % (lat + 1.2))
	for rec: Array in crowd.placed:  # no one stands in the tram
		var o: Vector3 = (rec[0] as Transform3D).origin
		var q: Vector3 = xf.affine_inverse() * o
		check(absf(q.x) > 7.0 or absf(q.z) > 1.6, "a person stands in the tram")
	# no one stands under the arch piers
	var spans: Array = (track.get_node("Dressing") as Node).span_offsets()
	check(spans.size() == 1, "spanning landmarks: %d" % spans.size())
	for rec: Array in crowd.placed:
		var o: Vector3 = (rec[0] as Transform3D).origin
		for a: float in spans:
			check(absf(track.get_progress(o) - float(a)) >= 3.0, "a person stands under the arch")
	await cleanup([track])
