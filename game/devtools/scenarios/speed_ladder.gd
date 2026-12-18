extends "res://devtools/capture_scenario.gd"
## The same spot of road at 60, 120 and 200 km/h and at 200 km/h with nitro, one race, HUD off: with nothing but the
## picture a player must be able to put the four in order of speed. The car is put on the straight 2 s before the spot
## and its speed is held there, so lens, height and distance have settled. Shots: ladder_<track>_<tod>_<tag>_<kmh>[_nitro].
## --track=<id> (default bogaz), --tod=day|sunset|night (default day), --tag=<t> (default now), --at=<m along the line>
## (default: the straightest stretch), --speeds=60,120,200, --hud keeps the HUD,
## --rig=name:value,... sets chase camera exports for this run (tries a rig without editing it); repeat for more rigs.

const SCENE: String = "res://race/race_scene.tscn"
const LEAD_S: float = 2.0
const CLEAR_AHEAD_M: float = 60.0
const CLEAR_BEHIND_M: float = 115.0
const WAIT_MAX_S: float = 60.0
const AIM_M: float = 18.0  ## the held car heads for the line this far ahead
const TURN_RATE: float = 8.0  ## 1/s

var _hold_ms: float = 0.0
var _car: ArcadeCar = null
var _track: Track = null
var _nitro: bool = false


func run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var opt: Dictionary = {"track": "bogaz", "tod": "day", "tag": "now", "at": "", "speeds": "60,120,200"}
	var rigs: PackedStringArray = []
	for a: String in args:
		if a.begins_with("--rig="):
			rigs.append(a.trim_prefix("--rig="))
		for k: String in opt:
			if a.begins_with("--%s=" % k):
				opt[k] = a.get_slice("=", 1)
	var cfg := RaceConfig.new()
	cfg.use_garage_paint = false
	cfg.autopilot = true
	cfg.laps = 9
	cfg.opponent_count = 0
	cfg.track_scene = "res://world/istanbul_%s/istanbul_%s.tscn" % [opt["track"], opt["track"]]
	cfg.car_scene = "res://vehicles/noctra_sable/noctra_sable.tscn"
	cfg.car_spec_path = "res://vehicles/specs/noctra_sable.tres"
	cfg.time_of_day = opt["tod"]
	var scene: RaceScene = (load(SCENE) as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	tree.root.add_child(scene)
	tree.auto_accept_quit = false
	var t0: int = Time.get_ticks_msec()
	while (scene.race == null or scene.race.state != RaceManager.State.RACING) and Time.get_ticks_msec() - t0 < int(WAIT_MAX_S * 1000.0):
		await cap.wait_frames(1)
	if scene.race == null or scene.race.state != RaceManager.State.RACING or scene.dev_track_used or scene.dev_car_used:
		cap.fail("speed_ladder: the real race did not start")
		return
	_car = scene.player
	_track = scene.track
	scene.hud.visible = "--hud" in args
	var at: float = float(opt["at"]) if opt["at"] != "" else _straightest(scene.track)
	print("speed_ladder: spot at %.0f m" % at)
	tree.physics_frame.connect(_hold)
	if rigs.is_empty():
		rigs.append("")
	for r: int in rigs.size():
		for pair: String in rigs[r].split(",", false):
			scene.camera.set(pair.get_slice(":", 0), float(pair.get_slice(":", 1)))
		var tag: String = str(opt["tag"]) + ("" if rigs.size() == 1 else str(r))
		var speeds: PackedStringArray = str(opt["speeds"]).split(",", false)
		for i: int in speeds.size() + 1:
			var nitro: bool = i == speeds.size()
			await _pass(scene, at, float(speeds[mini(i, speeds.size() - 1)]), nitro, "ladder_%s_%s_%s" % [opt["track"], opt["tod"], tag])
	tree.physics_frame.disconnect(_hold)


func _pass(scene: RaceScene, at: float, kmh: float, nitro: bool, pre: String) -> void:
	_put_on_line(scene, at - kmh / 3.6 * LEAD_S, kmh, nitro)
	var t0: int = Time.get_ticks_msec()
	while wrapf(scene.track.get_progress(_car.global_position) - at, -scene.track.length * 0.5, scene.track.length * 0.5) < 0.0 and Time.get_ticks_msec() - t0 < 8000:
		await cap.wait_frames(1)
	Engine.time_scale = 0.0
	await cap.wait_frames(3)
	var c: ChaseCamera = scene.camera
	print("speed_ladder: %s %.0f km/h nitro %s fov %.2f height %.2f distance %.2f" % [pre, _car.speed_kmh, _car.nitro_active, c.fov,
		c.global_position.y - _car.global_position.y, Vector2(c.global_position.x - _car.global_position.x, c.global_position.z - _car.global_position.z).length()])
	await cap.shot("%s_%03d%s" % [pre, int(kmh), "_nitro" if nitro else ""])
	Engine.time_scale = 1.0


## Puts the car on the line at s0 and holds it at kmh from there.
func _put_on_line(scene: RaceScene, s0: float, kmh: float, nitro: bool) -> void:
	scene.force_player_nitro(nitro)
	_hold_ms = kmh / 3.6
	var fwd: Vector3 = scene.track.get_tangent_at(s0)
	var y: float = _car.global_position.y - scene.track.get_point_at(scene.track.get_progress(_car.global_position)).y
	_car.reset_to(Transform3D(Basis.looking_at(fwd, Vector3.UP), scene.track.get_point_at(s0) + Vector3.UP * y))
	_nitro = nitro
	_car.linear_velocity = fwd * _hold_ms
	scene.camera.snap()


## Keeps the car at the asked speed on the line, whatever the autopilot does.
func _hold() -> void:
	if _hold_ms <= 0.0:
		return
	_car.nitro_amount = 1.0 if _nitro else 0.0
	var to: Vector3 = _track.get_point_ahead(_track.get_progress(_car.global_position), AIM_M) - _car.global_position
	var dir := Vector3(to.x, 0.0, to.z).normalized()
	_car.linear_velocity = Vector3(dir.x * _hold_ms, _car.linear_velocity.y, dir.z * _hold_ms)
	_car.angular_velocity.y = (-_car.global_basis.z).signed_angle_to(dir, Vector3.UP) * TURN_RATE


## Middle of the stretch that bends least over the approach and the view.
func _straightest(track: Track) -> float:
	var best: float = 0.0
	var best_bend: float = INF
	var s: float = 0.0
	while s < track.length:
		var bend: float = 0.0
		var d: float = -CLEAR_BEHIND_M
		while d <= CLEAR_AHEAD_M:
			bend = maxf(bend, absf(track.get_curvature(s + d)))
			d += 5.0
		if bend < best_bend:
			best_bend = bend
			best = s
		s += 10.0
	return best
