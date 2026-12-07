extends "res://tests/test_case.gd"
## Maslak dressing (world/istanbul_maslak/maslak_dress.gd): the track builds its real 3D props (tower edge strips,
## gantries, jersey reflectors, viaduct underside line), the draw groups stay inside the Low budget and the High
## OmniLights stay capped.

const SCENE_PATH: String = "res://world/istanbul_maslak/istanbul_maslak.tscn"
const MAX_DRESS_GROUPS: int = 80  ## MultiMeshInstance3D nodes of the dressing (one draw per surface each)
const MAX_DRESS_LIGHTS: int = 12


func test_maslak_dressing_builds_props() -> void:
	var t: Node = (load(SCENE_PATH) as PackedScene).instantiate()
	add(t)
	await frames(3)
	var dress: Node = t.get_node("MaslakDress")
	var st: Dictionary = dress.stats
	var kinds: Dictionary = st["kinds"]
	check(int(st["instances"]) > 0, "Maslak dressing placed no props")
	check(int(kinds.get("gantry", 0)) >= 3, "gantry signs missing: %s" % str(kinds))
	check(int(kinds.get("edge_red", 0)) >= 100, "tower edge strips missing: %s" % str(kinds))
	check(int(kinds.get("reflector", 0)) >= 10, "jersey reflectors missing: %s" % str(kinds))
	check(int(kinds.get("underside", 0)) >= 20, "viaduct underside line missing: %s" % str(kinds))
	check(int(st["multimesh"]) <= MAX_DRESS_GROUPS, "dressing draw groups over budget: %d" % int(st["multimesh"]))
	check(int(st["lights"]) <= MAX_DRESS_LIGHTS, "dressing OmniLights over the cap: %d" % int(st["lights"]))
	await cleanup([t])
