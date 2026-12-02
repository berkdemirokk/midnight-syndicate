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
	GameState.open_profile(prev)
	for p: String in [SAVE, SAVE + ".bak", SAVE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func test_player_ai_settings_and_drift_techniques_are_well_formed() -> void:
	var ai := AIDriver.new()
	for k: String in BOT.PLAYER_AI:
		check(ai.get(k) != null, "PLAYER_AI names an AIDriver setting: " + k)
	check(ai.lane_slack_lag_s == 0.0, "the rivals keep the lane slack as it was: the lag is the bot own setting")
	ai.free()
	check(BOT.DRIFT_TECHNIQUES.size() == 6, "six drift techniques, one per try")
	for t: Array in BOT.DRIFT_TECHNIQUES:
		check(t.size() == 8, "a drift technique has its 8 values")


func test_drift_events_take_the_agile_car() -> void:
	var prev: String = GameState.save_path
	GameState.open_profile(SAVE)
	GameState.reset_profile()
	GameState.own_car("kestrel_revenant")
	var bot: Node = BOT.new()
	check(bot._drift_car() == "kestrel_revenant", "one car owned: that car")
	GameState.own_car("bosfor_yildirim")
	check(bot._drift_car() == "bosfor_yildirim", "the shorter wheelbase within 90 % of the top speed beats the faster car")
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


## Coverage: the bot's event list is every event of every built track (85), a side-district qualifier passes only with the
## podium its boss asks for, and a city pack event follows its own ladder (a podium, the last one a finish, a boss a win).
func test_coverage_list_and_side_district_and_city_rules() -> void:
	var ids: Array[String] = BOT.all_event_ids()
	check(ids.size() == 85 and ids.has("nisantasi_duel") and ids.has("bcn_sitges_championship"), "85 events, side districts and Barcelona included")
	var prev: String = GameState.save_path
	GameState.open_profile(SAVE)
	GameState.reset_profile()
	GameState.record_result("yildirim_simit", 150.0, 4)
	check(not BOT.passed("yildirim_simit"), "an open qualifier finished 4th does not count for its boss")
	GameState.record_result("yildirim_simit", 150.0, 3)
	check(BOT.passed("yildirim_simit"), "a podium does")
	GameState.record_result("bcn_eixample_sprint", 60.0, 4)
	check(not BOT.passed("bcn_eixample_sprint") and not GameState.is_event_unlocked("bcn_eixample_circuit"), "a Barcelona race off the podium opens nothing")
	GameState.record_result("bcn_eixample_sprint", 60.0, 2)
	check(BOT.passed("bcn_eixample_sprint") == GameState.is_event_unlocked("bcn_eixample_circuit"), "the bot's Barcelona pass is the city ladder's gate")
	GameState.open_profile(prev)
	for p: String in [SAVE, SAVE + ".bak", SAVE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func test_further_tries_rotate_through_the_fastest_cars() -> void:
	var prev: String = GameState.save_path
	GameState.open_profile(SAVE)
	GameState.reset_profile()
	var bot: Node = BOT.new()
	var only: String = GameState.get_selected_car()
	check(bot._car_for_try(5) == only, "one car owned: that car on every try")
	GameState.own_car("kestrel_strike")
	GameState.own_car("kestrel_revenant")
	check(bot._car_for_try(3) == "kestrel_revenant", "the first further try keeps the fastest car")
	check(bot._car_for_try(4) == "kestrel_strike", "the next one tries the second fastest")
	bot.free()
	GameState.open_profile(prev)
	for p: String in [SAVE, SAVE + ".bak", SAVE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
