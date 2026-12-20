extends "res://tests/test_case.gd"
## One-time goals (core/goals.gd, GameState) and the free race (core/free_race.gd, free_race_panel.gd): unlock logic per
## kind, claim pays once, save round trip, an old save without goals, the free race config and payout, the panel, the
## goals list and the results toast. Temporary profiles only.

const GS: GDScript = preload("res://core/game_state.gd")
const GOALS: GDScript = preload("res://core/goals.gd")
const FREE: GDScript = preload("res://core/free_race.gd")
const PANEL: GDScript = preload("res://ui/menus/free_race_panel.gd")
const SELECT: String = "res://ui/menus/event_select.tscn"
const RESULTS: String = "res://ui/menus/results_screen.tscn"
const TEMP_SAVE: String = "user://test_goals_autoload.json"


func _path(tag: String) -> String:
	return "user://test_goals_%s.json" % tag


func _wipe(path: String) -> void:
	for p: String in [path, path + ".bak", path + ".tmp", path + ".bak.tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _open(path: String) -> Node:
	var gs: Node = GS.new()
	gs.open_profile(path)
	return gs


func _fresh(tag: String) -> Node:
	_wipe(_path(tag))
	return _open(_path(tag))


## Points the autoload at a temporary profile; _restore puts the real one back.
func _swap_autoload() -> Dictionary:
	var old: Dictionary = {"path": GameState.save_path, "profile": GameState.profile.duplicate(true), "lang": Settings.language, "ctx": GameState.free_race_ctx}
	GameState.open_profile(TEMP_SAVE)
	GameState.reset_profile()
	return old


func _restore(old: Dictionary) -> void:
	GameState.save_path = str(old["path"])
	GameState.profile = old["profile"]
	GameState.free_race_ctx = old["ctx"]
	Settings.language = str(old["lang"])
	_wipe(TEMP_SAVE)


func _done(gs: Node) -> Array:
	return (gs.profile["goals"] as Dictionary)["done"]


# --- data -------------------------------------------------------------------------------------------------

func test_goal_data_is_complete() -> void:
	check(GOALS.count() >= 12, "about a dozen goals, got %d" % GOALS.count())
	var seen: Dictionary = {}
	for i: int in GOALS.count():
		var id: String = GOALS.id_at(i)
		check(not seen.has(id), "goal id %s is unique" % id)
		seen[id] = true
		check(GOALS.reward(id) > 0, "%s pays cash" % id)
		for key: String in [GOALS.name_key(id), GOALS.desc_key(id)]:
			check(I18n.has_key(key), "%s exists" % key)
			var entry: Dictionary = I18n.DICT.get(key, {})
			check(not str(entry.get("en", "")).is_empty() and not str(entry.get("tr", "")).is_empty(), "%s has EN and TR" % key)
	check(GOALS.MAX_UPGRADE_LEVEL == GameState.MAX_UPGRADE_LEVEL and GOALS.MAX_STARS == GameState.MAX_STARS, "goal constants follow GameState")
	check(GOALS.progress("nope", {}) == Vector2i(0, 1), "an unknown goal reads (0, 1)")
	for key2: String in ["free.entry", "free.title", "free.track", "free.tod", "free.direction", "free.rivals", "free.reward", "goals.title", "goals.toast", "goals.toast_many"]:
		check(I18n.has_key(key2), "%s exists" % key2)


# --- unlock logic ----------------------------------------------------------------------------------------

func test_first_win_podium_and_claim() -> void:
	var gs: Node = _fresh("claim")
	var cash0: int = gs.get_cash()
	var third: Dictionary = gs.record_result("wharf_sprint", 70.0, 3)
	check(third.get("goals", []) == ["podium_ch1"], "a podium in chapter 1 completes its goal, got %s" % str(third.get("goals")))
	check(gs.get_cash() == cash0 + int(third["cash"]), "completing a goal does not pay by itself")
	var win: Dictionary = gs.record_result("wharf_sprint", 60.0, 1)
	check(win.get("goals", []) == ["first_win"], "the first win completes First Win, got %s" % str(win.get("goals")))
	var again: Dictionary = gs.record_result("wharf_sprint", 59.0, 1)
	check(not again.has("goals"), "a goal completes once")
	check(gs.goals_unclaimed().size() == 2, "two goals wait for their cash")
	var before: int = gs.get_cash()
	var claim: Dictionary = gs.claim_goals()
	check(int(claim["cash"]) == GOALS.reward("podium_ch1") + GOALS.reward("first_win"), "claim pays both rewards")
	check(gs.get_cash() == before + int(claim["cash"]) and gs.goals_unclaimed().is_empty(), "the cash is added once")
	check(int(gs.claim_goals()["cash"]) == 0, "a second claim pays nothing")
	check(gs.is_goal_done("first_win") and not gs.is_goal_done("podium_ch2"), "done flags follow the results")
	gs.free()
	_wipe(_path("claim"))


func test_live_finish_commits_all_rewards_once() -> void:
	var gs: Node = _fresh("finish")
	var changes := [0]
	gs.profile_changed.connect(func() -> void: changes[0] += 1)
	var before: int = gs.get_cash()
	var win: Dictionary = gs.record_result("wharf_sprint", 60.0, 1, -1.0, false, true)
	var expected: int = before + int(win["cash"]) + int(win.get("first_bonus", 0))
	expected += int(win["goal_claim"]["cash"]) + int(win["milestone_claim"]["cash"])
	check(changes[0] == 1, "race, goals and milestones must commit together")
	check(win["goal_claim"]["cash"] > 0 and win["milestone_claim"]["cash"] > 0, "the first win should exercise both claims")
	gs.open_profile(_path("finish"))
	check(gs.get_cash() == expected, "the saved wallet includes the displayed payout")
	check(gs.claim_goals()["cash"] == 0 and gs.claim_milestones()["cash"] == 0, "reload cannot pay again")
	gs.free()
	_wipe(_path("finish"))


func test_progress_kinds() -> void:
	var gs: Node = _fresh("kinds")
	gs.add_cash(500000)
	gs.record_result("drift_harbour", 60.0, 1, 900.0)
	check(not gs.is_goal_done("drift_1000"), "900 drift points are not enough")
	check(gs.goal_progress("drift_1000") == Vector2i(900, 1000), "drift progress is (900, 1000)")
	gs.record_result("drift_harbour", 60.0, 1, 1250.0)
	check(gs.is_goal_done("drift_1000"), "1250 drift points complete the drift goal")
	gs.record_result("overpass_duel", 120.0, 2)
	check(not gs.is_goal_done("beat_boss"), "second place does not beat a boss")
	gs.record_result("overpass_duel", 118.0, 1)
	check(gs.is_goal_done("beat_boss"), "winning a boss race completes Boss Breaker")
	check(not gs.is_goal_done("escape"), "no pursuit finished yet")
	gs.record_result("pursuit_wharf_escape", 100.0, 1)
	check(gs.is_goal_done("escape"), "a finished pursuit run completes the escape goal")
	gs.record_result("classic_cup", 90.0, 2)
	check(not gs.is_goal_done("classic_win"), "second in the classic cup is not a win")
	gs.record_result("classic_cup", 89.0, 1)
	check(gs.is_goal_done("classic_win"), "a classic cup win completes Old School")
	check(gs.is_goal_done("reverse_finish") and not gs.is_goal_done("night_rain_win"), "the reverse boss duel (by day) completes only the reverse goal")
	gs.record_result("neon_strip_circuit", 130.0, 1)
	check(gs.is_goal_done("night_rain_win"), "a night win completes Rain Check")
	# own 5 cars
	# the overpass_duel win above conquered district 1, whose reward is a car (DistrictCatalog): starter + reward
	check(gs.goal_progress("own_5") == Vector2i(2, 5), "two cars owned of five (starter and the conquest reward)")
	for id: String in ["car_a", "car_b", "car_c", "car_d"]:
		gs.own_car(id)
	check(gs.is_goal_done("own_5"), "five cars complete the collection goal")
	# max an upgrade: engine 0 -> 5
	check(not gs.is_goal_done("max_upgrade"), "no part maxed yet")
	for i: int in GameState.MAX_UPGRADE_LEVEL:
		gs.upgrade(CarCatalog.STARTER, "engine")
	check(gs.is_goal_done("max_upgrade"), "a maxed part completes Maxed Out")
	gs.free()
	_wipe(_path("kinds"))


func test_event_index_preserves_save_ids() -> void:
	for i: int in EventCatalog.count():
		check(EventCatalog.index_of(EventCatalog.id_at(i)) == i, "career index %d" % i)
	check(EventCatalog.index_of("not_an_event") == -1, "unrecognised id is outside the ladder")


func test_three_star_count() -> void:
	var gs: Node = _fresh("stars")
	var wins: Array[String] = ["ortakoy_night", "wharf_sprint", "neon_strip_circuit", "overpass_duel", "harbour_run", "syndicate_final", "maslak_sprint", "bogaz_circuit", "maslak_night", "bogaz_final"]
	for i: int in wins.size():
		gs.record_result(wins[i], 60.0, 1)
		if i < wins.size() - 1:
			check(not gs.is_goal_done("stars_10"), "%d three-star events are not ten" % (i + 1))
	check(gs.is_goal_done("stars_10"), "ten three-star events complete the star goal")
	check(gs.goal_progress("stars_10") == Vector2i(10, 10), "star progress reads 10 / 10")
	gs.free()
	_wipe(_path("stars"))


func test_podium_needs_a_race_in_its_chapter() -> void:
	var gs: Node = _fresh("podium")
	gs.record_result("midnight_time_trial", 60.0, 1)  # a solo time trial is no podium
	check(not gs.is_goal_done("podium_ch1"), "a time trial is not a podium")
	gs.record_result("harbour_run", 100.0, 2)
	check(gs.is_goal_done("podium_ch2") and not gs.is_goal_done("podium_ch1"), "a chapter 2 podium completes only chapter 2")
	gs.free()
	_wipe(_path("podium"))


# --- persistence -----------------------------------------------------------------------------------------

func test_goals_round_trip() -> void:
	var path: String = _path("trip")
	_wipe(path)
	var gs: Node = _open(path)
	gs.set_driver_name("Tester")
	gs.record_result("wharf_sprint", 60.0, 1)
	gs.claim_goals()
	gs.free_race_ctx = FREE.context(gs, "bogaz", "night", true, 3)
	gs.record_result(FREE.EVENT_ID, 90.0, 1)
	gs.claim_goals()
	var cash: int = gs.get_cash()
	gs.free()
	var again: Node = _open(path)
	check(again.is_goal_done("first_win") and again.is_goal_done("podium_ch1"), "done goals survive a reload")
	check(again.goals_unclaimed().is_empty(), "the claimed state survives a reload")
	check(again.get_cash() == cash, "cash survives a reload")
	check(int(again.profile["goals"]["free_races"]) == 1, "the free race count survives a reload")
	check(again.goal_progress("reverse_finish") == Vector2i(1, 1) and again.goal_progress("night_rain_win") == Vector2i(1, 1), "the free race flags survive a reload")
	again.free()
	_wipe(path)


func test_old_save_without_goals_loads() -> void:
	var path: String = _path("old")
	_wipe(path)
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 4, "cash": 4000, "owned_cars": [CarCatalog.STARTER], "career": {"wharf_sprint": {"best_time": 60.0, "best_position": 1, "stars": 3}}, "stats": {"races": 3, "wins": 2, "cash_earned": 9000}}))
	f.close()
	var gs: Node = _open(path)
	check(gs.get_cash() == 4000, "the old save keeps its cash")
	check(_done(gs).is_empty() and gs.goals_unclaimed().is_empty(), "a save without goals starts with none done")
	check(int(gs.profile["goals"]["free_races"]) == 0, "the free race counter starts at zero")
	var r: Dictionary = gs.record_result("ortakoy_night", 60.0, 1)
	check((r.get("goals", []) as Array).has("first_win") and (r.get("goals", []) as Array).has("podium_ch1"), "a veteran's earlier results count on the next check, got %s" % str(r.get("goals")))
	gs.free()
	_wipe(path)


