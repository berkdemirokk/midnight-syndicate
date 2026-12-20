extends "res://tests/test_case.gd"
## First-launch flow and the first-race hints. Every test uses its own user:// profile and never the real save.
## The screen and hints get the test profile through their store field, not the GameState autoload.

const GS: GDScript = preload("res://core/game_state.gd")
const FIRST_RACE: String = "ortakoy_night"
const OTHER_RACE: String = "wharf_sprint"


func _path(tag: String) -> String:
	return "user://test_onboarding_%s.json" % tag


func _wipe(path: String) -> void:
	for p: String in [path, path + ".bak", path + ".tmp", path + ".bak.tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _write_text(path: String, text: String) -> void:
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _open(path: String) -> Node:
	var gs: Node = GS.new()
	gs.open_profile(path)
	return gs


func test_new_profile_onboards_once() -> void:
	var path := _path("fresh")
	_wipe(path)
	var gs: Node = _open(path)
	check(not gs.is_onboarded(), "a new profile still needs onboarding")
	check(not gs.hints_done(), "a new profile has its hints to show")
	check(not bool(gs.profile["first_race_paid"]), "a new profile has its first-race bonus to earn")
	gs.set_onboarded()
	gs.free()
	var again: Node = _open(path)
	check(again.is_onboarded(), "finished onboarding is saved")
	check(not again.hints_done(), "finishing onboarding does not mark the hints done")
	again.free()
	_wipe(path)


func test_old_save_counts_as_onboarded() -> void:
	var path := _path("old")
	_wipe(path)
	# A version 2 save from before the flow: no onboarded or hints_done field.
	_write_text(path, JSON.stringify({"version": 2, "cash": 1234, "owned_cars": [CarCatalog.STARTER], "selected_car": CarCatalog.STARTER}))
	var gs: Node = _open(path)
	check(gs.is_onboarded(), "a save from before the flow is already onboarded")
	check(gs.hints_done(), "and its hints are already done")
	check(gs.get_cash() == 1234, "the old save's cash is kept")
	check(bool(gs.profile["first_race_paid"]), "and an old player gets no late first-race bonus")
	gs.free()
	_wipe(path)


func test_onboarding_screen_steps_and_language() -> void:
	var saved_auto: bool = Settings.autosave
	var saved_lang: String = Settings.language
	Settings.autosave = false
	var path := _path("screen")
	_wipe(path)
	var gs: Node = _open(path)
	var screen := OnboardingScreen.new()
	screen.store = gs
	add(screen)
	await frames(2)
	check(screen.step == OnboardingScreen.STEP_LANGUAGE, "the first step is the language")
	var want: String = "tr" if OS.get_locale_language() == "tr" else "en"
	check(OnboardingScreen.default_language() == want, "language preselected from the OS locale")
	check(Settings.language == want, "the screen applies the preselected language")
	screen.set_step(OnboardingScreen.STEP_CONTROLS)
	check(screen._touch != null and is_instance_valid(screen._touch), "the second step shows the touch layout")
	screen.set_step(OnboardingScreen.STEP_LANGUAGE)
	check(screen._touch == null, "leaving the second step removes the touch layout")
	metric("default_language", Settings.language)
	# The real buttons: language, CONTINUE, START (scene change recorded, not performed).
	var calls: Array = []
	screen.nav = func(scene: String, params: Dictionary) -> void: calls.append([scene, params])
	(screen._lang_btns["en"] as Button).pressed.emit()
	check(Settings.language == "en", "the EN button switches the language")
	(screen._lang_btns["tr"] as Button).pressed.emit()
	check(Settings.language == "tr", "the TR button switches the language")
	screen._next_btn.pressed.emit()
	check(screen.step == OnboardingScreen.STEP_CONTROLS and calls.is_empty(), "CONTINUE opens the controls step")
	screen._next_btn.pressed.emit()
	check(gs.is_onboarded(), "START saves onboarding as done")
	check(calls.size() == 1 and calls[0][0] == LoadingScreen.SCENE, "START goes through the loading card")
	check(calls.size() == 1 and (calls[0][1] as Dictionary)[LoadingScreen.TARGET_KEY] == OnboardingScreen.RACE_SCENE, "the card loads the race scene")
	var cfg: RaceConfig = ((calls[0][1] as Dictionary)[LoadingScreen.NEXT_KEY] as Dictionary).get(RaceScene.CONFIG_PARAM) if calls.size() == 1 else null
	check(cfg != null and cfg.event_id == FIRST_RACE, "START opens Ortakoy Night")
	await cleanup([screen as Node])
	gs.free()
	_wipe(path)
	Settings.set_language(saved_lang)
	Settings.autosave = saved_auto


## A stand-in player car and track for the coach: the fields and calls it reads, nothing else.
const FAKE_CAR_SRC: String = """extends Node3D
signal hit(impulse: float, world_pos: Vector3)
var is_drifting: bool = false
var nitro_active: bool = false
var speed_kmh: float = 0.0
var input: Dictionary = {"brake": 0.0}
"""
const FAKE_TRACK_SRC: String = """extends Node
var s: float = 0.0
var length: float = 1000.0
var corner_from: float = 300.0
var corner_to: float = 320.0
func get_progress(_p: Vector3, _hint: float = -1.0) -> float:
	return s
func get_target_speed(at: float) -> float:
	return 15.0 if at >= corner_from and at <= corner_to else 60.0
func get_finish_s() -> float:
	return 250.0  # the start line offset: not the lap length, the coach must not wrap there
"""


func _fake(src: String) -> Node:
	var sc := GDScript.new()
	sc.source_code = src
	sc.reload()
	var n: Node = Node3D.new() if src.begins_with("extends Node3D") else Node.new()
	n.set_script(sc)
	return n


func test_coach_steps_clear_on_actions_once_in_first_race() -> void:
	var saved_auto: bool = Settings.autosave
	Settings.autosave = false
	var path := _path("hints")
	_wipe(path)
	var gs: Node = _open(path)
	gs.set_onboarded()
	var parent := Node.new()
	add(parent)
	var car: Node3D = _fake(FAKE_CAR_SRC) as Node3D
	var track: Node = _fake(FAKE_TRACK_SRC)
	parent.add_child(car)
	parent.add_child(track)
	check(OnboardingHints.attach(parent, EventCatalog.config_for(OTHER_RACE), null, gs) == null, "no coach in other races")
	var h: OnboardingHints = OnboardingHints.attach(parent, EventCatalog.config_for(FIRST_RACE), null, gs)
	check(h != null, "the coach attaches to the first race once onboarded")
	h.bind(car, track)
	h._process(OnboardingHints.FIRST_DELAY_S + 10.0)
	check(not h.is_showing(), "no prompt over the start lights: the car still stands on the grid")
	car.set("speed_kmh", 30.0)
	h._process(OnboardingHints.FIRST_DELAY_S + 0.1)
	check(h.is_showing() and h._panel.visible and h.current_step() == OnboardingHints.STEP_NITRO, "the nitro prompt shows first, on the opening straight")
	check(not gs.hints_done(), "seeing the first prompt alone does not complete the coach")
	h._process(3.0)
	check(h.current_step() == OnboardingHints.STEP_NITRO, "no nitro: the nitro prompt stays")
	car.set("nitro_active", true)
	h._process(0.1)
	check(h.current_step() == OnboardingHints.STEP_NITRO, "a blip of nitro shorter than NITRO_HOLD_S does not clear the step")
	car.set("nitro_active", false)
	h._process(0.1)
	car.set("nitro_active", true)
	h._process(0.1)
	h._process(OnboardingHints.NITRO_HOLD_S)
	check(h.current_step() == OnboardingHints.STEP_DRIFT and not h.is_showing(), "a nitro burn clears the nitro step")
	car.set("nitro_active", false)
	h._process(OnboardingHints.DONE_S + 0.1)  # the tick ends
	h._process(OnboardingHints.GAP_S + 0.1)  # then the gap
	car.set("speed_kmh", 150.0)
	h._process(10.0)
	check(h.is_showing() and not h._panel.visible and h.current_step() == OnboardingHints.STEP_DRIFT, "the drift step waits, hidden, on an open road")
	track.set("s", 200.0)
	h._process(0.1)
	check(h._panel.visible, "a tight turn 100 m ahead shows the drift prompt")
	car.set("is_drifting", true)
	h._process(0.5)
	car.set("is_drifting", false)
	h._process(0.5)
	check(h.current_step() == OnboardingHints.STEP_DRIFT, "a broken half-second drift does not count")
	car.set("is_drifting", true)
	for i: int in 11:
		h._process(0.1)
	check(h.current_step() == OnboardingHints.STEP_JUNCTION and not h.is_showing(), "a 1 s drift clears the drift step")
	car.set("is_drifting", false)
	track.set("s", 0.0)
	h._process(OnboardingHints.DONE_S + 0.1)  # the tick ends
	h._process(OnboardingHints.GAP_S + 0.1)  # then the gap
	check(h.is_showing() and not h._panel.visible, "the junction step waits, hidden, while the road ahead is open")
	car.set("speed_kmh", 150.0)
	track.set("s", 200.0)
	h._process(0.1)
	check(h._panel.visible and is_equal_approx(h.junction_offset(), 300.0), "a tight turn 100 m ahead arms the junction prompt")
	car.hit.emit(15000.0, Vector3.ZERO)
	track.set("s", 330.0)
	h._process(0.1)
	check(h.current_step() == OnboardingHints.STEP_JUNCTION and h.junction_offset() < 0.0, "a heavy wall hit in the turn re-arms it")
	track.set("s", 220.0)
	h._process(0.1)
	track.set("s", 310.0)
	car.set("input", {"brake": 1.0})
	h._process(0.1)
	car.set("input", {"brake": 0.0})
	check(h.current_step() == OnboardingHints.STEP_JUNCTION, "still in the turn: not cleared yet")
	track.set("s", 330.0)
	h._process(0.1)
	check(h.current_step() == OnboardingHints.STEP_COUNT, "a clean pass of the turn clears the junction step")
	check(h._panel.visible, "a braked turn gets its tick")
	track.set("corner_from", 20.0)
	track.set("corner_to", 30.0)
	check(is_equal_approx(OnboardingHints.corner_ahead(track, 960.0, 40.0), 20.0), "a turn past the lap end is found (wraps at the lap length)")
	h._process(OnboardingHints.DONE_S + 0.1)
	check(h.is_done(), "the set ends after the last tick")
	check(OnboardingHints.attach(parent, EventCatalog.config_for(FIRST_RACE), null, gs) == null, "the coach never comes back")
	Settings.autosave = saved_auto
	await cleanup([parent])
	gs.free()
	_wipe(path)


func test_interrupted_coach_restarts_after_profile_reload() -> void:
	var path := _path("interrupted")
	_wipe(path)
	var gs: Node = _open(path)
	gs.set_onboarded()
	var parent := Node.new()
	add(parent)
	var car: Node3D = _fake(FAKE_CAR_SRC) as Node3D
	var track: Node = _fake(FAKE_TRACK_SRC)
	parent.add_child(car)
	parent.add_child(track)
	car.set("speed_kmh", 30.0)
	var h := OnboardingHints.attach(parent, EventCatalog.config_for(FIRST_RACE), null, gs)
	h.bind(car, track)
	h._process(OnboardingHints.FIRST_DELAY_S + 0.1)
	check(h.is_showing(), "the coach was visible before interruption")
	h.free()
	gs.free()
	gs = _open(path)
	h = OnboardingHints.attach(parent, EventCatalog.config_for(FIRST_RACE), null, gs)
	check(h != null, "quitting mid-race allows the coach to attach after reload")
	if h != null:
		h.bind(car, track)
		h._process(OnboardingHints.FIRST_DELAY_S + 0.1)
		check(h.is_showing() and h.current_step() == OnboardingHints.STEP_NITRO, "the restarted race teaches nitro again")
	await cleanup([parent])
	gs.free()
	_wipe(path)


func test_coach_skip_and_give_up() -> void:
	var path := _path("skip")
	_wipe(path)
	var gs: Node = _open(path)
	gs.set_onboarded()
	var parent := Node.new()
	add(parent)
	var car: Node3D = _fake(FAKE_CAR_SRC) as Node3D
	parent.add_child(car)
	var h: OnboardingHints = OnboardingHints.attach(parent, EventCatalog.config_for(FIRST_RACE), null, gs)
	var track: Node = _fake(FAKE_TRACK_SRC)
	parent.add_child(track)
	h.bind(car, track)
	car.set("speed_kmh", 30.0)
	h._process(OnboardingHints.FIRST_DELAY_S + 0.1)
	h._process(OnboardingHints.STEP_GIVE_UP_S + 0.1)
	check(h.current_step() == OnboardingHints.STEP_DRIFT and not h._panel.visible, "a step not done in time moves on, no tick")
	h._index = OnboardingHints.STEP_JUNCTION
	h._process(OnboardingHints.GAP_S + 0.1)
	car.set("speed_kmh", 150.0)
	track.set("s", 220.0)
	h._process(0.1)
	check(h._panel.visible, "the junction prompt is up")
	track.set("s", 330.0)
	h._process(0.1)
	check(h.current_step() == OnboardingHints.STEP_COUNT and not h._panel.visible, "a turn taken without the brake gets no praise")
	h._skip.pressed.emit()
	check(h.is_done() and gs.hints_done(), "SKIP ends the set and saves it")
	await cleanup([parent])
	gs.free()
	_wipe(path)


func test_how_to_play_replay_writes_nothing() -> void:
	var path := _path("replay")
	_wipe(path)
	var gs: Node = _open(path)
	gs.set_onboarded()
	gs.mark_hints_done()
	var before: Dictionary = gs.profile.duplicate(true)
	var parent := Node.new()
	add(parent)
	var cfg: RaceConfig = SettingsMenu.how_to_play_config()
	check(cfg.tutorial and cfg.event_id == FIRST_RACE, "How to play runs the first race as a tutorial")
	var h: OnboardingHints = OnboardingHints.attach(parent, cfg, null, gs)
	check(h != null and h.is_replay(), "the coach runs again in the replay, hints already done")
	var car: Node3D = _fake(FAKE_CAR_SRC) as Node3D
	parent.add_child(car)
	var track: Node = _fake(FAKE_TRACK_SRC)
	parent.add_child(track)
	h.bind(car, track)
	car.set("speed_kmh", 30.0)
	h._process(OnboardingHints.FIRST_DELAY_S + 0.1)
	h._skip.pressed.emit()
	check(h.is_done(), "the replay coach can be skipped")
	check(gs.profile == before, "the replay leaves the profile (onboarding, hints, bonus, career) untouched")
	var fresh: Node = _open(_path("replay_new"))
	check(OnboardingHints.attach(parent, cfg, null, fresh) != null, "the replay coach runs even before onboarding")
	check(not fresh.hints_done() and not fresh.is_onboarded(), "and saves no flag there")
	await cleanup([parent])
	gs.free()
	fresh.free()
	_wipe(path)
	_wipe(_path("replay_new"))


func test_first_race_bonus_paid_once() -> void:
	var path := _path("bonus")
	_wipe(path)
	var gs: Node = _open(path)
	var cash0: int = gs.get_cash()
	var r1: Dictionary = gs.record_result(FIRST_RACE, 90.0, 4)
	check(int(r1.get("first_bonus", 0)) == GS.FIRST_RACE_BONUS, "the first finish of the first race pays the bonus, any place")
	check(str(r1.get("first_car", "")) == gs.get_selected_car(), "and names the car the player drove")
	check(gs.get_cash() == cash0 + int(r1["cash"]) + GS.FIRST_RACE_BONUS, "the bonus is added to the cash")
	var r2: Dictionary = gs.record_result(FIRST_RACE, 88.0, 1)
	check(not r2.has("first_bonus"), "the bonus is paid once")
	var r3: Dictionary = gs.record_result(OTHER_RACE, 88.0, 1)
	check(not r3.has("first_bonus"), "no bonus for other races")
	gs.free()
	var again: Node = _open(path)
	check(bool(again.profile["first_race_paid"]), "the paid flag survives a reload")
	again.free()
	_wipe(path)


func test_hints_end_when_results_show() -> void:
	var path := _path("results")
	_wipe(path)
	var gs: Node = _open(path)
	gs.set_onboarded()
	var parent := Node.new()
	add(parent)
	var results := Control.new()
	parent.add_child(results)
	results.visible = false
	var h: OnboardingHints = OnboardingHints.attach(parent, EventCatalog.config_for(FIRST_RACE), results, gs)
	check(h != null, "hints attach with a results screen")
	results.visible = true
	check(h.is_done() and gs.hints_done(), "the results screen ends the hints and saves it")
	await cleanup([parent])
	gs.free()
	_wipe(path)


func test_main_menu_first_launch_redirect_and_records_button() -> void:
	var old: Dictionary = {"path": GameState.save_path, "profile": GameState.profile.duplicate(true)}
	var path := _path("menu")
	_wipe(path)
	GameState.open_profile(path)  # fresh: no save file yet
	var menu: Node = (load("res://ui/menus/main_menu.tscn") as PackedScene).instantiate()
	var calls: Array = []
	menu.set("nav", func(scene: String, _params: Dictionary) -> void: calls.append(scene))
	var prev: Node = tree.current_scene
	add(menu)
	tree.current_scene = menu  # the redirect only fires for the running scene
	var was_busy := Router._busy
	Router._busy = true
	await frames(2)
	check(calls.is_empty(), "onboarding must wait for the current fade")
	Router._busy = was_busy
	await frames(3)
	check(calls == ["res://ui/menus/onboarding.tscn"], "a fresh profile is sent to onboarding once")
	calls.clear()
	GameState.set_onboarded()
	menu.call("_maybe_onboard")
	check(calls.is_empty(), "an onboarded profile stays on the menu")
	(menu.get("_records_btn") as Button).pressed.emit()
	check(calls == ["res://ui/menus/records_screen.tscn"], "the RECORDS button opens the records screen")
	tree.current_scene = prev
	await cleanup([menu])
	GameState.save_path = str(old["path"])
	GameState.profile = old["profile"]
	_wipe(path)


## The controls step draws the real touch pads: its title, text and START must not lie under any pad or the pause and
## camera buttons on any phone size (D1 2026-12-07: START ran under the steering pads).
func test_controls_step_text_clears_the_touch_pads() -> void:
	const Fit = preload("res://tests/helpers/ui_fit.gd")
	var saved_auto: bool = Settings.autosave
	var saved_lang: String = Settings.language
	Settings.autosave = false
	MSTheme.set_phone(true)
	for size: Vector2i in Fit.SIZES:
		for lang: String in ["tr", "en"]:
			var screen := OnboardingScreen.new()
			var sv: SubViewport = Fit.host(tree, screen, size)
			await frames(2)
			Settings.set_language(lang)
			screen.set_step(OnboardingScreen.STEP_CONTROLS)
			await frames(3)
			var t: TouchControls = screen._touch as TouchControls
			var pads: Array[Rect2] = t._rects.duplicate()
			pads.append(t.get_pause_rect())
			pads.append(t.get_camera_rect())
			for c: Control in [screen._title, screen._body, screen._diff_row, screen._next_btn]:
				var r: Rect2 = c.get_global_rect()
				for p: Rect2 in pads:
					check(not r.grow(-1.0).intersects(p), "onboarding %s %s: %s %s overlaps touch pad %s" % [lang, size, c.name, r, p])
			sv.queue_free()
			await frames(1)
	MSTheme.set_phone(false)
	Settings.set_language(saved_lang)
	Settings.autosave = saved_auto


## The coach of the first race lies in the middle of the screen: never over the pause or camera button of a phone
## (2026-12-14: SKIP lay on the camera button).
func test_coach_clears_the_pause_and_camera_buttons() -> void:
	const Fit = preload("res://tests/helpers/ui_fit.gd")
	var saved_lang: String = Settings.language
	var saved_auto: bool = Settings.autosave
	Settings.autosave = false
	MSTheme.set_phone(true)
	for size: Vector2i in Fit.SIZES:
		for lang: String in ["tr", "es"]:
			Settings.set_language(lang)
			var root := Control.new()
			var sv: SubViewport = Fit.host(tree, root, size)
			var touch: TouchControls = (load(RaceScene.TOUCH_SCENE) as PackedScene).instantiate() as TouchControls
			touch.force_visible = true
			root.add_child(touch)
			var coach := OnboardingHints.new()
			root.add_child(coach)
			coach._text.text = I18n.t("coach.drift_touch")
			coach._panel.visible = true
			await frames(3)
			var r: Rect2 = coach._panel.get_global_rect()
			check(r.size.x > 100.0 and r.size.y > 40.0, "coach panel laid out: %s" % r)
			for p: Rect2 in [touch.get_pause_rect(), touch.get_camera_rect()]:
				check(not r.intersects(p), "%s %s: coach %s lies on the button %s" % [lang, size, r, p])
			sv.queue_free()
			await frames(1)
	MSTheme.set_phone(false)
	Settings.set_language(saved_lang)
	Settings.autosave = saved_auto
