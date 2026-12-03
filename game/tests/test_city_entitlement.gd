extends "res://tests/test_case.gd"
## City packs and the world city screen (ui/menus/city_select.gd): an unfinished city is never sold or priced, the
## mock store grants a city pack only once it is "available", a restored city purchase unlocks the city, and the city
## screen shows honest states (FREE / IN DEVELOPMENT / COMING SOON), no fake gameplay preview (a capture or a label), the right buttons, and
## starts a Barcelona race through the loading screen. Teasers have no button.

const SAVE_PATH: String = "user://test_city_entitlement.json"

var _nav_calls: Array = []


func _record_nav(path: String, params: Dictionary) -> void:
	_nav_calls.append([path, params])


func _open_temp() -> String:
	var old: String = GameState.save_path
	for p: String in [SAVE_PATH, SAVE_PATH + ".bak", SAVE_PATH + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	GameState.open_profile(SAVE_PATH)
	GameState.reset_profile()
	return old


func _close_temp(old: String) -> void:
	CityCatalog.dev_override = false
	CityCatalog.reload()
	GameState.open_profile(old)
	for p: String in [SAVE_PATH, SAVE_PATH + ".bak", SAVE_PATH + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _screen() -> CitySelect:
	var s: CitySelect = (load(CitySelect.SCENE) as PackedScene).instantiate() as CitySelect
	s.nav = _record_nav
	add(s)
	return s


func test_city_pack_gating_and_restore() -> void:
	var old: String = _open_temp()
	CityCatalog.reload()
	# Unfinished: not offered, not purchasable.
	check(not IapCatalog.skus().has("city_barcelona"), "unfinished Barcelona is not offered")
	check(not CityCatalog.is_purchasable("barcelona"), "unfinished Barcelona is not purchasable")
	# Simulate the day Barcelona ships (availability flipped in memory only): offered, purchasable, then owned.
	var m: Dictionary = CityCatalog.manifest("barcelona")
	m["availability"] = CityCatalog.AVAILABLE
	CityCatalog.dev_override = false
	check(IapCatalog.skus().has("city_barcelona"), "a finished city pack is offered")
	check(Array(IapCatalog.store_ids()).has(IapCatalog.product_id("city_barcelona")), "StoreKit is asked for it")
	check(CityCatalog.is_purchasable("barcelona"), "purchasable when finished and not owned")
	check(not CityCatalog.is_playable("barcelona"), "not playable before the purchase")
	# A restore event (the store's own transaction) grants it; a repeat does not grant twice.
	check(GameState.iap_record("city_barcelona", "restore_tx_1"), "restore grants the city pack")
	check(CityCatalog.owns("barcelona") and CityCatalog.is_playable("barcelona"), "owned and playable after restore")
	check(not CityCatalog.is_purchasable("barcelona"), "an owned city is not sold again")
	check(not GameState.iap_record("city_barcelona", "restore_tx_1"), "duplicate transaction ignored")
	check(IapCatalog.def_of("city_barcelona").get("cars", null) == [], "a city pack carries no cars, no cash")
	# A city pack event without a transaction id is refused by the service (StoreKit always sends one).
	GameState.reset_profile()
	check(not IAPService._grant("city_barcelona", ""), "a city pack without a transaction id is refused")
	check(not CityCatalog.owns("barcelona"), "and not owned")
	CityCatalog.reload()  # back to the manifest on disk (in development)
	check(CityCatalog.availability("barcelona") == CityCatalog.IN_DEVELOPMENT, "manifest on disk unchanged")
	_close_temp(old)


func test_city_screen_shows_honest_states() -> void:
	var old: String = _open_temp()
	CityCatalog.reload()
	var s: CitySelect = await _screen()
	await frames(2)
	check(s.selected == "istanbul", "opens on Istanbul for a fresh profile, got %s" % s.selected)
	var row: Node = s.find_child("Cities", true, false)
	check(row != null and row.get_child_count() == CityCatalog.listed_ids().size(), "one card per listed city")
	check(CitySelect.badge_for("istanbul") == I18n.t("city.free"), "Istanbul FREE")
	check(CitySelect.badge_for("barcelona") == I18n.t("city.in_dev"), "Barcelona IN DEVELOPMENT")
	for id: String in ["tokyo", "dubai", "paris", "monaco", "milano"]:
		check(CitySelect.badge_for(id) == I18n.t("city.coming_soon"), "%s COMING SOON" % id)
	# Istanbul shows its capture-harness frame unlabelled; a city without a capture is labelled, never shown as gameplay.
	var note: Label = s.find_child("PreviewNote", true, false) as Label
	check(note != null and note.text == ("" if CityCatalog.preview_is_capture("istanbul") else I18n.t("city.no_preview")), "Istanbul preview label honest")
	# Teaser: no capture label, no action button, no track listed as ready.
	s.select("tokyo")
	check(note != null and note.text == I18n.t("city.no_preview"), "no fake gameplay preview for a teaser")
	var action: Button = s.find_child("Action", true, false) as Button
	check(action != null and not action.visible, "a teaser city has no button")
	# Istanbul ENTER opens the existing career screen.
	s.select("istanbul")
	_nav_calls.clear()
	action.pressed.emit()
	check(_nav_calls.size() == 1 and str(_nav_calls[0][0]) == CitySelect.EVENT_SELECT_SCENE, "Istanbul ENTER opens the career screen")
	await cleanup([s])
	_close_temp(old)


func test_city_screen_starts_a_barcelona_race() -> void:
	var old: String = _open_temp()
	CityCatalog.reload()
	CityCatalog.dev_override = true
	var s: CitySelect = await _screen()
	await frames(2)
	s.select("barcelona")
	await frames(2)
	check(GameState.get_selected_city() == "barcelona", "a playable city is remembered")
	var events: Node = s.find_child("Events", true, false)
	check(events != null and events.get_child_count() >= 5, "Barcelona event list shown (%d rows)" % (events.get_child_count() if events else 0))
	var first: String = CityCatalog.raceable_event_ids("barcelona")[0]
	var btn: Button = s.find_child("Event_" + first, true, false) as Button
	check(btn != null and not btn.disabled, "first Eixample event can be started")
	_nav_calls.clear()
	if btn != null:
		btn.pressed.emit()
	check(_nav_calls.size() == 1 and str(_nav_calls[0][0]) == LoadingScreen.SCENE, "race goes through the loading screen")
	if _nav_calls.size() == 1:
		var next: Dictionary = (_nav_calls[0][1] as Dictionary)
		var cfg: Variant = (next.get("next", {}) as Dictionary).get(RaceScene.CONFIG_PARAM) if next.has("next") else null
		metric("loading_params_keys", str(next.keys()))
		check(cfg == null or (cfg as RaceConfig).event_id == first, "config carries the Barcelona event")
	var locked: String = CityCatalog.event_ids("barcelona")[CityCatalog.event_ids("barcelona").size() - 1]
	var lb: Button = s.find_child("Event_" + locked, true, false) as Button
	check(lb == null or lb.disabled, "an event on an unbuilt track cannot be started")
	check(not s.start_event(locked), "start_event refuses a locked event")
	await cleanup([s])
	_close_temp(old)
