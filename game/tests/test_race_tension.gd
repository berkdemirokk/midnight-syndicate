extends "res://tests/test_case.gd"
## Directive #055 B: the bounded leader ease and the hunt of a player who is not leading (AIDriver, RaceScene.configure_rival,
## the event rows of the first three career races). Pure driver maths, no scene: every limit has its own check.

const TENSION_EVENTS: Array[String] = ["ortakoy_night", "wharf_sprint", "neon_strip_circuit"]
const DT: float = 1.0 / 60.0


func _leader(left_m: float = 1000.0) -> AIDriver:
	var d := AIDriver.new()
	d.skill = 0.9
	d.leader_ease_max = 0.5  ## deliberately above the limit: the code must cut it to 5 %
	d.set_race_left(left_m)
	return d


func _run_ease(d: AIDriver, gap_ahead_m: float, seconds: float) -> void:
	d.set_reference_gap(-gap_ahead_m)
	for i: int in int(seconds / DT):
		d.tick_leader_ease(DT)


func test_leader_ease_is_capped_at_five_percent() -> void:
	var d: AIDriver = _leader()
	_run_ease(d, 150.0, 6.0)
	check_range(d.get_rubber_band(), 0.95 - 0.0001, 0.95 + 0.0001, "a leader 150 m ahead eases by exactly the 5 % cap")
	check(d.skill * d.get_rubber_band() * d.get_pack_factor() >= d.skill * 0.95 - 0.0001, "the pack effect adds no second cut to a leader")
	d.free()


func test_leader_ease_only_above_60_m_and_released_under_25_m() -> void:
	var d: AIDriver = _leader()
	_run_ease(d, 55.0, 5.0)
	check(is_equal_approx(d.get_rubber_band(), 1.0), "a leader 55 m ahead is not eased")
	_run_ease(d, 61.0, 5.0)
	check_range(d.get_rubber_band(), 0.95 - 0.0001, 0.95 + 0.0001, "a leader 61 m ahead is eased")
	_run_ease(d, 40.0, 5.0)
	check_range(d.get_rubber_band(), 0.95 - 0.0001, 0.95 + 0.0001, "between 25 and 60 m the ease keeps its state (no flicker)")
	_run_ease(d, 24.0, 5.0)
	check(is_equal_approx(d.get_rubber_band(), 1.0), "a leader 24 m ahead is released")
	_run_ease(d, 40.0, 5.0)
	check(is_equal_approx(d.get_rubber_band(), 1.0), "and stays released until the gap passes 60 m again")
	d.free()


func test_leader_ease_ramps_over_at_least_two_seconds() -> void:
	var d: AIDriver = _leader()
	var worst_step: float = 0.0
	var prev: float = d.get_rubber_band()
	d.set_reference_gap(-100.0)
	var t_full: float = -1.0
	for i: int in 600:
		d.tick_leader_ease(DT)
		var b: float = d.get_rubber_band()
		worst_step = maxf(worst_step, absf(b - prev))
		prev = b
		if t_full < 0.0 and b <= 0.95 + 0.0001:
			t_full = float(i + 1) * DT
	check(t_full >= 2.0 - 0.02, "the ease reached its full cut after %.2f s, under 2 s" % t_full)
	check(worst_step <= 0.05 / 2.0 * DT + 0.00001, "one tick moved the ease by %.5f: faster than 5 %% over 2 s" % worst_step)
	d.set_reference_gap(-10.0)  # released: ramps back at the same rate
	var t_back: float = -1.0
	for i: int in 600:
		d.tick_leader_ease(DT)
		if t_back < 0.0 and d.get_rubber_band() >= 1.0 - 0.0001:
			t_back = float(i + 1) * DT
	check(t_back >= 2.0 - 0.02, "the ease was gone after %.2f s, under 2 s" % t_back)
	d.free()


func test_leader_ease_never_in_the_last_200_m() -> void:
	var d: AIDriver = _leader(1000.0)
	_run_ease(d, 150.0, 5.0)
	d.set_race_left(199.0)
	_run_ease(d, 150.0, 3.0)
	check(is_equal_approx(d.get_rubber_band(), 1.0), "no ease with 199 m left")
	d.set_race_left(201.0)
	_run_ease(d, 150.0, 3.0)
	check_range(d.get_rubber_band(), 0.95 - 0.0001, 0.95 + 0.0001, "ease again with 201 m left")
	var e := AIDriver.new()  ## a limit set to nothing in the data does not shorten the last stretch
	e.leader_ease_max = 0.05
	e.leader_ease_end_m = 0.0
	e.set_race_left(100.0)
	_run_ease(e, 150.0, 3.0)
	check(is_equal_approx(e.get_rubber_band(), 1.0), "leader_ease_end_m cannot be set under 200 m")
	e.free()
	d.free()