func test_damaged_goals_block_is_cleaned() -> void:
	var path: String = _path("bad")
	_wipe(path)
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 4, "goals": {"done": ["first_win", "made_up", 7, "first_win"], "claimed": ["own_5", "first_win"], "free_races": "x", "flags": {"reverse": true, "junk": 1}}}))
	f.close()
	var gs: Node = _open(path)
	check(_done(gs) == ["first_win"], "unknown, duplicate and non-string ids are dropped, got %s" % str(_done(gs)))
	check((gs.profile["goals"]["claimed"] as Array) == ["first_win"], "claimed is a subset of done")
	check(int(gs.profile["goals"]["free_races"]) == 0, "a non-number counter falls back to zero")
	check(gs.profile["goals"]["flags"].keys().size() == 2 and gs.profile["goals"]["flags"]["reverse"] == true, "only the known flags are kept")
	gs.free()
	_wipe(path)
	_wipe(_path("bad2"))
	var f2: FileAccess = FileAccess.open(_path("bad2"), FileAccess.WRITE)
	f2.store_string(JSON.stringify({"version": 4, "goals": 5}))
	f2.close()
	var g2: Node = _open(_path("bad2"))
	check(_done(g2).is_empty(), "a goals block that is not a dictionary reads as empty")
	g2.free()
	_wipe(_path("bad2"))


