extends "res://devtools/capture_scenario.gd"
## Quality gate frames A and C: the garage and the main menu with one car (--car=<catalog id>, default kestrel_apex),
## on a temporary save. Frame B (the same car racing in Ortakoy) is `ortakoy_benchmark --car=<id>`.

const GARAGE: String = "res://ui/garage/garage.tscn"
const MENU: String = "res://ui/menus/main_menu.tscn"
const TEMP_SAVE: String = "user://capture_gate_save.json"


func run() -> void:
	var id: String = "kestrel_apex"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--car="):
			id = a.trim_prefix("--car=")
	var old_path: String = GameState.save_path
	var old_profile: Dictionary = GameState.profile.duplicate(true)
	GameState.open_profile(TEMP_SAVE)
	GameState.reset_profile()
	GameState.add_cash(CarCatalog.price(id))
	GameState.buy_car(id, CarCatalog.price(id))
	GameState.select_car(id)
	Settings.language = "en"
	cap.set_size(1920, 1080)
	var g: Variant = await cap.load_scene(GARAGE)
	await cap.wait_frames(40)
	g.orbit.touch()
	await cap.shot("garage_%s" % id)
	g.go_view("rear34")
	await cap.wait_seconds(1.3)
	g.orbit.touch()
	await cap.shot("garage_rear_%s" % id)
	await cap.load_scene(MENU)
	await cap.wait_seconds(3.2)
	await cap.shot("menu_%s" % id)
	GameState.save_path = old_path
	GameState.profile = old_profile
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(TEMP_SAVE + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_SAVE + suffix))
