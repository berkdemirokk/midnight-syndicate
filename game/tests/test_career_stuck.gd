extends "res://tests/test_case.gd"
## Auto-recovery for a wedged player: the wedge rule and the wedge timer in RaceScene.


func test_wedge_rule() -> void:
	check(RaceScene.is_wedged(0.0, 0.0, 0.0), "a standstill with no pedal is wedged")
	check(not RaceScene.is_wedged(0.0, 0.5, 0.0), "holding accelerate is not wedged")
	check(not RaceScene.is_wedged(0.0, 0.0, 0.5), "holding brake or reverse is not wedged")
	check(not RaceScene.is_wedged(40.0, 0.0, 0.0), "a moving car is not wedged")


func test_timer_resets_the_car_after_three_seconds() -> void:
	var t: float = 0.0
	var elapsed: float = 0.0
	var reset_at: float = -1.0
	while elapsed < 5.0 and reset_at < 0.0:
		elapsed += 0.05
		t = RaceScene.stuck_timer_next(t, 0.05, true)
		if t >= RaceScene.STUCK_RESET_S:
			reset_at = elapsed
	check(reset_at > 2.9 and reset_at < 3.2, "a wedged player is reset about 3 s in, got %s" % reset_at)
	check(RaceScene.stuck_timer_next(2.0, 0.05, false) == 0.0, "a moving or pedalled car clears the timer")


func test_pinned_rule() -> void:
	check(RaceScene.is_pinned(8.0, 1.0, 0.0, true), "creeping at 8 km/h against a wall with the throttle held is pinned")
	check(not RaceScene.is_pinned(8.0, 1.0, 0.0, false), "a slow car that touches nothing is just accelerating")
	check(not RaceScene.is_pinned(8.0, 0.0, 0.0, true), "no throttle is the wedge rule, not the pinned rule")
	check(not RaceScene.is_pinned(8.0, 1.0, 1.0, true), "braking or reversing out is not pinned")
	check(not RaceScene.is_pinned(40.0, 1.0, 0.0, true), "a moving car that rubs a wall is not pinned")

