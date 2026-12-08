extends "res://devtools/capture_scenario.gd"
## The guided first race: the "How to play" race (SettingsMenu.how_to_play_config, autopilot) with the three coach prompts
## shot in the real race, then the results screen with the first-race bonus line. RaceConfig.tutorial keeps the save
## untouched (no record, no flag). Shots: coach_<lang>_1_drift, _2_nitro, _3_junction (armed by a real tight turn ahead),
## _4_results_bonus. --lang=tr|en (default tr).

const Mock = preload("res://devtools/scenarios/ui_results_mock.gd")
const SCENE: String = "res://race/race_scene.tscn"
const WAIT_MAX_S: float = 90.0
const SETTLE_FRAMES: int = 10
const COUNT_FRAMES: int = 90


func run() -> void:
	var lang: String = "tr"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--lang="):
			lang = a.trim_prefix("--lang=")
	Settings.set_language(lang)
	var cfg: RaceConfig = SettingsMenu.how_to_play_config()
	cfg.autopilot = true
	cfg.use_garage_paint = false
	var scene: RaceScene = (load(SCENE) as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	tree.root.add_child(scene)
	tree.auto_accept_quit = false
	await cap.wait_frames(20)
	if scene.dev_track_used or scene.dev_car_used:
		cap.fail("dev track or dev car in use: not the real race")
		return
	var coach: OnboardingHints = scene.get("_coach") as OnboardingHints
	if coach == null:
		cap.fail("coach_prompts: no coach in the How to play race")
		return
	var pre: String = "coach_%s" % lang
	# The autopilot fires nitro and slides on its own schedule, so the coach is stepped here, not by the car's actions;
	# only the junction prompt arms itself, from the real track ahead (OnboardingHints.corner_ahead).
	coach.set_process(false)
	var t0: int = Time.get_ticks_msec()
	while (scene.race.state != RaceManager.State.RACING or scene.race.race_time < OnboardingHints.FIRST_DELAY_S) 			and Time.get_ticks_msec() - t0 < int(WAIT_MAX_S * 1000.0):
		await cap.wait_frames(1)
	for step: int in OnboardingHints.STEP_COUNT:
		coach._index = step
		coach._show()
		t0 = Time.get_ticks_msec()
		while not coach._panel.visible and Time.get_ticks_msec() - t0 < int(WAIT_MAX_S * 1000.0):
			coach._tick_junction()
			await cap.wait_frames(1)
		if not coach._panel.visible:
			cap.fail("coach_prompts: step %d prompt never showed" % step)
			return
		await cap.wait_frames(SETTLE_FRAMES)
		print("coach_prompts: step %d at %.1f km/h, race time %.1f s, junction at %.0f m" % [
			step, scene.player.speed_kmh, scene.race.race_time, coach.junction_offset()])
		await cap.shot("%s_%d_%s" % [pre, step + 1, ["drift", "nitro", "junction"][step]])
	coach._finish()
	var results: Array[Dictionary] = []
	for i: int in Mock.NAMES.size():
		results.append({"name": Mock.NAMES[i], "position": i + 1, "total_time": Mock.BASE_TIME_S + float(i) * Mock.GAP_STEP_S,
			"best_lap": Mock.BEST_BASE_S + float(i) * Mock.BEST_STEP_S, "paint": Mock.PAINTS[i], "is_player": i + 1 == Mock.PLAYER_POS})
	# The rewards a first finish returns (GameState.record_result), shown without writing the save.
	scene.results_screen.show_results(results, {"cash": 13200, "rep": 150, "stars": 2, "new_best": true,
		"first_bonus": GameState.FIRST_RACE_BONUS, "first_car": CarCatalog.STARTER})
	scene.results_screen.visible = true
	scene._set_results_up(true)  # as a real finish: race HUD hidden behind the panel
	await cap.wait_frames(COUNT_FRAMES)
	await cap.shot("%s_4_results_bonus" % pre)
