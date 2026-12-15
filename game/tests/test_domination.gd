extends "res://tests/test_case.gd"
## City domination: the district table against the event catalog, the boss reputation gate, conquest and its reward,
## persistence, player XP and level, milestones, the stronger boss car, and migration of saves from before version 5.

const GS: GDScript = preload("res://core/game_state.gd")
const PROFILE: String = "user://test_domination_profile.json"
const RACE_SCENE: String = "res://race/race_scene.tscn"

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


## Every qualification race of district d on the podium in third place (time trials: two stars).
func _podium_qualifiers(d: int) -> void:
	for id: String in DistrictCatalog.qualifiers(d):
		if EventCatalog.is_time_event(id):
			GameState.record_result(id, float(EventCatalog.find(id)["star_times"][1]), 1)
		else:
			GameState.record_result(id, 90.0, mini(3, (EventCatalog.find(id)["skills"] as Array).size() + 1))


func test_district_table_matches_the_event_catalog() -> void:
	var bosses: int = 0
	for i: int in EventCatalog.count():
		if EventCatalog.is_boss(EventCatalog.id_at(i)):
			bosses += 1
			check(DistrictCatalog.of_boss(EventCatalog.id_at(i)) > 0, "boss race belongs to a district: " + EventCatalog.id_at(i))
	check(bosses == DistrictCatalog.count(), "one district per boss race (%d bosses, %d districts)" % [bosses, DistrictCatalog.count()])
	var last_rep: int = 0
	for d: int in range(1, DistrictCatalog.count() + 1):
		var boss: String = DistrictCatalog.boss_id(d)
		check(EventCatalog.is_boss(boss) and EventCatalog.chapter_of(boss) == d, "district %d boss closes chapter %d" % [d, d])
		check(not DistrictCatalog.qualifiers(d).is_empty(), "district %d has qualification races" % d)
		check(not DistrictCatalog.qualifiers(d).has(boss), "district %d: the boss is not its own qualifier" % d)
		if d <= DistrictCatalog.MAIN_DISTRICTS:
			check(DistrictCatalog.rep_needed(d) > last_rep, "district %d needs more reputation than the one before" % d)
			last_rep = DistrictCatalog.rep_needed(d)
		else:  # a side district: more than the district its route leaves, and every qualifier is a real event of its own, open or opened by its own gate
			check(DistrictCatalog.rep_needed(d) > DistrictCatalog.rep_needed(DistrictCatalog.route_from(d)), "side district %d needs more reputation than the district it branches from" % d)
			for q: String in DistrictCatalog.qualifiers(d):
				check((EventCatalog.is_open(q) or not EventCatalog.unlock_gate(q).is_empty()) and DistrictCatalog.of_event(q) == d, "side district %d qualifier is an open or gated event of its own: %s" % [d, q])
		for key: String in [DistrictCatalog.name_key(d), DistrictCatalog.crew_key(d), DistrictCatalog.leader_key(d)]:
			check(I18n.has_key(key), "text key exists: " + key)
			for lang: String in ["tr", "en"]:
				check(not str((I18n.DICT[key] as Dictionary).get(lang, "")).is_empty(), "%s has %s text" % [key, lang])
		var setup: Dictionary = DistrictCatalog.boss_setup(boss)
		check(not setup.is_empty(), "district %d leader car is in the build" % d)
		if not setup.is_empty():
			var classes: PackedStringArray = str(EventCatalog.find(boss)["cls"]).split(",")
			check(CarCatalog.class_id(str(setup["car"])) in classes, "district %d leader car %s is in the boss race classes %s" % [d, setup["car"], classes])
			check(int(setup["tune"]) >= 1 and int(setup["tune"]) <= GameState.MAX_UPGRADE_LEVEL, "district %d tune level in range" % d)
		var info: Dictionary = DistrictCatalog.find(d)
		check(int(info["cash"]) > 0, "district %d pays cash" % d)
		if info.has("car"):
			check(CarCatalog.is_available(str(info["car"])), "district %d trophy car is in the build" % d)
	check(DistrictCatalog.of_event("wharf_sprint") == 1 and DistrictCatalog.of_event("drift_harbour") == 0, "events map to their chapter's district, the tail to none")
	check(DistrictCatalog.find(0).is_empty() and DistrictCatalog.find(99).is_empty(), "unknown district ids are empty")


