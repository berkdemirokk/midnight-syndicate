extends "res://devtools/capture_scenario.gd"
## Garage proof: desktop default view and the four camera presets, a long-car and a short-car frame, the iPhone landscape
## layout, and a PerfProbe run (draw calls, primitives) on the default view. Temporary save. Pass --preset=low for the cheap path.

const GARAGE: String = "res://ui/garage/garage.tscn"
const TEMP_SAVE: String = "user://capture_garage_premium_save.json"
const CAR: String = "bosfor_yildirim"
const PHONE: Vector2i = Vector2i(2796, 1290)
const PROBE_FRAMES: int = 90


func run() -> void:
	var old_path: String = GameState.save_path
	var old_profile: Dictionary = GameState.profile.duplicate(true)
	GameState.open_profile(TEMP_SAVE)
	GameState.reset_profile()
	GameState.profile["cash"] = 900000
	GameState.profile["rep"] = 100000
	GameState.buy_car(CAR, 0)
	GameState.select_car(CAR)
	Settings.set_language("en")
	cap.set_size(1920, 1080)
	var g: Variant = await cap.load_scene(GARAGE)
	await cap.wait_seconds(1.5)
	g.show_car(CAR)
	await cap.wait_seconds(1.5)
	g.orbit.touch()
	await cap.shot("desktop_overview")
	await cap.measure("desktop_overview_perf", PROBE_FRAMES)
	for view: String in ["front", "side", "rear34"]:
		g.go_view(view)
		await cap.wait_seconds(1.6)
		g.orbit.touch()
		await cap.shot("desktop_" + view)
	g.go_view("overview")
	var ids: Array[String] = CarCatalog.available_ids()
	var other: String = ids[0] if ids[0] != CAR else ids[1]
	g.show_car(other)
	await cap.wait_seconds(1.6)
	g.orbit.touch()
	await cap.shot("desktop_other_car")
	MSTheme.set_phone(true)
	cap.set_size(PHONE.x, PHONE.y)
	g = await cap.load_scene(GARAGE)
	await cap.wait_seconds(1.5)
	g.show_car(CAR)
	await cap.wait_seconds(1.5)
	await cap.shot("phone_overview")
	MSTheme.set_phone(false)
	cap.set_size(1920, 1080)
	GameState.save_path = old_path
	GameState.profile = old_profile
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(TEMP_SAVE + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_SAVE + suffix))
