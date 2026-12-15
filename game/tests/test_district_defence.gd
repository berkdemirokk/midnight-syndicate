extends "res://tests/test_case.gd"
## District defence and milestone rewards: the crew challenges an owned district back after
## DistrictCatalog.DEFENCE_AFTER_RACES career races; the defence race keeps or loses it; a retaken district pays
## nothing again; milestones pay once; all of it survives a restart and saves from before version 6 migrate.

const GS: GDScript = preload("res://core/game_state.gd")
const PROFILE: String = "user://test_district_defence_profile.json"
const BOSS: String = "overpass_duel"  ## district 1

var _saved_path: String = ""


func _begin() -> void:
	_saved_path = GameState.save_path
	_wipe(PROFILE)
	GameState.open_profile(PROFILE)
	GameState.reset_profile()


func _end() -> void:
	_wipe(PROFILE)
	GameState.open_profile(_saved_path)


func _wipe(path: String) -> void:
	for p: String in [path, path + ".bak", path + ".tmp", path + ".bak.tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _write(path: String, data: Dictionary) -> void:
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()


## District 1 conquered on a profile with the reputation for it.
func _conquer() -> Dictionary:
	GameState.add_rep(DistrictCatalog.rep_needed(1))
	return GameState.record_result(BOSS, 100.0, 1)


## n finished career races that are not a boss race (fourth place: no win, no star-driven side effects).
func _race(n: int) -> void:
	for i: int in n:
		GameState.record_result("wharf_sprint", 120.0, 4)


func test_crew_challenges_back_after_the_set_races() -> void:
	_begin()
	_conquer()
	check(DistrictCatalog.status(1) == DistrictCatalog.STATUS_OWNED and not DistrictCatalog.under_attack(1), "a fresh conquest is not under attack")
	_race(DistrictCatalog.DEFENCE_AFTER_RACES - 1)
	check(not DistrictCatalog.under_attack(1), "one race short: still quiet")
	check(DistrictCatalog.races_held(1) == DistrictCatalog.DEFENCE_AFTER_RACES - 1, "races held counts the career races, got %d" % DistrictCatalog.races_held(1))
	_race(1)
	check(DistrictCatalog.under_attack(1) and DistrictCatalog.status(1) == DistrictCatalog.STATUS_DEFEND, "the crew challenges the district back")
	check(GameState.owns_district(1), "nothing is lost before the defence race is run")
	check(DistrictCatalog.next_event(1) == BOSS, "the map sends the player to the defence race")
	_end()


func test_winning_the_defence_keeps_the_district_and_restarts_the_count() -> void:
	_begin()
	_conquer()
	_race(DistrictCatalog.DEFENCE_AFTER_RACES)
	var cash0: int = GameState.get_cash()
	var r: Dictionary = GameState.record_result(BOSS, 100.0, 1)
	check(int(r.get("defended", 0)) == 1 and not r.has("conquered") and not r.has("lost"), "a defence win reports the defence, got %s" % str(r))
	check(GameState.owns_district(1) and not DistrictCatalog.under_attack(1), "the district is kept and quiet again")
	check(DistrictCatalog.races_held(1) == 0, "the count restarts")
	check(GameState.get_cash() == cash0 + int(r["cash"]) + int(r.get("district_income", 0)), "a defence pays the race reward only, no second conquest reward")
	_end()


func test_losing_the_defence_loses_the_district_until_the_boss_is_beaten() -> void:
	_begin()
	var first: Dictionary = _conquer()
	check(int(first.get("conquest_cash", 0)) > 0, "the first conquest pays")
	_race(DistrictCatalog.DEFENCE_AFTER_RACES)
	var cars: int = (GameState.profile["owned_cars"] as Array).size()
	var r: Dictionary = GameState.record_result(BOSS, 100.0, 2)
	check(int(r.get("lost", 0)) == 1 and not GameState.owns_district(1), "second place in the defence race loses the district")
	check(DistrictCatalog.status(1) == DistrictCatalog.STATUS_CHALLENGE, "the boss is open to take it back")
	check((GameState.profile["owned_cars"] as Array).size() == cars, "the trophy car stays with the player")
	var cash0: int = GameState.get_cash()
	var again: Dictionary = GameState.record_result(BOSS, 100.0, 1)
	check(int(again.get("conquered", 0)) == 1 and GameState.owns_district(1), "a boss win takes it back")
	check(int(again["conquest_cash"]) == 0 and str(again["conquest_car"]) == "", "the reward is not paid twice")
	check(GameState.get_cash() == cash0 + int(again["cash"]) + int(again.get("district_income", 0)), "only the race reward is paid on the retake")
	check(DistrictCatalog.races_held(1) == 0, "the count starts again at the retake")
	_end()


func test_boss_replay_outside_a_challenge_changes_nothing() -> void:
	_begin()
	_conquer()
	_race(3)
	var r: Dictionary = GameState.record_result(BOSS, 100.0, 3)
	check(not r.has("lost") and not r.has("defended") and GameState.owns_district(1), "a lost replay of the boss race costs nothing while the district is quiet")
	check(DistrictCatalog.races_held(1) == 4, "the replay is one more career race, got %d" % DistrictCatalog.races_held(1))
	_end()


func test_defence_state_survives_a_restart() -> void:
	_begin()
	_conquer()
	_race(DistrictCatalog.DEFENCE_AFTER_RACES)
	var again: Node = GS.new()
	again.save_path = PROFILE
	again.profile = again._sanitize(again._load_from_disk())
	check((again.profile["owned_districts"] as Array).has(1), "ownership survives")
	check(DistrictCatalog.under_attack(1, again.profile), "the challenge survives the restart")
	check((again.profile["districts_paid"] as Array).has(1), "the paid reward is remembered")
	again.free()
	_end()


func test_milestones_pay_once() -> void:
	_begin()
	check(GameState.claim_milestones()["ids"].is_empty(), "a new profile has no milestone to pay")
	_conquer()  # a win and a district: first_win and district_1
	var cash0: int = GameState.get_cash()
	var paid: Dictionary = GameState.claim_milestones()
	check((paid["ids"] as Array).has("first_win") and (paid["ids"] as Array).has("district_1") and (paid["ids"] as Array).size() == 2, "the first win and the first district are due, got %s" % str(paid["ids"]))
	var want: int = DistrictCatalog.milestone_cash("first_win") + DistrictCatalog.milestone_cash("district_1")
	check(int(paid["cash"]) == want and GameState.get_cash() == cash0 + want, "their cash is paid (%d)" % want)
	check(GameState.claim_milestones()["ids"].is_empty() and GameState.get_cash() == cash0 + want, "a second claim pays nothing")
	var again: Node = GS.new()
	again.save_path = PROFILE
	again.profile = again._sanitize(again._load_from_disk())
	check((again.profile["milestones_paid"] as Array).size() == 2 and int(again.profile["cash"]) == cash0 + want, "paid milestones survive a restart and are not paid on load")
	again.free()
	var total: int = 0
	for m: Dictionary in DistrictCatalog.MILESTONES:
		check(int(m["cash"]) > 0, "milestone %s pays cash" % m["id"])
		total += int(m["cash"])
	var career: float = 0.0
	for ev: Dictionary in EventCatalog.EVENTS:
		career += pow(float(ev.get("mult", 1.0)), GameState.CASH_MULT_POWER) * float(GameState.REWARD_CASH[0])
	check(float(total) < 0.05 * career, "all milestones together stay under 5 %% of a three-star career (%d of %d)" % [total, int(career)])
	_end()


func test_v5_save_migrates_defence_and_milestones() -> void:
	_begin()
	var v5: Dictionary = {
		"version": 5, "cash": 1000, "rep": 900, "owned_cars": [CarCatalog.STARTER], "selected_car": CarCatalog.STARTER,
		"career": {BOSS: {"best_time": 100.0, "best_position": 1, "stars": 3}},
		"stats": {"races": 40, "wins": 12, "cash_earned": 5000},
		"xp": 300, "owned_districts": [1], "boss_passes": [],
	}
	_write(PROFILE, v5)
	var gs: Node = GS.new()
	gs.save_path = PROFILE
	gs.profile = gs._sanitize(gs._load_from_disk())
	var p: Dictionary = gs.profile
	check(int(p["version"]) == GS.CURRENT_VERSION, "the save is at the current version")
	check((p["owned_districts"] as Array) == [1] and (p["districts_paid"] as Array) == [1], "the owned district counts as paid: no second reward later")
	check(not DistrictCatalog.under_attack(1, p) and DistrictCatalog.races_held(1, p) == 0, "the defence count starts at the load: 40 old races do not trigger a challenge")
	check(int(p["cash"]) == 1000 and (p["milestones_paid"] as Array).is_empty(), "a load never changes the cash: nothing is paid yet")
	check(int(p["rep"]) == 900 and int(p["xp"]) == 300 and int((p["stats"] as Dictionary)["wins"]) == 12, "nothing else changes")
	# the first claim (city map or results) pays the milestones the old save had already reached, once
	var want: int = 0
	for id: String in ["first_win", "wins_10", "district_1"]:
		want += DistrictCatalog.milestone_cash(id)
	var paid: Dictionary = gs.claim_milestones()
	check((paid["ids"] as Array).size() == 3 and int(paid["cash"]) == want and gs.get_cash() == 1000 + want, "exactly the reached milestones are paid at the first claim, got %s" % str(paid))
	var gs2: Node = GS.new()
	gs2.save_path = PROFILE
	gs2.profile = gs2._sanitize(gs2._load_from_disk())
	check(int(gs2.profile["cash"]) == 1000 + want and gs2.claim_milestones()["ids"].is_empty(), "the next load and claim pay nothing")
	gs.free()
	gs2.free()
	_end()


func test_city_map_shows_the_attack_and_pays_milestones() -> void:
	_begin()
	var lang: String = Settings.language
	Settings.set_language("en")
	_conquer()
	_race(DistrictCatalog.DEFENCE_AFTER_RACES)
	GameState.add_rep(DistrictCatalog.rep_needed(2))  # district 2 is open too: the attacked district still comes first
	var cash0: int = GameState.get_cash()
	var went: Array = []
	var screen: DistrictMap = (load("res://ui/menus/district_map.tscn") as PackedScene).instantiate() as DistrictMap
	screen.nav = func(path: String, params: Dictionary = {}) -> void: went.append([path, params])
	add(screen)
	await frames(3)
	var want: int = DistrictCatalog.milestone_cash("first_win") + DistrictCatalog.milestone_cash("district_1")
	check(GameState.get_cash() == cash0 + want, "opening the map pays the reached milestones once (%d)" % (GameState.get_cash() - cash0))
	check(screen.get_selected() == 1, "the map opens on the district under attack")
	check(screen.get_status_text() == I18n.t("district.status.defend"), "its status reads under attack: " + screen.get_status_text())
	var texts: PackedStringArray = screen.get_detail_texts()
	check(texts.has(I18n.t("district.defence")) and texts.has(I18n.t("district.defence_now")), "the detail panel says the challenge is due now")
	check(screen.is_go_enabled(), "RACES is open")
	screen.go_to_races()
	check(went.size() == 1 and str((went[0][1] as Dictionary).get("event", "")) == BOSS, "RACES opens the defence race")
	for key: String in ["district.status.defend", "district.note.defend", "district.defence", "district.defence_in", "district.defence_now", "results.defended", "results.lost", "milestone.toast", "milestone.toast_many"]:
		for l: String in ["tr", "en"]:
			Settings.set_language(l)
			check(I18n.has_key(key) and I18n.t(key) != key, "%s has a %s text" % [key, l])
	Settings.set_language(lang)
	await cleanup([screen])
	_end()


func test_bad_defence_fields_are_sanitized() -> void:
	_begin()
	_write(PROFILE, {"version": 6, "owned_districts": [1, 2], "districts_paid": [1, 99, "x", 1], "district_clock": {"1": 99999, "2": "soon", "7": 3},
		"milestones_paid": ["first_win", "nope", 4, "first_win"], "stats": {"races": 20, "wins": 0, "cash_earned": 0}})
	var gs: Node = GS.new()
	gs.save_path = PROFILE
	gs.profile = gs._sanitize(gs._load_from_disk())
	var p: Dictionary = gs.profile
	check((p["districts_paid"] as Array) == [1], "unknown and repeated paid districts are dropped, got %s" % str(p["districts_paid"]))
	check((p["district_clock"] as Dictionary).size() == 2 and int(p["district_clock"]["1"]) == 20 and int(p["district_clock"]["2"]) == 20, "counts are clamped to the races run and exist only for owned districts, got %s" % str(p["district_clock"]))
	check((p["milestones_paid"] as Array) == ["first_win"], "unknown and repeated milestones are dropped, got %s" % str(p["milestones_paid"]))
	gs.free()
	_end()
