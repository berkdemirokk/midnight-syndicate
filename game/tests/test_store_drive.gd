extends "res://tests/test_case.gd"


func test_locked_loaner_does_not_touch_the_profile() -> void:
	check(RaceConfig.store_drive("missing_car", Color.RED) == null, "reject unknown car IDs")
	var cfg := RaceConfig.store_drive("noctra_azure", Color("#4676ac"))
	check(cfg != null, "premium car available as a loaner")
	if cfg == null:
		return
	var previous := GameState.save_path
	GameState.open_profile("user://test_store_drive.json")
	GameState.profile = GameState.default_profile()
	var before: Dictionary = GameState.profile.duplicate(true)
	check(not GameState.has_car("noctra_azure"), "test starts with locked car")
	check(cfg.track_scene == EventCatalog.TRACK_GALATA and cfg.laps == 1 and cfg.opponent_count == 0, "solo Galata lap")
	var scene := (load("res://race/race_scene.tscn") as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	add(scene)
	await frames(3)
	check(not scene.dev_track_used and scene.cars.size() == 1, "real Galata circuit and a single car")
	check(scene.player.spec == load(CarCatalog.spec_path("noctra_azure")), "stock loaner spec")
	check(scene._player_paint() == Color("#4676ac"), "use the preview colour")
	check(GameState.profile == before, "loading the loaner changed the profile")
	scene.race.race_time = 58.75
	scene.race._end_race()
	await frames(2)
	var board: ResultsScreen = scene.results_screen
	check(board.visible and board.get_subtitle_text() == I18n.t("store.drive_done"), "test finish shown")
	check(board._best_val.text == RaceHUD.fmt_time(58.75), "show the loaner lap time")
	check(board.get_reward_text() == {"cash": "", "rep": ""}, "no displayed rewards")
	check(board._menu_btn.visible and board._menu_btn == board._primary, "primary action returns to main menu")
	check(not board._next_btn.visible and not board._garage_btn.visible and board.intro == null, "no progression or reward actions")
	check(GameState.profile == before, "finish changed ownership, setup, rewards or progress")
	await cleanup([scene])
	GameState.open_profile(previous)
