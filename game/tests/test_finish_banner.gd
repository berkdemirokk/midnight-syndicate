extends "res://tests/test_case.gd"
## The finish beat: a banner with place and time at the line, minor chips and the gap board stepping aside, the touch
## pads and pause button hidden from the line on and back on a fresh binding; results keep the car's lower frame open.

const MOCK_RACE: String = "res://devtools/scenarios/ui_mock_race.gd"
const RESULTS: String = "res://ui/menus/results_screen.tscn"
const Fit = preload("res://tests/helpers/ui_fit.gd")


func test_banner_shows_place_and_time_and_hides_chips() -> void:
	var lang: String = Settings.language
	var motion: String = Settings.reduced_motion
	Settings.set_language("en")
	var race = load(MOCK_RACE).new()
	race.fake_position = 2
	race.fake_cars = 4
	var car := ArcadeCar.new()
	race.rivals.append(car)
	var hud: RaceHUD = add(RaceHUD.new()) as RaceHUD
	await frames(1)
	hud.bind(car, race, null)
	await frames(2)
	check(hud.get_readout().get("finished_visible", false) == false, "no banner before the line")
	hud._cap_a = 0.0
	hud._flash_bank("PASSED BY SELIM", MSTheme.DANGER, true)
	check(hud._callout_y < 0.2, "after the caption, pass notices clear the road")
	hud._flash_bank("BANKED +57")
	check(hud._callout_y == RaceHUD.CALLOUT_Y_K, "ordinary notices keep their position")
	race.player_crossed.emit(53.98)
	await frames(2)
	var r: Dictionary = hud.get_readout()
	check(r.get("finish_place", "") == "2ND", "banner place reads 2ND, got %s" % str(r.get("finish_place")))
	check(r.get("finish_time", "") == "00:53.98", "banner time reads 00:53.98, got %s" % str(r.get("finish_time")))
	check(hud.get("_bank_label").visible == false, "the BANKED chip steps aside under the banner")
	check(hud.get("_sec_hidden") == true, "the standings gap board fades while the banner shows")
	check(hud.get("_finish_place").scale >= RaceHUD.FINISH_PLACE_K, "the place settles from a larger scale")
	await frames(60)
	check(is_equal_approx(hud.get("_finish_place").scale, RaceHUD.FINISH_PLACE_K), "the banner settles at its resting scale")
	Settings.reduced_motion = "off"
	hud.bind(car, race, null)
	check(hud.get("_fin_on") == false, "a fresh binding drops the banner")
	race.player_crossed.emit(60.0)
	await frames(2)
	check(is_equal_approx(hud.get("_finish_place").scale, RaceHUD.FINISH_PLACE_K), "reduced motion off: no scale animation")
	Settings.reduced_motion = "low"
	hud.bind(car, race, null)
	race.player_crossed.emit(61.0)
	await frames(2)
	check(hud.get("_finish_place").scale > RaceHUD.FINISH_PLACE_K, "reduced motion low: still a short settle")
	check(hud.get("_finish_place").scale <= RaceHUD.FINISH_PLACE_K * RaceHUD.FINISH_PUNCH_LOW + 0.001, "reduced motion low: a smaller punch than high")
	Settings.reduced_motion = motion
	Settings.set_language(lang)
	race.free()
	car.free()
	cleanup([hud])
	await frames(1)


func test_touch_pads_hide_at_the_line_and_return_on_bind() -> void:
	var race = load(MOCK_RACE).new()
	var car := ArcadeCar.new()
	race.rivals.append(car)
	var hud: RaceHUD = add(RaceHUD.new()) as RaceHUD
	var touch := TouchControls.new()
	touch.force_visible = true
	hud.add_child(touch)
	await frames(1)
	hud.bind(car, race, null)
	check(touch.visible, "pads show during the race")
	race.player_crossed.emit(50.0)
	check(not touch.visible, "pads and pause button hide when the player crosses")
	touch.visible = true  # the replay's exit turns the layer back on
	check(not touch.visible, "the layer cannot be turned back on after the line")
	hud.bind(car, race, null)
	check(touch.visible, "pads come back on a fresh binding")
	race.free()
	car.free()
	cleanup([hud])
	await frames(1)


func test_results_leave_the_car_visible_16_9() -> void:
	await _plates_end_high(Fit.SIZES[0], false, 0.5)


func test_results_leave_the_car_visible_phone_16_9() -> void:
	await _plates_end_high(Fit.SIZES[0], true, 0.6)


func test_results_leave_the_car_visible_phone_19_5_9() -> void:
	await _plates_end_high(Fit.SIZES[1], true, 0.6)


## The results over the race world: hero and table plates end level and in the top share of the frame, XP and REP
## inside the hero plate, the footer buttons still inside the viewport.
func _plates_end_high(size: Vector2i, phone: bool, max_share: float) -> void:
	MSTheme.set_phone(phone)
	var gs := GDScript.new()
	gs.source_code = "extends Control\nvar results_screen: Node\n"
	gs.reload()
	var host: Control = gs.new() as Control
	var screen: ResultsScreen = (load(RESULTS) as PackedScene).instantiate() as ResultsScreen
	host.add_child(screen)
	host.set("results_screen", screen)  # what RaceScene does: _ready reads it to know the 3D world is behind
	var sv: SubViewport = Fit.host(tree, host, size)
	await frames(2)
	check(screen.get("_over_race") == true, "the screen knows it is over the race world")
	var rows: Array[Dictionary] = []
	for i: int in 4:
		rows.append({"name": "D%d" % i, "position": i + 1, "total_time": 70.0 + float(i), "best_lap": 0.0, "is_player": i == 0})
	screen.show_results(rows, {"cash": 2400, "rep": 85, "stars": 3, "new_best": true, "xp": 120, "level": 3})
	await frames(4)
	var reward: Control = screen.get("_reward_slot") as Control
	var table: Control = screen.get("_table_slot") as Control
	var tag: String = "%s %dx%d" % ["phone" if phone else "desktop", size.x, size.y]
	check(reward.size.y > 0.0 and absf(reward.size.y - table.size.y) < 1.0, "%s: hero and table plates end level (%.0f vs %.0f)" % [tag, reward.size.y, table.size.y])
	var share: float = reward.get_global_rect().end.y / float(size.y)
	check(share < max_share, "%s: the plates end at %.0f%% of the frame, car stays open below (limit %.0f%%)" % [tag, share * 100.0, max_share * 100.0])
	var xp: HudText = screen.get("_xp_tag") as HudText
	var panel: Rect2 = screen.call("_local_rect", reward)
	check(xp.pos.y + xp.height() <= panel.end.y + 1.0, "%s: the XP row ends inside the hero panel" % tag)
	var rep: HudText = screen.get("_rep_val") as HudText
	check(rep.pos.y + rep.height() <= panel.end.y + 1.0, "%s: the REP value ends inside the hero panel" % tag)
	var cash: HudText = screen.get("_cash_val") as HudText
	check(cash.pos.y + cash.height() <= panel.end.y + 1.0, "%s: the CASH value ends inside the hero panel" % tag)
	sv.queue_free()
	await frames(1)
	MSTheme.set_phone(false)
