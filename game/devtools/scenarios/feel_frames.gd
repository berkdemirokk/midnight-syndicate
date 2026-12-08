extends "res://devtools/capture_scenario.gd"
## Feel-first evidence: a career event as the player gets it (EventCatalog config, its time of day; autopilot drives),
## shot at 3 s and 10 s of race time and 0.6 s into a nitro burn, with the player's speed printed every second
## (FEEL_SPEED t=<s> kmh=<n>) from GO to 12 s. --event=<id> (default ortakoy_night), --tag=<before|after>.

const SCENE: String = "res://race/race_scene.tscn"
const SHOTS_S: Array[float] = [3.0, 10.0]
const LOG_TO_S: float = 12.0
const NITRO_FROM_KMH: float = 140.0  ## capture only: the autopilot's nitro gate opens above this (RaceConfig.force_nitro_above_kmh)
const NITRO_HOLD_S: float = 0.6
const OPEN_AHEAD_M: float = 150.0
const WAIT_MAX_S: float = 90.0
const CAR_GROUND_Y_M: float = -0.55  ## ground below the body box centre (car origin) at rest
const CAR_VIS_H_M: float = 1.2  ## ground to roof and wing


func run() -> void:
	var event_id: String = "ortakoy_night"
	var tag: String = "now"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--event="):
			event_id = a.trim_prefix("--event=")
		elif a.begins_with("--tag="):
			tag = a.trim_prefix("--tag=")
	var cfg: RaceConfig = EventCatalog.config_for(event_id)
	if cfg == null:
		cap.fail("feel_frames: unknown event %s" % event_id)
		return
	cfg.autopilot = true
	cfg.use_garage_paint = false
	cfg.tutorial = true  # no record, no coach save writes: the capture never touches the profile
	var scene: RaceScene = (load(SCENE) as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	tree.root.add_child(scene)
	tree.auto_accept_quit = false
	await cap.wait_frames(20)
	if scene.dev_track_used or scene.dev_car_used:
		cap.fail("dev track or dev car in use: not the real race")
		return
	var coach: Node = scene.get("_coach")
	if is_instance_valid(coach):
		coach.queue_free()  # the How to play coach is not part of these frames
	var t0: int = Time.get_ticks_msec()
	while scene.race.state != RaceManager.State.RACING and Time.get_ticks_msec() - t0 < int(WAIT_MAX_S * 1000.0):
		await cap.wait_frames(1)
	var pre: String = "feel_%s_%s_%s" % [event_id, Settings.get_preset_id(), tag]
	var next_log: float = 0.0
	var shot_i: int = 0
	while scene.race.race_time < LOG_TO_S:
		var t: float = scene.race.race_time
		if t >= next_log:
			print("FEEL_SPEED t=%.0f kmh=%.1f fov=%.2f" % [next_log, scene.player.speed_kmh, scene.camera.fov])
			next_log += 1.0
		if shot_i < SHOTS_S.size() and t >= SHOTS_S[shot_i]:
			Engine.time_scale = 0.0
			await cap.wait_frames(3)
			print("feel_frames: %.0f s shot at %.1f km/h, fov %.2f deg, car %.1f %% of the frame height" % [SHOTS_S[shot_i], scene.player.speed_kmh, scene.camera.fov, 100.0 * car_height_share(scene)])
			await cap.shot("%s_%02ds" % [pre, int(SHOTS_S[shot_i])])
			Engine.time_scale = 1.0
			shot_i += 1
		await cap.wait_frames(1)
	# The nitro moment on an open straight: once the road 150 m ahead is no slower than the car (and it is past
	# NITRO_FROM_KMH), nitro is forced on for the shot (the autopilot's own gate fires it on its own schedule).
	t0 = Time.get_ticks_msec()
	var s_hint: float = -1.0
	var open: bool = false
	while not open and Time.get_ticks_msec() - t0 < int(WAIT_MAX_S * 1000.0):
		s_hint = scene.track.get_progress(scene.player.global_position, s_hint)
		open = scene.player.speed_kmh >= NITRO_FROM_KMH 				and scene.track.get_target_speed(fposmod(s_hint + OPEN_AHEAD_M, scene.track.length)) * 3.6 >= scene.player.speed_kmh
		await cap.wait_frames(1)
	if not open:
		cap.fail("feel_frames: no open straight for the nitro moment")
		return
	scene.force_player_nitro(true)
	var v0: float = scene.player.speed_kmh
	await cap.wait_seconds(NITRO_HOLD_S)
	Engine.time_scale = 0.0
	await cap.wait_frames(3)
	print("feel_frames: nitro shot at %.1f km/h (%.1f at ignition), fov %.2f deg, car %.1f %% of the frame height, nitro %s" % [scene.player.speed_kmh, v0, scene.camera.fov, 100.0 * car_height_share(scene), str(scene.player.nitro_active)])
	await cap.shot("%s_nitro" % pre)
	Engine.time_scale = 1.0


## Height of the player car on screen over the frame height: a box of the spec's body footprint (x, z) and CAR_VIS_H_M
## of height from the ground (roof and wing included), in the car's frame, projected through the race camera. The car's
## own meshes are not used: FX cards and light cones among them reach the camera plane.
static func car_height_share(scene: RaceScene) -> float:
	var sz: Vector3 = scene.player.spec.body_size
	var local := AABB(Vector3(-sz.x * 0.5, CAR_GROUND_Y_M, -sz.z * 0.5), Vector3(sz.x, CAR_VIS_H_M, sz.z))
	var xf: Transform3D = scene.player.global_transform
	var top: float = INF
	var bot: float = -INF
	for i: int in 8:
		var y: float = scene.camera.unproject_position(xf * local.get_endpoint(i)).y
		top = minf(top, y)
		bot = maxf(bot, y)
	return (bot - top) / scene.get_viewport().get_visible_rect().size.y
