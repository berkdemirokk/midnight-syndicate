extends "res://tests/test_case.gd"
## Economy regressions, isolated from the real save.
const GS: GDScript = preload("res://core/game_state.gd")
const PATH: String = "user://test_economy_chatgpt.json"

func _fresh() -> Node:
	_wipe()
	var gs: Node = GS.new()
	gs.open_profile(PATH)
	return gs

func _wipe() -> void:
	for suffix: String in ["", ".bak", ".tmp", ".bak.tmp"]:
		if FileAccess.file_exists(PATH + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH + suffix))

func test_time_trial_rewards_follow_stars() -> void:
	var gs: Node = _fresh()
	var slow: Dictionary = gs.record_result("midnight_time_trial", 130.0, 1)
	var medium: Dictionary = gs.record_result("midnight_time_trial", 60.0, 1)
	var fast: Dictionary = gs.record_result("midnight_time_trial", 48.0, 1)
	check(slow["cash"] == 2945 and slow["rep"] == 36 and slow["stars"] == 1, "slow trial gets third-tier reward")
	check(medium["cash"] == 5890 and medium["rep"] == 72 and medium["stars"] == 2, "two-star trial gets second-tier reward")
	check(fast["cash"] == 9817 and fast["rep"] == 120 and fast["stars"] == 3, "three-star trial gets top reward")
	check(gs.profile["stats"]["wins"] == 1, "only top-tier time counts as a win")
	check(gs.event_stars("midnight_time_trial") == 3, "best stars preserved")
	var normal: Dictionary = gs.record_result("wharf_sprint", 70.0, 2)
	check(normal["cash"] == 5280 and normal["rep"] == 60, "position event economy unchanged")
	gs.free()
	_wipe()

func test_economy_caps_before_integer_addition() -> void:
	var gs: Node = _fresh()
	gs.add_cash(9223372036854775807)
	gs.add_rep(9223372036854775807)
	check(gs.get_cash() == gs.MAX_CASH, "large cash reward saturates without integer overflow")
	check(gs.get_rep() == gs.MAX_CASH, "large rep reward saturates without integer overflow")
	gs.profile["stats"] = {"races": gs.MAX_CASH, "wins": gs.MAX_CASH, "cash_earned": gs.MAX_CASH}
	gs.record_result("wharf_sprint", 70.0, 1)
	for key: String in ["races", "wins", "cash_earned"]:
		check(gs.profile["stats"][key] == gs.MAX_CASH, "stat saturates: " + key)
	gs.free()
	_wipe()


## The whole career (every event at 1st or the top star tier, cash at mult ^ CASH_MULT_POWER) pays 3.0 to 4.0 times less than
## the cost of all cars and full upgrades: owning everything takes 3 to 4 first-clear careers, replays at 40 percent and
## owned districts at 2.5 percent each lengthening or shortening it (directive #056; it was 1.5 to 2.0 with linear pay,
## cheap upgrades and no replay rate). tools/economy_sim.py reports the same ratio (3.52 on 2026-12-15).
func test_career_cost_ratio_is_in_band() -> void:
	var gs: Node = _fresh()
	var three_star := 0.0
	for ev: Dictionary in EventCatalog.EVENTS:
		three_star += pow(float(ev.get("mult", 1.0)), gs.CASH_MULT_POWER) * gs.REWARD_CASH[0]
		var reward: Dictionary = gs.record_result(ev["id"], 30.0, 1, 100000.0, false, true)
		check(reward.get("stars") == 3 and not reward.has("replay"), "perfect first clear: " + str(ev["id"]))
	var earned: int = gs.get_cash() - gs.STARTER_CASH
	var star_prizes: int = gs.GOALS.reward("stars_35") + gs.GOALS.reward("stars_70")
	check(gs.is_goal_done("stars_35") and gs.is_goal_done("stars_70"), "both collection prizes earned by playing")
	check(gs.is_goal_done("stars_55") and gs.is_goal_done("stars_73"), "perfect clears earn both final garage rewards")
	for award: String in ["garage_150", "garage_210"]:
		check(gs.profile["milestones_paid"].count(award) == 1, award + " paid exactly once")
	gs.open_profile(PATH)
	check(gs.claim_goals()["cash"] == 0 and gs.get_cash() == earned + gs.STARTER_CASH, "no duplicate payout on reload")
	var cost := 0.0
	var active_cost := 0.0
	# Keep the original 30-car pricing benchmark for returning owners.
	for car: Dictionary in CarCatalog.ALL_CARS:
		var prev := cost
		cost += float(car["price"])
		for part: String in gs.UPGRADE_PARTS:
			for lvl: int in gs.MAX_UPGRADE_LEVEL:
				cost += float(gs.upgrade_cost(part, lvl))
		if CarCatalog.DEFAULT_CARS.has(car):
			active_cost += cost - prev
	var ratio: float = cost / three_star
	metric("perfect_career_earned", earned)
	metric("active_cost", active_cost)
	metric("active_cost_ratio", snappedf(active_cost / earned, 0.001))
	check(active_cost <= earned and active_cost > 0.0, "a perfect career can fund the active collection without starting cash, replays, or purchases")
	check(ratio >= 3.0 and ratio <= 4.0, "cost of all cars and upgrades is 3.0-4.0 career runs, got %.2f" % ratio)
	var with_prizes: float = cost / (three_star + star_prizes)
	check(with_prizes >= 3.0 and with_prizes <= 4.0, "30-car economy after new prizes: %.3f" % with_prizes)
	gs.free()
	_wipe()


func test_cash_table_falls_with_place() -> void:
	var gs: Node = _fresh()
	var t: PackedInt32Array = gs.REWARD_CASH
	check(t.size() == 4 and t[0] > t[1] and t[1] > t[2] and t[2] > t[3] and t[3] > 0, "cash table falls with place")
	gs.free()
	_wipe()
