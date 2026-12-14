extends "res://tests/test_case.gd"
## The Bogaz bridge's landing (world/landmarks/bridge_hill.gd): the near deck end and the cable's last metres lie inside the
## hill, the hill stays behind the mosque, and it costs one draw.

const HILL: Script = preload("res://world/landmarks/bridge_hill.gd")
const MAX_TRIS: int = 13000


func test_deck_end_lies_in_the_hill() -> void:
	var end: Vector3 = FarScenery.CENTRE + Basis(Vector3.UP, FarScenery.BRIDGE_YAW) * Vector3(-FarScenery.END_X, 0.0, 0.0)
	var ground: float = HILL.height_at(end.x, end.z)
	check(ground > FarScenery.cable_height(-FarScenery.END_X), "deck end %s stands over the ground at %.0f m" % [end, ground])
	check(HILL.height_at(FarScenery.MOSQUE_AT.x, FarScenery.MOSQUE_AT.z) == 0.0, "the mosque stands on the shore, not in the hill")


func test_one_draw_for_every_hour() -> void:
	for tod: String in ["day", "sunset", "night"]:
		var hill: MeshInstance3D = HILL.new()
		hill.build(tod, Vector3(0.7, 0.6, -0.3), false)
		add(hill)
		await frames(1)
		var tris: int = FarScenery._tris(hill.mesh)
		metric("bridge_hill_%s_tris" % tod, tris)
		check(hill.mesh.get_surface_count() == 1 and tris <= MAX_TRIS, "%s: %d surfaces, %d tris" % [tod, hill.mesh.get_surface_count(), tris])
		await cleanup([hill])
