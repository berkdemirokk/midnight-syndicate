extends "res://devtools/capture_scenario.gd"
## Garage paint-patch check: the Tenko R in blue at the garage overview and front 3/4 with the garage's own clearcoat.
## Shots: garage_normals_overview, garage_normals_front. Temporary save.

const GARAGE: String = "res://ui/garage/garage.tscn"
const TEMP_SAVE: String = "user://capture_garage_normals_save.json"
const BLUE: Color = Color("0A1A5C")


func run() -> void:
	var old_path: String = GameState.save_path
	var old_profile: Dictionary = GameState.profile.duplicate(true)
	GameState.open_profile(TEMP_SAVE)
	GameState.reset_profile()
	GameState.profile["xp"] = GameState.xp_for_level(4)
	GameState.add_rep(600)
	GameState.add_cash(13000)
	cap.set_size(1920, 1080)
	var g: Variant = await cap.load_scene(GARAGE)
	await cap.wait_frames(40)
	g.commit_paint(BLUE)
	g.get_hud().set_active_page("paint")
	await cap.wait_frames(40)
	g.orbit.touch()
	await cap.shot("garage_normals_overview")
	g.go_view("front")
	await cap.wait_seconds(1.3)
	g.orbit.touch()
	await cap.shot("garage_normals_front")
	if OS.get_environment("GARAGE_VARIANTS") == "1":
		g.go_view("overview")
		await cap.wait_seconds(1.3)
		g.get_probe().intensity = 0.0
		await cap.wait_frames(10)
		await cap.shot("garage_normals_v_probe_off")
		g.get_probe().intensity = 3.5
		CarMaterials.set_reflection(g.car, null)
		await cap.wait_frames(10)
		await cap.shot("garage_normals_v_mirror_off")
		CarMaterials._each_material(g.car, "M_Paint", func(m: StandardMaterial3D) -> void: m.normal_enabled = false)
		await cap.wait_frames(10)
		await cap.shot("garage_normals_v_normalmap_off")
	GameState.save_path = old_path
	GameState.profile = old_profile
