extends "res://tests/test_case.gd"

const GS = preload("res://core/game_state.gd")
const PATH := "user://test_calendar_rewards.json"


func _wipe() -> void:
	for suffix: String in ["", ".bak", ".tmp", ".bak.tmp"]:
		if FileAccess.file_exists(PATH + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH + suffix))


func test_paid_with_player_finish_once_even_after_reload() -> void:
	_wipe()
	var gs := GS.new()
	gs.open_profile(PATH)
	gs.profile.erase("race_goals")
	gs.save_profile()
	gs.open_profile(PATH)
	check(not gs.race_goals().daily_done, "old saves can earn the daily goal")
	gs.record_result("wharf_sprint", 77.0, 2)
	gs.record_result(GS.FREE_RACE.EVENT_ID, 60.0, 1, -1.0, true)
	gs.record_result("practice", 60.0, 1, -1.0, true)
	check(not gs.race_goals().daily_done, "simulation, free race and uncatalogued practice do not count")
	var cash: int = gs.get_cash()
	var earned: int = gs.profile.stats.cash_earned
	var paid: Dictionary = gs.record_result("wharf_sprint", 72.0, 2, -1.0, true)
	var gain := int(paid.cash) + GS.DAILY_CASH
	check(paid.get("daily_bonus") == GS.DAILY_CASH and not paid.has("weekly_bonus"), "first eligible finish pays daily")
	gs.open_profile(PATH)
	check(gs.get_cash() == cash + gain and gs.profile.stats.cash_earned == earned + gain, "award and stats persist together")
	var repeat: Dictionary = gs.record_result("wharf_sprint", 70.0, 1, -1.0, true)
	check(not repeat.has("daily_bonus") and gs.race_goals().weekly_days == 1, "second finish today does not pay twice")
	gs.free()
	_wipe()


func test_distinct_days_monday_reset_and_no_rollback_payout() -> void:
	var gs := GS.new()
	gs.profile = gs.default_profile()
	var monday := int(Time.get_unix_time_from_datetime_string("2025-12-29") / 86400)
	var cash: int = gs.get_cash()
	for offset: int in [0, 0, 2, 1, 4, 5, 6]:
		var award := {}
		gs._pay_race_goals(award, monday + offset)
		check(award.has("weekly_bonus") == (offset == 4), "third distinct day pays once across New Year")
	check(gs.get_cash() == cash + 5 * GS.DAILY_CASH + GS.WEEKLY_CASH, "same day and rollback never duplicate rewards")
	check(gs.race_goals(monday + 6).weekly_done and gs.race_goals(monday + 6).weekly_days == 3, "Sunday status stays capped")
	check(gs.race_goals(monday + 7).weekly_days == 0, "next Monday resets before the next race")
	gs.profile.cash = GS.MAX_CASH - 120
	var last := {}
	gs._pay_race_goals(last, monday + 7)
	check(last.get("daily_bonus") == 120 and gs.get_cash() == GS.MAX_CASH, "reports only the amount actually credited")
	gs.free()
