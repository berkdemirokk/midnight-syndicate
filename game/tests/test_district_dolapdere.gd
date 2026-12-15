extends "res://tests/test_case.gd"
## Dolapdere, the seventh district (side district 7): six events appended on the hill loop, closed on a new profile and
## opened by racing the Yildirim duel (the Istanbul order Yildirim -> Dolapdere), boss gated by 1 500 reputation and a podium
## in each of its four qualifiers, conquest pays 9 000 once, five race types, TR and EN text, map node and route from Yildirim.

const PROFILE: String = "user://test_district_dolapdere_profile.json"
const BOSS: String = "dolapdere_duel"
const DOLAPDERE: int = 7
const EVENTS: Array[String] = ["dolapdere_sprint", "dolapdere_hill_tt", "dolapdere_drift", "dolapdere_reverse", "dolapdere_circuit", "dolapdere_duel"]

var _saved_path: String = ""


func _begin() -> void:
	_saved_path = GameState.save_path
	for p: String in [PROFILE, PROFILE + ".bak", PROFILE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	GameState.open_profile(PROFILE)
	GameState.reset_profile()


func _end() -> void:
	for p: String in [PROFILE, PROFILE + ".bak", PROFILE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	GameState.open_profile(_saved_path)


func test_six_events_appended_after_yildirim() -> void:
	check(EventCatalog.index_of("yildirim_duel") == 54, "Yildirim rows keep their index")
	var kinds: Dictionary = {}
	for i: int in EVENTS.size():
		var id: String = EVENTS[i]
		check(EventCatalog.index_of(id) == 55 + i, "%s at index %d" % [id, 55 + i])
		var cfg: RaceConfig = EventCatalog.config_for(id)
		check(cfg != null and cfg.track_scene == EventCatalog.TRACK_DOLAPDERE and ResourceLoader.exists(cfg.track_scene), "%s runs on the Dolapdere track" % id)
		check(not EventCatalog.is_open(id) and EventCatalog.unlock_gate(id) == "yildirim_duel", "%s is gated by the Yildirim duel" % id)
		for suffix: String in ["name", "brief"]:
			var key: String = "event.%s.%s" % [id, suffix]
			for lang: String in ["tr", "en"]:
				check(I18n.has_key(key) and not str((I18n.DICT[key] as Dictionary).get(lang, "")).is_empty(), "text %s (%s)" % [key, lang])
		kinds["%s|%s|%s" % [EventCatalog.mode_of(id), EventCatalog.is_time_event(id), cfg.reverse_route]] = true
	check(kinds.size() >= 4, "at least four race types (race, time trial, drift, reverse), got %s" % str(kinds.keys()))
	check(EventCatalog.is_boss(BOSS) and EventCatalog.chapter_of(BOSS) == 7, "the duel is the chapter 7 boss")
	for key: String in ["district.7.name", "district.7.crew", "rival.boss.dolapdere", "chapter.7.name", "chapter.7.intro", "place.dolapdere"]:
		for lang: String in ["tr", "en"]:
			check(I18n.has_key(key) and not str((I18n.DICT[key] as Dictionary).get(lang, "")).is_empty(), "text %s (%s)" % [key, lang])
	check(DistrictMap.NODE_AT.size() == DistrictCatalog.count(), "the map has a node for every district")
	check(DistrictCatalog.route_from(DOLAPDERE) == 6, "drawn from Yildirim")


func test_gate_order_and_conquest() -> void:
	_begin()
	for id: String in EVENTS:
		check(not GameState.is_event_unlocked(id), "%s is closed on a new profile" % id)
	check(DistrictCatalog.status(DOLAPDERE) == DistrictCatalog.STATUS_LOCKED, "locked on the map")
	GameState.record_result("yildirim_duel", 140.0, 3)  # raced (any finish) opens the valley
	for id: String in EVENTS:
		if id != BOSS:
			check(GameState.is_event_unlocked(id), "%s opens once the Yildirim duel was raced" % id)
	check(not GameState.is_event_unlocked(BOSS), "the boss still needs reputation and podiums")
	GameState.add_rep(DistrictCatalog.rep_needed(DOLAPDERE))
	for ev: String in DistrictCatalog.qualifiers(DOLAPDERE):
		check(not GameState.is_event_unlocked(BOSS), "boss closed before every qualifier podium")
		GameState.record_result(ev, 90.0 if EventCatalog.is_time_event(ev) else 200.0, 2)
	check(GameState.is_event_unlocked(BOSS) and DistrictCatalog.status(DOLAPDERE) == DistrictCatalog.STATUS_CHALLENGE, "four podiums and the reputation open the duel")
	var cash0: int = GameState.get_cash()
	var won: Dictionary = GameState.record_result(BOSS, 190.0, 1)
	check(GameState.owns_district(DOLAPDERE) and int(won.get("conquest_cash", 0)) == 9000, "a win takes Dolapdere and pays 9 000")
	check(GameState.get_cash() == cash0 + int(won["cash"]) + int(won.get("district_income", 0)) + 9000, "race reward plus conquest cash")
	var setup: Dictionary = DistrictCatalog.boss_setup(BOSS)
	check(str(setup.get("car", "")) == "kestrel_marten" and int(setup.get("tune", 0)) == 2, "the leader drives a level 2 Kestrel Marten")
	_end()
