extends "res://devtools/capture_scenario.gd"
## Wave 6 garage frames: the lira wallet, "Sahip" on an owned car next to the selected one ("Seçili"), the settings gear and
## the settings overlay it opens, on iPhone 19.5:9 (2796x1290), iPhone 16:9 (1334x750), iPad 4:3 (2732x2048) and desktop,
## in Turkish. A second car is owned (Kumo D) while the starter stays selected. Temporary save. --nosettings skips the\n## settings overlay shots (a build without the gear).

const GARAGE: String = "res://ui/garage/garage.tscn"
const TEMP_SAVE: String = "user://capture_ui_garage_w6_save.json"
const OWNED: String = "atmaca_modified"
const SIZES: Array[Vector2i] = [Vector2i(2796, 1290), Vector2i(1334, 750), Vector2i(2732, 2048), Vector2i(1920, 1080)]


func run() -> void:
	var old_path: String = GameState.save_path
	var old_profile: Dictionary = GameState.profile.duplicate(true)
	GameState.open_profile(TEMP_SAVE)
	GameState.reset_profile()
	GameState.profile["cash"] = 500000
	GameState.profile["rep"] = 1200
	GameState.buy_car(OWNED, 0)
	Settings.set_language("tr")
	for sz: Vector2i in SIZES:
		var tag: String = "%dx%d_tr" % [sz.x, sz.y]
		MSTheme.set_phone(sz.x != 1920)
		cap.set_size(sz.x, sz.y)
		var g: Variant = await cap.load_scene(GARAGE)
		await cap.wait_seconds(1.5)
		g.go_view("overview")
		await cap.wait_seconds(1.6)
		g.orbit.touch()
		await cap.shot("garage_" + tag)
		if (sz.x == 2796 or sz.x == 1920) and not "--nosettings" in OS.get_cmdline_user_args():  # --nosettings: the before build has no gear
			g.get_hud().call("_open_settings")
			await cap.wait_seconds(0.8)
			await cap.shot("settings_" + tag)
	MSTheme.set_phone(false)
	cap.set_size(1920, 1080)
	Settings.set_language("en")
	GameState.save_path = old_path
	GameState.profile = old_profile
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(TEMP_SAVE + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_SAVE + suffix))
