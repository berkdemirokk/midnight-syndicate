extends "res://devtools/capture_scenario.gd"
## Quality frames for Taksim / Istiklal (Beyoglu set of the Belle Epoque kit), the nisantasi_gate cameras on this lap:
## the real race scene (autopilot, 3 rivals), no HUD. A grid chase view,
## then fixed free cameras on the racing line (metres along the line, yaw off the race direction, pitch up) that look at
## the facades: the same cameras before and after a facade change. Shots: taksim_<tod>_<view>[_low].
## Options: --tod=day|sunset|night (default day and night). Run once without and once with --preset=low.

const SCENE: String = "res://race/race_scene.tscn"
const CAR_SCENE: String = "res://vehicles/noctra_sable/noctra_sable.tscn"
const CAR_SPEC: String = "res://vehicles/specs/noctra_sable.tres"
const TRACK: String = "res://world/istanbul_taksim/istanbul_taksim.tscn"
const SETTLE_FRAMES: int = 150
const EYE_M: float = 1.4
## Districts along the 2049 m lap: cumhuriyet s 4-838, harbiye 855-1016, otel 1034-1866, meydan 1889-2035.
const VIEWS: Array[Dictionary] = [
	{"name": "cumhuriyet_run", "s": 300.0, "yaw": 0.0, "pitch": 6.0},
	{"name": "cumhuriyet_facade", "s": 420.0, "yaw": 55.0, "pitch": 14.0},
	{"name": "otel_run", "s": 1250.0, "yaw": 0.0, "pitch": 6.0},
	{"name": "otel_facade", "s": 1400.0, "yaw": -55.0, "pitch": 14.0},
	{"name": "harbiye_run", "s": 880.0, "yaw": 0.0, "pitch": 6.0},
	## telephoto (FOV 24) on facades 50-100 m ahead: the LOD1 band (35-110 m on Low) at a size where its relief can be judged
	{"name": "otel_lod1_tele", "s": 1200.0, "yaw": 6.0, "pitch": 9.0, "fov": 24.0},
	{"name": "cumhuriyet_lod1_tele", "s": 260.0, "yaw": -6.0, "pitch": 9.0, "fov": 24.0},
	## the hero tram (TaksimTram.TRAM_S 650, centre rails): from behind at 25 m and its face from 28 m ahead (LOD0 on Low)
	{"name": "tram_rear", "s": 625.0, "yaw": 4.0, "pitch": 2.0, "fov": 50.0},
	{"name": "tram_face", "s": 678.0, "yaw": 176.0, "pitch": 2.0, "fov": 50.0},
	## the hero tram (taksim_tram.gd, centre rails at s 650): a close 3/4 from the lane beside it
	{"name": "tram_34", "s": 632.0, "yaw": -22.0, "pitch": 4.0, "lat": -3.4},
]


func run() -> void:
	var only: String = ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--tod="):
			only = a.trim_prefix("--tod=")
	tree.auto_accept_quit = false
	for tod: String in (PackedStringArray(["day", "night"]) if only == "" else PackedStringArray([only])):
		await _one(tod)


func _suffix() -> String:
	return "" if Settings.get_preset_id() == "high" else "_" + Settings.get_preset_id()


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
	await cap.wait_seconds(6.0)  # the route warm-up fly-through covers the first frames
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
	]
	for v: Dictionary in VIEWS:
		var p: Vector3 = race.track.get_point_at(float(v["s"]))
		var t: Vector3 = race.track.get_tangent_at(float(v["s"]))
		t.y = 0.0
		var dir: Vector3 = t.normalized().rotated(Vector3.UP, deg_to_rad(float(v["yaw"])))
		var eye: Vector3 = p + Vector3.UP * EYE_M + t.normalized().cross(Vector3.UP) * float(v.get("lat", 0.0))  # lat: metres right of the centre line
		shots.append([str(v["name"]), eye, eye + dir * 40.0 + Vector3.UP * 40.0 * tan(deg_to_rad(float(v["pitch"]))), float(v.get("fov", 62.0))])
	for s: Array in shots:
		var cam := Camera3D.new()
		cam.fov = float(s[3])
		race.add_child(cam)
		cam.global_transform = Transform3D(Basis.looking_at((s[2] as Vector3) - (s[1] as Vector3), Vector3.UP), s[1] as Vector3)
		cam.make_current()
		await cap.wait_frames(6)
		await cap.shot("taksim_%s_%s%s" % [tod, s[0], _suffix()])
		cam.queue_free()
		await cap.wait_frames(2)
	race.queue_free()
	await cap.wait_frames(5)