# --- free race -------------------------------------------------------------------------------------------

func test_free_race_tracks_and_config() -> void:
	var gs: Node = _fresh("free")
	var tracks: Array[String] = FREE.available_tracks(gs)
	check(tracks == ["bogaz", "galata", "yildirim"], "a new profile has the Ortakoy coast, the open Galata loop and the open Yildirim loop, got %s" % str(tracks))
	check(FREE.base_event(gs, "maslak").is_empty(), "Maslak is closed on a new profile")
	check(FREE.build(gs, "maslak", "night", false, 3) == null, "a closed track builds nothing")
	check(FREE.build(gs, "bogaz", "noon", false, 3) == null and FREE.build(gs, "bogaz", "day", false, 0) == null and FREE.build(gs, "bogaz", "day", false, 6) == null, "bad options build nothing")
	var cfg: RaceConfig = FREE.build(gs, "bogaz", "sunset", true, 4)
	check(cfg != null and cfg.event_id == FREE.EVENT_ID, "the free race has its own event id")
	check(cfg.time_of_day == "sunset" and cfg.reverse_route and cfg.opponent_count == 4 and cfg.opponent_skills.size() == 4, "options land in the config")
	check(cfg.mode == RaceConfig.MODE_RACE and cfg.boss_rival_key.is_empty(), "a free race is a plain race")
	check(cfg.car_scene == CarCatalog.scene_path(CarCatalog.race_car_id()), "it runs the selected car")
	var five: RaceConfig = FREE.build(gs, "bogaz", "day", false, 5)
	check(five.track_scene == EventCatalog.config_for(FREE.base_event(gs, "bogaz")).track_scene and five.opponent_count == 5, "the Bosphorus config names its track and pads the rivals")
	gs.record_result("wharf_sprint", 60.0, 1)
	gs.record_result("neon_strip_circuit", 130.0, 1)
	gs.record_result("midnight_time_trial", 60.0, 1)
	gs.record_result("overpass_duel", 130.0, 1)
	gs.record_result("harbour_run", 190.0, 1)
	check(FREE.base_event(gs, "bogaz") == "syndicate_final", "the base event grows with the career, got %s" % FREE.base_event(gs, "bogaz"))
	gs.free()
	_wipe(_path("free"))


