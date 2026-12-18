extends "res://tests/test_case.gd"
## Pursuit entry: the main menu button opens the pursuit select, the select lists the open pursuit runs and starts
## them with a pursuit config, and normal races never get the pursuit flag.

const MAIN_MENU: String = "res://ui/menus/main_menu.tscn"
const SELECT: String = "res://race/pursuit/pursuit_select.tscn"


func test_menu_button_opens_the_pursuit_select() -> void:
	var menu: MainMenu = (load(MAIN_MENU) as PackedScene).instantiate() as MainMenu
	var calls: Array = []
	menu.nav = func(scene: String, _params: Dictionary) -> void: calls.append(scene)
	add(menu)
	await frames(2)
	var btn: Button = menu.get("_pursuit_btn") as Button
	check(btn != null and btn.text == I18n.t("menu.pursuit"), "the menu has a pursuit button with its label")
	check(btn.custom_minimum_size.y >= 88.0, "the pursuit button is at least 88 px tall")
	btn.pressed.emit()
	check(calls == [SELECT], "the pursuit button opens the select screen")
	await cleanup([menu as Node])


func test_select_lists_the_open_pursuit_runs_and_starts_one() -> void:
	var ids: Array[String] = PursuitSelect.run_ids()
	check(ids.size() >= 5, "the select lists the open pursuit runs (%d)" % ids.size())
	for id: String in ids:
		var ev: Dictionary = EventCatalog.find(id)
		check(bool(ev.get("pursuit", false)) and bool(ev.get("open", false)), "%s is an open pursuit run" % id)
	check(ids.has("pursuit_wharf_escape") and ids.has("pursuit_bogaz_survive"), "the new open runs are listed")
	var screen: PursuitSelect = (load(SELECT) as PackedScene).instantiate() as PursuitSelect
	var calls: Array = []
	screen.nav = func(scene: String, params: Dictionary) -> void: calls.append([scene, params])
	add(screen)
	await frames(2)
	var rows: int = screen.find_children("Run_*", "Button", true, false).size()
	check(rows == ids.size(), "one button per run (%d)" % rows)
	var first: Button = screen.find_child("Run_pursuit_wharf_escape", true, false) as Button
	check(first != null and not first.disabled, "a run button is present and unlocked")
	screen.start_run("pursuit_wharf_escape")
	check(calls.size() == 1 and calls[0][0] == EventSelect.RACE_SCENE, "a run goes to the race scene")
	var cfg: RaceConfig = (calls[0][1] as Dictionary).get(RaceScene.CONFIG_PARAM) if calls.size() == 1 else null
	check(cfg != null and cfg.pursuit and cfg.event_id == "pursuit_wharf_escape", "the run starts with its pursuit config")
	screen.back()
	check(calls.size() == 2 and calls[1][0] == MAIN_MENU, "back returns to the main menu")
	await cleanup([screen as Node])


func test_reward_multiplier_uses_the_language_decimal_mark() -> void:
	var saved: String = Settings.language
	for lang: String in ["tr", "en"]:
		Settings.set_language(lang)
		var screen: PursuitSelect = (load(SELECT) as PackedScene).instantiate() as PursuitSelect
		add(screen)
		await frames(2)
		var want: String = "x1,50" if lang == "tr" else "x1.50"
		var big: Label = screen.find_child("DetailReward", true, false) as Label
		check(big != null and big.text == want, "%s: the detail reward reads %s (got %s)" % [lang, want, big.text if big != null else "none"])
		var card: Button = screen.find_child("Run_pursuit_wharf_escape", true, false) as Button
		var found: bool = false
		for l: Node in card.find_children("*", "Label", true, false):
			found = found or (l as Label).text == want
		check(found, "%s: the run card shows %s" % [lang, want])
		await cleanup([screen as Node])
	Settings.set_language(saved)