func test_leader_ease_off_by_default_and_for_a_boss() -> void:
	var d := AIDriver.new()
	check(is_zero_approx(d.leader_ease_max) and is_zero_approx(d.hunt_gain), "the tension settings are off in a plain driver")
	RaceScene.configure_rival(d, 0.9, true, 0.0, 0.0, 0.12, EventCatalog.find("ortakoy_night"))
	check(is_zero_approx(d.leader_ease_max) and is_zero_approx(d.hunt_gain), "a boss ignores the event's tension keys")
	RaceScene.configure_rival(d, 0.9, false, 0.0, 0.0, 0.12, EventCatalog.find("overpass_duel"))
	check(is_zero_approx(d.leader_ease_max) and is_zero_approx(d.hunt_gain), "an event without the keys keeps the base behaviour")
	d.free()


## No rival is ever driven faster than its planned line speed by the catch-up of these races: skill x rubber band x pack
## stays at or under 1.0 for every gap, every skill and every time of the race, hunting or not, and also while the player leads
## (the chase pace, chase_speed, is 0.98 in these rows: it was 1.02, which with the early pack boost went over the plan).
func test_no_rival_exceeds_the_planned_speed() -> void:
	var worst: float = 0.0
	for id: String in TENSION_EVENTS:
		var ev: Dictionary = EventCatalog.find(id)
		for base: float in (ev["skills"] as Array):
			for hard: float in [1.0, 1.08]:
				var d := AIDriver.new()
				RaceScene.configure_rival(d, float(base) * hard, false, float(ev.get("rubber", 0.0)), float(ev.get("rubber_gap", 0.0)), 0.12, ev)
				check(d.leader_ease_max > 0.0 and d.hunt_gain > 0.0, "%s: the tension keys reach the driver" % id)
				for hunting: bool in [false, true]:
					d.hunt = hunting
					d.chase_leader = false
					for t: float in [0.0, 8.0, 13.0, 20.0, 40.0]:
						d._race_t = t
						for gap: float in [-400.0, -150.0, -61.0, -30.0, -5.0, 0.0, 3.0, 8.0, 12.0, 25.0, 35.0, 45.0, 80.0, 400.0]:
							d.set_reference_gap(gap)
							if gap < 0.0:
								d.set_race_left(1000.0)
								for i: int in 300:
									d.tick_leader_ease(DT)
							for lead: bool in [false, true]:
								d.chase_leader = lead
								for attack: float in [0.0, 1.0]:
									d._attack_t = attack
									var share: float = d.skill * d.get_rubber_band() * d.get_pack_factor()
									worst = maxf(worst, share)
									if share > 1.0 + 0.00001:
										failures.append("%s skill %.3f gap %.0f t %.0f hunt %s lead %s: %.4f of the planned speed" % [id, d.skill, gap, t, str(hunting), str(lead), share])
				d.free()
	metric("worst_plan_share", snappedf(worst, 0.0001))


func test_hunt_waits_for_the_grid_to_clear_and_needs_a_player_ahead() -> void:
	var d := AIDriver.new()
	d.skill = 0.7
	d.hunt_gain = 0.1
	d.hunt = true
	d.set_reference_gap(15.0)
	d._race_t = 5.0
	var plain: float = d.get_rubber_band()
	d._race_t = 20.0
	check(d.get_rubber_band() > plain + 0.001, "a rival 15 m behind the player hunts after 12 s")
	check(d.get_rubber_band() <= 1.0 + 0.1 * (0.98 / 0.7 - 1.0) + 0.0001, "the hunt is a tenth of the way to 0.98 of the plan")
	d.set_reference_gap(55.0)
	var far: float = d.get_rubber_band()
	d.hunt = false
	check(is_equal_approx(far, d.get_rubber_band()), "beyond 40 m only the plain rubber band acts")
	d.hunt = true
	d.chase_leader = true
	d.skill = 0.7
	d.set_reference_gap(30.0)
	check(d.get_rubber_band() > 1.2, "a player who leads is still chased at the chase pace")
	d.free()
