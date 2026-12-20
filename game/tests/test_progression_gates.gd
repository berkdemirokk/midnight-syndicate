extends "res://tests/test_case.gd"
## Progression over all 85 events (73 Istanbul, 12 Barcelona): every gate can open, the city catalog, the career ladder
## and the district map agree, and a version 8 save opens on Istanbul with everything kept (the version 9 step keeps the
## milestones the three later districts would otherwise take away).

const GS: GDScript = preload("res://core/game_state.gd")
const BOT: GDScript = preload("res://devtools/career_bot.gd")
const PROFILE: String = "user://test_progression_gates_profile.json"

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


## Plays every unlocked event with the given result until nothing new opens; reputation comes only from results (replays
## of the first race when a boss still asks for more, as a player would). Returns the events that never opened.
func _play_out(position_for: Callable, istanbul_only: bool = false) -> Array[String]:
	var ids: Array[String] = CityCatalog.raceable_event_ids("istanbul") if istanbul_only else BOT.all_event_ids()
	var done: Dictionary = {}
	var changed: bool = true
	var rounds: int = 0
	while changed and rounds < 60:
		changed = false
		rounds += 1
		for id: String in ids:
			if done.has(id) or not GameState.is_event_unlocked(id):
				continue
			var time_s: float = 30.0 if EventCatalog.is_time_event(id) else 120.0
			var score := 100000.0 if istanbul_only else 5000.0
			GameState.record_result(id, time_s, int(position_for.call(id)), score if EventCatalog.is_score_event(id) else -1.0, false, istanbul_only)
			done[id] = true
			changed = true
		if not changed and not istanbul_only:
			for id: String in ids:
				if not GameState.is_event_unlocked(id) and GameState.boss_rep_missing(id) > 0:
					for i: int in 400:
						if GameState.boss_rep_missing(id) <= 0:
							break
						GameState.record_result("ortakoy_night", 60.0, 1)
					changed = true
	var locked: Array[String] = []
	for id: String in ids:
		if not GameState.is_event_unlocked(id):
			locked.append(id)
	return locked


func test_eighty_five_events_in_two_cities() -> void:
	var ids: Array[String] = BOT.all_event_ids()
	check(ids.size() == 85, "85 events with a built track, got %d" % ids.size())
	check(CityCatalog.raceable_event_ids("istanbul").size() == 73 and CityCatalog.raceable_event_ids("barcelona").size() == 12, "73 Istanbul + 12 Barcelona")
	check(CityCatalog.availability("barcelona") == CityCatalog.IN_DEVELOPMENT and not CityCatalog.is_purchasable("barcelona"), "Barcelona stays unpublished: in development, not for sale")
	check(not CityCatalog.sellable_skus().has(CityCatalog.sku("barcelona")), "the store does not offer Barcelona")
	CityCatalog.dev_override = false
	check(CityCatalog.is_playable("barcelona") == OS.is_debug_build(), "Barcelona plays only in a debug build (the city platform's dev path)")


func test_every_gate_opens_with_wins() -> void:
	_begin()
	var locked: Array[String] = _play_out(func(_id: String) -> int: return 1)
	check(locked.is_empty(), "events that never open with every race won: %s" % str(locked))
	check(GameState.owned_districts().size() == DistrictCatalog.count(), "every district taken, owned %s" % str(GameState.owned_districts()))
	_end()


## The skill the gates ask for and no more: a podium (3rd) in every race, a win only where a boss is raced.
func test_every_gate_opens_with_podiums_and_boss_wins() -> void:
	_begin()
	var locked: Array[String] = _play_out(func(id: String) -> int: return 1 if EventCatalog.is_boss(id) else 3)
	check(locked.is_empty(), "events that never open with podiums and boss wins: %s" % str(locked))
	_end()


