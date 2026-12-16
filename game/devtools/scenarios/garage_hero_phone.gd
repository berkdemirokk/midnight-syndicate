extends "res://devtools/capture_scenario.gd"
## Phase 6 hero car in the garage on the phone: one car (--car=<id>, default noctra_sable) at the iPhone landscape
## size, overview and the three camera presets, in the default paint. Run with -- --phone-profile so
## the detail profile is the one the phone gets. Temporary save.

const GARAGE: String = "res://ui/garage/garage.tscn"
const TEMP_SAVE: String = "user://capture_garage_hero_phone_save.json"
const PHONE: Vector2i = Vector2i(2796, 1290)


func _car() -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--car="):
			return a.trim_prefix("--car=")
	return "noctra_sable"


func run() -> void:
	var car: String = _car()
	if not CarCatalog.is_available(car):
		cap.fail("Unknown garage car " + car)
		return
	var old_path: String = GameState.save_path
	var old_profile: Dictionary = GameState.profile.duplicate(true)
	GameState.open_profile(TEMP_SAVE)
	GameState.reset_profile()
	GameState.profile["cash"] = 900000
	GameState.buy_car(car, 0)
	GameState.select_car(car)
	Settings.set_language("en")
	MSTheme.set_phone(true)
	cap.set_size(PHONE.x, PHONE.y)
	var g: Variant = await cap.load_scene(GARAGE)
	await cap.wait_seconds(1.5)
	g.show_car(car)
	await cap.wait_seconds(1.5)
	g.orbit.touch()
	await cap.shot("phone_overview")
	for view: String in ["front", "side", "rear34"]:
		g.go_view(view)
		await cap.wait_seconds(1.6)
		g.orbit.touch()
		await cap.shot("phone_" + view)
	g.get_hud().go_screen("inspect")
	g.go_view("overview")
	await cap.wait_seconds(1.6)
	await cap.shot("phone_inspect")
	for view: String in ["rear", "top"]:
		g.go_view(view)
		await cap.wait_seconds(1.6)
		g.orbit.touch()
		await cap.shot("phone_inspect_" + view)
	g.go_view("overview")
	cap.set_size(1920, 1080)
	await cap.wait_seconds(1.6)
	await cap.shot("compact_inspect")
	MSTheme.set_phone(false)
	cap.set_size(1920, 1080)
	GameState.save_path = old_path
	GameState.profile = old_profile
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(TEMP_SAVE + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_SAVE + suffix))
