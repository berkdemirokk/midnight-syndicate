extends "res://devtools/capture_scenario.gd"
## Wave 5 garage frames: the gallery showroom at 16:9 desktop, iPhone 19.5:9 and iPad 4:3, Turkish, plus a red-paint frame
## and a PerfProbe run (draw calls, primitives) on the default view. Temporary save. --preset=low for the cheap path,
## --only=WxH for one size.

const GARAGE: String = "res://ui/garage/garage.tscn"
const TEMP_SAVE: String = "user://capture_garage_w5_save.json"
const CAR: String = "bosfor_yildirim"
const SIZES: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(2796, 1290), Vector2i(2732, 2048)]
const PROBE_FRAMES: int = 90


func run() -> void:
	var only: String = ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=")
	var old_path: String = GameState.save_path
	var old_profile: Dictionary = GameState.profile.duplicate(true)
	GameState.open_profile(TEMP_SAVE)
	GameState.reset_profile()
	GameState.profile["cash"] = 900000
	GameState.profile["rep"] = 1200
	GameState.buy_car(CAR, 0)
	GameState.select_car(CAR)
	Settings.set_language("tr")
	for sz: Vector2i in SIZES:
		var tag: String = "%dx%d" % [sz.x, sz.y]
		if only != "" and only != tag:
			continue
		MSTheme.set_phone(sz.x != 1920)
		cap.set_size(sz.x, sz.y)
		var g: Variant = await cap.load_scene(GARAGE)
		await cap.wait_seconds(1.5)
		g.show_car(CAR)
		await cap.wait_seconds(1.5)
		g.go_view("overview")
		await cap.wait_seconds(1.6)
		g.orbit.touch()
		var sh: Node3D = g.find_child("ShowroomShell", true, false)
		var cm: Camera3D = g.get_camera()
		print("CAMLOCAL pos=", sh.global_transform.affine_inverse() * cm.global_position, " fwd=", sh.global_transform.basis.inverse() * (-cm.global_transform.basis.z))
		await cap.shot("garage_" + tag)
		await cap.measure("garage_%s_perf" % tag, PROBE_FRAMES)
		if sz.x == 1920 and only == "":
			GameState.set_paint(CAR, Color(0.78, 0.04, 0.06))
			g.show_car(CAR)
			await cap.wait_seconds(1.5)
			g.orbit.touch()
			await cap.shot("garage_red_" + tag)
			for view: String in ["front", "side", "rear34"]:
				g.go_view(view)
				await cap.wait_seconds(1.6)
				g.orbit.touch()
				await cap.shot("garage_%s_%s" % [view, tag])
	MSTheme.set_phone(false)
	cap.set_size(1920, 1080)
	Settings.set_language("en")
	GameState.save_path = old_path
	GameState.profile = old_profile
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(TEMP_SAVE + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_SAVE + suffix))
