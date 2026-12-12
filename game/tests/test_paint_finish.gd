extends "res://tests/test_case.gd"
## The paint finish is an optional save field: absent means gloss (the car's own paint), so older saves load unchanged.

const PROFILE: String = "user://test_paint_finish_profile.json"


func test_finish_default_and_roundtrip() -> void:
	var saved: String = GameState.save_path
	GameState.open_profile(PROFILE)
	GameState.reset_profile()
	var car: String = GameState.get_selected_car()
	check(GameState.get_paint_finish(car) == "gloss", "a fresh profile is gloss")
	check(not GameState.get_setup(car).has("paint_finish"), "gloss writes no extra field")
	check(GameState.set_paint_finish(car, "matte") and GameState.get_paint_finish(car) == "matte", "matte is stored")
	check(not GameState.set_paint_finish(car, "chrome"), "an unknown finish is refused")
	var setup: Dictionary = GameState.get_setup(car)
	check(GameState._sanitize_setup(setup, car).get("paint_finish") == "matte", "the field survives a load (sanitize)")
	check(GameState._sanitize_setup({"paint_color": "#ff0000"}, car).get("paint_finish") == null, "an old save without it loads as gloss")
	check(GameState._sanitize_setup({"paint_finish": "bogus"}, car).get("paint_finish") == null, "junk falls back to gloss")
	check(GameState.set_paint_finish(car, "gloss") and not GameState.get_setup(car).has("paint_finish"), "back to gloss drops the field")
	GameState.open_profile(saved)