func test_boss_needs_the_districts_reputation() -> void:
	_begin()
	var boss: String = DistrictCatalog.boss_id(1)
	check(DistrictCatalog.status(1) == DistrictCatalog.STATUS_CONTESTED, "a new career starts with district 1 contested")
	check(DistrictCatalog.status(2) == DistrictCatalog.STATUS_LOCKED, "district 2 is locked at the start")
	_podium_qualifiers(1)
	check(DistrictCatalog.qualifiers_passed(1) == DistrictCatalog.qualifiers(1).size(), "third places pass every qualification race")
	var missing: int = DistrictCatalog.rep_needed(1) - GameState.get_rep()
	check(missing > 0, "third places leave the driver short of district 1's reputation (rep %d)" % GameState.get_rep())
	check(GameState.boss_rep_missing(boss) == missing, "boss_rep_missing reports the gap")
	check(not GameState.is_event_unlocked(boss), "the boss does not race a driver without the reputation")
	check(DistrictCatalog.status(1) == DistrictCatalog.STATUS_CONTESTED, "still contested while the boss is closed")
	check(EventSelect.lock_reason(boss).contains(str(missing)), "the career screen names the missing reputation: " + EventSelect.lock_reason(boss))
	check(DistrictCatalog.next_event(1) == boss, "with every qualifier passed the map points at the boss race")
	GameState.add_rep(missing)
	check(GameState.is_event_unlocked(boss), "the boss opens at the district's reputation")
	check(DistrictCatalog.status(1) == DistrictCatalog.STATUS_CHALLENGE, "district 1 is open to challenge")
	check(GameState.boss_rep_missing("wharf_sprint") == 0, "ordinary races have no reputation gate")
	_end()


func test_winning_the_boss_conquers_the_district() -> void:
	_begin()
	var boss: String = DistrictCatalog.boss_id(1)
	for id: String in DistrictCatalog.qualifiers(1):
		GameState.record_result(id, 48.0, 1)  # a three-star time in the time trial
	check(GameState.is_event_unlocked(boss), "wins earn the reputation for the boss")
	var lost: Dictionary = GameState.record_result(boss, 130.0, 2)
	check(not lost.has("conquered") and not GameState.owns_district(1), "second place against the boss conquers nothing")
	var cash_before: int = GameState.get_cash()
	var won: Dictionary = GameState.record_result(boss, 120.0, 1)
	var info: Dictionary = DistrictCatalog.find(1)
	check(int(won.get("conquered", 0)) == 1, "a boss win conquers district 1")
	check(GameState.owns_district(1) and DistrictCatalog.status(1) == DistrictCatalog.STATUS_OWNED, "district 1 is owned")
	check(int(won["conquest_cash"]) == int(info["cash"]), "the conquest pays the district's cash")
	check(str(won["conquest_car"]) == str(info["car"]) and GameState.has_car(str(info["car"])), "the leader's car is the trophy")
	check(GameState.get_cash() == cash_before + int(won["cash"]) + int(won.get("district_income", 0)) + int(info["cash"]), "cash = race reward + conquest reward")
	check(GameState.is_event_unlocked(DistrictCatalog.qualifiers(2)[0]), "the conquest opens the next district's first race")
	check(DistrictCatalog.status(2) == DistrictCatalog.STATUS_CONTESTED, "district 2 is contested after the conquest")
	var again: Dictionary = GameState.record_result(boss, 118.0, 1)
	check(not again.has("conquered"), "a second boss win pays no second conquest")
	check(GameState.owned_districts() == [1], "district 1 is listed once")
	GameState.open_profile(PROFILE)  # restart
	check(GameState.owns_district(1), "ownership survives a restart")
	check(GameState.profile["version"] == GameState.CURRENT_VERSION, "saved at the current version")
	_end()


func test_owned_trophy_car_pays_half_its_price() -> void:
	_begin()
	var info: Dictionary = DistrictCatalog.find(1)
	var car: String = str(info["car"])
	GameState.own_car(car)
	GameState.add_rep(DistrictCatalog.rep_needed(1))
	var won: Dictionary = GameState.record_result(DistrictCatalog.boss_id(1), 120.0, 1)
	check(str(won["conquest_car"]).is_empty(), "no second copy of an owned car")
	check(int(won["conquest_cash"]) == int(info["cash"]) + CarCatalog.price(car) / 2, "an owned trophy pays half its price")
	_end()