func test_free_race_payout_and_no_career() -> void:
	var gs: Node = _fresh("pay")
	check(FREE.base_event(gs, "bogaz") == "ortakoy_night" and FREE.base_event(gs, "galata") == "galata_night", "base events of a new profile")
	check(FREE.payout("ortakoy_night", 1, GameState.REWARD_CASH) == 2806 and FREE.payout("wharf_sprint", 1, GameState.REWARD_CASH) == 2200, "25% of the base win reward")
	check(FREE.payout("wharf_sprint", 5, GameState.REWARD_CASH) == 0, "nothing past the reward table")
	gs.free_race_ctx = FREE.context(gs, "bogaz", "day", false, 2)
	var cash0: int = gs.get_cash()
	var races0: int = int(gs.profile["stats"]["races"])
	var r: Dictionary = gs.record_result(FREE.EVENT_ID, 95.0, 1)
	check(int(r["cash"]) == 2806 and int(r["stars"]) == 0 and int(r["rep"]) == 0 and bool(r["free"]), "a free win pays a quarter and no stars or rep, got %s" % str(r))
	check(gs.get_cash() == cash0 + 2806, "the cash is paid at once")
	check((gs.profile["career"] as Dictionary).is_empty() and gs.get_rep() == 0, "no career record and no rep")
	check(int(gs.profile["stats"]["races"]) == races0 and int(gs.profile["stats"]["wins"]) == 0, "no career stats move")
	check(not gs.is_goal_done("first_win") and not gs.is_goal_done("night_rain_win"), "a day free race completes neither the win nor the night goal")
	check(gs.record_result(FREE.EVENT_ID, 0.0, 1).is_empty(), "a bad time is still rejected")
	for i: int in 3:
		gs.record_result(FREE.EVENT_ID, 95.0, 4)
	check(not gs.is_goal_done("free_5") and gs.goal_progress("free_5") == Vector2i(4, 5), "four free races so far")
	gs.free_race_ctx = FREE.context(gs, "bogaz", "night", true, 3)
	var last: Dictionary = gs.record_result(FREE.EVENT_ID, 95.0, 1)
	check((last["goals"] as Array).has("free_5") and (last["goals"] as Array).has("reverse_finish") and (last["goals"] as Array).has("night_rain_win"), "the fifth free race, a reverse finish and a night win complete three goals, got %s" % str(last.get("goals")))
	gs.free()
	_wipe(_path("pay"))


