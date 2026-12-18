extends "res://tests/test_case.gd"
## Results screen polish: car paint chips per row, the NEW BEST tag and the entrance fade. Pure checks on the
## screen's state; the pixels are checked with the ui_results_cash capture.

const RESULTS: String = "res://ui/menus/results_screen.tscn"


func _rows() -> Array[Dictionary]:
	return [
		{"name": "A", "position": 1, "total_time": 70.0, "best_lap": 20.0, "paint": "#e0a030"},
		{"name": "B", "position": 2, "total_time": 71.0, "best_lap": 21.0, "paint": Color(0.2, 0.4, 0.6), "is_player": true},
		{"name": "C", "position": 3, "total_time": 72.0, "best_lap": 22.0}]


func test_paint_of_reads_hex_colour_and_falls_back() -> void:
	check(ResultsScreen._paint_of({"paint": "#e0a030"}).is_equal_approx(Color.from_string("#e0a030", Color.BLACK)), "hex paint parsed")
	check(ResultsScreen._paint_of({"paint": Color(0.2, 0.4, 0.6)}) == Color(0.2, 0.4, 0.6), "Color paint passes through")
	check(ResultsScreen._paint_of({}) == MSTheme.MUTED, "missing paint uses the muted chip colour")


func test_the_player_reads_you_until_the_profile_has_a_name() -> void:
	var mine: String = GameState.DEFAULT_DRIVER_NAME
	check(ResultsScreen.shown_name({"name": mine, "is_player": true}) == I18n.t("hud.you"), "the player's row reads like the race HUD")
	check(ResultsScreen.shown_name({"name": "Deniz K", "is_player": true}) == "Deniz K", "a name the player chose stays")
	check(ResultsScreen.shown_name({"name": mine, "is_player": false}) == mine, "a rival's name is never replaced")


func test_repeat_race_shows_signed_gap_to_personal_record() -> void:
	var screen: ResultsScreen = add((load(RESULTS) as PackedScene).instantiate()) as ResultsScreen
	await frames(2)
	var tag: HudText = screen.get("_best_tag")
	screen.show_results(_rows(), {"new_best": true, "best_delta": -2.5})
	check(tag.text == I18n.t("results.new_best") + "  -" + I18n.decimal(2.5, 2) + " s", "record margin")
	screen.show_results(_rows(), {"best_delta": 61.2})
	check(tag.text.ends_with(ResultsScreen.fmt_gap(61.2)), "missed record over a minute")
	screen.show_results(_rows(), {"best_delta": 0.0})
	check(tag.text != "" and not tag.text.contains("+"), "tie has its own caption")
	for mode: String in [RaceConfig.MODE_DRIFT, RaceConfig.MODE_ELIMINATION]:
		screen.show_results(_rows(), {"mode": mode, "best_delta": 1.0})
		check(tag.text == "", "no race comparison in " + mode)
	await cleanup([screen])


func test_rows_carry_paint_and_new_best_tag() -> void:
	var screen: ResultsScreen = (load(RESULTS) as PackedScene).instantiate() as ResultsScreen
	add(screen)
	await frames(2)
	screen.show_results(_rows(), {"cash": 10, "rep": 1, "stars": 1, "new_best": true})
	var paint: Array[Color] = screen.get("_row_paint")
	check(paint.size() == 3 and screen.get_row_count() == 3, "one paint chip per result row (%d)" % paint.size())
	check((screen.get("_best_tag") as HudText).text == I18n.t("results.new_best"), "NEW BEST shown on a new best")
	screen.show_results(_rows(), {"cash": 10, "rep": 1, "stars": 1})
	check((screen.get("_best_tag") as HudText).text == "", "no NEW BEST tag without a new best")
	cleanup([screen])
	await frames(2)


