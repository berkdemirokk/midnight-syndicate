extends "res://devtools/capture_scenario.gd"
## Garage and main menu polish proof (round 4): garage overview, front and rear 3/4 at 16:9 (1920x1080) and the iPhone
## 19.5:9 landscape (2796x1290, phone layout), then the main menu at both sizes. Temporary save. Pass --preset=low|high.

const GARAGE: String = "res://ui/garage/garage.tscn"
const MENU: String = "res://ui/menus/main_menu.tscn"
const TEMP_SAVE: String = "user://capture_showroom_r4_save.json"
const CAR: String = "bosfor_yildirim"
const SIZES: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(2796, 1290)]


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
	for sz: Vector2i in SIZES:
		var tag: String = "16x9" if sz.x == 1920 else "19x9"
		MSTheme.set_phone(sz.x != 1920)
		cap.set_size(sz.x, sz.y)
		var g: Variant = await cap.load_scene(GARAGE)
		await cap.wait_seconds(1.5)
		g.show_car(CAR)
		await cap.wait_seconds(1.5)
		for view: String in ["overview", "front", "rear34"]:
			g.go_view(view)
			await cap.wait_seconds(1.6)
			g.orbit.touch()
			await cap.shot("garage_%s_%s" % [view, tag])
		await cap.load_scene(MENU)
		await cap.wait_seconds(3.2)
		await cap.shot("menu_%s" % tag)
	MSTheme.set_phone(false)
	cap.set_size(1920, 1080)
	GameState.save_path = old_path
	GameState.profile = old_profile
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(TEMP_SAVE + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_SAVE + suffix))
