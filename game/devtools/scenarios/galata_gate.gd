extends "res://devtools/capture_scenario.gd"
## Quality gate frames for the Karakoy - Galata track: the real race scene (autopilot, 3 rivals), no HUD, at day,
## sunset and night: grid (low chase view on the quay), street (eye level along the land side), and for every view in
## VIEWS a free camera on the racing line (metres along the line, yaw off the race direction, pitch up), then one
## gameplay frame 3 s after GO with the HUD. Shots: galata_<tod>_<view>.png. Option: --tod=day|sunset|night.

const SCENE: String = "res://race/race_scene.tscn"
const CAR_SCENE: String = "res://vehicles/kestrel_vanta/kestrel_vanta.tscn"
const CAR_SPEC: String = "res://vehicles/specs/kestrel_vanta.tres"
const TRACK: String = "res://world/istanbul_galata/istanbul_galata.tscn"
const SETTLE_FRAMES: int = 40
const EYE_M: float = 1.4
const VIEWS: Array[Dictionary] = [
	{"name": "bend", "s": 84.0, "yaw": 0.0, "pitch": 1.0},
	{"name": "return_bend", "s": 1410.0, "yaw": 0.0, "pitch": 1.0},
	{"name": "quay", "s": 330.0, "yaw": 0.0, "pitch": 4.0},
	{"name": "bank_street", "s": 640.0, "yaw": 0.0, "pitch": 6.0},
	{"name": "market_arcade", "s": 100.0, "yaw": -57.0, "pitch": 6.0},
	{"name": "bank_gallery", "s": 880.0, "yaw": -44.0, "pitch": 8.0},
	{"name": "bank_passage", "s": 888.0, "yaw": 46.0, "pitch": 8.0},
	{"name": "tower_approach", "s": 960.0, "yaw": 0.0, "pitch": 12.0},
	{"name": "tower_square", "s": 1045.0, "yaw": -62.0, "pitch": 24.0},
	{"name": "square_floor", "s": 1080.0, "yaw": -90.0, "pitch": 2.0},
	{"name": "cobble_bends", "s": 1290.0, "yaw": 0.0, "pitch": 6.0},
	{"name": "market_return", "s": 1445.0, "yaw": 0.0, "pitch": 6.0},
]


func run() -> void:
	var only: String = ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--tod="):
			only = a.trim_prefix("--tod=")
	tree.auto_accept_quit = false
	for tod: String in (PackedStringArray(["day", "sunset", "night"]) if only == "" else PackedStringArray([only])):
		await _one(tod)


## "_low" for a run with --preset=low, so the Low frames sit beside the High ones.
func _suffix() -> String:
	return "_low" if "--preset=low" in OS.get_cmdline_user_args() else ""


func _one(tod: String) -> void:
	var cfg := RaceConfig.new()
	cfg.use_garage_paint = false
	cfg.autopilot = true
	cfg.laps = 2
	cfg.opponent_count = 3
	cfg.rival_mix = true
	cfg.track_scene = TRACK
	cfg.car_scene = CAR_SCENE
	cfg.car_spec_path = CAR_SPEC
	cfg.time_of_day = tod
	var race: RaceScene = (load(SCENE) as PackedScene).instantiate() as RaceScene
	race.config = cfg
	tree.root.add_child(race)
	await cap.wait_frames(SETTLE_FRAMES)
	# The pre-race warm-up flies the route behind a black card (RaceWarmup): the night grid and street shots came out
	# blank while it ran. Wait until it has gone (as barcelona_tracks and race_bogaz), then 0.4 s more.
	var warm_s: float = 0.0
	while race.get_node_or_null("RaceWarmup") != null and warm_s < RaceWarmup.guard_s + 4.0:
		await cap.wait_seconds(0.1)
		warm_s += 0.1
	await cap.wait_seconds(0.4)
	if race.dev_track_used or race.dev_car_used or race.track == null or race.player == null:
		cap.fail("%s: dev track or car used, or no track" % tod)
		race.queue_free()
		return
	var car: Node3D = race.player
	var fwd: Vector3 = -car.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var right: Vector3 = fwd.cross(Vector3.UP)
	var at: Vector3 = car.global_position
	race.hud.visible = false
	var shots: Array = [
		["grid", at - fwd * 5.2 - right * 0.6 + Vector3.UP * 0.75, at + fwd * 30.0 + Vector3.UP * 3.5, 62.0],
		["street", at + fwd * 8.0 + right * 1.0 + Vector3.UP * 0.9, at + fwd * 60.0 + right * 9.0 + Vector3.UP * 5.0, 60.0],
	]
	for v: Dictionary in VIEWS:
		var p: Vector3 = race.track.get_point_at(float(v["s"]))
		var t: Vector3 = race.track.get_tangent_at(float(v["s"]))
		t.y = 0.0
		var dir: Vector3 = t.normalized().rotated(Vector3.UP, deg_to_rad(float(v["yaw"])))
		var eye: Vector3 = p + Vector3.UP * EYE_M
		shots.append([str(v["name"]), eye, eye + dir * 40.0 + Vector3.UP * 40.0 * tan(deg_to_rad(float(v["pitch"]))), 62.0])
	for s: Array in shots:
		var cam := Camera3D.new()
		cam.fov = float(s[3])
		race.add_child(cam)
		cam.global_transform = Transform3D(Basis.looking_at((s[2] as Vector3) - (s[1] as Vector3), Vector3.UP), s[1] as Vector3)
		cam.make_current()
		await cap.wait_frames(6)
		await cap.shot("galata_%s_%s%s" % [tod, s[0], _suffix()])
		cam.queue_free()
		await cap.wait_frames(2)
	race.hud.visible = true
	var waited: float = 0.0
	while race.race.state != RaceManager.State.RACING and waited < 20.0:
		await cap.wait_seconds(0.1)
		waited += 0.1
	await cap.wait_seconds(3.0)
	await cap.shot("galata_%s_gameplay%s" % [tod, _suffix()])
	race.queue_free()
	await cap.wait_frames(5)