func test_fade_restarts_and_footer_buttons_are_tall() -> void:
	var screen: ResultsScreen = (load(RESULTS) as PackedScene).instantiate() as ResultsScreen
	add(screen)
	await frames(2)
	screen.show_results(_rows(), {"cash": 10, "rep": 1})
	var board: Control = screen.get("_board")
	check(board.modulate.a == 0.0, "board starts transparent for the entrance fade")
	var first: Tween = screen.get("_fade_tw")
	screen.show_results(_rows(), {"cash": 10, "rep": 1})
	check(first == null or not first.is_valid(), "a second show_results kills the previous fade tween")
	if screen.intro != null:  # the reward intro holds the board hidden until it finishes; skip it like a tap
		screen.intro.finish()
	await frames(40)
	check(board.modulate.a == 1.0, "board ends fully opaque after the fade")
	var tall: bool = true
	for b: Button in screen.get("_buttons"):
		tall = tall and b.custom_minimum_size.y >= 88.0
	check(tall, "every results button is at least 88 px tall")
	cleanup([screen])
	await frames(2)


## D1 #13: the GAP column uses the race clock's precision and a unit, so "+3.200" no longer reads as a number.
func test_gap_column_reads_as_seconds_and_fits() -> void:
	check(ResultsScreen.fmt_gap(3.2, "en") == "+3.20 s", "3.2 s gap reads '%s'" % ResultsScreen.fmt_gap(3.2, "en"))
	check(ResultsScreen.fmt_gap(3.2, "tr") == "+3,20 s" and ResultsScreen.fmt_gap(62.4, "tr") == "+1:02,40", "Turkish gaps use the decimal comma (R4-UI-02)")
	check(ResultsScreen.fmt_gap(0.004, "en") == "+0.00 s", "tiny gap reads '%s'" % ResultsScreen.fmt_gap(0.004, "en"))
	check(ResultsScreen.fmt_gap(59.994, "en") == "+59.99 s", "just under a minute reads '%s'" % ResultsScreen.fmt_gap(59.994, "en"))
	check(ResultsScreen.fmt_gap(62.4, "en") == "+1:02.40", "62.4 s gap reads '%s'" % ResultsScreen.fmt_gap(62.4, "en"))
	var rows: Array[Dictionary] = [
		{"name": "A", "position": 1, "total_time": 70.0, "best_lap": 20.0},
		{"name": "B", "position": 2, "total_time": 73.2, "best_lap": 21.0, "is_player": true},
		{"name": "C", "position": 3, "total_time": 135.48, "best_lap": 22.0}]
	for phone: bool in [true, false]:
		MSTheme.set_phone(phone)
		var screen: ResultsScreen = (load(RESULTS) as PackedScene).instantiate() as ResultsScreen
		add(screen)
		await frames(2)
		screen.show_results(rows, {"cash": 10, "rep": 1})
		await frames(2)
		var row_texts: Array = screen.get("_row_texts")
		check((row_texts[1][3] as HudText).text == "+3.20 s", "row 2 gap '%s'" % (row_texts[1][3] as HudText).text)
		check((row_texts[2][3] as HudText).text == "+1:05.48", "row 3 gap '%s'" % (row_texts[2][3] as HudText).text)
		for ri: int in row_texts.size():
			var w: float = (row_texts[ri][3] as HudText).width()
			check(w <= ResultsScreen.COL_GAP_W + 0.5, "phone=%s row %d gap %.0f px wider than its %.0f px column" % [str(phone), ri, w, ResultsScreen.COL_GAP_W])
		cleanup([screen])
		await frames(2)
	MSTheme.set_phone(false)


## D1 #14: the finish-line checker follows the title instead of sitting alone at the far end of the row.
func test_checker_follows_the_title() -> void:
	var r: Rect2 = ResultsScreen.checker_rect(Vector2(100.0, 40.0), 300.0, 48.0)
	check(is_equal_approx(r.position.x, 400.0 + ResultsScreen.CHECKER_GAP_PX), "checker starts %.0f px after the title" % (r.position.x - 400.0))
	check(is_equal_approx(r.get_center().y, 64.0), "checker centred on the title line")