func test_normal_races_never_get_pursuit() -> void:
	var checked: int = 0
	for ev: Dictionary in EventCatalog.EVENTS:
		if bool(ev.get("pursuit", false)):
			continue
		var cfg: RaceConfig = EventCatalog.config_for(str(ev["id"]))
		check(not cfg.pursuit and not cfg.pursuit_event, "%s has no pursuit" % str(ev["id"]))
		checked += 1
	check(checked > 30, "checked %d normal events" % checked)
	check(RaceConfig.new().pursuit == false, "a default race config has no pursuit")


func test_results_screen_shows_the_evade_bonus() -> void:
	var screen: ResultsScreen = add(load("res://ui/menus/results_screen.tscn").instantiate()) as ResultsScreen
	await frames(1)
	var rows: Array[Dictionary] = [{"name": "Player", "position": 1, "total_time": 90.0, "best_lap": 45.0, "is_player": true}]
	screen.show_results(rows, {"cash": 100, "rep": 5, "evade_bonus": 1200})
	var sub: String = (screen.get("_subtitle") as HudText).text
	check(sub.contains(I18n.t("pursuit.evade") % 1200), "the results line shows the evade bonus (%s)" % sub)
	screen.show_results(rows, {"cash": 100, "rep": 5})
	sub = (screen.get("_subtitle") as HudText).text
	check(not sub.contains(I18n.t("pursuit.evade") % 1200), "no evade line without a bonus (%s)" % sub)
	await cleanup([screen as Node])


## UX-11 (2026-12-14): the select opens on the easiest open run, and the detail panel says how a run is won.
func test_select_preselects_the_easiest_run_and_explains_the_escape() -> void:
	var saved_path: String = GameState.save_path
	var saved_autosave: bool = Settings.autosave
	Settings.autosave = false
	GameState.open_profile("user://test_pursuit_menu.json")  # a temporary profile, never the player's save
	GameState.reset_profile()
	var easiest: String = ""
	for id: String in PursuitSelect.run_ids():
		if GameState.is_event_unlocked(id) and (easiest.is_empty() or EventCatalog.reward_multiplier(id) < EventCatalog.reward_multiplier(easiest)):
			easiest = id
	check(easiest == "pursuit_wharf_escape", "the easiest unlocked run is the wharf escape, got %s" % easiest)
	for lang: String in ["tr", "en", "es", "ca"]:
		Settings.set_language(lang)
		for phone: bool in [true, false]:
			MSTheme.set_phone(phone)
			var screen: PursuitSelect = (load(SELECT) as PackedScene).instantiate() as PursuitSelect
			screen.nav = func(_s: String, _p: Dictionary) -> void: pass
			var sv := SubViewport.new()
			sv.size = Vector2i(1920, 1080)
			sv.disable_3d = true
			tree.root.add_child(sv)
			sv.add_child(screen)
			await frames(4)
			check(screen._selected == easiest, "%s: the select opens on %s, not %s" % [lang, easiest, screen._selected])
			var how: Label = screen.find_child("DetailHow", true, false) as Label
			check(how != null and how.text == I18n.t("pursuit.how") and how.text.length() > 40, "%s: the detail panel has the escape line" % lang)
			if how != null:
				check(how.get_visible_line_count() == how.get_line_count() and how.get_line_count() <= 6, "%s %s: the escape line is shown whole in %d lines" % [lang, "phone" if phone else "desktop", how.get_line_count()])
				var panel: Control = screen.find_child("Detail", true, false) as Control
				check(panel.get_global_rect().grow(1.0).encloses(how.get_global_rect()), "%s: the escape line lies inside the panel" % lang)
			sv.queue_free()
			await frames(2)
	MSTheme.set_phone(false)
	Settings.set_language("en")
	for p: String in ["user://test_pursuit_menu.json", "user://test_pursuit_menu.json.bak", "user://test_pursuit_menu.json.tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	GameState.open_profile(saved_path)
	Settings.autosave = saved_autosave
