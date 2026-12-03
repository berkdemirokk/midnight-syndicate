extends "res://devtools/capture_scenario.gd"
## Garage paint-patch check: the Tenko R in blue at the garage overview and front 3/4 with the garage's own clearcoat.
## Shots: garage_normals_overview, garage_normals_front. Temporary save.
## GARAGE_PHONE_VARIANTS (environment) adds phone-layout shots: 1 = one light/probe/paint toggle per shot
## (garage_normals_p_*), 2 = panorama yaw sweep over overview/front/rear34 (garage_normals_t*), 3 = eight paints
## (garage_normals_paint_*, livery stripes).
## GARAGE_PAINTS=1 (environment) adds red, white, near-black and blue at the front and overview views (desktop layout,
## same cameras): garage_normals_<view>_<hex>, the before/after set of docs/design/TENKO_R_REFLECTIONS.md.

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
	if OS.get_environment("GARAGE_PAINTS") == "1":
		for view: String in ["front", "overview"]:
			g.go_view(view)
			await cap.wait_seconds(1.3)
			for hex: String in ["8E0F1E", "E8E8EC", "111114", "0A1A5C"]:
				g.commit_paint(Color(hex))
				await cap.wait_frames(20)
				g.orbit.touch()
				await cap.shot("garage_normals_%s_%s" % [view, hex])
	if OS.get_environment("GARAGE_PHONE_VARIANTS") != "":
		await _phone_variants()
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


## Store-frame framing (phone layout, overview, blue paint): one toggle per shot, each restored before the next, to
## find what draws the dark patch on the front door. Shots: garage_normals_p_<toggle>.
## GARAGE_VARIANT_DESKTOP=1 keeps the desktop layout (1920x1080); GARAGE_VARIANT_PAINT=<hex> paints the car first.
func _phone_variants() -> void:
	var desk: bool = OS.get_environment("GARAGE_VARIANT_DESKTOP") == "1"
	MSTheme.set_phone(not desk)
	cap.set_size(1920 if desk else 2556, 1080 if desk else 1179)
	var g: Variant = await cap.load_scene(GARAGE)
	await cap.wait_frames(40)
	if OS.get_environment("GARAGE_VARIANT_PAINT") != "":
		g.commit_paint(Color(OS.get_environment("GARAGE_VARIANT_PAINT")))
		g.get_hud().set_active_page("paint")
	g.go_view(OS.get_environment("GARAGE_VARIANT_VIEW") if OS.get_environment("GARAGE_VARIANT_VIEW") != "" else "overview")
	await cap.wait_seconds(1.3)
	var key: DirectionalLight3D = g.find_child("Key", true, false)
	var fill: DirectionalLight3D = g.find_child("Fill", true, false)
	var toggles: Array = [
		["base", func(_on: bool) -> void: pass],
		["probe_off", func(on: bool) -> void: g.get_probe().intensity = 0.0 if on else 3.5],
		["key_shadow_off", func(on: bool) -> void: key.shadow_enabled = not on],
		["key_off", func(on: bool) -> void: key.visible = not on],
		["fill_off", func(on: bool) -> void: fill.visible = not on],
		["normalmap_off", func(on: bool) -> void: CarMaterials._each_material(g.car, "M_Paint", func(m: StandardMaterial3D) -> void: m.normal_enabled = not on)],
		["clearcoat_off", func(on: bool) -> void: CarMaterials._each_material(g.car, "M_Paint", func(m: StandardMaterial3D) -> void: m.clearcoat_enabled = not on)],
		["metal_off", func(on: bool) -> void: CarMaterials._each_material(g.car, "M_Paint", func(m: StandardMaterial3D) -> void: m.metallic = 0.0 if on else CarMaterials.PAINT_METALLIC)],
		["lod_full", func(on: bool) -> void:
			for gi: Node in g.car.find_children("*", "GeometryInstance3D", true, false):
				(gi as GeometryInstance3D).lod_bias = 128.0 if on else 1.0],
		["rough_off", func(on: bool) -> void: CarMaterials._each_material(g.car, "M_Paint", func(m: StandardMaterial3D) -> void: m.roughness_texture = null if on else CarMaterials._tex_file("car_flake_roughness.png"))],
	]
	if OS.get_environment("GARAGE_PHONE_VARIANTS") == "2":  # panorama yaw sweep over the three camera views
		toggles = []
		for turn: float in [0.0, 0.125, 0.25, 0.375, 0.5, 0.625, 0.75, 0.875]:
			CarMaterials._each_material(g.car, "M_Paint", func(m: StandardMaterial3D) -> void:
				if m.next_pass is ShaderMaterial:
					(m.next_pass as ShaderMaterial).set_shader_parameter("turn", turn))
			for view: String in ["overview", "front", "rear34"]:
				g.go_view(view)
				await cap.wait_seconds(1.3)
				g.orbit.touch()
				await cap.shot("garage_normals_t%03d_%s" % [int(turn * 1000), view])
		g.go_view("overview")
		await cap.wait_seconds(1.3)
	if OS.get_environment("GARAGE_PHONE_VARIANTS") == "3":  # livery stripes on every swatch tone (bonnet)
		toggles = []
		for hex: String in ["8E0F1E", "0A1A5C", "E8E8EC", "111114", "F2B705", "1E6B3A", "6A6F78", "C8501A"]:
			g.commit_paint(Color(hex))
			await cap.wait_frames(10)
			g.orbit.touch()
			await cap.shot("garage_normals_paint_" + hex)
	for t: Array in toggles:
		t[1].call(true)
		await cap.wait_frames(10)
		g.orbit.touch()
		await cap.shot("garage_normals_p_" + t[0])
		t[1].call(false)
	CarMaterials.set_reflection(g.car, null)  # last: the studio panorama pass is not restored
	await cap.wait_frames(10)
	g.orbit.touch()
	await cap.shot("garage_normals_p_pano_off")
	MSTheme.set_phone(false)