# --- screens ---------------------------------------------------------------------------------------------

func test_free_race_panel_options_and_start() -> void:
	var old: Dictionary = _swap_autoload()
	var panel: Object = add(PANEL.new())
	await frames(2)
	check(panel.track_count() == 3 and panel.get_track() == "bogaz", "the panel lists the open tracks (Ortakoy coast, Galata, Yildirim)")
	check(panel.get_tod() == "night" and not panel.is_reverse() and panel.get_rivals() == 3, "defaults: night, forward, three rivals")
	panel.step(0, 1)
	panel.step(1, 1)
	panel.step(2, 1)
	panel.step(3, 3)
	check(panel.get_track() == "galata", "the track steps on to Galata")
	panel.step(0, -1)
	check(panel.get_track() == "bogaz" and panel.get_tod() == "day" and panel.is_reverse() and panel.get_rivals() == 1, "steps wrap: bogaz, day, reverse, rivals 3 + 3 wraps to 1")
	panel.step(3, -1)
	check(panel.get_rivals() == 5, "rivals wrap down to five")
	var cfg: RaceConfig = panel.call("build_config") as RaceConfig
	check(cfg != null and cfg.reverse_route and cfg.time_of_day == "day" and cfg.opponent_count == 5, "build_config follows the options")
	var calls: Array = []
	panel.nav = func(scene: String, params: Dictionary) -> void: calls.append([scene, params])
	panel.start()
	check(calls.size() == 1 and calls[0][0] == LoadingScreen.SCENE, "start goes to the loading card")
	check(GameState.free_race_ctx.get("base") == "ortakoy_night" and GameState.free_race_ctx.get("reverse") == true, "start records the free race context")
	var closed: Array = [false]
	panel.closed.connect(func() -> void: closed[0] = true)
	panel.close()
	check(closed[0], "close emits closed")
	await frames(2)
	_restore(old)


