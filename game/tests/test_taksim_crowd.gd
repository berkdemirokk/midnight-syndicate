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
	check(crowd.chunks <= 40, "%d crowd chunks" % crowd.chunks)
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


func test_vista_landmarks_in_layout() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/istanbul_taksim/istanbul_taksim_layout.json"))
	var found: Array = []
	for inst: Dictionary in data["instances"]:
		if String(inst["asset"]).begins_with("taksim_vista_"):
			found.append(inst["asset"])
			check(inst["category"] == "skyline", "%s must be a skyline prop" % inst["asset"])
			check(FileAccess.file_exists("res://" + String(inst["file"]).trim_prefix("game/")), "missing " + String(inst["file"]))
	check(found.size() == 2, "vista landmarks: %s" % [found])
