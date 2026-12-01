extends "res://tests/test_case.gd"
## Boss rival names are localized keys, and the player's driver name is the profile's.


func test_boss_rival_keys_are_localized() -> void:
	for id: String in ["overpass_duel", "bogaz_duel", "maslak_duel", "istanbul_championship"]:
		var key: String = EventCatalog.config_for(id).boss_rival_key
		check(not key.is_empty(), "boss race has a rival name: " + id)
		check(I18n.t(key) != key and not I18n.t(key).is_empty(), "boss rival name exists: " + key)


func test_driver_name_defaults_to_nova_rike() -> void:
	check(GameState.DEFAULT_DRIVER_NAME == "Nova Rike", "the default driver name is Nova Rike")
	check(GameState.clean_driver_name("") == "Nova Rike", "an empty name cleans to the default")
	check(GameState.clean_driver_name(12) == "Nova Rike", "a non-string name cleans to the default")