## The city screen, the career screen and the map name the same events: the Istanbul career is the EventCatalog ladder,
## every district boss and qualifier is an Istanbul race on the district's own track, every Barcelona event is Barcelona's.
func test_city_catalog_career_and_map_agree() -> void:
	var ist: Array[String] = CityCatalog.event_ids("istanbul")
	check(ist.size() == EventCatalog.count(), "the Istanbul career is the whole EventCatalog ladder")
	check(CityCatalog.default_city() == "istanbul", "Istanbul is the default city")
	for d: int in range(1, DistrictCatalog.count() + 1):
		var boss: String = DistrictCatalog.boss_id(d)
		check(ist.has(boss) and EventCatalog.is_boss(boss), "district %d boss %s is an Istanbul boss race" % [d, boss])
		check(DistrictCatalog.of_boss(boss) == d, "district %d: of_boss(%s) maps back" % [d, boss])
		if d <= DistrictCatalog.MAIN_DISTRICTS:
			continue
		for q: String in DistrictCatalog.qualifiers(d):
			check(ist.has(q) and not EventCatalog.is_boss(q), "district %d qualifier %s is an Istanbul race" % [d, q])
			check(DistrictCatalog.of_event(q) == d, "district %d: of_event(%s) maps back, got %d" % [d, q, DistrictCatalog.of_event(q)])
			check(EventCatalog.find(q).get("track", "") == EventCatalog.find(boss).get("track", ""), "district %d: qualifier %s races on the boss's track" % [d, q])
	for id: String in CityCatalog.event_ids("barcelona"):
		check(CityCatalog.city_of_event(id) == "barcelona" and DistrictCatalog.of_event(id) == 0, "%s belongs to Barcelona only" % id)
		var cfg: RaceConfig = EventCatalog.config_for(id)
		check(cfg != null and ResourceLoader.exists(cfg.track_scene), "%s builds a config on a real track" % id)


func _v8_save(owned: Array, every_star: bool) -> Dictionary:
	var career: Dictionary = {}
	for i: int in range(0, EventCatalog.index_of(GS.V8_LAST_EVENT) + 1):
		career[EventCatalog.id_at(i)] = {"best_time": 100.0, "best_position": 1, "stars": 3 if every_star else 2}
	return {"version": 8, "cash": 9100, "rep": 8800, "owned_cars": [CarCatalog.STARTER], "selected_car": CarCatalog.STARTER,
			"career": career, "stats": {"races": 200, "wins": 90, "cash_earned": 900000}, "xp": 40000,
			"owned_districts": owned, "districts_paid": owned, "boss_passes": [], "milestones_paid": ["district_all"], "milestone_grants": []}


