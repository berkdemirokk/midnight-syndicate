extends "res://devtools/capture_scenario.gd"
## Garage overview and main menu on the screen shapes the phone layout meets: iPhone SE 16:9 (1334x750), the iPhone
## 19.5:9 (2796x1290, reference) and an iPad 4:3 (2732x2048), plus desktop 16:9, in Turkish (--lang=en for English).
## Temporary save. Look at the frames for UI over the car, clipping and empty panels.

const GARAGE: String = "res://ui/garage/garage.tscn"
const MENU: String = "res://ui/menus/main_menu.tscn"
const TEMP_SAVE: String = "user://capture_ui_garage_sweep_save.json"
const CAR: String = "bosfor_yildirim"
var SIZES: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(1334, 750), Vector2i(2796, 1290), Vector2i(2732, 2048)]  ## --sizes=WxH,WxH overrides; --views adds front/side/rear34


func run() -> void:
	var lang: String = "tr"
	var views: bool = OS.get_cmdline_user_args().has("--views")
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--lang="):
			lang = a.trim_prefix("--lang=")
		elif a.begins_with("--sizes="):
			SIZES.clear()
			for w: String in a.trim_prefix("--sizes=").split(","):
				SIZES.append(Vector2i(int(w.get_slice("x", 0)), int(w.get_slice("x", 1))))
	var old_path: String = GameState.save_path
	var old_profile: Dictionary = GameState.profile.duplicate(true)
	GameState.open_profile(TEMP_SAVE)
	GameState.reset_profile()
	GameState.profile["cash"] = 900000
	GameState.profile["rep"] = 1200
	GameState.buy_car(CAR, 0)
	GameState.select_car(CAR)
	Settings.set_language(lang)
	for sz: Vector2i in SIZES:
		var tag: String = "%dx%d_%s" % [sz.x, sz.y, lang]
		MSTheme.set_phone(sz.x != 1920)
		cap.set_size(sz.x, sz.y)
		var g: Variant = await cap.load_scene(GARAGE)
		await cap.wait_seconds(1.5)
		g.show_car(CAR)
		await cap.wait_seconds(1.5)
		g.go_view("overview")
		await cap.wait_seconds(1.6)
		g.orbit.touch()
		await cap.shot("garage_" + tag)
		if views:
			for v: String in ["front", "side", "rear34"]:
				g.go_view(v)
				await cap.wait_seconds(1.6)
				g.orbit.touch()
				await cap.shot("garage_%s_%s" % [v, tag])
		await cap.load_scene(MENU)
		await cap.wait_seconds(3.2)
		await cap.shot("menu_" + tag)
	MSTheme.set_phone(false)
	cap.set_size(1920, 1080)
	Settings.set_language("en")
	GameState.save_path = old_path
	GameState.profile = old_profile
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(TEMP_SAVE + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_SAVE + suffix))
