extends "res://tests/test_case.gd"
## First-ten-minutes guided upgrade (ROADMAP step 7): until the first upgrade is bought, results lead to the garage as
## UPGRADE and the garage lights the cheapest affordable BUY. The step ends by itself once any car owns an upgrade.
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
	check(res.get("_primary") == garage_btn, "results lead to the garage while the first upgrade waits")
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