func _load(data: Dictionary) -> Node:
	var f: FileAccess = FileAccess.open(PROFILE, FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()
	var gs: Node = GS.new()
	gs.save_path = PROFILE
	gs.profile = gs._sanitize(gs._load_from_disk())
	return gs


func test_v8_save_opens_on_istanbul_with_everything_kept() -> void:
	_begin()
	var gs: Node = _load(_v8_save([1, 2, 3, 4, 5, 6], true))
	check(int(gs.profile["version"]) == GS.CURRENT_VERSION and GS.CURRENT_VERSION == 9, "migrated to version 9")
	check(gs.get_selected_city() == "istanbul", "a save with no city opens on Istanbul")
	check((gs.profile["owned_districts"] as Array) == [1, 2, 3, 4, 5, 6], "six districts stay owned, 7-9 are not given away")
	check(int(gs.profile["cash"]) == 9100 and int(gs.profile["rep"]) == 8800 and int(gs.profile["xp"]) == 40000, "cash, reputation and XP unchanged")
	check((gs.profile["career"] as Dictionary).size() == EventCatalog.index_of(GS.V8_LAST_EVENT) + 1, "every career record kept")
	check((gs.profile["milestone_grants"] as Array).has("district_all"), "rule the city, reached under six districts, is kept")
	check((gs.profile["milestone_grants"] as Array).has("stars_all"), "every star of the version 8 catalog is kept")
	check(not DistrictCatalog.milestones_due(gs.profile).has("district_all"), "an already paid milestone is not paid twice")
	check(DistrictCatalog.milestones_due(gs.profile).has("stars_all"), "the unpaid one is still due")
	gs.free()
	var gs2: Node = _load(_v8_save([1, 2, 3], false))
	check((gs2.profile["milestone_grants"] as Array).is_empty(), "three districts and two-star records get no grant")
	check(gs2.get_selected_city() == "istanbul", "opens on Istanbul")
	gs2.free()
	_end()


## The economy band (test_economy: cost of every car and upgrade over a three-star career, 3.0-4.0 since directive #056) is an Istanbul figure.
## The in-development Barcelona pack would add its own rewards on top: reported here, not gated, until the owner sets its
## economy (docs: BLOCKERS.md, career bot q85 entry).
func test_economy_band_with_and_without_city_packs() -> void:
	var cost: float = 0.0
	var active_cost := 0.0
	# Keep the original 30-car pricing benchmark for returning owners.
	for car: Dictionary in CarCatalog.ALL_CARS:
		var prev := cost
		cost += float(car["price"])
		for part: String in GameState.UPGRADE_PARTS:
			for lvl: int in GameState.MAX_UPGRADE_LEVEL:
				cost += float(GameState.upgrade_cost(part, lvl))
		if CarCatalog.DEFAULT_CARS.has(car):
			active_cost += cost - prev
	var ist: float = 0.0
	for id: String in CityCatalog.raceable_event_ids("istanbul"):
		ist += pow(EventCatalog.reward_multiplier(id), GameState.CASH_MULT_POWER) * GameState.REWARD_CASH[0]
	var bcn: float = 0.0
	for id: String in CityCatalog.raceable_event_ids("barcelona"):
		bcn += pow(EventCatalog.reward_multiplier(id), GameState.CASH_MULT_POWER) * GameState.REWARD_CASH[0] * CityCatalog.cash_scale_of_event(id)
	metric("ratio_istanbul", snappedf(cost / ist, 0.01))
	metric("ratio_with_barcelona", snappedf(cost / (ist + bcn), 0.01))
	metric("barcelona_share_of_career_cash", snappedf(bcn / ist, 0.01))
	_begin()
	var locked := _play_out(func(_id: String) -> int: return 1, true)
	check(locked.is_empty() and GameState.total_stars() == 219 and GameState.profile["stats"]["races"] == 73, "one perfect Istanbul career, no grinding")
	var earned: int = GameState.get_cash() - GameState.STARTER_CASH
	metric("active_cost_ratio", snappedf(active_cost / earned, 0.001))
	check(active_cost <= earned and active_cost > 0.0, "a perfect career can fund the active collection without starting cash, replays, or purchases")
	for id: String in CarCatalog.available_ids():
		check(GameState.has_car(id) or CarCatalog.buy(id), "fund and unlock " + id)
		for part: String in GameState.UPGRADE_PARTS:
			for lvl: int in GameState.MAX_UPGRADE_LEVEL:
				check(GameState.upgrade(id, part), "full career upgrade %s/%s/%d" % [id, part, lvl])
	metric("cash_left_after_full_garage", GameState.get_cash())
	_end()
	check(cost / ist >= 3.0 and cost / ist <= 4.0, "Istanbul career stays in the 3.0-4.0 band, got %.2f" % (cost / ist))
	# Barcelona cash scale prototype (B32, owner approval pending): the pack may ease the shared garage economy, not
	# collapse it. Proposed floor 2.6 with both cities (the old 1.33 floor was 0.89 of the old 1.5 band).
	metric("barcelona_cash_scale", CityCatalog.cash_scale_of_event("bcn_eixample_sprint"))
	check(cost / (ist + bcn) >= 2.6, "Istanbul + Barcelona stays at or above 2.6, got %.2f" % (cost / (ist + bcn)))
	var prizes: int = GS.GOALS.reward("stars_35") + GS.GOALS.reward("stars_70")
	check(cost / (ist + bcn + prizes) >= 2.6, "both cities and the collection prizes keep the same floor")
