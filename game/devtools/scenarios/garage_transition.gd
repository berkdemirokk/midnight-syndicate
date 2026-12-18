extends "res://devtools/capture_scenario.gd"
## Car-change beat in the garage: frames grabbed mid-transition (--mode=phone|desktop). Raw viewport grabs, so the timing
## is not stretched by the perf probe; one normal shot at the end keeps the harness happy.

const GARAGE: String = "res://ui/garage/garage.tscn"
const TEMP_SAVE: String = "user://capture_garage_trans_save.json"
const TIMES: Array[float] = [0.04, 0.16, 0.30, 0.45, 0.62, 0.85]


func run() -> void:
	var phone: bool = OS.get_cmdline_user_args().has("--mode=phone")
	var old_path: String = GameState.save_path
	var old_profile: Dictionary = GameState.profile.duplicate(true)
	GameState.open_profile(TEMP_SAVE)
	GameState.reset_profile()
	GameState.profile["cash"] = 900000
	for c: String in ["noctra_sable", "bosfor_yildirim"]:
		GameState.buy_car(c, 0)
	GameState.select_car("noctra_sable")
	Settings.set_language("en")
	MSTheme.set_phone(phone)
	cap.set_size(2796 if phone else 1920, 1290 if phone else 1080)
	var g: Variant = await cap.load_scene(GARAGE)
	await cap.wait_seconds(1.5)
	g.get_hud().go_screen("garage", false)
	g.show_car("noctra_sable")
	await cap.wait_seconds(2.0)
	g.orbit.touch()
	var dir: String = "res://../evidence/screens/garage_transition/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	g.show_car("bosfor_yildirim")
	var t0: int = Time.get_ticks_msec()
	for i: int in TIMES.size():
		while float(Time.get_ticks_msec() - t0) / 1000.0 < TIMES[i]:
			await cap.wait_frames(1)
		await RenderingServer.frame_post_draw
		var img: Image = cap.get_viewport().get_texture().get_image()
		img.save_png(ProjectSettings.globalize_path(dir + "%s_t%d.png" % ["phone" if phone else "desktop", int(TIMES[i] * 1000.0)]))
	await cap.wait_seconds(1.0)
	await cap.shot("end")
	MSTheme.set_phone(false)
	GameState.save_path = old_path
	GameState.profile = old_profile
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(TEMP_SAVE + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_SAVE + suffix))
