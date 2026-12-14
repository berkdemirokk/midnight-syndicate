extends "res://tests/test_case.gd"
## City contract (cities/city_catalog.gd, docs/design/CITY_CONTRACT.md): manifests load and validate, Istanbul is the
## default free city and keeps the legacy ladder, city events resolve through EventCatalog, unfinished cities are never
## sold or (in release) played, old saves keep everything and gain the default city, and a city sku survives restore.

const SAVE_PATH: String = "user://test_city_catalog.json"


func _open_temp() -> String:
	var old: String = GameState.save_path
	for p: String in [SAVE_PATH, SAVE_PATH + ".bak", SAVE_PATH + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	GameState.open_profile(SAVE_PATH)
	GameState.reset_profile()
	return old


func _close_temp(old: String) -> void:
	GameState.open_profile(old)
	CityCatalog.dev_override = false
	CityCatalog.release_rules = false
	for p: String in [SAVE_PATH, SAVE_PATH + ".bak", SAVE_PATH + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func test_manifests_load_and_validate() -> void:
	CityCatalog.reload()
	check(CityCatalog.load_errors().is_empty(), "manifest errors: %s" % ", ".join(CityCatalog.load_errors()))
	var ids: Array[String] = CityCatalog.ids()
	metric("cities", ids.size())
	for want: String in ["istanbul", "barcelona", "tokyo", "dubai", "paris", "monaco", "milano"]:
		check(ids.has(want), "city %s is registered" % want)
	check(ids[0] == "istanbul", "Istanbul is first in menu order, got %s" % ids[0])
	check(CityCatalog.default_city() == "istanbul", "Istanbul is the default city")
	for id: String in ids:
		check(CityCatalog.validate(CityCatalog.manifest(id)).is_empty(), "%s validates" % id)
		check(not CityCatalog.display_name(id).is_empty(), "%s has a display name" % id)
		check(not CityCatalog.country(id).is_empty(), "%s has a country" % id)
		check(not CityCatalog.asset_version(id).is_empty(), "%s has an asset version" % id)
	# Validation catches the usual mistakes.
	var bad: Dictionary = CityCatalog.manifest("barcelona").duplicate(true)
	(bad["events"] as Array)[0]["chapter"] = 1
	bad["availability"] = "sold_out"
	var problems: PackedStringArray = CityCatalog.validate(bad)
	check(problems.size() >= 2, "a bad manifest is rejected (%d problems)" % problems.size())


func test_istanbul_is_free_default_and_unchanged() -> void:
	check(CityCatalog.availability("istanbul") == CityCatalog.AVAILABLE, "Istanbul available")
	check(CityCatalog.is_free("istanbul") and CityCatalog.owns("istanbul"), "Istanbul free and owned")
	check(CityCatalog.is_playable("istanbul"), "Istanbul playable")
	check(not CityCatalog.is_purchasable("istanbul"), "Istanbul is never sold")
	var ev: Array[String] = CityCatalog.event_ids("istanbul")
	check(ev.size() == EventCatalog.count(), "Istanbul career = the EventCatalog ladder (%d / %d)" % [ev.size(), EventCatalog.count()])
	check(ev[0] == EventCatalog.id_at(0), "ladder order kept")
	for i: int in EventCatalog.count():
		check(CityCatalog.city_of_event(EventCatalog.id_at(i)) == "istanbul", "%s belongs to Istanbul" % EventCatalog.id_at(i))
	check(CityCatalog.playable_tracks("istanbul").size() == 8, "Istanbul lists its eight built tracks (four first-wave plus Yildirim, Dolapdere, Taksim, Nisantasi)")


func test_city_events_resolve_through_event_catalog() -> void:
	var ids: Array[String] = CityCatalog.event_ids("barcelona")
	check(ids.size() >= 12, "Barcelona has a career ladder (%d events)" % ids.size())
	for eid: String in ids:
		check(EventCatalog.index_of(eid) < 0, "%s is not in the Istanbul ladder" % eid)
		var ev: Dictionary = EventCatalog.find(eid)
		check(not ev.is_empty(), "EventCatalog.find(%s) falls back to the city" % eid)
		check(str(ev.get("city", "")) == "barcelona", "%s carries its city" % eid)
		check(str(ev.get("track", "")).begins_with("res://world/barcelona_"), "%s track scene is Barcelona's own: %s" % [eid, ev.get("track", "")])
		check(EventCatalog.chapter_of(eid) == 0 and DistrictCatalog.of_event(eid) == 0, "%s never maps to an Istanbul district" % eid)
		check(I18n.t(EventCatalog.name_key(eid)) != EventCatalog.name_key(eid), "%s has a name through I18n" % eid)
	var c: RaceConfig = EventCatalog.config_for(ids[0])
	check(c != null and c.event_id == ids[0], "a RaceConfig is built for a city event")
	check(c != null and c.track_scene == str(EventCatalog.find(ids[0])["track"]), "config uses the city track")
	# Barcelona strings carry Spanish and Catalan.
	var langs: Array = CityCatalog.languages("barcelona")
	check(langs.has("es") and langs.has("ca"), "Barcelona supports es and ca")
	var names: Dictionary = (CityCatalog.manifest("barcelona")["strings"] as Dictionary)["event.%s.name" % ids[0]]
	check(names.has("es") and names.has("ca") and names.has("tr") and names.has("en"), "event names in four languages")


func test_unfinished_cities_are_never_sold() -> void:
	check(CityCatalog.availability("barcelona") == CityCatalog.IN_DEVELOPMENT, "Barcelona is in development")
	check(not CityCatalog.is_purchasable("barcelona"), "Barcelona is not purchasable while unfinished")
	check(not IapCatalog.skus().has("city_barcelona"), "the store does not list the Barcelona pack")
	check(not Array(IapCatalog.store_ids()).has(IapCatalog.product_id("city_barcelona")), "StoreKit is not even asked for it")
	check(IapCatalog.skus().size() == 5, "the five existing products stay")
	check(IapCatalog.sku_of(IapCatalog.product_id("city_barcelona")) == "city_barcelona", "the sku is still recognised (restore)")
	check(CityCatalog.sku("barcelona") == "city_barcelona" and CityCatalog.proposed_price_usd("barcelona") == 4.99, "entitlement sku and proposed price")
	for id: String in ["tokyo", "dubai", "paris", "monaco", "milano"]:
		check(CityCatalog.availability(id) == CityCatalog.COMING_SOON, "%s is a teaser" % id)
		check(not CityCatalog.is_playable(id) and not CityCatalog.is_purchasable(id), "%s neither playable nor purchasable" % id)
		check(CityCatalog.playable_tracks(id).is_empty(), "%s shows no playable track" % id)
	# Release-build rule: an in-development city does not play without the debug flag.
	CityCatalog.dev_override = false
	check(CityCatalog.is_playable("barcelona") == OS.is_debug_build(), "in-development play follows the debug build flag")


func test_saves_keep_everything_and_gain_a_city() -> void:
	var old: String = _open_temp()
	# A save written before cities existed (no "city" key), with progress, cars, upgrades and a purchase.
	var legacy: Dictionary = GameState.default_profile()
	legacy.erase("city")
	legacy["cash"] = 123456
	legacy["rep"] = 4321
	legacy["owned_cars"] = [GameState.STARTER_CAR, "arden_havoc"]
	legacy["career"] = {"ortakoy_night": {"best_time": 61.5, "best_position": 1, "stars": 3, "best_score": 0.0, "car": GameState.STARTER_CAR}}
	legacy["iap"] = {"v": 1, "products": ["starter_pack"], "tx": ["t1"]}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(legacy))
	f.close()
	GameState.open_profile(SAVE_PATH)
	check(GameState.get_cash() == 123456 and GameState.get_rep() == 4321, "cash and rep kept")
	check(GameState.has_car("arden_havoc"), "owned car kept")
	check(GameState.event_stars("ortakoy_night") == 3, "career kept")
	check(GameState.iap_owns("starter_pack"), "purchase kept")
	check(GameState.get_selected_city() == "istanbul", "an old save opens on Istanbul")
	check(GameState.select_city("tokyo") == false and GameState.get_selected_city() == "istanbul", "a teaser city cannot be selected")
	# City pack purchase record survives a round trip, the duplicate guard holds.
	check(GameState.iap_record("city_barcelona", "tx_city_1"), "a city pack transaction is recorded")
	check(not GameState.iap_record("city_barcelona", "tx_city_1"), "the same transaction is not granted twice")
	check(not GameState.iap_record("city_unknown", "tx_x"), "an unknown sku is refused")
	GameState.open_profile(SAVE_PATH)
	check(GameState.iap_owns("city_barcelona") and CityCatalog.owns("barcelona"), "the city entitlement survives a reload")
	check(GameState.iap_owns("starter_pack"), "old purchases still there")
	_close_temp(old)


func test_city_ladder_unlocks() -> void:
	var old: String = _open_temp()
	CityCatalog.dev_override = true
	var raceable: Array[String] = CityCatalog.raceable_event_ids("barcelona")
	metric("barcelona_raceable_events", raceable.size())
	for eid: String in CityCatalog.event_ids("barcelona"):
		if not raceable.has(eid):
			check(not GameState.is_event_unlocked(eid), "%s: an event on an unbuilt track is locked" % eid)
	if raceable.size() >= 2:
		check(GameState.is_event_unlocked(raceable[0]), "first raceable Barcelona event open")
		check(not GameState.is_event_unlocked(raceable[1]), "second locked before a podium")
		GameState.record_result(raceable[0], 70.0, 2)
		check(GameState.is_event_unlocked(raceable[1]), "a podium opens the next one")
		check(GameState.get_level() >= 1 and GameState.event_stars(raceable[0]) == 2, "rewards and stars recorded for a city event")
		check(CityCatalog.progress("barcelona").x == 1, "city progress counts it")
	CityCatalog.dev_override = false
	if not OS.is_debug_build() and raceable.size() >= 1:
		check(not GameState.is_event_unlocked(raceable[0]), "release build: in-development city locked")
	# Istanbul ladder unaffected.
	check(GameState.is_event_unlocked(EventCatalog.id_at(0)), "Istanbul first event still open")
	_close_temp(old)


## Release builds list only finished cities (decision of 2026-12-14): a city in development or announced as coming
## soon is content the player cannot reach, so the release shows neither. Debug builds keep listing them.
func test_release_lists_only_finished_cities() -> void:
	CityCatalog.reload()
	CityCatalog.dev_override = false
	var debug_list: Array[String] = CityCatalog.listed_ids()
	check(debug_list.has("barcelona") and debug_list.has("tokyo"), "a debug build lists the unfinished cities: %s" % ", ".join(debug_list))
	CityCatalog.release_rules = true
	check(", ".join(CityCatalog.listed_ids()) == "istanbul", "a release build lists Istanbul only, got: %s" % ", ".join(CityCatalog.listed_ids()))
	check(CityCatalog.is_playable("istanbul") and not CityCatalog.is_playable("barcelona"), "release: Istanbul plays, Barcelona does not")
	check(CityCatalog.has_city("barcelona") and CityCatalog.has_city("tokyo"), "the unfinished cities stay in the catalog")
	CityCatalog.dev_override = true
	check(CityCatalog.listed_ids().has("barcelona"), "dev_override lists them again (capture harness)")
	CityCatalog.dev_override = false
	CityCatalog.release_rules = false