func test_event_select_opens_free_race() -> void:
	var old: Dictionary = _swap_autoload()
	var screen: EventSelect = add(load(SELECT).instantiate()) as EventSelect
	await frames(2)
	var panel: Object = screen.open_free_race()
	check(panel != null and (panel as Node).is_inside_tree() and screen.open_free_race() == panel, "the career screen opens one free race panel")
	await frames(2)
	panel.close()
	await frames(3)
	check(not is_instance_valid(panel) or not (panel as Node).is_inside_tree(), "the panel closes")
	await cleanup([screen])
	_restore(old)


func test_goals_list_and_claim() -> void:
	var gs: Node = _fresh("list")
	gs.record_result("wharf_sprint", 60.0, 1)
	for id: String in ["car_a", "car_b", "car_c", "car_d"]:
		gs.own_car(id)
	var screen := RecordsScreen.new()
	screen.store = gs
	add(screen)
	await frames(2)
	check(screen.row_count() == EventCatalog.count() and not screen.is_goals_mode(), "the records list stays the default")
	var cash0: int = gs.get_cash()
	screen.show_goals(true)
	await frames(2)
	check(screen.is_goals_mode(), "goals mode is on")
	check(screen.row_count() == GOALS.count(), "one row per goal")
	check(gs.goals_unclaimed().is_empty() and gs.get_cash() > cash0, "opening the list pays the goals completed outside a race")
	screen.show_goals(false)
	await frames(2)
	check(screen.row_count() == EventCatalog.count(), "back to the records")
	await cleanup([screen])
	gs.free()
	_wipe(_path("list"))


func test_results_toast_for_completed_goal() -> void:
	var old: Dictionary = _swap_autoload()
	Settings.language = "en"
	var rewards: Dictionary = GameState.record_result("wharf_sprint", 60.0, 1)
	var cash_before: int = GameState.get_cash()
	var screen: ResultsScreen = add(load(RESULTS).instantiate()) as ResultsScreen
	await frames(2)
	var rows: Array[Dictionary] = [{"name": "Nova Rike", "position": 1, "total_time": 60.0, "best_lap": 60.0, "is_player": true}]
	screen.show_results(rows, rewards)
	var text: String = screen.get_toast_text()
	check(text.contains(I18n.t("goal.first_win.name")) or text.contains("2"), "the toast names the goal or counts them, got '%s'" % text)
	check(GameState.get_cash() > cash_before and GameState.goals_unclaimed().is_empty(), "the toast claims the goal cash")
	check(screen._toast_label.max_lines_visible == 2, "bonus lines must share the slot below the wallet")
	if not screen.get_goal_text().is_empty():
		var next_goal := screen._toast.get_child(-1) as Control
		check(not next_goal.visible, "the next car must not push rewards over the wallet")
		screen._toast_tw.custom_step(10.0)
		check(next_goal.visible and not screen._toast_panel.visible, "the next car appears after bonuses")
	var none: Array[Dictionary] = []
	var balance := GameState.get_cash()
	screen.show_results(rows, {"cash": 0, "daily_bonus": 500, "weekly_bonus": 2000})
	check(screen.get_toast_text().contains(I18n.t("results.daily_cash") % RaceHUD.money(500)), "daily reward named")
	check(screen.get_toast_text().contains(I18n.t("results.week_cash") % RaceHUD.money(2000)), "weekly reward named")
	check(GameState.get_cash() == balance, "display does not award bonuses twice")
	screen.show_results(none, {"cash": 0})
	check(screen.get_toast_text() == "", "a result without goals shows no toast")
	await cleanup([screen])
	_restore(old)
