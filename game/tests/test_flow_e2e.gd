extends "res://tests/test_case.gd"
## End-to-end loop through the real scenes and Router, the way a player walks it:
## main menu -> CAREER -> event select -> loading card -> race (autopilot) -> results -> rewards saved -> GARAGE ->
## buy a car -> upgrade it -> select it -> main menu -> SETTINGS (change + save) -> back -> reload save and settings.
## Buttons are pressed through their pressed signals. The only shortcut: the event's RaceConfig gets autopilot = true
## (the params start_race() builds, plus that flag), because a headless run has no driver.
## Runs on its own user:// save and settings file, never the player's; the global Settings values are put back.

const GS: GDScript = preload("res://core/game_state.gd")
const SETTINGS: GDScript = preload("res://core/settings.gd")
const MAIN_MENU: String = "res://ui/menus/main_menu.tscn"
const RACE: String = "res://race/race_scene.tscn"
const TEMP_SAVE: String = "user://test_flow_e2e_save.json"
const TEMP_CFG: String = "user://test_flow_e2e_settings.cfg"
const RACE_MAX_FRAMES: int = 9000  ## 150 s at 60 Hz; the one-lap first event takes about 55 s
const SCENE_MAX_FRAMES: int = 1200

var _old: Dictionary = {}


## Engine and script errors and warnings raised while the loop runs (push_error, failed loads, ...).
class FlowLogger extends Logger:
	var errors: Array[String] = []
	var warnings: Array[String] = []

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		var msg: String = "%s:%d %s: %s %s" % [file, line, function, code, rationale]
		if error_type == Logger.ERROR_TYPE_WARNING:
			warnings.append(msg)
		else:
			errors.append(msg)


## The current scene once it is the scene at path and Router is done switching, else null after max_frames.
func _wait_scene(path: String, max_frames: int = SCENE_MAX_FRAMES) -> Node:
	var started_ms: int = Time.get_ticks_msec()
	for i: int in max_frames:
		var cur: Node = tree.current_scene
		if cur != null and cur.is_inside_tree() and cur.scene_file_path == path and not Router._busy:
			if path == RACE:
				metric("handover_ms", Time.get_ticks_msec() - started_ms)
			return cur
		# Fixed FPS can consume 1200 simulated ticks in 25 ms. Let real disk workers
		# progress while the card is visible, without skipping the handover or adding frames.
		if path == RACE and cur is LoadingScreen:
			OS.delay_msec(1)
		await tree.physics_frame
	var card := tree.current_scene as LoadingScreen
	if card != null:
		metric("timeout_ms", Time.get_ticks_msec() - started_ms)
		var track: int = ResourceLoader.load_threaded_get_status(card._track_path) if not card._track_path.is_empty() else -1
		print("Loading timeout ms=%d busy=%s target=%d track=%d" % [Time.get_ticks_msec() - started_ms, Router._busy, ResourceLoader.load_threaded_get_status(card._target), track])
	return null


func _wipe() -> void:
	for p: String in [TEMP_SAVE, TEMP_SAVE + ".bak", TEMP_SAVE + ".tmp", TEMP_SAVE + ".bak.tmp", TEMP_CFG]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func test_full_game_loop() -> void:
	var log := FlowLogger.new()
	OS.add_logger(log)
	_wipe()
	_old = {"save": GameState.save_path, "profile": GameState.profile.duplicate(true), "cfg": Settings.config_path,
		"preset": Settings.get_preset_id(), "lang": Settings.language, "music": Settings.get_volume("music")}
	GameState.open_profile(TEMP_SAVE)
	GameState.reset_profile()
	GameState.set_onboarded()
	Settings.config_path = TEMP_CFG
	await _loop()
	await _finish(log)


