extends "res://devtools/capture_scenario.gd"
## Key art of every district and hour, HUD hidden, from the real race scene: the loading card, the first-launch screen
## (assets/ui/track_art) and the career cards (assets/ui/track_thumbs). Two shots each from a low camera behind the
## starter car: art_<track>_<tod>_grid (on the grid) and _race (RACE_S after GO). tools/track_art.py makes the JPGs.
## Args: --tracks=bogaz,taksim --tods=day,night (default all).

const TRACKS: PackedStringArray = ["bogaz", "maslak", "galata", "yildirim", "dolapdere", "taksim", "nisantasi"]
const TODS: PackedStringArray = ["day", "sunset", "night"]
const WAIT_MAX_S: float = 40.0
const RACE_S: float = 9.0


func run() -> void:
	tree.auto_accept_quit = false
	for t: String in _list("--tracks=", TRACKS):
		for tod: String in _list("--tods=", TODS):
			await _one(t, tod)


func _list(prefix: String, all: PackedStringArray) -> PackedStringArray:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.trim_prefix(prefix).split(",")
	return all


func _one(key: String, tod: String) -> void:
	var cfg := RaceConfig.new()
	cfg.use_garage_paint = false
	cfg.autopilot = true
	cfg.laps = 2
	cfg.opponent_count = 5
	cfg.rival_mix = true
	cfg.track_scene = "res://world/istanbul_%s/istanbul_%s.tscn" % [key, key]
	cfg.car_scene = "res://vehicles/noctra_sable/noctra_sable.tscn"
	cfg.car_spec_path = "res://vehicles/specs/noctra_sable.tres"
	cfg.time_of_day = tod
	var race: RaceScene = (load("res://race/race_scene.tscn") as PackedScene).instantiate() as RaceScene
	race.config = cfg
	tree.root.add_child(race)
	var t0: int = Time.get_ticks_msec()
	while race.has_node("RaceWarmup") and Time.get_ticks_msec() - t0 < WAIT_MAX_S * 1000.0:
		await cap.wait_frames(1)
	await cap.wait_frames(20)
	race.hud.visible = false
	await _shot(race, "art_%s_%s_grid" % [key, tod])
	var waited: float = 0.0
	while race.race.state != RaceManager.State.RACING and waited < WAIT_MAX_S:
		await cap.wait_seconds(0.1)
		waited += 0.1
	await cap.wait_seconds(RACE_S)
	await _shot(race, "art_%s_%s_race" % [key, tod])
	race.queue_free()
	await cap.wait_frames(5)


## Low behind the car, the street and its landmark over the roof; the camera rides with the car while the frame settles.
func _shot(race: RaceScene, label: String) -> void:
	race.hud.visible = false
	var car: Node3D = race.player
	var cam := Camera3D.new()
	cam.fov = 60.0
	cam.top_level = true
	race.add_child(cam)
	cam.make_current()
	for i: int in 4:
		var fwd: Vector3 = -car.global_transform.basis.z
		fwd = Vector3(fwd.x, 0.0, fwd.z).normalized()
		var right: Vector3 = fwd.cross(Vector3.UP)
		var eye: Vector3 = car.global_position - fwd * 5.4 - right * 1.5 + Vector3.UP * 0.8
		cam.global_transform = Transform3D(Basis.looking_at(car.global_position + fwd * 30.0 - right * 1.5 + Vector3.UP * 3.2 - eye, Vector3.UP), eye)
		await cap.wait_frames(1)
	await cap.shot(label)
	cam.queue_free()
	race.camera.make_current()
	await cap.wait_frames(2)
