extends "res://tests/test_case.gd"
## No shop name twice within about 40 m (world/street_fronts/sign_spacing.gd). The headless renderer does not hand
## MultiMesh transforms back, so the rule is checked on the places themselves, for the Taksim layout's signs.

const SPACING: Script = preload("res://world/street_fronts/sign_spacing.gd")
const LAYOUT: String = "res://assets/world/istanbul_taksim/istanbul_taksim_layout.json"


func test_no_name_repeats_within_the_gap() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT))
	var by_name: Dictionary = {}
	for d: Dictionary in data["instances"]:
		if String(d["asset"]).begins_with("sign_"):
			var p: Array = d["position"]
			var spots: Array[Vector3] = by_name.get_or_add(String(d["asset"]), [] as Array[Vector3])
			spots.append(Vector3(p[0], p[1], p[2]))
	check(by_name.size() >= 10, "the layout lost its shop signs")
	for sign_name: String in by_name:
		var stay: Array[Vector3] = SPACING.kept(by_name[sign_name])
		check(stay.size() >= 4, "%s: only %d left on the whole lap" % [sign_name, stay.size()])
		for i: int in stay.size():
			for j: int in i:
				check(stay[i].distance_to(stay[j]) >= 40.0, "%s twice within %.0f m" % [sign_name, stay[i].distance_to(stay[j])])
