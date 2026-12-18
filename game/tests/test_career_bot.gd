extends "res://tests/test_case.gd"
## The career playthrough bot's pass rule (devtools/career_bot.gd) must follow the game's own gates, or its log
## reports events as blocked that the game does not block.

const BOT: GDScript = preload("res://devtools/career_bot.gd")
const SAVE: String = "user://test_career_bot_save.json"


func test_pass_rule_follows_the_gates() -> void:
	var prev: String = GameState.save_path
	GameState.open_profile(SAVE)
	GameState.reset_profile()
	check(not BOT.passed("wharf_sprint"), "nothing is passed on a new profile")
	GameState.record_result("wharf_sprint", 80.0, 4)
	check(not BOT.passed("wharf_sprint"), "a finish off the podium does not open the next ladder race")
	GameState.record_result("wharf_sprint", 78.0, 2)
	check(BOT.passed("wharf_sprint") and GameState.is_event_unlocked("neon_strip_circuit"), "a podium does")
	GameState.add_rep(DistrictCatalog.rep_needed(1))
	GameState.record_result("overpass_duel", 130.0, 2)
	check(not BOT.passed("overpass_duel"), "a boss must be won")
	GameState.record_result("overpass_duel", 125.0, 1)
	check(BOT.passed("overpass_duel"), "a boss win passes")
	# drift_harbour is followed by elim_wharf, which has its own gate (unlock_after): one star is all it takes
	check(not EventCatalog.unlock_gate(EventCatalog.next_id("drift_harbour")).is_empty(), "the event after drift_harbour has its own gate")
	GameState.record_result("drift_harbour", 60.0, 1, 300.0)
	check(BOT.passed("drift_harbour"), "a finished drift session passes when nothing waits on its stars")
	# An open row gates nothing (the game skips it in is_event_unlocked), so one star passes it although next_id names a ladder event
	GameState.record_result("yildirim_okul_drift", 60.0, 1, 130.0)
	check(GameState.event_stars("yildirim_okul_drift") == 1 and BOT.passed("yildirim_okul_drift"), "a finished open drift session passes")
	GameState.record_result("yildirim_isinma", 85.0, 1)
	check(not BOT.passed("yildirim_isinma"), "an open row that is a side qualifier still needs the podium its boss asks for")
	GameState.open_profile(prev)
	for p: String in [SAVE, SAVE + ".bak", SAVE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func test_max_upgrade_restores_balance_before_cash_argument() -> void:
	var prev: String = GameState.save_path
	_fresh()
	var car := "noctra_sable"
	GameState.own_car(car)
	GameState.select_car(car)
	var before := GameState.get_cash()
	BOT._max_upgrade(car)
	GameState.add_cash(1234)
	check(GameState.get_cash() == before + 1234, "maxup leaves only the requested cash")
	for part: String in GameState.UPGRADE_PARTS:
		check(GameState.get_upgrade_level(car, part) == GameState.MAX_UPGRADE_LEVEL, part)
	_cleanup_save(prev)


func test_bot_aims_through_the_gap_and_resumes_its_lane() -> void:
	var pm := PursuitMode.new()
	var track := Track.new()
	track.length = 1000.0
	pm._track = track
	pm._active = true
	pm._player_s = 920.0
	var ai := AIDriver.new()
	ai._track = track
	ai._shift = 1.0
	ai._p_lane = 0.5
	var normal := -0.4
	check(BOT.pursuit_lane(ai, pm, normal, 40.0) == normal, "no barrier keeps the configured lane")
	var block := Roadblock.new()
	pm.roadblock = block
	block.progress = 70.0
	for gap: float in [-4.75, 5.25]:
		block.gap_lateral = gap
		var offset: float = BOT.pursuit_lane(ai, pm, normal, 40.0)
		check(is_equal_approx(offset + ai._shift + ai._p_lane * ai.p_lane_max, gap), "aim at the actual gap across the lap seam")
	pm._player_s = block.progress + Roadblock.CAR_BEHIND_M
	check(BOT.pursuit_lane(ai, pm, normal, 40.0) != normal, "hold the gap past the parked cars")
	pm._player_s = block.progress + 12.0
	check(BOT.pursuit_lane(ai, pm, normal, 40.0) == normal, "resume the regular lane before despawn")
	pm._player_s = 35.0
	pm._active = false
	check(BOT.pursuit_lane(ai, pm, normal, 40.0) == normal, "no steering override after the chase")
	block.free()
	ai.free()
	pm.free()
	track.free()


func test_player_ai_settings_and_drift_techniques_are_well_formed() -> void:
	var ai := AIDriver.new()
	for k: String in BOT.PLAYER_AI:
		check(ai.get(k) != null, "PLAYER_AI names an AIDriver setting: " + k)
	check(ai.lane_slack_lag_s == 0.0, "the rivals keep the lane slack as it was: the lag is the bot own setting")
	check(not ai.pass_held and ai.shift_stop_curvature == 0.008 and ai.corner_hold_curvature == 0.006, "the rivals keep their pass rule: the racecraft settings are the bot own")
	ai.free()
	check(BOT.DRIFT_TECHNIQUES.size() == 6, "six drift techniques, one per try")
	for t: Array in BOT.DRIFT_TECHNIQUES:
		check(t.size() == 5, "a drift technique has its 5 values")


func test_drift_events_take_the_agile_car() -> void:
	var prev: String = GameState.save_path
	GameState.open_profile(SAVE)
	GameState.reset_profile()
	GameState.own_car("kestrel_revenant")
	var bot: Node = BOT.new()
	check(bot._drift_car() == "kestrel_revenant", "one car owned: that car")
	GameState.own_car("bosfor_yildirim")
	check(bot._drift_car() == "bosfor_yildirim", "the shorter wheelbase within 90 % of the top speed beats the faster car")
	GameState.own_car("kestrel_vanta")
	check(bot._drift_car() == "kestrel_vanta", "same wheelbase: the car with less drive force per kg")
	bot.free()
	GameState.open_profile(prev)
	for p: String in [SAVE, SAVE + ".bak", SAVE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func test_player_styles_name_aidriver_settings() -> void:
	var ai := AIDriver.new()
	check(BOT.PLAYER_STYLES.size() >= 2, "more than one style to replay with")
	for st: Dictionary in BOT.PLAYER_STYLES:
		for k: String in st:
			check(ai.get(k) != null, "a style names an AIDriver setting: " + k)
	ai.free()


func _fresh() -> void:
	GameState.open_profile(SAVE)
	GameState.reset_profile()


## The defence clocks restart: a test that records dozens of results is not about the 12-race defence rule.
func _no_defence() -> void:
	for d: Variant in GameState.owned_districts():
		(GameState.profile["district_clock"] as Dictionary)[str(d)] = int((GameState.profile["stats"] as Dictionary)["races"])


func _cleanup_save(prev: String) -> void:
	GameState.open_profile(prev)
	for p: String in [SAVE, SAVE + ".bak", SAVE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func test_side_qualifiers_and_city_events_follow_their_gates() -> void:
	var prev: String = GameState.save_path
	_fresh()
	# yildirim_simit is open, but the district boss asks a podium in it: a finish is not a pass
	GameState.record_result("yildirim_simit", 90.0, 4)
	check(not BOT.passed("yildirim_simit"), "a finish off the podium does not pass a side qualifier")
	GameState.record_result("yildirim_simit", 85.0, 2)
	check(BOT.passed("yildirim_simit"), "a podium passes it")
	# a city pack follows its own ladder: podium to open the next event, a win after a boss, a finish for the last
	var ladder: Array[String] = CityCatalog.raceable_event_ids("barcelona")
	check(ladder.size() == 12, "Barcelona has 12 raceable events (%d)" % ladder.size())
	check(not CityCatalog.is_purchasable("barcelona"), "Barcelona is not purchasable")
	GameState.record_result("bcn_eixample_sprint", 80.0, 4)
	check(not BOT.passed("bcn_eixample_sprint"), "a city finish off the podium does not pass")
	GameState.record_result("bcn_eixample_sprint", 78.0, 3)
	check(BOT.passed("bcn_eixample_sprint") and GameState.is_event_unlocked("bcn_eixample_circuit"), "a city podium does and opens the next event")
	GameState.record_result("bcn_eixample_duel", 130.0, 2)
	check(not BOT.passed("bcn_eixample_duel"), "a city boss must be won")
	GameState.record_result("bcn_sitges_championship", 200.0, 4)
	check(BOT.passed("bcn_sitges_championship") or EventCatalog.is_boss("bcn_sitges_championship"), "the last city event")
	_cleanup_save(prev)


func test_next_event_walks_the_side_districts_in_order() -> void:
	var prev: String = GameState.save_path
	_fresh()
	GameState.add_rep(20000)
	var duel: int = EventCatalog.index_of("yildirim_duel")
	for i: int in duel:  # the whole ladder before the Istanbul side districts, won
		var id: String = EventCatalog.id_at(i)
		if not EventCatalog.is_open(id):
			GameState.record_result(id, 30.0, 1, 2000.0)
	var bot: Node = BOT.new()
	_no_defence()
	var pick: Array = bot.call("_next_event")
	check(pick.size() == 2 and str(pick[0]) == "yildirim_simit" and str(pick[1]) == "ladder", "the Yildirim duel waits on its qualifiers: first %s" % str(pick))
	for q: String in DistrictCatalog.qualifiers(6):
		GameState.record_result(q, 30.0, 2)
	_no_defence()
	pick = bot.call("_next_event")
	check(str(pick[0]) == "yildirim_duel", "all four qualifiers on the podium: the duel (%s)" % str(pick))
	GameState.record_result("yildirim_duel", 120.0, 1)
	_no_defence()
	pick = bot.call("_next_event")
	check(str(pick[0]) == "dolapdere_sprint", "the Yildirim duel opens Dolapdere (%s)" % str(pick))
	bot.free()
	_cleanup_save(prev)

