extends "res://tests/test_case.gd"
## Taksim, the eighth district (side district 8): six events appended on the ridge loop, closed on a new profile and
## opened by racing the Dolapdere duel (Istanbul order Yildirim -> Dolapdere -> Taksim), boss gated by 2 500 reputation and a
## podium in each of its four qualifiers, conquest pays 10 000 once, five race types, TR and EN text, map node and route.

const PROFILE: String = "user://test_district_taksim_profile.json"
const BOSS: String = "taksim_duel"
const DOLAPDERE: int = 8
const EVENTS: Array[String] = ["taksim_sprint", "taksim_time_attack", "taksim_drift", "taksim_circuit", "taksim_reverse", "taksim_duel"]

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


func test_six_events_appended_after_dolapdere() -> void:
	check(EventCatalog.index_of("dolapdere_duel") == 60, "Dolapdere rows keep their index")
	var kinds: Dictionary = {}
	for i: int in EVENTS.size():
		var id: String = EVENTS[i]
		check(EventCatalog.index_of(id) == 61 + i, "%s at index %d" % [id, 61 + i])
		var cfg: RaceConfig = EventCatalog.config_for(id)
		check(cfg != null and cfg.track_scene == EventCatalog.TRACK_TAKSIM and ResourceLoader.exists(cfg.track_scene), "%s runs on the Taksim track" % id)
		check(not EventCatalog.is_open(id) and EventCatalog.unlock_gate(id) == "dolapdere_duel", "%s is gated by the Dolapdere duel" % id)
		for suffix: String in ["name", "brief"]:
			var key: String = "event.%s.%s" % [id, suffix]
			for lang: String in ["tr", "en"]:
				check(I18n.has_key(key) and not str((I18n.DICT[key] as Dictionary).get(lang, "")).is_empty(), "text %s (%s)" % [key, lang])
		kinds["%s|%s|%s" % [EventCatalog.mode_of(id), EventCatalog.is_time_event(id), cfg.reverse_route]] = true
	check(kinds.size() >= 4, "at least four race types (race, time trial, drift, reverse), got %s" % str(kinds.keys()))
	check(EventCatalog.is_boss(BOSS) and EventCatalog.chapter_of(BOSS) == 8, "the duel is the chapter 8 boss")
	for key: String in ["district.8.name", "district.8.crew", "rival.boss.taksim", "chapter.8.name", "chapter.8.intro", "place.taksim"]:
		for lang: String in ["tr", "en"]:
			check(I18n.has_key(key) and not str((I18n.DICT[key] as Dictionary).get(lang, "")).is_empty(), "text %s (%s)" % [key, lang])
	check(DistrictMap.NODE_AT.size() == DistrictCatalog.count(), "the map has a node for every district")
	check(DistrictCatalog.route_from(DOLAPDERE) == 7, "drawn from Dolapdere")


func test_gate_order_and_conquest() -> void:
	_begin()
	for id: String in EVENTS:
		check(not GameState.is_event_unlocked(id), "%s is closed on a new profile" % id)
	check(DistrictCatalog.status(DOLAPDERE) == DistrictCatalog.STATUS_LOCKED, "locked on the map")
	GameState.record_result("dolapdere_duel", 190.0, 3)  # raced (any finish) opens the ridge
	for id: String in EVENTS:
		if id != BOSS:
			check(GameState.is_event_unlocked(id), "%s opens once the Dolapdere duel was raced" % id)
	check(not GameState.is_event_unlocked(BOSS), "the boss still needs reputation and podiums")
	GameState.add_rep(DistrictCatalog.rep_needed(DOLAPDERE))
	for ev: String in DistrictCatalog.qualifiers(DOLAPDERE):
		check(not GameState.is_event_unlocked(BOSS), "boss closed before every qualifier podium")
		GameState.record_result(ev, 75.0 if EventCatalog.is_time_event(ev) else 200.0, 2)
	check(GameState.is_event_unlocked(BOSS) and DistrictCatalog.status(DOLAPDERE) == DistrictCatalog.STATUS_CHALLENGE, "four podiums and the reputation open the duel")
	var cash0: int = GameState.get_cash()
	var won: Dictionary = GameState.record_result(BOSS, 190.0, 1)
	check(GameState.owns_district(DOLAPDERE) and int(won.get("conquest_cash", 0)) == 10000, "a win takes Taksim and pays 10 000")
	check(GameState.get_cash() == cash0 + int(won["cash"]) + int(won.get("district_income", 0)) + 10000, "race reward plus conquest cash")
	var setup: Dictionary = DistrictCatalog.boss_setup(BOSS)
	check(str(setup.get("car", "")) == "noctra_azure" and int(setup.get("tune", 0)) == 2, "the leader drives a level 2 Noctra Azure")
	_end()
