extends "res://tests/test_case.gd"
## Results screen: one money format, the phone font floor, NEW BEST clear of the REP value and stars, and the race
## world showing through the results overlay. Pure checks on the screen's state; pixels come from ui_results_mock.

const RESULTS: String = "res://ui/menus/results_screen.tscn"


func _rows() -> Array[Dictionary]:
	return [
		{"name": "A", "position": 1, "total_time": 70.0, "best_lap": 20.0},
		{"name": "B", "position": 2, "total_time": 71.0, "best_lap": 21.0, "is_player": true}]


## Wave 6: the Turkish UI shows the lira mark and dotted grouping, as in the garage concept. The amount behind it is the
## same integer in every language (display only: no price, reward or save changes).
func test_money_mark_follows_the_language_and_the_amount_does_not() -> void:
	check(I18n.DICT["garage.money"]["en"] == "$%d", "English money keeps the $ mark")
	check(I18n.DICT["garage.money"]["tr"] == "₺%d", "Turkish money uses the lira mark")
	var before: String = Settings.language
	Settings.language = "en"
	check(RaceHUD.money(12345) == "$12 345", "en money(12345) = $12 345 (got %s)" % RaceHUD.money(12345))
	check(RaceHUD.money(0) == "$0", "en money(0) = $0")
	check(RaceHUD.money(2400) == "$2 400", "en money(2400) = $2 400")
	Settings.language = "tr"
	check(RaceHUD.money(12345) == "₺12.345", "tr money(12345) = ₺12.345 (got %s)" % RaceHUD.money(12345))
	check(RaceHUD.money(0) == "₺0", "tr money(0) = ₺0")
	check(RaceHUD.money(1234567) == "₺1.234.567", "tr money(1234567) = ₺1.234.567 (got %s)" % RaceHUD.money(1234567))
	Settings.language = before


func test_goal_prioritizes_affordable_unlock_and_shows_real_shortfall() -> void:
	var owned: Array = GameState.profile["owned_cars"]
	GameState.profile["owned_cars"] = ["noctra_sable", "arden_havoc"]
	var fresh := ResultsScreen.next_goal(1199, 39500, 1200, 40000)
	var shortfall := ResultsScreen.next_goal(1199, 39500, 1200, 39900)
	var funded := ResultsScreen.next_goal(1200, 39900, 1200, 40000)
	GameState.profile["owned_cars"] = owned
	check(fresh.get("kind") == "new" and fresh.get("car") == "noctra_azure", "at 1200 REP Windmere is attainable")
	check(shortfall.get("kind") == "next" and shortfall.get("car") == "noctra_azure", "REP alone does not make a car purchasable")
	var expected: String = I18n.t("results.goal_next_cash") % [CarBrands.model_name("noctra_azure"), RaceHUD.money(40000), RaceHUD.money(100)]
	check(shortfall.get("text") == expected, "the garage goal shows the actual 100 cash still needed")
	check(funded.get("kind") == "new" and funded.get("car") == "noctra_azure", "crossing the cash threshold alone also announces a purchasable car")


func test_phone_font_floor_is_11_pt_and_desktop_is_unchanged() -> void:
	var was: bool = MSTheme.phone
	MSTheme.set_phone(true)
	check(MSTheme.font_px(18) == 30, "phone font under 30 px is raised to 30 (got %d)" % MSTheme.font_px(18))
	check(MSTheme.font_px(40) == 40, "phone font above the floor is kept")
	MSTheme.set_phone(false)
	check(MSTheme.font_px(18) == 18, "desktop font size is not floored")
	MSTheme.set_phone(was)


## NEW BEST hangs under the stars beside the place (2026-12-11 results pass): clear of the place digits and above REP.
func test_new_best_tag_sits_under_the_stars_clear_of_rep_value() -> void:
	var screen: ResultsScreen = (load(RESULTS) as PackedScene).instantiate() as ResultsScreen
	add(screen)
	await frames(2)
	screen.show_results(_rows(), {"cash": 2400, "rep": 85, "stars": 2, "new_best": true})
	await frames(2)
	var tag: HudText = screen.get("_best_tag")
	var rep: HudText = screen.get("_rep_val")
	var hero: HudText = screen.get("_hero_pos")
	var panel: Rect2 = screen.call("_local_rect", screen.get("_reward_slot"))
	check(tag.text == I18n.t("results.new_best"), "NEW BEST shown")
	check(tag.pos.y + tag.height() <= rep.pos.y + 0.5, "NEW BEST ends above the REP value")
	check(tag.pos.x >= hero.pos.x + hero.width() or tag.pos.y >= hero.pos.y + hero.height(), "NEW BEST is clear of the place digits")
	check(tag.pos.x + tag.width() <= panel.end.x + 1.0, "NEW BEST ends inside the hero panel")
	cleanup([screen])
	await frames(2)


func test_standalone_results_keeps_backdrop_and_race_flag_is_off() -> void:
	var screen: ResultsScreen = (load(RESULTS) as PackedScene).instantiate() as ResultsScreen
	add(screen)
	await frames(2)
	check(screen.get("_over_race") == false, "standalone results is not over a race")
	check(is_equal_approx(ResultsScreen.DIM_A, 0.84), "standalone dim keeps the full 0.84")
	var has_backdrop: bool = false
	for ch: Node in screen.get_children():
		has_backdrop = has_backdrop or ch is MenuBackdrop
	check(has_backdrop, "standalone results keeps the MenuBackdrop")
	cleanup([screen])
	await frames(2)
