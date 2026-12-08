extends "res://devtools/capture_scenario.gd"
## Hero cars up close in the phone garage (lane B, 2026-12-08: panel gaps, tyre sidewalls, brakes, interior through the
## glass, lamp lenses). One launch, every car of --cars=a,b (default the six hero cars), at the iPhone landscape size:
## the fitted overview, then three poses at the closest pinch distance the player can reach (orbit.min_dist).
## Run with -- --phone-profile so the detail profile is the one the phone gets. Temporary save.
## Shots: <car>_overview, <car>_front34, <car>_rear34, <car>_wheel.

const GARAGE: String = "res://ui/garage/garage.tscn"
const TEMP_SAVE: String = "user://capture_hero_closeup_save.json"
const PHONE: Vector2i = Vector2i(2796, 1290)
const HERO: PackedStringArray = ["kestrel_strike", "kestrel_vanta", "noctra_sable", "bosfor_sahil", "kestrel_gtr", "atmaca_modified"]
## yaw (rad, orbit convention: pi = front), pitch (deg)
const POSES: Dictionary = {"front34": Vector2(-2.45, 6.0), "rear34": Vector2(0.6, 7.0), "wheel": Vector2(-1.75, 1.0)}


func _cars() -> PackedStringArray:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--cars="):
			return a.trim_prefix("--cars=").split(",", false)
	return HERO


func run() -> void:
	var cars: PackedStringArray = _cars()
	var old_path: String = GameState.save_path
	var old_profile: Dictionary = GameState.profile.duplicate(true)
	GameState.open_profile(TEMP_SAVE)
	GameState.reset_profile()
	GameState.profile["cash"] = 9000000
	for id: String in cars:
		GameState.buy_car(id, 0)
	GameState.select_car(cars[0])
	Settings.set_language("en")
	MSTheme.set_phone(true)
	cap.set_size(PHONE.x, PHONE.y)
	var g: Variant = await cap.load_scene(GARAGE)
	await cap.wait_seconds(1.5)
	for id: String in cars:
		g.show_car(id)
		g.go_view("overview")
		await cap.wait_seconds(1.8)
		g.orbit.touch()
		await cap.shot(id + "_overview")
		for pose: String in POSES:
			var yp: Vector2 = POSES[pose]
			g.orbit.set_pose(yp.x, yp.y, g.orbit.min_dist)
			await cap.wait_seconds(0.6)
			g.orbit.touch()
			await cap.shot(id + "_" + pose)
	MSTheme.set_phone(false)
	cap.set_size(1920, 1080)
	GameState.save_path = old_path
	GameState.profile = old_profile
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(TEMP_SAVE + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_SAVE + suffix))
