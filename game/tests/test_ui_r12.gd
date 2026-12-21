extends "res://tests/test_case.gd"
## Premium UI pass (round 12): phone sizing, touch targets, live backdrop, wordmark, event-select window,
## results star pop, settings UI bus slider, HUD frame scale.

const MAIN_MENU: String = "res://ui/menus/main_menu.tscn"
const SETTINGS: String = "res://ui/menus/settings_menu.tscn"
const PAUSE: String = "res://ui/menus/pause_menu.tscn"
const EVENTS: String = "res://ui/menus/event_select.tscn"
const RESULTS: String = "res://ui/menus/results_screen.tscn"
const MOCK_RACE: String = "res://devtools/scenarios/ui_mock_race.gd"
const PHONE_TARGET_PX: float = 124.0  ## 44 pt on a 393 pt tall iPhone at the 1080 px base height
const POP_FRAMES: int = 150

var _saved_language: String = "en"
var _saved_autosave: bool = true


func _begin(phone: bool) -> void:
	_saved_autosave = Settings.autosave
	_saved_language = Settings.language
	Settings.autosave = false
	Settings.set_language("en")
	MSTheme.set_phone(phone)


func _end() -> void:
	MSTheme.set_phone(false)
	Settings.set_language(_saved_language)
	Settings.autosave = _saved_autosave


func _buttons(node: Node, out: Array[Button]) -> void:
	if node is Button and (node as Button).is_visible_in_tree():
		out.append(node as Button)
	for c: Node in node.get_children():
		_buttons(c, out)


func test_phone_theme_scales_type_and_targets() -> void:
	_begin(false)
	var base_h: float = MSTheme.button_h()
	var base_px: int = MSTheme.px(24.0)
	var base_theme: Theme = MSTheme.build()
	var base_size: int = base_theme.default_font_size
	MSTheme.set_phone(true)
	var phone_theme: Theme = MSTheme.build()
	check(MSTheme.button_h() >= PHONE_TARGET_PX, "phone button height %s is under 44 pt" % MSTheme.button_h())
	check(base_h == MSTheme.BUTTON_MIN_H, "desktop button height changed to %s" % base_h)
	check(MSTheme.px(24.0) > base_px, "phone type does not grow")
	check(phone_theme.default_font_size > base_size, "phone theme font size did not grow (%d vs %d)" % [phone_theme.default_font_size, base_size])
	check(phone_theme != base_theme, "theme was not rebuilt for the phone")
	metric("phone_button_px", MSTheme.button_h())
	metric("phone_body_px", phone_theme.default_font_size)
	_end()


func test_main_menu_live_backdrop_wordmark_and_primary() -> void:
	_begin(false)
	var menu: Node = add(load(MAIN_MENU).instantiate())
	await frames(3)
	var back: Node = menu.find_child("Backdrop", false, false)
	check(back is MenuBackdrop, "live backdrop missing")
	if back is ColorRect:
		check((back as ColorRect).material is ShaderMaterial, "backdrop has no shader")
	check(menu.find_child("Logo", true, false) is Logotype, "wordmark missing")
	var race_btn: Button = menu.get("_race_btn")
	check(race_btn.theme_type_variation == &"PrimaryButton", "RACE is not the primary button")
	check(tree.root.gui_get_focus_owner() == race_btn, "RACE does not hold focus")
	# 3D backdrop swap hides the live one and restores it.
	menu.call("set_backdrop", Node3D.new())
	check(not (back as ColorRect).visible, "live backdrop still visible over a 3D backdrop")
	menu.call("set_backdrop", null)
	check((back as ColorRect).visible, "live backdrop not restored")
	await cleanup([menu])
	_end()


