extends "res://tests/test_case.gd"
## Galata, the fifth district (a side district, DistrictCatalog id 5): its boss opens with the reputation and a podium
## in each of its three open races, a win conquers it and pays once, the crew challenges it back like the others, the
## map and the "rule the city" milestone count five districts, and a save from before version 7 that held all four
## older districts keeps that milestone.

const GS: GDScript = preload("res://core/game_state.gd")
const PROFILE: String = "user://test_district_galata_profile.json"
const BOSS: String = "galata_duel"
const GALATA: int = 5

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


func _load(data: Dictionary) -> Node:
	_write(PROFILE, data)
	var gs: Node = GS.new()
	gs.save_path = PROFILE
	gs.profile = gs._sanitize(gs._load_from_disk())
	return gs


func _old_save(owned: Array, paid_milestones: Array) -> Dictionary:
	var career: Dictionary = {}
	for d: int in owned:
		career[DistrictCatalog.boss_id(d)] = {"best_time": 100.0, "best_position": 1, "stars": 3}
	return {"version": 6, "cash": 5000, "rep": 6000, "owned_cars": [CarCatalog.STARTER], "selected_car": CarCatalog.STARTER,
			"career": career, "stats": {"races": 60, "wins": 20, "cash_earned": 90000}, "xp": 900,
			"owned_districts": owned, "districts_paid": owned, "boss_passes": [], "milestones_paid": paid_milestones}


func test_galata_is_a_district_with_its_own_races() -> void:
	check(DistrictCatalog.count() == 9 and DistrictCatalog.MAIN_DISTRICTS == 4, "nine districts, four of them career chapters")
	check(DistrictCatalog.boss_id(GALATA) == BOSS and EventCatalog.is_boss(BOSS) and not EventCatalog.is_open(BOSS), "the boss race is a locked boss event")
	check(EventCatalog.index_of(BOSS) == 48 and EventCatalog.id_at(49) == "yildirim_simit", "the boss race stays at index 48, only the Yildirim rows come after it: no older event moves")
	var q: Array[String] = DistrictCatalog.qualifiers(GALATA)
	check(q == (["galata_sprint", "galata_circuit", "galata_night"] as Array[String]), "its qualifiers are the three Galata races, got %s" % str(q))
	for ev: String in q + ([BOSS] as Array[String]):
		check(DistrictCatalog.of_event(ev) == GALATA, "%s belongs to Galata" % ev)
		check(str(EventCatalog.find(ev).get("track", "")).contains("istanbul_galata"), "%s runs on the Galata track" % ev)
	check(DistrictCatalog.of_event("wharf_sprint") == 1 and DistrictCatalog.of_event("classic_cup") == 0, "other events keep their district")
	check(DistrictCatalog.rep_needed(GALATA) > DistrictCatalog.rep_needed(3) and DistrictCatalog.rep_needed(GALATA) < DistrictCatalog.rep_needed(4), "its reputation sits between Maslak and the City Crown")
	var setup: Dictionary = DistrictCatalog.boss_setup(BOSS)
	check(str(setup.get("car", "")) == "kestrel_apex" and int(setup.get("tune", 0)) == 2, "the leader drives a tuned Kestrel Apex, got %s" % str(setup))
	for key: String in ["district.5.name", "district.5.crew", "rival.boss.galata", "event.galata_duel.name", "event.galata_duel.brief", "chapter.5.name", "chapter.5.intro"]:
		for lang: String in ["tr", "en"]:
			check(not str((I18n.DICT[key] as Dictionary).get(lang, "")).is_empty() if I18n.has_key(key) else false, "text %s (%s) exists" % [key, lang])
	check(DistrictCatalog.opens(3) == 4 and DistrictCatalog.opens(4) == 0 and DistrictCatalog.opens(GALATA) == 0, "only the career chapters open the next district")
	check(DistrictCatalog.route_from(GALATA) == 3 and DistrictCatalog.route_from(2) == 1, "the map draws Galata's route from Maslak")
	check(DistrictMap.NODE_AT.size() == DistrictCatalog.count(), "the map has a node for every district")
	check(not DistrictMap.reward_text(GALATA).contains(I18n.t("district.reward_city")) and DistrictMap.reward_text(4).contains(I18n.t("district.reward_city")), "only the City Crown hands over the city")


