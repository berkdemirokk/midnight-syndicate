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