func test_every_menu_button_is_a_44pt_target_on_phone() -> void:
	_begin(true)
	var roots: Array[Node] = []
	for path: String in [MAIN_MENU, SETTINGS, PAUSE, EVENTS, RESULTS]:
		var n: Node = add(load(path).instantiate())
		roots.append(n)
	(roots[2] as PauseMenu).pause()
	await frames(4)
	var checked: int = 0
	for r: Node in roots:
		var list: Array[Button] = []
		_buttons(r, list)
		for b: Button in list:
			if b is OptionButton:
				continue
			checked += 1
			check(b.size.y >= PHONE_TARGET_PX - 1.0, "%s button '%s' is %.0f px tall, needs %.0f" % [r.name, b.text, b.size.y, PHONE_TARGET_PX])
	metric("phone_buttons_checked", checked)
	check(checked >= 15, "only %d buttons checked" % checked)
	(roots[2] as PauseMenu).resume()
	await cleanup(roots)
	_end()


func test_every_menu_takes_focus() -> void:
	_begin(false)
	for path: String in [MAIN_MENU, SETTINGS, PAUSE, EVENTS, RESULTS]:
		var n: Node = add(load(path).instantiate())
		if n is PauseMenu:
			(n as PauseMenu).pause()
		await frames(3)
		var f: Control = tree.root.gui_get_focus_owner()
		check(f != null and n.is_ancestor_of(f), "%s: no focused control after open" % path)
		if n is PauseMenu:
			(n as PauseMenu).resume()
		await cleanup([n])
	_end()


func test_event_select_phone_window_follows_selection() -> void:
	_begin(true)
	var es: EventSelect = add(load(EVENTS).instantiate()) as EventSelect
	await frames(3)
	var rows: Array[Button] = es.get("_row_btns")
	var visible_n: int = 0
	for b: Button in rows:
		if b.visible:
			visible_n += 1
	var want: int = es.get_district_event_count()  # the district's cards scroll (2026-12-11), no window of four
	check(visible_n == want, "phone shows %d rows, expected %d" % [visible_n, want])
	var last: int = es.get_row_count() - 1
	es.select(last)
	await frames(2)
	check(rows[last].visible, "selected last row is hidden")
	check(not rows[0].visible, "first row still shown after jumping to the last")
	es.select(0)
	await frames(2)
	check(rows[0].visible and not rows[last].visible, "window did not return to the top")
	await cleanup([es])
	_end()


func test_event_select_desktop_window_follows_selection() -> void:
	_begin(false)
	var es: EventSelect = add(load(EVENTS).instantiate()) as EventSelect
	await frames(3)
	var rows: Array[Button] = es.get("_row_btns")
	check(es.get_visible_row_count() == es.get_district_event_count(), "desktop list holds the district's cards")
	var last: int = es.get_row_count() - 1
	es.select(last)
	await frames(2)
	check(rows[last].visible and not rows[0].visible, "desktop can reach final event")
	check(es.get_visible_row_count() == es.get_district_event_count(), "desktop list holds the final district's cards")
	es.select(0)
	await frames(2)
	check(rows[0].visible and not rows[last].visible, "desktop window returns to top")
	await cleanup([es])
	_end()


func test_star_pop_curve() -> void:
	check(ResultsScreen.pop_scale(0.0) == 0.0, "pop starts above zero")
	check(ResultsScreen.pop_scale(1.0) == 1.0, "pop does not settle at 1")
	var peak: float = 0.0
	for i: int in 101:
		peak = maxf(peak, ResultsScreen.pop_scale(float(i) / 100.0))
	check(peak > 1.02 and peak < 1.25, "pop overshoot %.3f outside 1.02..1.25" % peak)
	metric("star_pop_peak", peak)


