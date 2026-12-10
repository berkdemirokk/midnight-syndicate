extends "res://devtools/capture_scenario.gd"
## Speed FOV frame pair on Bogaz: the real race (autopilot player, 5 mixed rivals, night), held until the player passes
## MIN_KMH, then the sim is frozen (Engine.time_scale = 0) and the same frame is shot twice:
##   bogaz_<preset>_fov_on   the game's chase lens at that speed (speed FOV, any nitro kick)
##   bogaz_<preset>_fov_off  the chase camera stopped and its lens set back to the rest FOV (fov_rest): no speed FOV
## Everything else (camera position, look point, car, rivals) is the same pixel for pixel, so the pair isolates the lens.
## Optional: --tod=day|sunset|night (default night), --min-kmh=<n> (default 200), --nitro (wait for a nitro burn too;
## shots get _nitro), --camera-style=steady|dynamic and --bloom=normal|soft (shots get _<style>_<bloom> when given),
## --track=<id> (istanbul_<id>, default bogaz; shots named <id>_...), --more=<n> (n more moving shots 3 s apart after the pair: _run1..n).

const SCENE: String = "res://race/race_scene.tscn"
const TRACK: String = "res://world/istanbul_bogaz/istanbul_bogaz.tscn"
const CAR_SCENE: String = "res://vehicles/noctra_sable/noctra_sable.tscn"
const CAR_SPEC: String = "res://vehicles/specs/noctra_sable.tres"
const OPPONENTS: int = 5
const MIN_KMH: float = 200.0
const WAIT_MAX_S: float = 150.0
const SETTLE_FRAMES: int = 5


func run() -> void:
	var tod: String = "night"
	var min_kmh: float = MIN_KMH
	var tag: String = ""  ## camera style / bloom suffix of the shot names
	var track_id: String = "bogaz"
	var more: int = 0
	var want_nitro: bool = "--nitro" in OS.get_cmdline_user_args()
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--tod="):
			tod = a.trim_prefix("--tod=")
		elif a.begins_with("--track="):
			track_id = a.trim_prefix("--track=")
		elif a.begins_with("--more="):
			more = int(a.trim_prefix("--more="))
		elif a.begins_with("--min-kmh="):
			min_kmh = float(a.trim_prefix("--min-kmh="))
		elif a.begins_with("--camera-style="):
			Settings.camera_style = a.trim_prefix("--camera-style=")
			tag += "_" + Settings.camera_style
		elif a.begins_with("--bloom="):
			Settings.bloom = a.trim_prefix("--bloom=")
			tag += "_bloom_" + Settings.bloom
	var cfg := RaceConfig.new()
	cfg.use_garage_paint = false
	cfg.autopilot = true
	cfg.laps = 2
	cfg.opponent_count = OPPONENTS
	cfg.rival_mix = true
	cfg.track_scene = TRACK if track_id == "bogaz" else "res://world/istanbul_%s/istanbul_%s.tscn" % [track_id, track_id]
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
	while (scene.race == null or scene.race.state != RaceManager.State.RACING or scene.player.speed_kmh < min_kmh or (want_nitro and not scene.player.nitro_active)) \
			and (Time.get_ticks_msec() - t0) / 1000.0 < WAIT_MAX_S:
		await cap.wait_frames(1)
	if scene.player.speed_kmh < min_kmh or (want_nitro and not scene.player.nitro_active):
		cap.fail("speed_fov: the player never reached %.0f km/h (top %.0f)" % [min_kmh, scene.player.speed_kmh])
		return
	if want_nitro:
		await cap.wait_seconds(0.5)  # let the camera's nitro push-back and FOV kick ease in (attack about 0.25 s)
	Engine.time_scale = 0.0
	await cap.wait_frames(SETTLE_FRAMES)
	var c: ChaseCamera = scene.camera
	var pre: String = "%s_%s_%s%s%s" % [track_id, tod, Settings.get_preset_id(), "_nitro" if want_nitro else "", tag]
	var on_deg: float = c.fov
	print("speed_fov: %.1f km/h, race time %.2f s, nitro %s, place %d, fov_on %.2f deg" % [
		scene.player.speed_kmh, scene.race.race_time, str(scene.player.nitro_active), scene.race.get_position(scene.player), on_deg])
	await cap.shot(pre + "_fov_on")
	c.set_process(false)
	c.set_physics_process(false)
	c.fov = c._screen_fov(c.fov_rest)
	print("speed_fov: fov_off %.2f deg (rest lens %.1f), gain %.2f deg" % [c.fov, c.fov_rest, on_deg - c.fov])
	await cap.wait_frames(SETTLE_FRAMES)
	await cap.shot(pre + "_fov_off")
	Engine.time_scale = 1.0
	c.set_process(true)
	c.set_physics_process(true)
	for i: int in more:
		await cap.wait_seconds(3.0)
		print("speed_fov: run%d %.1f km/h" % [i + 1, scene.player.speed_kmh])
		await cap.shot(pre + "_run%d" % (i + 1))