func _loop() -> void:
	# --- boot: the main scene -------------------------------------------------
	Router.goto(MAIN_MENU)
	var menu: MainMenu = await _wait_scene(MAIN_MENU) as MainMenu
	check(menu != null, "main menu did not become the current scene")
	if menu == null:
		return
	await frames(10)
	check(tree.current_scene == menu, "an onboarded profile stays on the menu")

	# --- CAREER -> event select -------------------------------------------------
	(menu.get("_career_btn") as Button).pressed.emit()  # STREET EMPIRE menu: CAREER has its own button (PLAY starts the featured race)
	var sel: EventSelect = await _wait_scene(MainMenu.EVENT_SELECT_SCENE) as EventSelect
	check(sel != null, "CAREER did not open the event select screen")
	if sel == null:
		return
	sel.select(0)
	var event_id: String = sel.get_selected_id()
	check(sel.is_start_enabled(), "the first event can be started on a fresh profile")
	var params: Dictionary = sel.build_start_params()
	var cfg: RaceConfig = params.get(RaceScene.CONFIG_PARAM, null) as RaceConfig
	check(cfg != null and cfg.event_id == event_id, "start params carry the selected event")
	if cfg == null:
		return
	cfg.autopilot = true
	Router.goto(LoadingScreen.SCENE, LoadingScreen.params_for(RACE, params))
	check(await _wait_scene(LoadingScreen.SCENE) != null, "the loading card did not show")

	# --- race ---------------------------------------------------------------------
	var race: RaceScene = await _wait_scene(RACE) as RaceScene
	check(race != null, "the loading card did not hand over to the race")
	if race == null:
		return
	var cash0: int = GameState.get_cash()
	var n: int = 0
	while n < RACE_MAX_FRAMES and (race.race == null or race.race.state != RaceManager.State.FINISHED):
		await frames(30)
		n += 30
	check(race.race != null and race.race.state == RaceManager.State.FINISHED, "the race did not finish in %d frames" % RACE_MAX_FRAMES)
	await frames(30)
	metric("race_frames", n)

	# --- results and rewards --------------------------------------------------------
	check(race.results_screen.visible, "the results screen is not showing")
	check(race.results_screen.get_row_count() == race.last_results.size() and race.last_results.size() > 1, "results rows match the field")
	var place: int = 0
	for r: Dictionary in race.last_results:
		if bool(r["is_player"]):
			place = int(r["position"])
	metric("player_place", place)
	check(place >= 1, "the player has a result row")
	var stars: int = GameState.event_stars(event_id)
	metric("stars", stars)
	metric("cash_reward", GameState.get_cash() - cash0)
	check(stars >= 1 and GameState.get_cash() > cash0, "finishing pays cash and stars (stars %d, cash %d -> %d)" % [stars, cash0, GameState.get_cash()])
	var on_disk: Node = GS.new()
	on_disk.open_profile(TEMP_SAVE)
	check(on_disk.get_cash() == GameState.get_cash() and on_disk.event_stars(event_id) == stars, "the reward is in the save file")
	on_disk.free()

	# --- garage: buy, upgrade, select ------------------------------------------------
	(race.results_screen.get("_garage_btn") as Button).pressed.emit()
	var garage: Node = await _wait_scene(MainMenu.GARAGE_SCENE)
	check(garage != null, "results GARAGE did not open the garage")
	if garage == null:
		return
	await frames(5)
	var buy_id: String = ""
	for id: String in CarCatalog.available_ids():
		if not GameState.has_car(id) and CarCatalog.rep_needed(id) <= GameState.get_rep() and (buy_id == "" or CarCatalog.price(id) < CarCatalog.price(buy_id)):
			buy_id = id
	check(buy_id != "", "a car without a rep gate is for sale")
	if buy_id == "":
		return
	var short: int = CarCatalog.price(buy_id) + GameState.upgrade_cost("engine", 0) - GameState.get_cash()
	if short > 0:
		GameState.add_cash(short)  # stand-in for a few more races
	metric("bought_car", buy_id)
	garage.show_car(buy_id)
	var cash_before_buy: int = GameState.get_cash()
	check(garage.car_action(), "garage buys the car")
	check(GameState.has_car(buy_id) and GameState.get_cash() == cash_before_buy - CarCatalog.price(buy_id), "car owned and its price paid")
	check(garage.buy_upgrade("engine") and GameState.get_upgrade_level(buy_id, "engine") == 1, "engine upgrade bought")
	garage.show_car(CarCatalog.STARTER)
	check(garage.car_action() and GameState.get_selected_car() == CarCatalog.STARTER, "starter selected again")
	garage.show_car(buy_id)
	check(garage.car_action() and GameState.get_selected_car() == buy_id, "the new car is selected")
	check(CarCatalog.race_car_id() == buy_id, "the next race uses the new car")

	# --- back to the menu, SETTINGS ------------------------------------------------------
	# BACK climbs one screen at a time (purchase > collection > garage > menu); at most four presses reach the menu
	for _i: int in 4:
		if not is_instance_valid(garage) or not garage.is_inside_tree() or Router._busy or tree.current_scene != garage:
			break
		(garage.get_hud().get("_back_btn") as Button).pressed.emit()
		await frames(2)
	menu = await _wait_scene(MAIN_MENU) as MainMenu
	check(menu != null, "garage BACK did not return to the menu")
	if menu == null:
		return
	(menu.get("_settings_btn") as Button).pressed.emit()
	var sm: SettingsMenu = await _wait_scene(MainMenu.SETTINGS_SCENE) as SettingsMenu
	check(sm != null, "SETTINGS did not open the settings screen")
	if sm == null:
		return
	var new_preset: int = 0 if str(_old["preset"]) != "low" else 2
	var new_lang: int = 0 if str(_old["lang"]) != "tr" else 1
	(sm.get("_preset_opt") as OptionButton).item_selected.emit(new_preset)
	(sm.get("_lang_opt") as OptionButton).item_selected.emit(new_lang)
	((sm.get("_volume_sliders") as Dictionary)["music"] as HSlider).value = 0.35
	check(Settings.get_preset_id() == Settings.PRESET_IDS[new_preset] and Settings.language == Settings.LANGUAGES[new_lang], "settings screen changed preset and language")
	(sm.get("_back_btn") as Button).pressed.emit()
	check(await _wait_scene(MAIN_MENU) != null, "settings BACK did not return to the menu")

	# --- reload: a fresh GameState and Settings read the files back --------------------------
	var gs2: Node = GS.new()
	gs2.open_profile(TEMP_SAVE)
	check(gs2.has_car(buy_id) and gs2.get_selected_car() == buy_id, "bought and selected car survive a reload")
	check(gs2.get_upgrade_level(buy_id, "engine") == 1, "upgrade survives a reload")
	check(gs2.event_stars(event_id) == stars and gs2.get_cash() == GameState.get_cash(), "stars and cash survive a reload")
	check(int(gs2.profile["stats"]["races"]) == 1, "one race recorded, got %s" % str(gs2.profile["stats"]["races"]))
	gs2.free()
	var s2: Node = SETTINGS.new()
	s2.config_path = TEMP_CFG
	check(s2.load_settings(), "the settings file was written")
	check(s2.get_preset_id() == Settings.PRESET_IDS[new_preset], "preset survives a reload, got %s" % s2.get_preset_id())
	check(s2.language == Settings.LANGUAGES[new_lang], "language survives a reload, got %s" % s2.language)
	check(is_equal_approx(s2.get_volume("music"), 0.35), "music volume survives a reload, got %.2f" % s2.get_volume("music"))
	s2.free()


## Leaves the tree, the autoloads and user:// as they were, and reports what the logger caught.
func _finish(log: FlowLogger) -> void:
	for i: int in SCENE_MAX_FRAMES:  # a scene switch still in flight would land after the cleanup
		if not Router._busy:
			break
		await tree.physics_frame
	if tree.current_scene != null:
		tree.current_scene.queue_free()
		tree.current_scene = null
	for i: int in 3:
		await tree.physics_frame
	Settings.set_preset(str(_old["preset"]))
	Settings.set_language(str(_old["lang"]))
	Settings.set_volume("music", float(_old["music"]))
	Settings.config_path = str(_old["cfg"])
	GameState.save_path = str(_old["save"])
	GameState.profile = _old["profile"]
	_wipe()
	OS.remove_logger(log)
	metric("count_errors", log.errors.size())
	metric("count_warnings", log.warnings.size())
	for e: String in log.errors:
		print("       flow error: " + e)
	for w: String in log.warnings:
		print("       flow warning: " + w)
	check(log.errors.is_empty(), "%d engine/script error(s) during the loop, first: %s" % [log.errors.size(), log.errors[0] if not log.errors.is_empty() else ""])
