extends "res://devtools/capture_scenario.gd"
## Hero car realism (concept parity plan phase 6): the player car on the Taksim grid at night in the rain, seen like the
## Istiklal concept (docs/art/refs_local/districts/03_Taksim_Istiklal.png, the silver coupe at the left): a low rear 3/4,
## a front 3/4, a deck close-up for the beads, and the race chase camera. --car=<catalog id> (default kestrel_strike).
## Shots: rain_chase, rain_rear34, rain_front34, rain_deck.

const SCENE: String = "res://race/race_scene.tscn"
const TRACK: String = "res://world/istanbul_taksim/istanbul_taksim.tscn"
const SILVER: Color = Color("#B9BEC6")

var _scene: RaceScene


func run() -> void:
	var id: String = "kestrel_strike"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--car="):
			id = a.trim_prefix("--car=")
	var cfg := RaceConfig.new()
	cfg.use_garage_paint = false
	cfg.player_paint = SILVER
	cfg.autopilot = true
	cfg.laps = 1
	cfg.opponent_count = 1
	cfg.time_of_day = "night"
	cfg.weather = "wet"
	cfg.track_scene = TRACK
	cfg.car_scene = CarCatalog.scene_path(id)
	cfg.car_spec_path = "res://vehicles/specs/%s.tres" % id
	_scene = (load(SCENE) as PackedScene).instantiate() as RaceScene
	_scene.config = cfg
	tree.root.add_child(_scene)
	await cap.wait_frames(30)
	if _scene.dev_car_used or _scene.dev_track_used:
		cap.fail("not the real race with %s on Taksim" % id)
		return
	await cap.wait_seconds(4.0)  # the intro fade
	await cap.shot("rain_chase")
	for n: Node in _scene.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false  # the concept has no HUD
	var car: Node3D = _scene.player
	# a slow renderer (lavapipe) reaches GO before the close views: the car drove out of them. Hold it where it stands.
	car.process_mode = Node.PROCESS_MODE_DISABLED
	var b: Basis = car.global_transform.basis
	var o: Vector3 = car.global_position
	var fwd: Vector3 = -b.z  # ArcadeCar drives along -Z
	var side: Vector3 = b.x
	var cam := Camera3D.new()
	cam.fov = 42.0
	tree.root.add_child(cam)
	var views: Array = [
		["rain_rear34", o - fwd * 5.2 - side * 2.6 + Vector3.UP * 0.75, o + fwd * 0.6 + Vector3.UP * 0.55],
		["rain_front34", o + fwd * 5.0 + side * 2.8 + Vector3.UP * 0.9, o + Vector3.UP * 0.5],
		["rain_deck", o - fwd * 2.6 - side * 1.2 + Vector3.UP * 1.45, o - fwd * 1.2 + Vector3.UP * 0.9],
	]
	for v: Array in views:
		cam.global_position = v[1]
		cam.look_at(v[2], Vector3.UP)
		cam.make_current()
		await cap.wait_frames(6)
		await cap.shot(v[0])
	CarMaterials.set_brake_lights(car, true)  # night tail glow while braking
	cam.global_position = views[0][1]
	cam.look_at(views[0][2], Vector3.UP)
	await cap.wait_frames(6)
	await cap.shot("rain_rear34_brake")
	CarMaterials.set_brake_lights(car, false)
	cam.queue_free()
