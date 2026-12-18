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


func test_standard_finish_restores_flake_map() -> void:
	var model := Node3D.new()
	var panel := MeshInstance3D.new()
	panel.mesh = BoxMesh.new()
	model.add_child(panel)
	var paint := StandardMaterial3D.new()
	paint.resource_name = "M_Paint"
	var flakes := GradientTexture1D.new()
	paint.roughness_texture = flakes
	paint.roughness = 0.31
	panel.set_surface_override_material(0, paint)
	for finish: String in ["matte", "metallic"]:
		CarMaterials.set_finish(model, finish)
		check(paint.roughness_texture == null, finish + " uses uniform roughness")
		check(is_equal_approx(paint.roughness, CarMaterials.FINISH_PARAMS[finish]["roughness"]), finish + " applies its roughness")
	CarMaterials.set_finish(model, "gloss")
	check(paint.roughness_texture == flakes, "gloss restores the original flake map after successive finishes")
	check(is_equal_approx(paint.roughness, 0.31), "gloss restores the original roughness")
	model.free()
