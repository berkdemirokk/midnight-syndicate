extends "res://devtools/capture_scenario.gd"
## Round 5 garage2 lane: --cars=a,b (every view at 2796x1290: overview, front, side, rear34), --sizes=WxH,WxH (the opening view
## of --pcar=<id> and, with --pages, the paint, rims and upgrades panels at each size). Shots r8_<car>_<view>, r8_<w>x<h>_<page>.
## Run with -- --phone-profile. Temporary save, Turkish by default (--lang=en).

const GARAGE: String = "res://ui/garage/garage.tscn"
const TEMP_SAVE: String = "user://capture_garage_r8_save.json"
const PHONE: Vector2i = Vector2i(2796, 1290)


func _arg(key: String, def: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with(key + "="):
			return a.trim_prefix(key + "=")
	return def


## --sweep=fill:rimE:rimSpec:probe:exp;... : each variant sets FrontFill, RimBack energy and specular, the probe intensity and the
## tonemap exposure, then shoots overview and rear34 of every --cars car (shots r8s<k>_<car>_<view>).
func _sweep(g: Variant, car: String, variants: PackedStringArray) -> void:
	var ff: SpotLight3D = g.find_child("FrontFill", true, false) as SpotLight3D
	var rb: SpotLight3D = g.find_child("RimBack", true, false) as SpotLight3D
	var env0: float = g._env.tonemap_exposure
	var pr0: float = g._probe.intensity
	for k: int in variants.size():
		var v: PackedStringArray = variants[k].split(":")
		ff.light_energy = float(v[0])
		rb.light_energy = float(v[1])
		rb.light_specular = float(v[2])
		g._probe.intensity = pr0 * float(v[3])
		g._env.tonemap_exposure = env0 * float(v[4])
		for view: String in ["overview", "rear34"]:
			g.go_view(view)
			await cap.wait_seconds(1.6)
			g.orbit.touch()
			await cap.shot("r8s%d_%s_%s" % [k, car, view])


func run() -> void:
	var old_path: String = GameState.save_path
	var old_profile: Dictionary = GameState.profile.duplicate(true)
	GameState.open_profile(TEMP_SAVE)
	GameState.reset_profile()
	GameState.profile["cash"] = 900000
	GameState.profile["rep"] = 1200
	Settings.set_language(_arg("--lang", "tr"))
	MSTheme.set_phone(true)
	for car: String in _arg("--cars", "").split(",", false):
		GameState.buy_car(car, 0)
		GameState.select_car(car)
		cap.set_size(PHONE.x, PHONE.y)
		var g: Variant = await cap.load_scene(GARAGE)
		await cap.wait_seconds(1.5)
		g.show_car(car)
		await cap.wait_seconds(1.5)
		g.orbit.touch()
		if _arg("--sweep", "") != "":
			await _sweep(g, car, _arg("--sweep", "").split(";", false))
			continue
		await cap.shot("r8_%s_overview" % car)
		for view: String in ["front", "side", "rear34"]:
			g.go_view(view)
			await cap.wait_seconds(1.6)
			g.orbit.touch()
			await cap.shot("r8_%s_%s" % [car, view])
		(g.get_hud() as GarageHud).set_active_page("rims")
		await cap.wait_seconds(1.6)
		await cap.shot("r8_%s_rims" % car)
	var pcar: String = _arg("--pcar", "bosfor_yildirim")
	GameState.buy_car(pcar, 0)
	GameState.select_car(pcar)
	for w: String in _arg("--sizes", "").split(",", false):
		var sz := Vector2i(int(w.get_slice("x", 0)), int(w.get_slice("x", 1)))
		MSTheme.set_phone(true)
		cap.set_size(sz.x, sz.y)
		var g2: Variant = await cap.load_scene(GARAGE)
		await cap.wait_seconds(1.5)
		g2.show_car(pcar)
		await cap.wait_seconds(1.5)
		g2.go_view("overview")
		await cap.wait_seconds(1.6)
		await cap.shot("r8_%s_overview" % w)
		for page: String in _arg("--pages", "").split(",", false):
			(g2.get_hud() as GarageHud).set_active_page(page)
			await cap.wait_seconds(0.8)
			await cap.shot("r8_%s_%s" % [w, page])
	MSTheme.set_phone(false)
	cap.set_size(1920, 1080)
	Settings.set_language("en")
	GameState.save_path = old_path
	GameState.profile = old_profile
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(TEMP_SAVE + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_SAVE + suffix))
