extends "res://devtools/capture_scenario.gd"
## Round 2 garage proof: car extent against the stat column and the right panel on three phone sizes and desktop.
## Prints CARBAND lines (car width fraction, stat column right edge px). Temporary save.

const GARAGE: String = "res://ui/garage/garage.tscn"
const TEMP_SAVE: String = "user://capture_garage_r2_save.json"
const CAR: String = "bosfor_yildirim"
const SIZES: Array[Vector2i] = [Vector2i(2556, 1179), Vector2i(2868, 1320), Vector2i(1334, 750), Vector2i(1920, 1080)]
const Fit: GDScript = preload("res://tests/helpers/ui_fit.gd")
const Premium: GDScript = preload("res://devtools/scenarios/garage_premium.gd")


func run() -> void:
	var old_path: String = GameState.save_path
	var old_profile: Dictionary = GameState.profile.duplicate(true)
	GameState.open_profile(TEMP_SAVE)
	GameState.reset_profile()
	GameState.profile["cash"] = 900000
	GameState.buy_car(CAR, 0)
	GameState.select_car(CAR)
	Settings.set_language("en")
	var prem: Variant = Premium.new()
	for s: Vector2i in SIZES:
		MSTheme.set_phone(s.x != 1920)
		cap.set_size(s.x, s.y)
		var g: Variant = await cap.load_scene(GARAGE)
		await cap.wait_seconds(1.5)
		g.show_car(CAR)
		await cap.wait_seconds(1.5)
		g.orbit.touch()
		var frac: float = prem.car_width_frac(g)
		var head: Control = g.get_hud().find_child("CarHead", true, false)
		print("CARBAND %dx%d frac=%.3f stat_right=%.0f" % [s.x, s.y, frac, head.get_global_rect().end.x if head != null else -1.0])
		var st: Control = g.get_hud().find_child("Stats", true, false)
		var pn: Control = g.get_hud().find_child("Panel", true, false)
		if st != null and pn != null:
			var sr: float = st.get_parent().get_global_rect().end.x
			print("STATS %dx%d stats_end=%.0f panel_x=%.0f gap=%.0f" % [s.x, s.y, sr, pn.get_global_rect().position.x, pn.get_global_rect().position.x - sr])
		await cap.shot("garage_%dx%d" % [s.x, s.y])
		var vr: Vector2i = Vector2i(g.get_viewport().get_visible_rect().size)
		for page: String in ["paint", "rims", "upgrades"]:
			g.get_hud().set_active_page(page)
			await cap.wait_frames(6)
			print("FIT %dx%d %s: %s" % [s.x, s.y, page, "; ".join(Fit.problems(g.get_hud(), vr, MSTheme.phone).slice(0, 6))])
			if page != "paint" and s.x == 2556:
				await cap.shot("garage_%dx%d_%s" % [s.x, s.y, page])
	MSTheme.set_phone(false)
	cap.set_size(1920, 1080)
	GameState.save_path = old_path
	GameState.profile = old_profile
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(TEMP_SAVE + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_SAVE + suffix))
