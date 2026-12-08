extends "res://devtools/capture_scenario.gd"
## Taksim road read at speed: the real race (autopilot player, 5 mixed rivals), the game's own chase camera, shot while
## the car is moving (no freeze) once the player is on the S-bend (s S_FROM..S_TO on the line) at MIN_KMH or more.
## SHOTS frames STEP_S apart. Shots: taksim_speed_<tod>_<preset>_<n>. If the S-bend is never reached at speed, the run
## fails and prints the top speed seen there.
## Options: --tod=day|sunset|night (default day), --min-kmh=<n> (default 200), --track=taksim|bogaz|maslak (default taksim;
## shots taksim_speed_<track>_...), --s=<from>:<to> (the s window, default the Taksim S-bend).

const SCENE: String = "res://race/race_scene.tscn"
const TRACKS: Dictionary = {"taksim": "res://world/istanbul_taksim/istanbul_taksim.tscn", "bogaz": "res://world/istanbul_bogaz/istanbul_bogaz.tscn", "maslak": "res://world/istanbul_maslak/istanbul_maslak.tscn"}
const CAR_SCENE: String = "res://vehicles/noctra_sable/noctra_sable.tscn"
const CAR_SPEC: String = "res://vehicles/specs/noctra_sable.tres"
const S_FROM: float = 250.0  ## the S-bend (make_config.py S_FROM_M .. + S_WAVE_M)
const S_TO: float = 610.0
const MIN_KMH: float = 200.0
const WAIT_MAX_S: float = 360.0  ## run with --timeout=420
const SHOTS: int = 3
const STEP_S: float = 0.25


func run() -> void:
	var tod: String = "day"
	var min_kmh: float = MIN_KMH
	var track_key: String = "taksim"
	var s_from: float = S_FROM
	var s_to: float = S_TO
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--track="):
			track_key = a.trim_prefix("--track=")
		elif a.begins_with("--s="):
			s_from = float(a.trim_prefix("--s=").get_slice(":", 0))
			s_to = float(a.trim_prefix("--s=").get_slice(":", 1))
		if a.begins_with("--tod="):
			tod = a.trim_prefix("--tod=")
		elif a.begins_with("--min-kmh="):
			min_kmh = float(a.trim_prefix("--min-kmh="))
	var cfg := RaceConfig.new()
	cfg.use_garage_paint = false
	cfg.autopilot = true
	cfg.laps = 3
	cfg.opponent_count = 5
	cfg.rival_mix = true
	cfg.track_scene = TRACKS[track_key]
	cfg.time_of_day = tod
	cfg.car_scene = CAR_SCENE
	cfg.car_spec_path = CAR_SPEC
	var scene: RaceScene = (load(SCENE) as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	tree.root.add_child(scene)
	tree.auto_accept_quit = false
	await cap.wait_frames(20)
	if scene.dev_track_used or scene.dev_car_used:
		cap.fail("dev track or dev car in use: not the real race")
		return
	var t0: int = Time.get_ticks_msec()
	var top_in_bend: float = 0.0
	var s: float = -1.0
	var next_log: float = 10.0
	while (Time.get_ticks_msec() - t0) / 1000.0 < WAIT_MAX_S:
		await cap.wait_frames(1)
		if scene.race == null or scene.race.state != RaceManager.State.RACING:
			continue
		s = scene.track.get_progress(scene.player.global_position, s)
		if (Time.get_ticks_msec() - t0) / 1000.0 > next_log:
			next_log += 10.0
			print("taksim_speed: s %.0f m, %.0f km/h, top in the window %.0f" % [s, scene.player.speed_kmh, top_in_bend])
		if s >= s_from and s <= s_to:
			top_in_bend = maxf(top_in_bend, scene.player.speed_kmh)
			if scene.player.speed_kmh >= min_kmh:
				break
	if top_in_bend < min_kmh:
		cap.fail("taksim_speed: never %.0f km/h on s %.0f-%.0f (top there %.0f)" % [min_kmh, s_from, s_to, top_in_bend])
		return
	var pre: String = ("taksim_speed_%s_%s" % [tod, Settings.get_preset_id()]) if track_key == "taksim" else ("taksim_speed_%s_%s_%s" % [track_key, tod, Settings.get_preset_id()])
	for i: int in SHOTS:
		s = scene.track.get_progress(scene.player.global_position, s)
		print("taksim_speed: shot %d s %.0f m, %.1f km/h, fov %.1f deg" % [i, s, scene.player.speed_kmh, scene.camera.fov])
		await cap.shot("%s_%d" % [pre, i])
		await cap.wait_seconds(STEP_S)
