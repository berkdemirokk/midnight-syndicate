extends "res://tests/test_case.gd"
## Career ladder: catalog data, RaceConfig recipes, star rules, rewards, unlocks, the event select screen and the
## results screen's NEXT EVENT button. Uses a throwaway user:// profile on the GameState autoload and restores it.

const PROFILE: String = "user://test_events_profile.json"
const SELECT: String = "res://ui/menus/event_select.tscn"
const RESULTS: String = "res://ui/menus/results_screen.tscn"

var _saved_path: String = ""
var _saved_language: String = "en"
var _saved_autosave: bool = true


func _begin() -> void:
	_saved_path = GameState.save_path
	_saved_language = Settings.language
	_saved_autosave = Settings.autosave
	Settings.autosave = false
	Settings.set_language("en")
	_wipe()
	GameState.open_profile(PROFILE)
	GameState.reset_profile()


func _end() -> void:
	_wipe()
	GameState.open_profile(_saved_path)
	Settings.set_language(_saved_language)
	Settings.autosave = _saved_autosave


func _wipe() -> void:
	for p: String in [PROFILE, PROFILE + ".bak", PROFILE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func test_catalog_shape() -> void:
	check(EventCatalog.count() == 73, "the six Nisantasi events, the six Taksim events, the six Dolapdere events, the six Yildirim events, the Galata boss race, three open Galata events, original eleven events, nineteen extended tour events, four mode events, the Bosphorus escape, eight pursuit events and two open class cups")
	for id: String in ["maslak_sprint", "bogaz_circuit", "maslak_night", "bogaz_final"]:
		var c: RaceConfig = EventCatalog.config_for(id)
		check(c != null and ResourceLoader.exists(c.track_scene) and c.track_scene.contains("istanbul"), "%s races on an Istanbul track" % id)
		check(I18n.t(EventCatalog.name_key(id)) != EventCatalog.name_key(id), "%s has a name" % id)
	var first_tracks: Dictionary = {}  # 2026-12-14: the first seven ladder races all ran on the Ortakoy coast
	for id: String in ["ortakoy_night", "wharf_sprint", "neon_strip_circuit", "midnight_time_trial"]:
		first_tracks[EventCatalog.config_for(id).track_scene] = true
	check(first_tracks.size() == 4, "the first four races use %d streets, one each wanted" % first_tracks.size())
	check(EventCatalog.config_for("wharf_sprint").track_scene.contains("galata"), "the second race is on the Galata quay")
	check(EventCatalog.config_for("neon_strip_circuit").track_scene.contains("taksim"), "the third race is on Taksim")
	check(EventCatalog.config_for("harbour_run").track_scene.contains("nisantasi"), "the sixth race is in Nisantasi")
	var ids: Dictionary = {}
	for i: int in EventCatalog.count():
		var id: String = EventCatalog.id_at(i)
		check(not ids.has(id), "duplicate id " + id)
		ids[id] = true
		var ev: Dictionary = EventCatalog.find(id)
		check(int(ev["laps"]) >= 1 and int(ev["laps"]) <= 10, "laps in range for " + id)
		check((ev["skills"] as Array).size() <= 7, "at most 7 rivals for " + id)
		for key: String in ["name"]:
			var k: String = "event.%s.%s" % [id, key]
			check(I18n.has_key(k), "missing text key " + k)
		check(EventCatalog.reward_multiplier(id) >= 1.0, "multiplier for " + id)
	check(EventCatalog.reward_multiplier("syndicate_final") > EventCatalog.reward_multiplier("wharf_sprint"), "rewards grow along the ladder")
	check(EventCatalog.previous_id("ortakoy_night") == "" and EventCatalog.is_open("ortakoy_night"), "the showcase comes first and is always open")
	check(EventCatalog.next_id("syndicate_final") == "maslak_sprint", "the Ortakoy final opens the Istanbul tour")
	check(EventCatalog.next_id("bogaz_final") == "maslak_time_trial", "original finale leads to extended tour")
	check(EventCatalog.next_id("istanbul_championship") == "drift_harbour", "the championship leads to the mode events")
	check(EventCatalog.next_id("wharf_sprint") == "neon_strip_circuit", "ladder order")
	check(EventCatalog.next_id("dev_circuit") == "", "unknown id has no next")


## 2026-12-08: Arden Bay (City 01) left the game. Its event ids stay, run on the Ortakoy coast, and an old save that
## holds results for them still loads and unlocks the next events.
func test_no_event_runs_on_city_01_and_old_saves_still_work() -> void:
	for i: int in EventCatalog.count():
		var id: String = EventCatalog.id_at(i)
		var c: RaceConfig = EventCatalog.config_for(id)
		check(c != null and not c.track_scene.contains("city_01"), "%s does not run on City 01" % id)
		check(not I18n.t("place." + str(EventCatalog.find(id).get("place", "ortakoy"))).to_lower().contains("arden"), "%s names no Arden place" % id)
	for lang: String in ["tr", "en", "es", "ca"]:
		Settings.set_language(lang)
		for key: String in ["event.subtitle", "district.1.name", "chapter.1.name", "chapter.1.intro", "chapter.2.intro", "event.syndicate_final.name", "event.syndicate_final.brief", "goal.podium_ch1.name"]:
			check(not I18n.t(key).to_lower().contains("arden"), "%s (%s) names no Arden" % [key, lang])
	Settings.set_language("en")
	var career: Dictionary = GameState.profile["career"]
	for id: String in ["wharf_sprint", "neon_strip_circuit", "midnight_time_trial", "overpass_duel", "harbour_run", "syndicate_final"]:
		career[id] = {"best_time": 100.0, "best_position": 1, "stars": 3}
	check(GameState.is_event_unlocked("maslak_sprint"), "a save that finished the old City 01 chapter still opens the Istanbul tour")
	check(GameState.event_stars("syndicate_final") == 3 and GameState.total_stars() >= 18, "its stars still count")
	check(not GameState.record_result("wharf_sprint", 90.0, 1).is_empty(), "the old events still take results")


func test_config_for() -> void:
	var c: RaceConfig = EventCatalog.config_for("midnight_time_trial")
	check(c != null and c.opponent_count == 0 and c.laps == 1 and c.event_id == "midnight_time_trial", "time trial config")
	var d: RaceConfig = EventCatalog.config_for("overpass_duel")
	check(d.opponent_count == 1 and d.opponent_skill(0) >= 0.95, "duel is one strong rival")
	var f: RaceConfig = EventCatalog.config_for("syndicate_final")
	check(f.laps == 3 and f.opponent_count == 5, "final is 3 laps, 5 rivals")
	check(f.opponent_skill(0) > EventCatalog.config_for("harbour_run").opponent_skill(0), "final is harder than harbour run")
	check(EventCatalog.config_for("wharf_sprint").opponent_skill(0) < f.opponent_skill(4), "sprint is easier than the final")
	check(EventCatalog.config_for("nope") == null, "unknown id gives null")
	for i: int in EventCatalog.count():
		var cfg: RaceConfig = EventCatalog.config_for(EventCatalog.id_at(i))
		check(cfg.opponent_skills.size() == cfg.opponent_count, "skills match rivals for " + cfg.event_id)


func test_stars_and_rewards() -> void:
	_begin()
	check(EventCatalog.stars_for("wharf_sprint", 70.0, 1) == 3, "1st = 3 stars")
	check(EventCatalog.stars_for("wharf_sprint", 70.0, 3) == 2, "podium = 2 stars")
	check(EventCatalog.stars_for("wharf_sprint", 70.0, 6) == 1, "finish = 1 star")
	check(EventCatalog.stars_for("midnight_time_trial", 49.0, 1) == 3, "fast trial = 3 stars")
	check(EventCatalog.stars_for("midnight_time_trial", 60.0, 1) == 2, "medium trial = 2 stars")
	check(EventCatalog.stars_for("midnight_time_trial", 76.0, 1) == 1, "slow trial = 1 star")
	check(EventCatalog.stars_for("midnight_time_trial", 130.0, 1) == 1, "any trial finish = at least 1 star (opens the next event)")
	var r: Dictionary = GameState.record_result("syndicate_final", 200.0, 1)
	check(int(r["cash"]) == 17012 and int(r["rep"]) == 300 and int(r["stars"]) == 3, "final win pays 8800 x 3 ^ 0.6, rep x3")
	var legacy: Dictionary = GameState.record_result("dev_circuit", 100.0, 1)
	check(int(legacy["cash"]) == 8800 and int(legacy["stars"]) == 3, "unknown event keeps base rewards")
	var t: Dictionary = GameState.record_result("midnight_time_trial", 130.0, 1)
	check(int(t["stars"]) == 1, "slow trial still records 1 star")
	check(GameState.event_stars("midnight_time_trial") == 1, "1 star stored")
	_end()


func test_unlock_rules() -> void:
	_begin()
	check(GameState.is_event_unlocked("wharf_sprint"), "first event open")
	check(not GameState.is_event_unlocked("neon_strip_circuit"), "second locked at start")
	check(GameState.is_event_unlocked("dev_circuit"), "dev circuit always open")
	GameState.record_result("wharf_sprint", 70.0, 5)  # last place: 1 star
	check(not GameState.is_event_unlocked("neon_strip_circuit"), "a 1-star finish does not open the next event")
	GameState.record_result("wharf_sprint", 70.0, 3)  # podium: 2 stars
	check(GameState.is_event_unlocked("neon_strip_circuit"), "a podium opens the next event")
	check(not GameState.is_event_unlocked("midnight_time_trial"), "only one step opens")
	GameState.record_result("neon_strip_circuit", 150.0, 4)
	check(not GameState.is_event_unlocked("midnight_time_trial"), "a finish outside the podium does not open the trial")
	GameState.record_result("neon_strip_circuit", 150.0, 2)
	check(GameState.is_event_unlocked("midnight_time_trial"), "podium opens the trial")
	# The duel is a district boss: it also needs the district's reputation (test_domination covers that gate).
	# With the reputation in hand, the checks below are about the star rule alone.
	GameState.add_rep(DistrictCatalog.rep_needed(1))
	GameState.record_result("midnight_time_trial", 130.0, 1)  # a slow finish: 1 star
	check(not GameState.is_event_unlocked("overpass_duel"), "a 1-star trial does not open the duel")
	GameState.record_result("midnight_time_trial", 60.0, 1)  # under the 2-star time
	check(GameState.is_event_unlocked("overpass_duel"), "a 2-star trial opens the duel")
	GameState.record_result("midnight_time_trial", 99.0, 1)
	check(GameState.total_stars() == 6, "total stars add up")
	check(is_equal_approx(GameState.best_time("midnight_time_trial"), 60.0), "best time kept")
	_end()


func test_boss_needs_a_win_and_started_events_stay_open() -> void:
	_begin()
	GameState.record_result("overpass_duel", 150.0, 2)  # 2 stars, not a win
	check(not GameState.is_event_unlocked("harbour_run"), "a boss podium does not open the next race")
	GameState.record_result("overpass_duel", 150.0, 1)
	check(GameState.is_event_unlocked("harbour_run"), "a boss win opens the next race")
	check(GameState.is_event_unlocked("overpass_duel"), "a started event stays open")
	_end()


func test_legacy_save_keeps_the_one_star_rule() -> void:
	_begin()
	GameState.profile["legacy_unlocks"] = true  # what _migrate sets on a save from before the skill rule
	GameState.record_result("wharf_sprint", 70.0, 5)
	check(GameState.is_event_unlocked("neon_strip_circuit"), "an old save: 1 star opens the next event")
	_end()


func test_drift_and_elimination_gates() -> void:
	_begin()
	check(not GameState.is_event_unlocked("drift_harbour"), "drift harbour waits for the overpass duel")
	GameState.record_result("overpass_duel", 150.0, 3)
	check(GameState.is_event_unlocked("drift_harbour"), "an overpass star opens drift harbour")
	check(not GameState.is_event_unlocked("elim_wharf"), "elimination wharf waits for the bogaz duel")
	check(not GameState.is_event_unlocked("drift_bogaz"), "drift bogaz waits for elimination wharf")
	_end()


func test_quick_race_is_a_random_unlocked_non_pursuit_race() -> void:
	_begin()
	for i: int in 20:
		var id: String = GameState.quick_race_id("wharf_sprint")
		check(id != "" and id != "wharf_sprint", "quick race picks another event")
		check(not EventCatalog.is_pursuit(id) and GameState.is_event_unlocked(id), "quick race is unlocked and not a pursuit: " + id)
	_end()


func test_chase_and_class_pools() -> void:
	check(EventCatalog.is_pursuit("pursuit_maslak_hunt") and not EventCatalog.is_pursuit("wharf_sprint"), "pursuit flag")
	check(EventCatalog.config_for("overpass_duel").boss_rival_key == "rival.boss.overpass", "boss rival key on the config")
	check(EventCatalog.config_for("wharf_sprint").boss_rival_key.is_empty(), "no boss rival on a normal race")
	for i: int in EventCatalog.count():  # every chapter race with rivals has a class pool of at least two rival models
		var ev: Dictionary = EventCatalog.find(EventCatalog.id_at(i))
		if int(ev.get("chapter", 0)) > 0 and not (ev.get("skills", []) as Array).is_empty():
			var cls: String = str(ev.get("cls", ""))
			var seen: Dictionary = {}
			for r: Dictionary in CarCatalog.rival_models(5, 1, cls):
				seen[r["id"]] = true
			check(not cls.is_empty() and seen.size() >= 2, "ladder race has a class pool with 2+ rival models: " + str(ev["id"]))
	for cup: String in ["classic_cup", "hatch_cup"]:
		var classes: String = EventCatalog.find(cup)["cls"]
		for r: Dictionary in CarCatalog.rival_models(4, 3, classes):
			check(CarCatalog.class_id(str(r["id"])) in classes.split(","), "cup grid respects classes: " + cup)
	var grid: Array[Dictionary] = CarCatalog.rival_models(3, 9, str(EventCatalog.find("wharf_sprint")["cls"]), CarCatalog.STARTER)
	var ids: Array[String] = []
	for r: Dictionary in grid:
		ids.append(str(r["id"]))
		check(str(r["id"]) != CarCatalog.STARTER, "the player's car leaves the grid while the pool allows")
	check(ids.size() == 3 and ids[0] != ids[1] and ids[1] != ids[2] and ids[0] != ids[2], "no model repeats in a three-car street grid")


func test_event_select_screen() -> void:
	_begin()
	GameState.record_result("wharf_sprint", 66.0, 1)
	var screen: EventSelect = (load(SELECT) as PackedScene).instantiate() as EventSelect
	add(screen)
	await frames(3)
	check(screen.get_row_count() == EventCatalog.count(), "one row per event")
	check(screen.get_selected_id() == "neon_strip_circuit", "opens on the event that carries the NEXT badge (UX-09, 2026-12-14; it used to open on the showcase ortakoy_night)")
	check(screen.is_start_enabled(), "start enabled on an unlocked event")
	var params: Dictionary = screen.build_start_params()
	var cfg: RaceConfig = params.get(RaceScene.CONFIG_PARAM) as RaceConfig
	check(cfg != null and cfg.event_id == "neon_strip_circuit" and cfg.track_scene.contains("istanbul_taksim") and cfg.time_of_day == "night", "start params carry the RaceConfig")
	screen.select(EventCatalog.index_of("harbour_run"))
	check(screen.get_selected_id() == "harbour_run" and not screen.is_start_enabled(), "locked event disables start")
	check(screen.build_start_params().is_empty(), "locked event gives no params")
	# Turkish text renders without unknown keys.
	Settings.set_language("tr")
	await frames(2)
	check(I18n.t(EventCatalog.name_key("harbour_run")) == "Nişantaşı Koşusu", "turkish event name")
	var draws: int = int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	metric("event_select_draw_calls_headless", draws)
	cleanup([screen])
	await frames(2)
	_end()


## PLAY on the main menu offers the race the career screen marks NEXT, not a passed race that still misses a star.
func test_play_moves_on_after_a_podium() -> void:
	_begin()
	check(MainMenu.featured_event_id() == "wharf_sprint", "a new profile starts at %s" % MainMenu.featured_event_id())
	GameState.record_result("wharf_sprint", 70.0, 2)
	check(GameState.event_stars("wharf_sprint") == 2, "second place gives two stars")
	check(MainMenu.featured_event_id() == EventCatalog.id_at(EventSelect.next_career_index()), "PLAY and NEXT differ: %s" % MainMenu.featured_event_id())
	check(MainMenu.featured_event_id() == "neon_strip_circuit", "PLAY sends the player back to %s" % MainMenu.featured_event_id())
	_end()


func test_results_next_event() -> void:
	_begin()
	var screen: ResultsScreen = (load(RESULTS) as PackedScene).instantiate() as ResultsScreen
	add(screen)
	await frames(2)
	var rows: Array[Dictionary] = [{"name": "Nova Rike", "position": 1, "total_time": 70.0, "best_lap": 70.0, "is_player": true}]
	screen.set_event_id("wharf_sprint")
	screen.show_results(rows, GameState.record_result("wharf_sprint", 70.0, 1))
	check(screen.get_next_event_id() == "neon_strip_circuit", "next event offered after a star")
	screen.set_event_id("syndicate_final")
	screen.show_results(rows, {})
	check(screen.get_next_event_id() == "", "no next event after the final")
	screen.set_event_id("neon_strip_circuit")  # event 2 has no star yet, so event 3 is locked
	screen.show_results(rows, {})
	check(screen.get_next_event_id() == "", "locked next event is not offered")
	screen.set_event_id("")
	screen.show_results(rows, {})
	check(screen.get_next_event_id() == "", "no event id means no next button")
	cleanup([screen])
	await frames(2)
	_end()


func test_extended_tour_preserves_original_ids_and_unlocks() -> void:
	_begin()
	var originals: Array[String] = ["ortakoy_night", "wharf_sprint", "neon_strip_circuit", "midnight_time_trial", "overpass_duel", "harbour_run", "syndicate_final", "maslak_sprint", "bogaz_circuit", "maslak_night", "bogaz_final"]
	for i: int in originals.size():
		check(EventCatalog.id_at(i) == originals[i], "original event id/order unchanged")
	check(not GameState.is_event_unlocked("maslak_time_trial"), "extension initially locked")
	# District bosses also need reputation (test_domination); this test is about the ladder order, so it starts with it.
	var top_rep: int = 0
	for d: int in range(1, DistrictCatalog.count() + 1):
		top_rep = maxi(top_rep, DistrictCatalog.rep_needed(d))
	GameState.add_rep(top_rep)
	GameState.record_result("bogaz_final", 210.0, 1)
	check(GameState.is_event_unlocked("maslak_time_trial"), "old finale result unlocks extension")
	for i: int in range(originals.size(), EventCatalog.count()):
		var id: String = EventCatalog.id_at(i)
		var cfg: RaceConfig = EventCatalog.config_for(id)
		check(cfg != null and ResourceLoader.exists(cfg.track_scene), "valid track for " + id)
		var gate: String = EventCatalog.unlock_gate(id)
		if not gate.is_empty():  # drift and elimination modes open on their gate (a boss win here)
			GameState.record_result(gate, 150.0, 1)
		check(GameState.is_event_unlocked(id), "extension unlocks in order: " + id)
		var score: float = 1400.0 if EventCatalog.is_score_event(id) else -1.0  # the top drift score: 3 stars
		var result: Dictionary = GameState.record_result(id, 40.0 if EventCatalog.is_time_event(id) else 210.0, 1, score)
		check(int(result["stars"]) >= 1, "finish earns star: " + id)
		for lang: String in ["tr", "en"]:
			Settings.set_language(lang)
			check(I18n.t(EventCatalog.name_key(id)) != EventCatalog.name_key(id), "localized " + id + " " + lang)
	_end()


func test_long_career_list_keeps_selected_row_visible() -> void:
	_begin()
	var screen: EventSelect = (load(SELECT) as PackedScene).instantiate() as EventSelect
	add(screen)
	await frames(3)
	check(screen.get_row_count() == 73, "all career events exist")
	for i: int in [0, 11, 30, 0]:
		screen.select(i)
		await frames(3)  # the list scrolls a frame after the cards it shows are laid out
		check(screen.get_selected_id() == EventCatalog.id_at(i), "selection reachable: %d" % i)
		check(screen.is_selected_row_visible(), "selected row visible: %d" % i)
		check(screen.get_visible_row_count() == screen.get_district_event_count(), "the scrolling list holds exactly the cards of the selected district")
	cleanup([screen])
	await frames(2)
	_end()


## The district list scrolls: the last card of the longest district comes into view (and the first leaves it, so the
## visibility check is a real rect test), and a map link straight to a deep event opens with its card shown.
func test_career_list_scrolls_to_deep_cards() -> void:
	_begin()
	var screen: EventSelect = add((load(SELECT) as PackedScene).instantiate()) as EventSelect
	await frames(3)
	var deep: Array = []
	for g: Variant in screen.get("_district_ids"):
		if (g as Array).size() > deep.size():
			deep = g
	check(deep.size() >= 12, "a long district exists, got %d cards" % deep.size())
	var rows: Array[Button] = screen.get("_row_btns")
	var view: ScrollContainer = screen.get("_list_scroll")
	screen.select(int(deep[0]))
	await frames(3)
	check(screen.is_selected_row_visible(), "first card of the long district visible")
	screen.select(int(deep[deep.size() - 1]))
	await frames(3)
	check(screen.is_selected_row_visible(), "last card of the long district scrolled into view")
	check(not view.get_global_rect().encloses(rows[int(deep[0])].get_global_rect()), "the first card left the view: the list really scrolled")
	await cleanup([screen])
	var deep_id: String = EventCatalog.id_at(int(deep[deep.size() - 1]))
	Router.set("_params", {"event": deep_id})
	var linked: EventSelect = add((load(SELECT) as PackedScene).instantiate()) as EventSelect
	await frames(4)
	check(linked.get_selected_id() == deep_id, "map link opens on its event")
	check(linked.is_selected_row_visible(), "map link to a deep event shows its card")
	await cleanup([linked])
	_end()


## NEXT marks the next ladder race, never an open-run showcase, and leaves the list when the ladder is done.
func test_next_tag_marks_the_next_ladder_event() -> void:
	_begin()
	var nxt: int = EventSelect.next_career_index()
	var id: String = EventCatalog.id_at(nxt) if nxt >= 0 else ""
	check(nxt >= 0 and not EventCatalog.is_open(id) and GameState.is_event_unlocked(id) and GameState.event_stars(id) == 0, "NEXT is an unlocked ladder race without a star, got '%s'" % id)
	var screen: EventSelect = add((load(SELECT) as PackedScene).instantiate()) as EventSelect
	await frames(3)
	var tags: Array[Label] = screen.get("_row_next")
	var shown: Array[int] = []
	for i: int in tags.size():
		if tags[i].visible:
			shown.append(i)
	check(shown.size() == 1 and shown[0] == nxt, "only the next ladder race carries NEXT, got %s" % str(shown))
	check(not tags[EventCatalog.index_of("ortakoy_night")].visible, "the open-run showcase never carries NEXT")
	check(tags[nxt].text == I18n.t("career.next"), "NEXT tag text")
	var career: Dictionary = GameState.profile["career"]
	if not EventCatalog.is_boss(id):
		career[id] = {"best_time": 0.0, "best_position": 3, "stars": 1, "best_score": 0.0, "car": ""}
		check(EventSelect.next_career_index() == nxt, "one star short of the podium keeps the race NEXT")
	for i: int in EventCatalog.count():
		career[EventCatalog.id_at(i)] = {"best_time": 0.0, "best_position": 1, "stars": GameState.MAX_STARS, "best_score": 0.0, "car": ""}
	check(EventSelect.next_career_index() == -1, "no NEXT once every race is starred")
	screen.call("_refresh_text")
	var any_tag: bool = false
	for t: Label in tags:
		any_tag = any_tag or t.visible
	check(not any_tag, "no card carries NEXT once the ladder is done")
	await cleanup([screen])
	_end()
