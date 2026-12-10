extends "res://devtools/capture_scenario.gd"
## Lane B night car look, before/after: the real race scene at night with 3 rivals and the autopilot player.
## Shots: grid_front (fixed camera ahead of the player's nose: head lamps, lens halos, beams, paint mirroring the
## district street), chase_10s (the game camera 10 s after GO), brake_front34 and brake_rear34 (the player brakes hard
## from speed for 1.6 s, input only, then cameras riding beside the car: hot discs through the rims, tail glow).
## --before: CarVisual.living_parts off (no disc glow, no lamp glow). The district panorama is a file: move it aside
## for the before run. User args: --track=<key> (default bogaz), --car=<id> (default kestrel_strike), --no-underglow, --chase-only.

const SCENE: String = "res://race/race_scene.tscn"
const TRACKS: Dictionary = {
	"bogaz": "res://world/istanbul_bogaz/istanbul_bogaz.tscn",
	"galata": "res://world/istanbul_galata/istanbul_galata.tscn",
	"taksim": "res://world/istanbul_taksim/istanbul_taksim.tscn",
	"maslak": "res://world/istanbul_maslak/istanbul_maslak.tscn",
	"nisantasi": "res://world/istanbul_nisantasi/istanbul_nisantasi.tscn",
}
const SETTLE_FRAMES: int = 30
const CHASE_SHOT_S: float = 10.0
const BRAKE_S: float = 1.6
const WAIT_MAX_S: float = 30.0
const GRID_SHOT_DELAY_S: float = 0.4

var _scene: RaceScene
var _go: bool = false


func run() -> void:
	var before: bool = "--before" in OS.get_cmdline_user_args()
	CarVisual.living_parts = not before
	var car_id: String = _arg("--car=", "kestrel_strike")
	var cfg := RaceConfig.new()
	cfg.use_garage_paint = false
	cfg.autopilot = true
	cfg.laps = 2
	cfg.opponent_count = 3
	cfg.track_scene = String(TRACKS[_arg("--track=", "bogaz")])
	cfg.car_scene = CarCatalog.scene_path(car_id)
	cfg.car_spec_path = "res://vehicles/specs/%s.tres" % car_id
	cfg.time_of_day = "night"
	cfg.rival_mix = true
	_scene = (load(SCENE) as PackedScene).instantiate() as RaceScene
	_scene.config = cfg
	tree.auto_accept_quit = false
	tree.root.add_child(_scene)
	await cap.wait_frames(SETTLE_FRAMES)
	if _scene.dev_track_used or _scene.dev_car_used:
		cap.fail("dev track or dev car in play")
		return
	print("race_night_living: before=%s car=%s track=%s" % [before, car_id, cfg.track_scene])
	if "--no-underglow" in OS.get_cmdline_user_args():  # A/B: is a colour on the body the Underglow light?
		for u: Node in _scene.find_children("*", "Underglow", true, false):
			(u as Node3D).visible = false
		print("race_night_living: underglow hidden")
	_scene.race.race_started.connect(func() -> void: _go = true)
	while _scene.get_node_or_null("RaceWarmup") != null and not _go:  # the pre-race warm-up draws behind a black card
		await cap.wait_frames(5)
	await cap.wait_seconds(GRID_SHOT_DELAY_S)  # warm-up done, still on the grid inside the countdown
	await _rider_shot("grid_front", Vector3(0.9, 0.75, -6.5), Vector3(0.0, 0.45, -1.0))
	var waited: float = 0.0
	while not _go and waited < WAIT_MAX_S:
		await cap.wait_seconds(0.1)
		waited += 0.1
	if not _go:
		cap.fail("race never started")
		return
	await cap.wait_seconds(CHASE_SHOT_S)
	await cap.shot("chase_10s")
	if "--chase-only" in OS.get_cmdline_user_args():
		return
	var inp: VehicleInput = _scene.player.input
	_scene.player_ai.set_physics_process(false)
	print("race_night_living: braking from %.0f km/h" % _scene.player.speed_kmh)
	var t: float = 0.0
	while t < BRAKE_S:
		inp.throttle = 0.0
		inp.brake = 1.0
		inp.steer = 0.0
		await cap.wait_frames(1)
		t += 1.0 / 60.0
	var cv: CarVisual = _scene.player.get_node(CarFactory.CAR_VISUAL_NAME) as CarVisual
	print("race_night_living: disc heat %.2f at %.0f km/h" % [cv.disc_heat(), _scene.player.speed_kmh])
	await _rider_shot("brake_front34", Vector3(2.6, 0.55, -2.4), Vector3(0.0, 0.35, -0.6))
	await _rider_shot("brake_rear34", Vector3(-2.4, 0.9, 4.6), Vector3(0.0, 0.5, 0.8))
	inp.clear()
	_scene.player_ai.set_physics_process(true)


## A camera riding with the player (car space: x right, -z forward), looking at a car-space point.
func _rider_shot(name: String, offset: Vector3, look: Vector3) -> void:
	var cam := Camera3D.new()
	cam.fov = 50.0
	_scene.player.add_child(cam)
	cam.position = offset
	cam.look_at(_scene.player.to_global(look))
	cam.current = true
	await cap.wait_frames(2)
	await cap.shot(name)
	cam.queue_free()
	_scene.camera.make_current()


func _arg(prefix: String, fallback: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.trim_prefix(prefix)
	return fallback