func test_xp_and_level_come_from_results() -> void:
	check(GS.level_for_xp(0) == 1 and GS.level_for_xp(GS.xp_for_level(2) - 1) == 1, "level 1 below the first step")
	check(GS.level_for_xp(GS.xp_for_level(2)) == 2 and GS.level_for_xp(GS.xp_for_level(3)) == 3, "levels start at their step")
	check(GS.level_for_xp(GS.MAX_CASH) == GS.MAX_LEVEL, "the level is capped")
	check(GS.xp_for("wharf_sprint", 3) > GS.xp_for("wharf_sprint", 1), "more stars earn more XP")
	check(GS.xp_for("istanbul_championship", 3) > GS.xp_for("wharf_sprint", 3), "a bigger event earns more XP")
	_begin()
	check(GameState.get_xp() == 0 and GameState.get_level() == 1, "a new profile is level 1")
	var r: Dictionary = GameState.record_result("ortakoy_night", 70.0, 1)
	check(int(r["xp"]) == GS.xp_for("ortakoy_night", 3) and GameState.get_xp() == int(r["xp"]), "the result pays its XP")
	check(bool(r["level_up"]) == (GameState.get_level() > 1) and int(r["level"]) == GameState.get_level(), "level_up tells the truth")
	var level: int = GameState.get_level()
	var guard: int = 0
	while GameState.get_level() == level and guard < 50:
		r = GameState.record_result("wharf_sprint", 70.0, 4)
		guard += 1
	check(bool(r["level_up"]) and GameState.get_level() == level + 1, "replays earn XP until the next level")
	var xp: int = GameState.get_xp()
	GameState.open_profile(PROFILE)
	check(GameState.get_xp() == xp, "XP survives a restart")
	_end()


func test_milestones_and_completion_read_the_profile() -> void:
	_begin()
	check(DistrictCatalog.milestones_done() == 0, "a new profile has no milestone")
	var before: int = DistrictCatalog.completion_pct()
	GameState.record_result("ortakoy_night", 70.0, 1)
	var first: Array[int] = DistrictCatalog.milestone_progress(DistrictCatalog.MILESTONES[0])
	check(first[0] == 1 and first[1] == 1, "first win is counted")
	check(DistrictCatalog.milestones_done() == 1, "one milestone after the first win")
	GameState.add_rep(DistrictCatalog.rep_needed(1))
	GameState.record_result(DistrictCatalog.boss_id(1), 120.0, 1)
	check(DistrictCatalog.stat("districts") == 1, "the conquest counts as a district")
	check(DistrictCatalog.completion_pct() > before, "completion grows with progress (%d -> %d)" % [before, DistrictCatalog.completion_pct()])
	for m: Dictionary in DistrictCatalog.MILESTONES:
		check(I18n.has_key("milestone.%s" % str(m["id"])), "milestone text exists: " + str(m["id"]))
		check(DistrictCatalog.milestone_progress(m)[1] > 0, "milestone has a target: " + str(m["id"]))
	_end()


func test_v4_save_migrates_ownership_xp_and_boss_pass() -> void:
	var path: String = "user://test_domination_v4.json"
	_wipe(path)
	var career: Dictionary = {}
	for id: String in DistrictCatalog.qualifiers(1):
		career[id] = {"best_time": 80.0, "best_position": 2, "stars": 2, "best_score": 0.0, "car": CarCatalog.STARTER}
	career["overpass_duel"] = {"best_time": 120.0, "best_position": 1, "stars": 3, "best_score": 0.0, "car": CarCatalog.STARTER}
	# Chapter 2 run to the gate of its boss with too little reputation for the new rule.
	career["maslak_time_trial"] = {"best_time": 85.0, "best_position": 1, "stars": 2, "best_score": 0.0, "car": CarCatalog.STARTER}
	_write(path, {"version": 4, "cash": 1000, "rep": 300, "owned_cars": [CarCatalog.STARTER], "selected_car": CarCatalog.STARTER,
		"career": career, "stats": {"races": 9, "wins": 1, "cash_earned": 5000}, "legacy_unlocks": false})
	var gs: Node = GS.new()
	gs.open_profile(path)
	var info: Dictionary = DistrictCatalog.find(1)
	check(gs.profile["version"] == GS.CURRENT_VERSION, "migrated to the current version")
	check(gs.owned_districts() == [1], "a beaten boss becomes an owned district: %s" % str(gs.owned_districts()))
	check(gs.get_cash() == 1000 + int(info["cash"]), "the old conquest is paid once on load (cash %d)" % gs.get_cash())
	check(gs.has_car(str(info["car"])), "the trophy car arrives with the migration")
	var xp: int = 0
	for id: String in career:
		xp += GS.xp_for(id, int(career[id]["stars"]))
	check(gs.get_xp() == xp, "XP is rebuilt from the best results (%d, expected %d)" % [gs.get_xp(), xp])
	check(gs.get_rep() == 300 and gs.event_stars("overpass_duel") == 3 and int(gs.profile["stats"]["races"]) == 9, "old progress is kept")
	check((gs.profile["boss_passes"] as Array).has("bogaz_duel"), "a boss the old rules had open keeps its challenge")
	check(gs.boss_rep_missing("bogaz_duel") == 0, "the pass switches the reputation gate off for that boss")
	check(gs.boss_rep_missing("maslak_duel") > 0, "a boss that was never reachable gets the new gate")
	gs.add_cash(1)  # writes the save at version 5
	gs.free()
	gs = GS.new()
	gs.open_profile(path)
	check(gs.get_cash() == 1001 + int(info["cash"]), "a second load pays nothing again (cash %d)" % gs.get_cash())
	check(gs.owned_districts() == [1] and gs.get_xp() == xp, "ownership and XP are stable across loads")
	gs.free()
	_wipe(path)