func test_boss_needs_reputation_and_every_qualifier_podium() -> void:
	_begin()
	check(DistrictCatalog.status(GALATA) == DistrictCatalog.STATUS_CONTESTED, "the open races make the district contested from the start")
	check(not GameState.is_event_unlocked(BOSS), "the boss is closed on a new profile")
	GameState.add_rep(DistrictCatalog.rep_needed(GALATA))
	check(GameState.boss_rep_missing(BOSS) == 0 and not GameState.is_event_unlocked(BOSS), "reputation alone does not open it")
	check(DistrictCatalog.qualifiers_missing(BOSS) == 3, "three qualifiers missing")
	GameState.record_result("galata_sprint", 100.0, 1)
	GameState.record_result("galata_circuit", 300.0, 2)
	GameState.record_result("galata_night", 200.0, 4)  # a finish outside the podium is not a pass
	check(DistrictCatalog.qualifiers_passed(GALATA) == 2 and not GameState.is_event_unlocked(BOSS), "two podiums of three: still closed")
	GameState.record_result("galata_night", 190.0, 3)
	check(DistrictCatalog.qualifiers_missing(BOSS) == 0 and GameState.is_event_unlocked(BOSS), "three podiums and the reputation open the boss")
	check(DistrictCatalog.status(GALATA) == DistrictCatalog.STATUS_CHALLENGE and DistrictCatalog.next_event(GALATA) == BOSS, "the map shows the challenge")
	check(DistrictCatalog.qualifiers_missing("overpass_duel") == 0, "a career chapter boss has no such gate")
	_end()


func test_conquest_pays_once_and_the_district_is_defended() -> void:
	_begin()
	GameState.add_rep(DistrictCatalog.rep_needed(GALATA))
	for ev: String in DistrictCatalog.qualifiers(GALATA):
		GameState.record_result(ev, 100.0, 1)
	var cash0: int = GameState.get_cash()
	var lost: Dictionary = GameState.record_result(BOSS, 200.0, 2)
	check(not GameState.owns_district(GALATA) and not lost.has("conquered"), "second place does not take the district")
	cash0 = GameState.get_cash()
	var won: Dictionary = GameState.record_result(BOSS, 190.0, 1)
	check(GameState.owns_district(GALATA) and int(won.get("conquered", 0)) == GALATA, "a win conquers Galata")
	check(int(won.get("conquest_cash", 0)) == 12000 and GameState.get_cash() == cash0 + int(won["cash"]) + int(won.get("district_income", 0)) + 12000, "the conquest pays 12 000 on top of the race reward")
	check(DistrictCatalog.status(GALATA) == DistrictCatalog.STATUS_OWNED, "owned on the map")
	for i: int in DistrictCatalog.DEFENCE_AFTER_RACES:
		GameState.record_result("wharf_sprint", 120.0, 4)
	check(DistrictCatalog.under_attack(GALATA) and DistrictCatalog.status(GALATA) == DistrictCatalog.STATUS_DEFEND, "the Tower Watch challenges it back")
	GameState.record_result(BOSS, 200.0, 3)
	check(not GameState.owns_district(GALATA), "a lost defence loses the district")
	cash0 = GameState.get_cash()
	var again: Dictionary = GameState.record_result(BOSS, 185.0, 1)
	check(GameState.owns_district(GALATA) and GameState.get_cash() == cash0 + int(again["cash"]) + int(again.get("district_income", 0)), "retaken, and the conquest reward is not paid twice")
	var reloaded: Node = GS.new()
	reloaded.save_path = PROFILE
	reloaded.profile = reloaded._sanitize(reloaded._load_from_disk())
	check((reloaded.profile["owned_districts"] as Array).has(GALATA) and (reloaded.profile["districts_paid"] as Array).has(GALATA), "ownership of district 5 survives a restart")
	reloaded.free()
	_end()


