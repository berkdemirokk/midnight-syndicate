extends "res://tests/test_case.gd"
## Results screen: one money format, the phone font floor, NEW BEST clear of the REP value and stars, and the race
## world showing through the results overlay. Pure checks on the screen's state; pixels come from ui_results_mock.

const RESULTS: String = "res://ui/menus/results_screen.tscn"


func _rows() -> Array[Dictionary]:
	return [
		{"name": "A", "position": 1, "total_time": 70.0, "best_lap": 20.0},
		{"name": "B", "position": 2, "total_time": 71.0, "best_lap": 21.0, "is_player": true}]


func test_money_is_dollar_format_in_both_languages() -> void:
	check(I18n.DICT["garage.money"]["tr"] == "$%d" and I18n.DICT["garage.money"]["en"] == "$%d", "garage.money uses the same $ mark in TR and EN")
	check(RaceHUD.money(12345) == "$12 345", "money(12345) = $12 345 (got %s)" % RaceHUD.money(12345))
	check(RaceHUD.money(0) == "$0", "money(0) = $0")
	check(RaceHUD.money(2400) == "$2 400", "money(2400) = $2 400")


func test_phone_font_floor_is_11_pt_and_desktop_is_unchanged() -> void:
	var was: bool = MSTheme.phone
	MSTheme.set_phone(true)
	check(MSTheme.font_px(18) == 30, "phone font under 30 px is raised to 30 (got %d)" % MSTheme.font_px(18))
	check(MSTheme.font_px(40) == 40, "phone font above the floor is kept")
	MSTheme.set_phone(false)
	check(MSTheme.font_px(18) == 18, "desktop font size is not floored")
	MSTheme.set_phone(was)


func test_new_best_tag_sits_on_caption_row_clear_of_rep_value() -> void:
	var screen: ResultsScreen = (load(RESULTS) as PackedScene).instantiate() as ResultsScreen
	add(screen)
	await frames(2)
	screen.show_results(_rows(), {"cash": 2400, "rep": 85, "stars": 2, "new_best": true})
	await frames(2)
	var tag: HudText = screen.get("_best_tag")
	var rep: HudText = screen.get("_rep_val")
	var caption: HudText = screen.get("_rep_caption")
	check(tag.text == I18n.t("results.new_best"), "NEW BEST shown")
	check(tag.pos.y + tag.height() <= rep.pos.y + 0.5, "NEW BEST ends above the REP value (no overlap with the stars row)")
	check(tag.pos.x >= caption.pos.x + caption.width(), "NEW BEST sits right of the REP caption")
	cleanup([screen])
	await frames(2)


func test_standalone_results_keeps_backdrop_and_race_flag_is_off() -> void:
	var screen: ResultsScreen = (load(RESULTS) as PackedScene).instantiate() as ResultsScreen
	add(screen)
	await frames(2)
	check(screen.get("_over_race") == false, "standalone results is not over a race")
	check(is_equal_approx(screen.get("_dim_alpha"), 0.84), "standalone dim keeps the full 0.84")
	var has_backdrop: bool = false
	for ch: Node in screen.get_children():
		has_backdrop = has_backdrop or ch is MenuBackdrop
	check(has_backdrop, "standalone results keeps the MenuBackdrop")
	cleanup([screen])
	await frames(2)
