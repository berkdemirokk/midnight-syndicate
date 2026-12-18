extends "res://tests/test_case.gd"
## First-ten-minutes guided upgrade (ROADMAP step 7): until the first upgrade is bought, GARAGE reads
## UPGRADE (the primary action only when no next race is open) and the garage lights the cheapest affordable BUY. The step ends by itself once any car owns an upgrade.
## Runs on a temporary profile: the player's save is never written.

const PROFILE: String = "user://test_guided_upgrade.json"


func test_guided_upgrade_leads_once() -> void:
	var saved_path: String = GameState.save_path
	var saved_lang: String = Settings.language
	var saved_auto: bool = Settings.autosave
	Settings.autosave = false
	Settings.set_language("en")
	GameState.open_profile(PROFILE)
	GameState.reset_profile()
	check(GarageHud.guided_part() == "tires", "fresh profile guides the cheapest part (tires), got '%s'" % GarageHud.guided_part())
	var res: ResultsScreen = add((load("res://ui/menus/results_screen.tscn") as PackedScene).instantiate()) as ResultsScreen
	await frames(2)
	res.set_event_id("ortakoy_night")
	res.show_results([{"name": "A", "position": 1, "total_time": 70.0, "best_lap": 70.0, "is_player": true}], {"cash": 900, "rep": 50, "stars": 1})
	var garage_btn: Button = res.get("_garage_btn")
	var next_btn: Button = res.get("_next_btn")
	check(res.get("_primary") == (next_btn if next_btn.visible else garage_btn), "results lead to the next race; the garage leads only when none is open")
	check(garage_btn.text == I18n.t("results.upgrade"), "GARAGE reads UPGRADE, got '%s'" % garage_btn.text)
	check(GameState.upgrade(GameState.get_selected_car(), "tires"), "buying the guided part works")
	check(GarageHud.guided_part() == "", "the guide ends after the first upgrade")
	res.show_results([{"name": "A", "position": 1, "total_time": 70.0, "best_lap": 70.0, "is_player": true}], {"cash": 900, "rep": 50, "stars": 1})
	check(res.get("_primary") != garage_btn and garage_btn.text == I18n.t("results.garage"), "results go back to NEXT and GARAGE")
	await cleanup([res])
	GameState.reset_profile()
	GameState.spend_cash(GameState.get_cash())
	check(GarageHud.guided_part() == "", "no guide when nothing is affordable")
	for p: String in [PROFILE, PROFILE + ".bak", PROFILE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	GameState.open_profile(saved_path)
	Settings.set_language(saved_lang)
	Settings.autosave = saved_auto


## Phone garage: the START HERE ribbon shows on the guided card only, and every card keeps its height so the 2x2
## grid's level rows line up. Desktop shows no ribbon.
func test_guided_badge_on_phone_card() -> void:
	var saved_path: String = GameState.save_path
	var saved_lang: String = Settings.language
	var saved_auto: bool = Settings.autosave
	Settings.autosave = false
	Settings.set_language("en")
	GameState.open_profile(PROFILE)
	GameState.reset_profile()
	var guided: String = GarageHud.guided_part()
	for phone: bool in [true, false]:
		MSTheme.set_phone(phone)
		var g: Node3D = add((load("res://ui/garage/garage.tscn") as PackedScene).instantiate()) as Node3D
		await frames(4)
		var rows: Dictionary = (g.call("get_hud") as GarageHud).get("_rows")
		for part: String in rows:
			var badge: Control = (rows[part] as Dictionary)["badge"]
			var shown: bool = badge.visible and badge.modulate.a > 0.5
			var pill: StyleBoxFlat = (((rows[part] as Dictionary)["cta"] as Control).get_parent() as Control).get_theme_stylebox("panel") as StyleBoxFlat
			check((pill.bg_color == MSTheme.ACCENT) == (part == guided), "only the guided part has a solid BUY (%s, phone %s)" % [part, phone])
			check(shown == (phone and part == guided), "%s ribbon on %s: shown=%s" % ["phone" if phone else "desktop", part, shown])
			if phone:
				check(badge.visible, "phone %s card reserves the ribbon's height" % part)
		var hud: GarageHud = g.call("get_hud") as GarageHud
		var previewed: Array[String] = []
		hud.preview_requested.connect(func(part: String) -> void: previewed.append(part))
		hud.go_screen("paint", false)  # a new player opens on the upgrades page itself
		hud.go_screen("upgrades", false)
		check(previewed.has(guided) and previewed.back() == guided, "FAIL the stat column previews the lit part '%s', got %s" % [guided, previewed])
		await cleanup([g])
	MSTheme.set_phone(false)
	for p: String in [PROFILE, PROFILE + ".bak", PROFILE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	GameState.open_profile(saved_path)
	Settings.set_language(saved_lang)
	Settings.autosave = saved_auto


## _shrink_to_fit steps the type down until the text fits, never below 60 % of the base size.
func test_shrink_to_fit() -> void:
	var lab := Label.new()
	lab.text = "Arcturus Mk II"
	var font: Font = lab.get_theme_font("font")
	var base: int = 40
	var full_w: float = font.get_string_size(lab.text, HORIZONTAL_ALIGNMENT_LEFT, -1, base).x
	GarageHud._shrink_to_fit(lab, base, full_w * 0.8)
	var px: int = lab.get_theme_font_size("font_size")
	check(px < base and px >= int(base * 0.6), "shrinks within 60..100 %%, got %d" % px)
	check(font.get_string_size(lab.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= full_w * 0.8 or px == int(base * 0.6), "fits or stops at the floor")
	GarageHud._shrink_to_fit(lab, base, 1.0)
	check(lab.get_theme_font_size("font_size") == int(base * 0.6), "a tiny column stops at the 60 % floor")
	GarageHud._shrink_to_fit(lab, base, full_w + 10.0)
	check(lab.get_theme_font_size("font_size") == base, "a text that fits keeps the base size")
	lab.free()
