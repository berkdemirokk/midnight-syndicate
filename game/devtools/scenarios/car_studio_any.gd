extends "res://devtools/scenarios/car_studio_vanta.gd"
## Any car on the Vanta's stage and camera marks: --car=<id> (res://vehicles/<id>/<id>.tscn), for review before a
## car goes into the catalog. Shots land in evidence/screens/car_studio_any (copy them out between runs).


func _car_scene() -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--car="):
			return "res://vehicles/%s/%s.tscn" % [a.trim_prefix("--car="), a.trim_prefix("--car=")]
	return CAR_SCENE
