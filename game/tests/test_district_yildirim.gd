extends "res://tests/test_case.gd"
## Yildirim, the sixth district (side district, DistrictCatalog id 6, the starting region): six events on the Yildirim
## track (five open, one boss), appended after every older event so no unlock moves; the boss opens with 300 reputation
## and a podium in its four qualifiers; a win conquers it and pays once; the map has its node; a version 7 save that held
## all five older districts keeps "rule the city"; the free race lists the track; every text exists in TR and EN.

const GS: GDScript = preload("res://core/game_state.gd")
const FREE: GDScript = preload("res://core/free_race.gd")
const PROFILE: String = "user://test_district_yildirim_profile.json"
const BOSS: String = "yildirim_duel"
const YILDIRIM: int = 6
const EVENTS: Array[String] = ["yildirim_simit", "yildirim_isinma", "yildirim_cumba_sprint", "yildirim_dolmus", "yildirim_okul_drift", "yildirim_duel"]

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


func _load(data: Dictionary) -> Node:
	var f: FileAccess = FileAccess.open(PROFILE, FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()
	var gs: Node = GS.new()
	gs.save_path = PROFILE
	gs.profile = gs._sanitize(gs._load_from_disk())
	return gs


func _v7_save(owned: Array) -> Dictionary:
	var career: Dictionary = {}
	for d: int in owned:
		career[DistrictCatalog.boss_id(d)] = {"best_time": 100.0, "best_position": 1, "stars": 3}
	return {"version": 7, "cash": 7000, "rep": 7000, "owned_cars": [CarCatalog.STARTER], "selected_car": CarCatalog.STARTER,
			"career": career, "stats": {"races": 80, "wins": 30, "cash_earned": 120000}, "xp": 1500,
			"owned_districts": owned, "districts_paid": owned, "boss_passes": [], "milestones_paid": [], "milestone_grants": []}


func test_six_events_appended_on_the_yildirim_track() -> void:
	check(EventCatalog.index_of("galata_duel") == 48, "older events keep their index (galata_duel at 48)")
	for i: int in EVENTS.size():
		var id: String = EVENTS[i]
		check(EventCatalog.index_of(id) == 49 + i, "%s at index %d, got %d" % [id, 49 + i, EventCatalog.index_of(id)])
		var cfg: RaceConfig = EventCatalog.config_for(id)
		check(cfg != null and cfg.track_scene == EventCatalog.TRACK_YILDIRIM and ResourceLoader.exists(cfg.track_scene), "%s runs on the Yildirim track" % id)
		check(EventCatalog.is_open(id) == (id != BOSS), "%s open=%s" % [id, EventCatalog.is_open(id)])
		for suffix: String in ["name", "brief"]:
			var key: String = "event.%s.%s" % [id, suffix]
			for lang: String in ["tr", "en"]:
				check(I18n.has_key(key) and not str((I18n.DICT[key] as Dictionary).get(lang, "")).is_empty(), "text %s (%s)" % [key, lang])
	check(EventCatalog.is_time_event("yildirim_isinma"), "the warm-up is a time trial")
	check(EventCatalog.mode_of("yildirim_okul_drift") == RaceConfig.MODE_DRIFT, "the school run is a drift session")
	check(EventCatalog.config_for("yildirim_dolmus").traffic_enabled, "the minibus slalom runs traffic")
	check(EventCatalog.is_boss(BOSS) and EventCatalog.chapter_of(BOSS) == 6, "the duel is the chapter 6 boss")
	var modes: Dictionary = {}
	for id: String in EVENTS:
		modes["%s|%s" % [EventCatalog.mode_of(id), EventCatalog.is_time_event(id)]] = true
	check(modes.size() >= 3, "at least three race types (race, time trial, drift), got %s" % str(modes.keys()))


func test_district_six_on_the_map() -> void:
	check(DistrictCatalog.count() >= 6 and DistrictCatalog.MAIN_DISTRICTS == 4, "at least six districts, four career chapters")
	check(DistrictCatalog.boss_id(YILDIRIM) == BOSS, "the duel is the district boss")
	check(DistrictCatalog.qualifiers(YILDIRIM).size() == 4, "four qualifiers")
	for ev: String in EVENTS:
		if ev != "yildirim_okul_drift":
			check(DistrictCatalog.of_event(ev) == YILDIRIM, "%s belongs to Yildirim" % ev)
	check(DistrictCatalog.rep_needed(YILDIRIM) < DistrictCatalog.rep_needed(2), "an early district: below the chapter 2 reputation")
	var setup: Dictionary = DistrictCatalog.boss_setup(BOSS)
	check(str(setup.get("car", "")) == "arden_ramjet" and int(setup.get("tune", 0)) == 1, "the leader drives a street-class Ramjet at level 1, got %s" % str(setup))
	check(DistrictCatalog.route_from(YILDIRIM) == 1 and DistrictCatalog.opens(YILDIRIM) == 0, "drawn from Ortakoy, opens no chapter")
	check(DistrictMap.NODE_AT.size() == DistrictCatalog.count(), "the map has a node for every district")
	for key: String in ["district.6.name", "district.6.crew", "rival.boss.yildirim", "chapter.6.name", "chapter.6.intro"]:
		for lang: String in ["tr", "en"]:
			check(I18n.has_key(key) and not str((I18n.DICT[key] as Dictionary).get(lang, "")).is_empty(), "text %s (%s)" % [key, lang])


func test_boss_gate_and_conquest() -> void:
	_begin()
	check(DistrictCatalog.status(YILDIRIM) == DistrictCatalog.STATUS_CONTESTED, "open races: contested from a new profile")
	check(not GameState.is_event_unlocked(BOSS), "the boss is closed on a new profile")
	GameState.add_rep(DistrictCatalog.rep_needed(YILDIRIM))
	check(not GameState.is_event_unlocked(BOSS) and DistrictCatalog.qualifiers_missing(BOSS) == 4, "reputation alone does not open it")
	for ev: String in DistrictCatalog.qualifiers(YILDIRIM):
		GameState.record_result(ev, 60.0 if EventCatalog.is_time_event(ev) else 150.0, 2)
	check(GameState.is_event_unlocked(BOSS) and DistrictCatalog.status(YILDIRIM) == DistrictCatalog.STATUS_CHALLENGE, "four podiums open the duel")
	var lost: Dictionary = GameState.record_result(BOSS, 140.0, 2)
	check(not GameState.owns_district(YILDIRIM) and not lost.has("conquered"), "second place does not take it")
	var cash0: int = GameState.get_cash()
	var won: Dictionary = GameState.record_result(BOSS, 130.0, 1)
	check(GameState.owns_district(YILDIRIM) and int(won.get("conquered", 0)) == YILDIRIM, "a win conquers Yildirim")
	check(int(won.get("conquest_cash", 0)) == 3000 and GameState.get_cash() == cash0 + int(won["cash"]) + int(won.get("district_income", 0)) + 3000, "the conquest pays 3 000 on top of the race reward")
	var reloaded: Node = GS.new()
	reloaded.save_path = PROFILE
	reloaded.profile = reloaded._sanitize(reloaded._load_from_disk())
	check((reloaded.profile["owned_districts"] as Array).has(YILDIRIM), "ownership of district 6 survives a restart")
	reloaded.free()
	_end()


func test_v7_save_migrates_without_loss() -> void:
	_begin()
	var gs: Node = _load(_v7_save([1, 2, 3, 4, 5]))
	check(int(gs.profile["version"]) == GS.CURRENT_VERSION and GS.CURRENT_VERSION >= 8, "the save is at the current version")
	check((gs.profile["owned_districts"] as Array) == [1, 2, 3, 4, 5], "five districts stay owned, Yildirim is not given away")
	check(int(gs.profile["cash"]) == 7000 and int(gs.profile["rep"]) == 7000 and int(gs.profile["xp"]) == 1500, "cash, reputation and XP unchanged")
	check((gs.profile["milestone_grants"] as Array).has("district_all"), "rule the city, reached under five districts, is kept")
	check(DistrictCatalog.milestones_due(gs.profile).has("district_all"), "and still due")
	gs.free()
	var gs2: Node = _load(_v7_save([1, 2, 3]))
	check(not (gs2.profile["milestone_grants"] as Array).has("district_all"), "three districts get no grant")
	check(gs2.profile["career"].has("bogaz_duel"), "career records survive")
	gs2.free()
	_end()


func test_free_race_lists_yildirim() -> void:
	_begin()
	check(FREE.available_tracks(GameState).has("yildirim"), "free race lists Yildirim on a new profile")
	for id: String in EVENTS:
		check(FREE.track_of(EventCatalog.find(id)) == "yildirim", "%s maps to the yildirim free-race track" % id)
	_end()