func test_rule_the_city_counts_five_districts() -> void:
	_begin()
	var m: Dictionary = {}
	for it: Dictionary in DistrictCatalog.MILESTONES:
		if it["id"] == "district_all":
			m = it
	check(DistrictCatalog.milestone_progress(m) == ([0, 9] as Array[int]), "a new profile: 0 of 9, got %s" % str(DistrictCatalog.milestone_progress(m)))
	var four: Dictionary = GameState.profile.duplicate(true)
	four["owned_districts"] = [1, 2, 3, 4]
	check(not DistrictCatalog.milestones_due(four).has("district_all"), "four of nine districts do not rule the city on a new save")
	four["owned_districts"] = [1, 2, 3, 4, 5]
	check(not DistrictCatalog.milestones_due(four).has("district_all"), "five of nine do not either")
	four["owned_districts"] = [1, 2, 3, 4, 5, 6, 7, 8, 9]
	check(DistrictCatalog.milestones_due(four).has("district_all"), "nine do")
	_end()


func test_old_save_with_four_districts_keeps_rule_the_city() -> void:
	_begin()
	# reached and not yet claimed under the old catalog: still paid, once, at the first claim; the load pays nothing
	var gs: Node = _load(_old_save([1, 2, 3, 4], []))
	check(int(gs.profile["version"]) == GS.CURRENT_VERSION and GS.CURRENT_VERSION >= 7, "the save is at the current version")
	check((gs.profile["owned_districts"] as Array) == [1, 2, 3, 4], "the four districts stay owned, Galata is not given away")
	check(int(gs.profile["cash"]) == 5000, "a load never changes the cash")
	check((gs.profile["milestone_grants"] as Array) == ["district_all"], "the milestone it had reached is kept")
	check(DistrictCatalog.milestones_due(gs.profile).has("district_all"), "rule the city is still due")
	var paid: Dictionary = gs.claim_milestones()
	check((paid["ids"] as Array).has("district_all") and gs.get_cash() >= 5000 + DistrictCatalog.milestone_cash("district_all"), "the first claim pays it")
	check(not (gs.claim_milestones()["ids"] as Array).has("district_all"), "and only once")
	gs.free()
	# already paid under the old catalog: it stays paid and is never due again
	var gs2: Node = _load(_old_save([1, 2, 3, 4], ["district_all"]))
	check((gs2.profile["milestones_paid"] as Array).has("district_all") and not DistrictCatalog.milestones_due(gs2.profile).has("district_all"), "a paid milestone stays paid")
	gs2.free()
	# an old save with three districts had not reached it: no grant
	var gs3: Node = _load(_old_save([1, 2, 3], []))
	check((gs3.profile["milestone_grants"] as Array).is_empty() and not DistrictCatalog.milestones_due(gs3.profile).has("district_all"), "three districts were never the whole city")
	gs3.free()
	# the grant survives the next save and load
	var gs4: Node = _load(_old_save([1, 2, 3, 4], []))
	gs4._commit()
	var gs5: Node = GS.new()
	gs5.save_path = PROFILE
	gs5.profile = gs5._sanitize(gs5._load_from_disk())
	check((gs5.profile["milestone_grants"] as Array) == ["district_all"], "the grant is stored in the save")
	gs4.free()
	gs5.free()
	_end()


func test_active_roster_covers_leaders_and_cups() -> void:
	var active: Array[String] = ["noctra_sable", "arden_havoc", "noctra_azure", "kestrel_apex", "kestrel_revenant"]
	for district: Dictionary in DistrictCatalog.DISTRICTS:
		check(active.has(str(district["leader_car"])), "district leader outside active roster: %s" % district)
	for event_id: String in ["classic_cup", "hatch_cup"]:
		var classes: PackedStringArray = str(EventCatalog.find(event_id).get("cls", "")).split(",")
		var candidates: int = 0
		for id: String in active:
			if CarCatalog.class_id(id) in classes:
				candidates += 1
		check(candidates >= 2, "%s needs at least two active rival models" % event_id)
