extends "res://devtools/capture_scenario.gd"
## Feel FX evidence (lane B, 2026-12-08): the real race scene with the autopilot driving; the scenario only presses the
## player's own keys on top of it (nitro, handbrake, steer), so every effect comes from the game's own systems.
## Shots: paint_front34 (rider camera, daylight paint), cruise (chase, speed cues), nitro and nitro_side (0.35 s after
## ignition), drift (handbrake entry), scrape and scrape_side (steered into the guard rail, 0.1 s after the first hit).
## User args: --tod=day|sunset|night (default day), --car=<id> (default kestrel_strike), --track=<key> (default bogaz).
## Run with -- --phone-profile for the detail the phone gets.

const SCENE: String = "res://race/race_scene.tscn"
const TRACKS: Dictionary = {
	"bogaz": "res://world/istanbul_bogaz/istanbul_bogaz.tscn",
	"galata": "res://world/istanbul_galata/istanbul_galata.tscn",
	"taksim": "res://world/istanbul_taksim/istanbul_taksim.tscn",
}
const SETTLE_FRAMES: int = 30
const WAIT_MAX_S: float = 40.0
const CRUISE_S: float = 9.0
const NITRO_SHOT_S: float = 0.35
const DRIFT_HANDBRAKE_S: float = 0.5
const DRIFT_SHOT_S: float = 1.0
const SCRAPE_MAX_S: float = 3.0
const SCRAPE_STEER: float = -0.35  ## left: the Bogaz sea wall

var _scene: RaceScene
var _go: bool = false
var _hit: bool = false
var _keys: KeyHand


## Presses the player's keys after the autopilot wrote its own (higher physics priority runs later in the frame).
class KeyHand extends Node:
	var input: VehicleInput
	var nitro: bool = false

	func _init() -> void:
		process_physics_priority = 1000

	func _physics_process(_delta: float) -> void:
		if input == null:
			return
		if nitro:
			input.nitro = true


func run() -> void:
	var tod: String = _arg("--tod=", "day")
	var car_id: String = _arg("--car=", "kestrel_strike")
	var cfg := RaceConfig.new()
	cfg.use_garage_paint = false
	cfg.autopilot = true
	cfg.laps = 2
	cfg.opponent_count = 3
	cfg.track_scene = String(TRACKS[_arg("--track=", "bogaz")])
	cfg.car_scene = CarCatalog.scene_path(car_id)
	cfg.car_spec_path = "res://vehicles/specs/%s.tres" % car_id
	cfg.time_of_day = tod
	cfg.rival_mix = true
	_scene = (load(SCENE) as PackedScene).instantiate() as RaceScene
	_scene.config = cfg
	tree.auto_accept_quit = false
	tree.root.add_child(_scene)
	await cap.wait_frames(SETTLE_FRAMES)
	if _scene.dev_track_used or _scene.dev_car_used:
		cap.fail("dev track or dev car in play")
		return
	print("fx_feel: tod=%s car=%s" % [tod, car_id])
	_scene.race.race_started.connect(func() -> void: _go = true)
	_scene.player.hit.connect(func(_i: float, _p: Vector3) -> void: _hit = true)
	_keys = KeyHand.new()
	_keys.input = _scene.player.input
	_scene.add_child(_keys)
	var waited: float = 0.0
	while not _go and waited < WAIT_MAX_S:
		await cap.wait_seconds(0.1)
		waited += 0.1
	if not _go:
		cap.fail("race never started")
		return
	await cap.wait_seconds(CRUISE_S)
	print("fx_feel: cruise %.0f km/h" % _scene.player.speed_kmh)
	await cap.shot("cruise")
	await _rider_shot("paint_front34", Vector3(2.4, 0.7, -3.2), Vector3(0.0, 0.3, 0.0))
	_scene.player.nitro_amount = 1.0
	_keys.nitro = true
	await _drive(1.0, 0.0, false, NITRO_SHOT_S, true)  # the autopilot paused: its own nitro policy cannot cancel the key
	print("fx_feel: nitro active=%s at %.0f km/h" % [_scene.player.nitro_active, _scene.player.speed_kmh])
	await cap.shot("nitro")
	await _rider_shot("nitro_side", Vector3(-1.6, 1.1, 5.5), Vector3(0.0, 0.3, 0.5))
	_keys.nitro = false
	_scene.player_ai.set_physics_process(true)
	await cap.wait_seconds(1.0)
	await cap.wait_seconds(2.0)
	await _drive(1.0, 1.0, true, DRIFT_HANDBRAKE_S)
	await _drive(1.0, 0.8, false, DRIFT_SHOT_S - DRIFT_HANDBRAKE_S)
	print("fx_feel: drift=%s at %.0f km/h" % [_scene.player.is_drifting, _scene.player.speed_kmh])
	_print_smoke()
	await cap.shot("drift")
	await _rider_shot("drift_side", Vector3(-4.8, 1.3, 0.6), Vector3(0.0, 0.4, 2.6))
	_scene.player_ai.set_physics_process(true)
	await cap.wait_seconds(3.0)
	_hit = false
	var t: float = 0.0
	while not _hit and t < SCRAPE_MAX_S:
		await _drive(1.0, SCRAPE_STEER, false, 1.0 / 60.0)
		t += 1.0 / 60.0
	await _drive(1.0, SCRAPE_STEER, false, 6.0 / 60.0)
	print("fx_feel: scrape hit=%s after %.2f s at %.0f km/h" % [_hit, t, _scene.player.speed_kmh])
	await cap.shot("scrape")
	await _rider_shot("scrape_side", Vector3(1.2, 1.4, 4.5), Vector3(-0.6, 0.2, -1.5))
	_scene.player_ai.set_physics_process(true)


## The autopilot pauses and the scenario holds the player's keys for `seconds`.
func _drive(throttle: float, steer: float, handbrake: bool, seconds: float, nitro: bool = false) -> void:
	_scene.player_ai.set_physics_process(false)
	var inp: VehicleInput = _scene.player.input
	var t: float = 0.0
	while t < seconds:
		inp.throttle = throttle
		inp.brake = 0.0
		inp.steer = steer
		inp.handbrake = handbrake
		inp.nitro = nitro
		await cap.wait_frames(1)
		t += 1.0 / 60.0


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


func _print_smoke() -> void:
	var cam: Camera3D = _scene.get_viewport().get_camera_3d()
	var cars: Array = [_scene.player]
	for c: ArcadeCar in _scene.cars:
		if c != _scene.player and cars.size() < 3:
			cars.append(c)
	var space := (_scene.player as Node3D).get_world_3d().direct_space_state
	for car: Node in cars:
		for c: Node in car.get_children():
			if c is CarFx:
				for e: GPUParticles3D in (c as CarFx).smoke._emitters:
					var p: Vector3 = e.global_position
					var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 2.0, p + Vector3.DOWN * 3.0)
					q.exclude = [(car as CollisionObject3D).get_rid()]
					var hit: Dictionary = space.intersect_ray(q)
					var h: float = p.y - (hit.position as Vector3).y if hit else 99.0
					print("fx_feel: smoke car=%s player=%s emitting=%s amount=%d ratio=%.2f layers=%d cam_mask=%d dist=%.1f above_road=%.2f" % [
						car.name, car == _scene.player, e.emitting, e.amount, e.amount_ratio, e.layers,
						cam.cull_mask if cam else -1, cam.global_position.distance_to(p) if cam else -1.0, h])
