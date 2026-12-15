extends "res://devtools/capture_scenario.gd"
## The first minute a new player sees, as the game plays it: the career event (default ortakoy_night) from the grid
## through the countdown, GO, the lap and the finish to the results, on a phone-shaped window with the touch controls up.
## Args: --event=<id>, --tag=<text>, --size=WxH (default 1704x786, 19.5:9), --at=<s,s,...> race seconds to shoot
## (default 0.4,2,5,12,20,30,40), --nofinish (stop after the last one).

const SCENE: String = "res://race/race_scene.tscn"
const TOUCH: String = "res://vehicles/touch/touch_controls.tscn"
const WAIT_MAX_S: float = 180.0
const PROFILE: String = "user://capture_first_minute.json"  ## a throwaway newcomer profile, never the PC's own save


func run() -> void:
	var event_id: String = "ortakoy_night"
	var tag: String = "now"
	var size := Vector2i(1704, 786)
	var at: PackedFloat64Array = [0.4, 2.0, 5.0, 12.0, 20.0, 30.0, 40.0]
	var finish: bool = not OS.get_cmdline_user_args().has("--nofinish")
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--event="):
			event_id = a.trim_prefix("--event=")
		elif a.begins_with("--tag="):
			tag = a.trim_prefix("--tag=")
		elif a.begins_with("--size="):
			var p: PackedStringArray = a.trim_prefix("--size=").split("x")
			size = Vector2i(int(p[0]), int(p[1]))
		elif a.begins_with("--at="):
			at = a.trim_prefix("--at=").split_floats(",")
	var cfg: RaceConfig = EventCatalog.config_for(event_id)
	if cfg == null:
		cap.fail("first_minute: unknown event %s" % event_id)
		return
	cfg.autopilot = true
	cfg.use_garage_paint = false
	# Not RaceConfig.tutorial (it records nothing, so a win showed no cash, reputation or stars): the result is recorded
	# in a fresh throwaway profile, so the results show what a newcomer is really paid.
	_drop_profile()
	GameState.open_profile(PROFILE)
	GameState.reset_profile()
	MSTheme.set_phone(true)
	cap.set_size(size.x, size.y)
	await cap.wait_frames(3)
	var scene: RaceScene = (load(SCENE) as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	tree.root.add_child(scene)
	tree.auto_accept_quit = false
	var t0: int = Time.get_ticks_msec()
	while (scene.race == null or scene.hud == null or scene.player == null) and _waiting(t0):
		await cap.wait_frames(1)
	var touch: TouchControls = (load(TOUCH) as PackedScene).instantiate() as TouchControls
	touch.force_visible = true  # the autopilot race has no touch layer
	scene.hud.add_child(touch)
	var coach: Node = scene.get("_coach")
	if is_instance_valid(coach):
		coach.queue_free()
	var pre: String = "first_%s_%s" % [event_id, tag]
	var lamps: int = -1
	while scene.race.state != RaceManager.State.RACING and _waiting(t0):  # one frame in the middle of each countdown second
		if scene.race.state == RaceManager.State.COUNTDOWN and scene.camera.intro_active():
			var step: int = int(scene.camera.intro_progress() * 3.0)
			if step != lamps and fposmod(scene.camera.intro_progress() * 3.0, 1.0) > 0.45:
				lamps = step
				await _shot(scene, "%s_grid%d" % [pre, step])
		await cap.wait_frames(1)
	var i: int = 0
	while i < at.size() and scene.race.state == RaceManager.State.RACING and _waiting(t0):
		if scene.race.race_time >= at[i]:
			await _shot(scene, "%s_%04.1fs" % [pre, at[i]])
			i += 1
		await cap.wait_frames(1)
	if not finish:
		_drop_profile()
		return
	while not scene.race.player_finished() and _waiting(t0):
		await cap.wait_frames(1)
	for k: int in 6:  # the finish banner, the reward sequence over the orbit, then the board
		await cap.wait_seconds(0.6 if k == 0 else 1.4)
		await _shot(scene, "%s_end%d" % [pre, k])
	_drop_profile()


func _drop_profile() -> void:
	for p: String in [PROFILE, PROFILE + ".bak", PROFILE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _waiting(t0: int) -> bool:
	return Time.get_ticks_msec() - t0 < int(WAIT_MAX_S * 1000.0)


func _shot(scene: RaceScene, shot_name: String) -> void:
	Engine.time_scale = 0.0
	await cap.wait_frames(3)
	print("first_minute: %s at %.0f km/h, place %d, fov %.1f" % [shot_name, scene.player.speed_kmh, scene.race.get_position(scene.player), scene.camera.fov])
	await cap.shot(shot_name)
	Engine.time_scale = 1.0
