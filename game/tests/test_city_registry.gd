extends "res://tests/test_case.gd"
## City registry: the Istanbul manifest lists every track the Istanbul career races on (eight, Yildirim, Dolapdere,
## Taksim and Nisantasi included), Barcelona stays unsellable while it is in development, both cities show a real
## capture as their preview, every raceable event finds a thumbnail of its own track, and version 8 and version 9 save
## fixtures (tests/fixtures) load with their cars, entitlements and city choice unchanged.

const FIXTURE_V8: String = "res://tests/fixtures/save_v8_registry.json"
const FIXTURE_V9: String = "res://tests/fixtures/save_v9_registry.json"
const TEMP: String = "user://test_city_registry_profile.json"


func _wipe() -> void:
	for p: String in [TEMP, TEMP + ".bak", TEMP + ".tmp", TEMP + ".bak.tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


## Opens a fixture copy in the GameState autoload (CityCatalog.owns reads it). Returns the fixture as parsed JSON.
func _open_fixture(res_path: String) -> Dictionary:
	_wipe()
	var text: String = FileAccess.get_file_as_string(res_path)
	var f: FileAccess = FileAccess.open(TEMP, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	GameState.open_profile(TEMP)
	return JSON.parse_string(text)


func test_istanbul_manifest_lists_every_career_track() -> void:
	CityCatalog.reload()
	check(CityCatalog.load_errors().is_empty(), "manifests load without errors: %s" % str(CityCatalog.load_errors()))
	var ids: Array = []
	var scenes: Array = []
	for t: Dictionary in CityCatalog.playable_tracks("istanbul"):
		ids.append(str(t["id"]))
		scenes.append(str(t["scene"]))
	for id: String in ["neon_wharf", "bogaz", "maslak", "galata", "yildirim", "dolapdere", "taksim", "nisantasi"]:
		check(ids.has(id), "Istanbul lists track " + id)
	check(ids.size() == 8, "eight playable Istanbul tracks, got %d" % ids.size())
	for i: int in EventCatalog.count():
		var eid: String = EventCatalog.id_at(i)
		var scene: String = str(EventCatalog.find(eid).get("track", RaceConfig.new().track_scene))  # no "track" = the wharf default
		check(scenes.has(scene), "%s races on a listed Istanbul track (%s)" % [eid, scene])


func test_barcelona_not_for_sale_while_in_development() -> void:
	CityCatalog.reload()
	check(CityCatalog.availability("barcelona") == CityCatalog.IN_DEVELOPMENT, "Barcelona manifest is in_development")
	check(not CityCatalog.is_purchasable("barcelona"), "not purchasable")
	check(not CityCatalog.sellable_skus().has("city_barcelona"), "its sku is not sellable")
	check(not IapCatalog.skus().has("city_barcelona"), "the store does not offer it")


func test_city_previews_are_real_captures() -> void:
	CityCatalog.reload()
	for id: String in ["istanbul", "barcelona"]:
		var p: String = CityCatalog.preview_path(id)
		check(p != "" and ResourceLoader.exists(p), "%s has a preview image (%s)" % [id, p])
		check(CityCatalog.preview_is_capture(id), "%s preview is marked as a capture" % id)
	for id: String in ["tokyo", "dubai", "paris", "monaco", "milano"]:
		check(not CityCatalog.preview_is_capture(id), "teaser %s claims no gameplay capture" % id)


func test_every_raceable_event_has_its_own_track_thumbnail() -> void:
	CityCatalog.reload()
	for city: String in ["istanbul", "barcelona"]:
		for eid: String in CityCatalog.raceable_event_ids(city):
			var ev: Dictionary = EventCatalog.find(eid)
			var p: String = EventSelect.thumb_path(eid)
			var scene: String = str(ev.get("track", RaceConfig.new().track_scene))
			var key: String = str(ev.get("track_id", scene.get_file().get_basename().trim_prefix("istanbul_")))
			if key == "city_01":
				key = "city"
			check(p != "" and p.get_file().begins_with(key + "_"), "%s thumbnail %s shows its track %s" % [eid, p, key])


func test_v8_and_v9_saves_keep_cars_entitlements_and_city() -> void:
	var old: String = GameState.save_path
	CityCatalog.dev_override = false
	CityCatalog.reload()
	var v8: Dictionary = _open_fixture(FIXTURE_V8)
	check(int(GameState.profile["version"]) == GameState.CURRENT_VERSION, "v8 fixture migrates to the current version")
	for car: Variant in v8["owned_cars"]:
		check(GameState.has_car(str(car)), "v8 keeps car " + str(car))
	check(GameState.get_selected_car() == str(v8["selected_car"]), "v8 keeps the selected car")
	check(GameState.get_cash() == int(v8["cash"]) and GameState.get_rep() == int(v8["rep"]), "v8 cash and reputation unchanged")
	for sku: String in ["starter_pack", "vip_collection"]:
		check(GameState.iap_owns(sku), "v8 keeps entitlement " + sku)
	check(not GameState.iap_owns("city_barcelona"), "v8 gains no city pack")
	check(GameState.get_selected_city() == "istanbul", "v8 opens on Istanbul")
	check(CityCatalog.owns("istanbul") and CityCatalog.is_playable("istanbul"), "Istanbul unlocked for v8")
	check(not CityCatalog.owns("barcelona"), "v8 does not own Barcelona")

	var v9: Dictionary = _open_fixture(FIXTURE_V9)
	check(int(GameState.profile["version"]) == GameState.CURRENT_VERSION, "v9 fixture stays on the current version")
	for car: Variant in v9["owned_cars"]:
		check(GameState.has_car(str(car)), "v9 keeps car " + str(car))
	check(GameState.get_selected_car() == str(v9["selected_car"]), "v9 keeps the selected car")
	check(GameState.get_cash() == int(v9["cash"]), "v9 cash unchanged")
	check(GameState.iap_owns("city_barcelona"), "v9 keeps the Barcelona entitlement")
	check(((GameState.profile["iap"] as Dictionary)["tx"] as Array).has("tx_v9_city"), "v9 keeps its transaction id")
	check(CityCatalog.owns("barcelona"), "the entitlement owns Barcelona")
	check(not CityCatalog.is_purchasable("barcelona"), "an owned, in-development city is not sold")
	check(GameState.get_selected_city() == "barcelona", "the saved city choice is kept")
	# The release-build rule: in development stays playable only where dev_unlocked() (debug builds, tests).
	check(CityCatalog.is_playable("barcelona") == CityCatalog.dev_unlocked(), "Barcelona playability follows the dev rule only")
	check(not FileAccess.file_exists(TEMP + ".bak"), "loading wrote nothing")
	GameState.open_profile(old)
	_wipe()
