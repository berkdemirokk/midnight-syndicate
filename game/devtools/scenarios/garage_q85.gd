extends "res://devtools/capture_scenario.gd"
## Premium garage proof (q85): the same cameras before and after a change.
## Desktop 1920x1080: three car classes (street, muscle, hatch) in the overview, four paints on the starter, the paint and
## upgrades tabs, front and rear 3/4. Phone 2796x1290 (iPhone 6.9" landscape) with the iPhone safe area previewed
## (59 pt side insets, 21 pt home bar at 3x) and a thin red outline of the safe rect, so clipping shows. Then the Low
## preset overview on both sizes. PerfProbe runs on the desktop overview (High and Low). Temporary save.

const GARAGE: String = "res://ui/garage/garage.tscn"
const TEMP_SAVE: String = "user://capture_garage_q85_save.json"
const CARS: Array[String] = ["noctra_sable", "arden_bruiser", "noctra_vela"]
const PAINTS: Array[Color] = [Color("B3121E"), Color("E9EAEC"), Color("0B0C0E"), Color("17306E")]
const PAINT_TAGS: Array[String] = ["red", "white", "black", "blue"]
const PHONE: Vector2i = Vector2i(2796, 1290)
const PHONE_SAFE: Vector4 = Vector4(177.0, 0.0, 177.0, 63.0)
const SETTLE_S: float = 1.6
const PROBE_FRAMES: int = 90


func _settle(g: Variant) -> void:
	await cap.wait_seconds(SETTLE_S)
	g.orbit.touch()


func _guide(g: Variant) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	g.add_child(layer)
	var r := ReferenceRect.new()
	r.border_color = Color(1, 0.1, 0.1, 0.8)
	r.border_width = 2.0
	r.editor_only = false
	r.position = Vector2(PHONE_SAFE.x, PHONE_SAFE.y)
	r.size = Vector2(PHONE.x - PHONE_SAFE.x - PHONE_SAFE.z, PHONE.y - PHONE_SAFE.y - PHONE_SAFE.w)
	layer.add_child(r)


func _desktop(g: Variant, tag: String) -> void:
	for id: String in CARS:
		g.show_car(id)
		await _settle(g)
		await cap.shot("%s_overview_%s" % [tag, id])
	g.show_car(CARS[0])
	await _settle(g)
	await cap.measure("%s_overview_perf" % tag, PROBE_FRAMES)
	for i: int in PAINTS.size():
		g.commit_paint(PAINTS[i])
		await _settle(g)
		await cap.shot("%s_paint_%s" % [tag, PAINT_TAGS[i]])
	g.get_hud().set_active_page("upgrades")
	await _settle(g)
	await cap.shot("%s_upgrades_tab" % tag)
	g.get_hud().set_active_page("paint")
	for view: String in ["front", "rear34"]:
		g.go_view(view)
		await _settle(g)
		await cap.shot("%s_%s" % [tag, view])
	g.go_view("overview")


func run() -> void:
	var old_path: String = GameState.save_path
	var old_profile: Dictionary = GameState.profile.duplicate(true)
	GameState.open_profile(TEMP_SAVE)
	GameState.reset_profile()
	GameState.profile["cash"] = 900000
	GameState.profile["rep"] = 100000
	for id: String in CARS:
		GameState.buy_car(id, 0)
	GameState.select_car(CARS[0])
	Settings.set_language("en")

	cap.set_size(1920, 1080)
	var g: Variant = await cap.load_scene(GARAGE)
	await _settle(g)
	await _desktop(g, "desk")

	MSTheme.set_phone(true)
	MSTheme.safe_override = PHONE_SAFE
	cap.set_size(PHONE.x, PHONE.y)
	g = await cap.load_scene(GARAGE)
	_guide(g)
	for id: String in CARS:
		g.show_car(id)
		await _settle(g)
		await cap.shot("phone_overview_%s" % id)
	g.show_car(CARS[0])
	await _settle(g)
	await cap.shot("phone_paint_tab")
	g.get_hud().set_active_page("upgrades")
	await _settle(g)
	await cap.shot("phone_upgrades_tab")

	Settings.set_preset("low")
	g = await cap.load_scene(GARAGE)
	_guide(g)
	await _settle(g)
	await cap.shot("low_phone_overview")
	MSTheme.set_phone(false)
	MSTheme.safe_override = Vector4.ZERO
	cap.set_size(1920, 1080)
	g = await cap.load_scene(GARAGE)
	await _settle(g)
	await cap.shot("low_desk_overview")
	await cap.measure("low_overview_perf", PROBE_FRAMES)
	Settings.set_preset("high")

	GameState.save_path = old_path
	GameState.profile = old_profile
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(TEMP_SAVE + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_SAVE + suffix))
