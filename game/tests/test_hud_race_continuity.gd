extends "res://tests/test_case.gd"
## The same HUD is rebound on retry. Wraparound at the final gate must never restart the progress bar.
const MockRace = preload("res://devtools/scenarios/ui_mock_race.gd")


func test_finish_strip_and_retry() -> void:
	var race := MockRace.new()
	var car := ArcadeCar.new()
	race.rivals.append(car)
	race.total_laps = 2
	race.fake_lap = 2
	race.fake_progress[car.get_instance_id()] = 0.99
	var hud := RaceHUD.new()
	add(hud)
	hud.bind(car, race)
	await frames(2)
	hud.show_moment("RIVAL")
	hud.show_near_miss()
	race.fake_progress[car.get_instance_id()] = 0.0
	race.player_crossed.emit(65.0)
	await frames(2)
	check(is_equal_approx(hud._strip_p, 1.0), "the finish strip wrapped to zero")
	check(hud._ints.get("pct") == 100, "the finish percentage went back a lap")
	check(not hud.get_readout().get("bank_visible", false), "the finish kept a minor callout")
	race.fake_lap = 1
	hud.bind(car, race)
	await frames(2)
	check(is_zero_approx(hud._strip_p), "retry kept the completed lap")
	check(is_zero_approx(hud._callout_t) and is_zero_approx(hud._near_miss_t), "old timers survived retry")
	check(not hud._bank_label.visible, "a previous notice survived into the new race")
	race.free()
	car.free()
	await cleanup([hud])


func test_moment_clears_the_road_and_expires() -> void:
	var hud := RaceHUD.new()
	add(hud)
	await frames(1)
	hud._cap_a = 0.0
	hud.set_gap_guidance(true)
	hud.show_moment("WAIT")
	check(not hud._bank_label.visible, "moment covered roadblock guidance")
	hud.set_gap_guidance(false)
	check(hud._bank_label.visible, "notice did not resume after the barrier")
	hud.show_moment("RIVAL")
	check(hud._callout_y < 0.2, "a knockdown should use the free space over the horizon")
	check(hud._bank_label.visible, "the first notice is missing")
	await frames(22)
	hud.show_moment("SECOND")
	await frames(int(RaceHUD.BANK_FLASH_S * 60.0) - 8)
	check(hud._bank_label.visible, "older tween cleared a replacement notice")
	await frames(14)
	check(not hud._bank_label.visible and not hud.get_readout().get("bank_visible", false), "transparent notice still takes up space")
	hud.show_moment("RETRY")
	hud.show_near_miss()
	hud.bind(null, null)
	check(not hud._bank_label.visible and is_zero_approx(hud._near_miss_t), "rebind kept a flash or a queued near miss")
	await cleanup([hud])