func test_legacy_save_keeps_its_open_boss() -> void:
	var path: String = "user://test_domination_v2.json"
	_wipe(path)
	_write(path, {"version": 2, "cash": 500, "owned_cars": [CarCatalog.STARTER], "selected_car": CarCatalog.STARTER,
		"career": {"midnight_time_trial": {"best_time": 99.0, "best_position": 1, "stars": 1}}})
	var gs: Node = GS.new()
	gs.open_profile(path)
	check(bool(gs.profile["legacy_unlocks"]), "a version 2 save keeps the one-star rule")
	check(gs.owned_districts().is_empty() and gs.get_cash() == 500, "no boss beaten: nothing owned, nothing paid")
	check((gs.profile["boss_passes"] as Array).has("overpass_duel"), "one star before the boss kept it open under the old rule")
	check(gs.get_xp() == GS.xp_for("midnight_time_trial", 1), "XP from the one finished event")
	gs.free()
	_wipe(path)


func test_bad_domination_fields_are_sanitized() -> void:
	var path: String = "user://test_domination_bad.json"
	_wipe(path)
	_write(path, {"version": 5, "cash": 700, "owned_cars": [CarCatalog.STARTER], "selected_car": CarCatalog.STARTER,
		"xp": -5, "owned_districts": [1, 1, 99, "x", 2.0, null], "boss_passes": ["overpass_duel", "wharf_sprint", 3]})
	var gs: Node = GS.new()
	gs.open_profile(path)
	check(gs.owned_districts() == [1, 2], "district ids are cleaned: %s" % str(gs.owned_districts()))
	check(gs.profile["boss_passes"] == ["overpass_duel"], "only boss races can hold a pass")
	check(gs.get_xp() == 0, "negative XP clamps to zero")
	check(gs.get_cash() == 700, "a version 5 save is never paid a conquest on load")
	gs.free()
	_wipe(path)


func test_boss_drives_the_leaders_tuned_car() -> void:
	check(DistrictCatalog.boss_setup("wharf_sprint").is_empty(), "an ordinary race has no boss setup")
	_begin()
	var cfg: RaceConfig = EventCatalog.config_for("overpass_duel")
	cfg.autopilot = true
	var scene: RaceScene = (load(RACE_SCENE) as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	add(scene)
	var waited: int = 0
	while scene.cars.is_empty() and waited < 600:
		await frames(10)
		waited += 10
	var setup: Dictionary = DistrictCatalog.boss_setup("overpass_duel")
	var stock: CarSpec = load(CarCatalog.spec_path(str(setup["car"]))) as CarSpec
	check(scene.cars.size() == 2, "the duel has the boss and the player")
	if scene.cars.size() == 2:
		var boss_spec: CarSpec = scene.cars[0].spec
		check(boss_spec.display_name == stock.display_name, "seat 0 is the leader's car (%s)" % boss_spec.display_name)
		check(boss_spec.top_speed_kmh > stock.top_speed_kmh and boss_spec.engine_force > stock.engine_force, "the leader's car is tuned above stock")
		check(boss_spec.mass_kg < stock.mass_kg, "the leader's car is lighter than stock")
	check(is_equal_approx(stock.top_speed_kmh, (load(CarCatalog.spec_path(str(setup["car"]))) as CarSpec).top_speed_kmh), "the shared stock spec is untouched")
	await cleanup([scene])
	_end()
