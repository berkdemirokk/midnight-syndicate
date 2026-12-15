extends "res://devtools/capture_scenario.gd"
## Fixed eye-level inspection between the two rows of buildings, plus views from the road.
func run() -> void:
	var cfg := RaceConfig.new()
	cfg.track_scene = "res://world/istanbul_dolapdere/istanbul_dolapdere.tscn"
	cfg.time_of_day = "day"
	cfg.autopilot = true
	var race := (load("res://race/race_scene.tscn") as PackedScene).instantiate() as RaceScene
	race.config = cfg
	tree.root.add_child(race)
	while race.has_node("RaceWarmup"):
		await cap.wait_frames(1)
	await cap.wait_frames(100)
	race.hud.visible = false
	var cam := Camera3D.new()
	race.add_child(cam)
	cam.make_current()
	cam.fov = 55
	for row: Array in [[857, Vector3(745.991,20.109,-348.733), -0.76576], [562, Vector3(557.786,12.861,-121.134), -2.60912]]:
		var foot: Vector3 = row[1]
		var face := Vector3.BACK.rotated(Vector3.UP,row[2])
		cam.make_current()
		cam.global_position = foot + face * 8.0 + Vector3.UP * 0.8
		cam.look_at(foot)
		await cap.wait_frames(12)
		await cap.shot("base_%d" % row[0])
		cam.global_position = race.track.get_point_at(row[0] - 18.0) + Vector3.UP * 1.6
		cam.look_at(foot + Vector3.UP * 1.6)
		await cap.wait_frames(12)
		await cap.shot("road_%d" % row[0])
	race.queue_free()
	await cap.wait_frames(4)
