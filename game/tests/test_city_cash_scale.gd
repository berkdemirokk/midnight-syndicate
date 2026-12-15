extends "res://tests/test_case.gd"
## Barcelona economy prototype (BLOCKERS B32): a city pack's "cash_scale" scales the cash of its career events only;
## reputation and XP are paid in full, Istanbul events are untouched, and bad manifest values are rejected.


func test_istanbul_events_are_unscaled() -> void:
	check(is_equal_approx(CityCatalog.cash_scale_of_event("wharf_sprint"), 1.0), "an Istanbul event pays full cash")
	check(is_equal_approx(CityCatalog.cash_scale_of_event("no_such_event"), 1.0), "an unknown id is unscaled")


func test_barcelona_scale_is_in_range() -> void:
	var s: float = CityCatalog.cash_scale_of_event("bcn_eixample_sprint")
	metric("barcelona_cash_scale", s)
	check(s > 0.0 and s < 1.0, "Barcelona events carry the prototype scale, got %.2f" % s)


func test_record_result_scales_cash_not_rep() -> void:
	var saved: String = GameState.save_path
	var path: String = "user://test_city_cash_scale_profile.json"
	GameState.open_profile(path)
	GameState.reset_profile()
	var r: Dictionary = GameState.record_result("bcn_eixample_sprint", 120.0, 1)
	var mult: float = EventCatalog.reward_multiplier("bcn_eixample_sprint")
	var full_cash: int = roundi(GameState.REWARD_CASH[0] * pow(mult, GameState.CASH_MULT_POWER))
	var full_rep: int = roundi(GameState.REWARD_REP[0] * mult)
	var scale: float = CityCatalog.cash_scale_of_event("bcn_eixample_sprint")
	check(int(r.get("cash", -1)) == roundi(GameState.REWARD_CASH[0] * pow(mult, GameState.CASH_MULT_POWER) * scale), "cash is scaled: got %d of %d" % [int(r.get("cash", -1)), full_cash])
	check(int(r.get("rep", -1)) == full_rep, "reputation is paid in full: got %d, want %d" % [int(r.get("rep", -1)), full_rep])
	for p: String in [path, path + ".bak", path + ".tmp", path + ".bak.tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	GameState.open_profile(saved)


func test_manifest_rejects_a_bad_scale() -> void:
	var m: Dictionary = CityCatalog.manifest("barcelona").duplicate(true)
	m["cash_scale"] = 1.5
	var errs: PackedStringArray = CityCatalog.validate(m)
	var found: bool = false
	for e: String in errs:
		found = found or e.begins_with("cash_scale")
	check(found, "cash_scale above 1 is a manifest error")
