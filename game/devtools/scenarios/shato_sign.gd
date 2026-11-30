extends "res://devtools/capture_scenario.gd"
## SHATO STEAK HOUSE sign on the Maslak start/finish straight: the real chase camera 35 m before the sign (autopilot
## car), then two free-camera close frames from the lane. Shots: shato_<tod>_chase, _mid, _close. User args: --tods=day,sunset,night

const SCENE: String = "res://race/race_scene.tscn"
const CAR_SCENE: String = "res://vehicles/noctra_sable/noctra_sable.tscn"
const CAR_SPEC: String = "res://vehicles/specs/noctra_sable.tres"
const TRACK: String = "res://world/istanbul_maslak/istanbul_maslak.tscn"
const SIGN_POS: Vector3 = Vector3(-82.72, 3.95, 33.0)  ## centre of the sign (layout position + half height)
const CHASE_Z: float = 62.0  ## player z when the chase shot is taken (race runs towards -z)

var _scene: RaceScene
var _go: bool = false


func run() -> void:
	tree.auto_accept_quit = false
	var tods: PackedStringArray = PackedStringArray(["day", "sunset", "night"])
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--tods="):
			tods = PackedStringArray(a.trim_prefix("--tods=").split(","))
	for tod: String in tods:
		await _one(tod)


func _one(tod: String) -> void:
	var cfg := RaceConfig.new()
	cfg.use_garage_paint = false
	cfg.autopilot = true
	cfg.laps = 2
	cfg.opponent_count = 5
	cfg.track_scene = TRACK
	cfg.car_scene = CAR_SCENE
	cfg.car_spec_path = CAR_SPEC
	cfg.time_of_day = tod
	cfg.rival_mix = true
	_go = false
	_scene = (load(SCENE) as PackedScene).instantiate() as RaceScene
	_scene.config = cfg
	tree.root.add_child(_scene)
	await cap.wait_frames(20)
	_scene.race.race_started.connect(func() -> void: _go = true)
	var waited: float = 0.0
	while not _go and waited < 40.0:
		await cap.wait_seconds(0.1)
		waited += 0.1
	waited = 0.0
	while _scene.player.global_position.z > CHASE_Z and waited < 30.0:
		await cap.wait_frames(2)
		waited += 0.03
	await cap.shot("shato_%s_chase" % tod)
	var cam := Camera3D.new()
	cam.fov = 55.0
	tree.root.add_child(cam)
	_scene.hud.visible = false
	for spec: Array in [["mid", Vector3(-68.0, 2.0, 66.0), 60.0], ["close", Vector3(-72.0, 2.1, 46.0), 55.0]]:
		cam.global_position = spec[1]
		cam.fov = spec[2]
		cam.look_at(SIGN_POS)
		cam.current = true
		await cap.wait_frames(4)
		await cap.shot("shato_%s_%s" % [tod, spec[0]])
	cam.queue_free()
	_scene.queue_free()
	await cap.wait_frames(5)