func test_results_stars_animate_to_earned_count() -> void:
	_begin(false)
	var screen: ResultsScreen = add(load(RESULTS).instantiate()) as ResultsScreen
	await frames(2)
	GameState.open_profile("user://test_ui_r12_profile.json")
	GameState.reset_profile()
	var results: Array[Dictionary] = []
	for i: int in 3:
		results.append({"name": "D%d" % i, "position": i + 1, "total_time": 100.0 + float(i), "best_lap": 50.0, "is_player": i == 0})
	var rewards: Dictionary = GameState.record_result("wharf_sprint", 66.0, 1)
	screen.set_event_id("wharf_sprint")
	screen.show_results(results, rewards)
	var early: Array[float] = screen.get_star_pop()
	check(early[0] == 0.0 and early[2] == 0.0, "stars are lit before the animation starts")
	await frames(POP_FRAMES)
	var done: Array[float] = screen.get_star_pop()
	check(done[0] == 1.0 and done[1] == 1.0 and done[2] == 1.0, "three stars did not finish popping: %s" % str(done))
	check(screen.get("_hero_pos").text == "1", "hero position not shown")
	await cleanup([screen])
	for p: String in ["user://test_ui_r12_profile.json", "user://test_ui_r12_profile.json.bak", "user://test_ui_r12_profile.json.tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	_end()


func test_settings_has_ui_bus_slider() -> void:
	_begin(false)
	var menu: SettingsMenu = add(load(SETTINGS).instantiate()) as SettingsMenu
	await frames(2)
	var sliders: Dictionary = menu.get("_volume_sliders")
	check(sliders.has("ui"), "no UI sounds slider")
	var before: float = Settings.get_volume("ui")
	(sliders["ui"] as HSlider).value = 0.35
	check(absf(Settings.get_volume("ui") - 0.35) < 0.01, "UI slider does not drive the UI bus setting")
	Settings.set_volume("ui", before)
	await cleanup([menu])
	_end()


func test_hud_frame_scales_on_phone_and_stays_inside_screen() -> void:
	_begin(true)
	var race = load(MOCK_RACE).new()
	var car := ArcadeCar.new()
	race.rivals.append(car)
	var hud: RaceHUD = add(RaceHUD.new()) as RaceHUD
	await frames(2)
	hud.bind(car, race, null)
	await frames(2)
	var frame: Control = hud.get("_frame")
	check(is_equal_approx(frame.scale.x, RaceHUD.PHONE_HUD_SCALE), "HUD frame scale %s on phone" % frame.scale)
	var screen: Vector2 = frame.get_parent_control().size
	var covered: Vector2 = frame.position + frame.size * frame.scale.x
	check(covered.x <= screen.x + 1.0 and covered.y <= screen.y + 1.0, "scaled HUD frame spills off screen: %s of %s" % [covered, screen])
	MSTheme.set_phone(false)
	check(RaceHUD.hud_scale() == 1.0, "desktop HUD scale is not 1")
	await cleanup([hud, car, race])
	_end()


## Between the loading screen and the first lamp the gauges stay away; GO brings them.
func test_hud_waits_for_the_countdown() -> void:
	_begin(false)
	var race = load(MOCK_RACE).new()
	var car := ArcadeCar.new()
	race.rivals.append(car)
	var hud: RaceHUD = add(RaceHUD.new()) as RaceHUD
	await frames(2)
	hud.bind(car, race, null)
	await frames(2)
	var normal: int = hud.draw_count()
	hud.wait_for_countdown()
	await frames(2)
	check(hud.draw_count() < normal, "gauges on screen before the countdown (%d draws, %d in the race)" % [hud.draw_count(), normal])
	race.countdown_tick.emit(0)
	await frames(2)
	check(hud.get("_intro") == false, "GO did not bring the gauges")
	race.free()
	car.free()
	await cleanup([hud])
	_end()


## The countdown is a start gantry now: one lamp per second over a rule that fills with them, GO green with a
## burst, then the whole thing fades. The race HUD steps aside for it and comes back at GO.
func test_countdown_gantry_lights_rule_and_go() -> void:
	_begin(false)
	var race = load(MOCK_RACE).new()
	var car := ArcadeCar.new()
	race.rivals.append(car)
	var hud: RaceHUD = add(RaceHUD.new()) as RaceHUD
	await frames(2)
	hud.bind(car, race, null)
	await frames(2)
	check(hud.get("_intro") == false, "no countdown yet: the HUD is not in intro mode")
	var normal: int = hud.draw_count()
	race.countdown_tick.emit(3)
	await frames(2)
	check(hud.get("_intro") == true, "the countdown takes the screen")
	check(int(hud.get("_cd_step")) == 1, "one lamp lit at 3")
	check(hud.call("_rule_fill") < 0.34, "the rule is under a third at the start of 3")
	var intro_draws: int = hud.draw_count()
	check(intro_draws < normal, "the countdown frame is lighter than the race HUD (%d vs %d)" % [intro_draws, normal])
	check(intro_draws <= RaceHUD.HUD_DRAW_BUDGET, "the countdown stays inside the HUD draw budget (%d)" % intro_draws)
	metric("countdown_draws", intro_draws)
	race.countdown_tick.emit(2)
	await frames(30)
	check(int(hud.get("_cd_step")) == 2, "two lamps lit at 2")
	var half: float = hud.call("_rule_fill")
	check(half > 0.33 and half <= 0.67, "the rule is in the second third at 2 (%.2f)" % half)
	race.countdown_tick.emit(1)
	await frames(30)
	check(int(hud.get("_cd_step")) == 3, "three lamps lit at 1")
	race.countdown_tick.emit(0)
	await frames(2)
	check(hud.get("_intro") == false, "GO brings the HUD back")
	check(float(hud.get("_go_t")) >= 0.0, "GO starts the burst clock")
	check(is_equal_approx(hud.call("_rule_fill"), 1.0), "the rule is full at GO")
	await frames(int((RaceHUD.COUNTDOWN_HOLD_S + RaceHUD.COUNTDOWN_FADE_S) * 60.0) + 6)
	check(hud.get("_cd_active") == false, "the countdown ends after its fade")
	check(hud.get_readout().get("countdown_visible", true) == false, "the countdown readout is cleared")
	race.free()
	car.free()
	await cleanup([hud])
	_end()


## The go word keeps to the middle of the frame in every language: "BAŞLA" at the digits' size covered the standings.
func test_go_word_stays_off_the_standings() -> void:
	for phone: bool in [false, true]:
		await _check_launch_text(phone)


func _check_launch_text(phone: bool) -> void:
	_begin(phone)
	var race = load(MOCK_RACE).new()
	var car := ArcadeCar.new()
	race.rivals.append(car)
	var hud: RaceHUD = add(RaceHUD.new()) as RaceHUD
	await frames(2)
	hud.bind(car, race, null)
	var text: HudText = hud.get("_countdown") as HudText
	var frame_w: float = (hud.get("_frame") as Control).size.x
	for l: String in ["tr", "en", "es", "ca"]:
		Settings.set_language(l)
		race.countdown_tick.emit(3)
		check(text.scale <= RaceHUD.COUNTDOWN_BASE, "%s: first digit frame must clear the lamps" % l)
		await frames(20)
		check(is_equal_approx(text.scale, RaceHUD.COUNTDOWN_BASE), "%s: the digits keep their size (%.2f)" % [l, text.scale])
		race.countdown_tick.emit(0)
		for i: int in 20:
			check(text.width() * text.scale <= frame_w * RaceHUD.COUNTDOWN_MAX_W + 1.0, "%s: GO covers standings on frame %d" % [l, i])
			await frames(1)
		var w: float = text.width() * text.scale
		check(text.text == I18n.t("hud.go") and w <= frame_w * RaceHUD.COUNTDOWN_MAX_W + 1.0, "%s: '%s' is %.0f wide in a frame of %.0f" % [l, text.text, w, frame_w])
	race.free()
	car.free()
	await cleanup([hud])
	_end()


## The countdown composition fits the frame it is drawn in, desktop and phone: lamps over the numeral, the rule
## under it, the caption still on screen.
func test_countdown_layout_fits_desktop_and_phone() -> void:
	for phone: bool in [false, true]:
		MSTheme.set_phone(phone)
		var tag: String = "phone" if phone else "desktop"
		var vp := Vector2(2796.0, 1290.0) if phone else Vector2(1920.0, 1080.0)
		var sz: Vector2 = RaceHUD.frame_size(vp)
		var lay: Dictionary = RaceHUD.countdown_layout(sz, Vector2(420.0, 280.0))
		var beam: Rect2 = lay["beam"]
		var rule: Rect2 = lay["rule"]
		var cap_y: float = lay["caption_y"]
		check(beam.position.y > 0.0, "%s: the gantry is on screen" % tag)
		check(beam.end.y < rule.position.y, "%s: lamps above the rule" % tag)
		check(rule.end.y + 24.0 <= sz.y, "%s: the caption fits under the rule" % tag)
		check(rule.position.x >= 0.0 and rule.end.x <= sz.x, "%s: the rule fits the width (%s of %s)" % [tag, rule, sz])
		check(cap_y > rule.end.y, "%s: the caption sits under the rule" % tag)
	MSTheme.set_phone(false)


## Shift lamps: one more per fifth of the revs, all at the limiter, input clamped.
func test_shift_lamps_follow_the_revs() -> void:
	check(RaceHUD.shift_lit(0.0) == 0, "no lamp off the throttle")
	check(RaceHUD.shift_lit(0.21) == 1, "first lamp just past a fifth")
	check(RaceHUD.shift_lit(0.6) == 3, "three lamps at 60 percent")
	check(RaceHUD.shift_lit(1.0) == RaceHUD.SHIFT_LIGHTS, "all lamps at the limiter")
	check(RaceHUD.shift_lit(-2.0) == 0 and RaceHUD.shift_lit(3.0) == RaceHUD.SHIFT_LIGHTS, "input is clamped")


## Results: the finish-line checker is a flag of alternating cells inside its strip, and a win puts the place
## numeral in as a ghost and turns the subtitle gold.
func test_results_finish_checker_and_victory_marks() -> void:
	var strip := Rect2(Vector2(10.0, 20.0), Vector2(60.0, 12.0))
	var squares: Array[Rect2] = ResultsScreen.checker_rects(strip, 6.0)
	check(squares.size() == 10, "10 by 2 checker cells, half painted: %d" % squares.size())
	for sq: Rect2 in squares:
		check(strip.encloses(sq), "checker square %s inside the strip" % sq)
	_begin(false)
	GameState.open_profile("user://test_ui_r12_countdown_profile.json")
	GameState.reset_profile()
	var screen: ResultsScreen = add(load(RESULTS).instantiate()) as ResultsScreen
	await frames(2)
	var rows: Array[Dictionary] = [{"name": "A", "position": 1, "total_time": 70.0, "best_lap": 20.0, "is_player": true}]
	screen.show_results(rows, {"cash": 10, "rep": 1, "stars": 3})
	check(screen.get_subtitle_text() == I18n.t("results.won"), "a win reads YOU WON")
	check((screen.get("_subtitle") as HudText).color.is_equal_approx(MSTheme.GOLD), "a win's subtitle is gold")
	await cleanup([screen])
	for p: String in ["user://test_ui_r12_countdown_profile.json", "user://test_ui_r12_countdown_profile.json.bak", "user://test_ui_r12_countdown_profile.json.tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	_end()


## Results: the reward-panel marks stay clear of the text block and the text ends inside the panel.
func test_results_reward_marks_do_not_collide() -> void:
	_begin(false)
	GameState.open_profile("user://test_ui_r12_countdown_profile.json")
	GameState.reset_profile()
	var screen: ResultsScreen = add(load(RESULTS).instantiate()) as ResultsScreen
	await frames(2)
	var rows: Array[Dictionary] = []
	for i: int in 6:
		rows.append({"name": "D%d" % i, "position": i + 1, "total_time": 70.0 + float(i), "best_lap": 20.0 + float(i), "is_player": i == 2})
	screen.show_results(rows, {"cash": 12400, "rep": 85, "stars": 3, "xp": 120, "level": 3})
	await frames(2)
	var panel: Rect2 = screen.call("_local_rect", screen.get("_reward_slot"))
	var hero: HudText = screen.get("_hero_pos")
	var cash_cap: HudText = screen.get("_cash_caption")
	check(hero.pos.y + hero.height() + 5.0 <= cash_cap.pos.y, "the hero base rule sits above the CASH caption")
	var rep_val: HudText = screen.get("_rep_val")
	check(rep_val.pos.y + rep_val.height() <= panel.end.y + 1.0, "the REP value ends inside the panel: %s in %s" % [rep_val.pos, panel])
	await cleanup([screen])
	for p: String in ["user://test_ui_r12_countdown_profile.json", "user://test_ui_r12_countdown_profile.json.bak", "user://test_ui_r12_countdown_profile.json.tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	_end()
