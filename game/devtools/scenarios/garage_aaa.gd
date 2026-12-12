extends "res://devtools/capture_scenario.gd"
## AAA garage look-dev: Aurelion, Lumessa, Kagero in the real garage. Args after --: --mode=phone (2796x1290, run with
## --phone-profile) or --mode=desktop (1920x1080); --cars=a,b to limit. Shots: overview, front, side, rear34, closeup.
## Temporary save; the player's profile is never written.

const GARAGE: String = "res://ui/garage/garage.tscn"
const TEMP_SAVE: String = "user://capture_garage_aaa_save.json"
const CARS: Array[String] = ["bosfor_yildirim", "kestrel_vanta", "noctra_sable"]


func _arg(key: String, def: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with(key + "="):
			return a.trim_prefix(key + "=")
	return def


func run() -> void:
	var mode: String = _arg("--mode", "desktop")
	var cars: Array = _arg("--cars", ",".join(CARS)).split(",")
	var old_path: String = GameState.save_path
	var old_profile: Dictionary = GameState.profile.duplicate(true)
	GameState.open_profile(TEMP_SAVE)
	GameState.reset_profile()
	GameState.profile["cash"] = 900000
	for c: String in cars:
		GameState.buy_car(c, 0)
	GameState.select_car(cars[0])
	Settings.set_language("en")
	MSTheme.set_phone(mode == "phone")
	cap.set_size(2796 if mode == "phone" else 1920, 1290 if mode == "phone" else 1080)
	var g: Variant = await cap.load_scene(GARAGE)
	await cap.wait_seconds(1.5)
	g.get_hud().go_screen("garage", false)  # the root screen: the car with entry points, no side panel
	await cap.wait_seconds(0.8)
	for c: String in cars:
		g.show_car(c)
		for mi: MeshInstance3D in g.car.find_children("body", "MeshInstance3D", true, false):
			print("BODY ", c, " ", mi.get_path(), " surfaces=", mi.mesh.get_surface_count())
		g.go_view("overview")
		await cap.wait_seconds(1.8)
		g.orbit.touch()
		await cap.shot("%s_%s_overview" % [mode, c])
		var fr: Rect2 = g.get_hud().car_rect()
		for v: String in ["overview", "front", "side", "rear34"]:
			var r: Rect2 = g.car_screen_rect(v)
			print("FRAME %s %s %s car/free w=%.2f h=%.2f inside=%s" % [mode, c, v, r.size.x / fr.size.x, r.size.y / fr.size.y, str(fr.grow(2.0).encloses(r))])
		for view: String in ["front", "side", "rear34"]:
			g.go_view(view)
			await cap.wait_seconds(1.6)
			g.orbit.touch()
			await cap.shot("%s_%s_%s" % [mode, c, view])
		g.orbit.set_pose(-2.7, 6.0, 3.6)
		await cap.wait_seconds(0.8)
		g.orbit.touch()
		await cap.shot("%s_%s_closeup" % [mode, c])
	if _arg("--empty", "0") == "1":  # identity test: the garage with no car and no HUD must still read as its own place
		g._pivot.visible = false
		g.get_hud().visible = false
		g.go_view("overview")
		await cap.wait_seconds(1.8)
		await cap.shot("%s_empty_overview" % mode)
		# the same room from a normal eye height (about 1.4 m): the floor must not fill two thirds of the frame
		var op: Dictionary = GarageOrbit.PRESETS["overview"]
		g.orbit.set_pose(float(op["yaw"]), 4.0, 9.5)
		await cap.wait_seconds(1.2)
		g.orbit.touch()
		print("EYE camera y=%.2f" % g.get_camera().global_position.y)
		await cap.shot("%s_empty_eye" % mode)
	MSTheme.set_phone(false)
	GameState.save_path = old_path
	GameState.profile = old_profile
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(TEMP_SAVE + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_SAVE + suffix))
