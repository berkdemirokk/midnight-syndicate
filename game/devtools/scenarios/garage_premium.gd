extends "res://devtools/capture_scenario.gd"
## Garage proof: desktop default view and the four camera presets, a long-car and a short-car frame, the iPhone landscape
## layout, and a PerfProbe run (draw calls, primitives) on the default view. Temporary save. Pass --preset=low for the cheap path.

const GARAGE: String = "res://ui/garage/garage.tscn"
const TEMP_SAVE: String = "user://capture_garage_premium_save.json"
const CAR: String = "bosfor_yildirim"
const OTHER: String = "arden_bruiser"  ## a muscle car: the first catalog car (Tenko R) shares the Vampa's mid-engine silhouette, so the "other car" frame looked like the same car
const PHONE: Vector2i = Vector2i(2796, 1290)
const PROBE_FRAMES: int = 90


## Horizontal pixel extent of the car (projected mesh vertices, visible meshes the camera draws, no mirror or shadow proxy) as a fraction of the frame width.
func car_width_frac(g: Variant) -> float:
	var cam: Camera3D = g.get_viewport().get_camera_3d()
	var vw: float = g.get_viewport().get_visible_rect().size.x
	var lo: float = INF
	var hi: float = -INF
	var stack: Array[Node] = [g.car]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi == null or mi.mesh == null or not mi.is_visible_in_tree() or (mi.layers & cam.cull_mask) == 0 or "Mirror" in str(mi.get_path()) or "Proxy" in str(mi.get_path()):
			continue
		var gt: Transform3D = mi.global_transform
		for si: int in mi.mesh.get_surface_count():
			var verts: Variant = mi.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]
			for v: Vector3 in (verts as PackedVector3Array):
				var w: Vector3 = gt * v
				if cam.is_position_behind(w):
					continue
				var x: float = cam.unproject_position(w).x
				lo = minf(lo, x)
				hi = maxf(hi, x)
	print("CARPX lo=%.0f hi=%.0f of %.0f" % [lo, hi, vw])
	return (hi - lo) / vw


func run() -> void:
	var old_path: String = GameState.save_path
	var old_profile: Dictionary = GameState.profile.duplicate(true)
	GameState.open_profile(TEMP_SAVE)
	GameState.reset_profile()
	GameState.profile["cash"] = 900000
	GameState.profile["rep"] = 100000
	GameState.buy_car(CAR, 0)
	GameState.select_car(CAR)
	Settings.set_language("en")
	cap.set_size(1920, 1080)
	var g: Variant = await cap.load_scene(GARAGE)
	await cap.wait_seconds(1.5)
	g.show_car(CAR)
	await cap.wait_seconds(1.5)
	g.orbit.touch()
	print("CARWIDTH desktop_overview %.3f" % car_width_frac(g))
	await cap.shot("desktop_overview")
	await cap.measure("desktop_overview_perf", PROBE_FRAMES)
	for view: String in ["front", "side", "rear34"]:
		g.go_view(view)
		await cap.wait_seconds(1.6)
		g.orbit.touch()
		await cap.shot("desktop_" + view)
	g.go_view("overview")
	g.show_car(OTHER)
	await cap.wait_seconds(1.6)
	g.orbit.touch()
	await cap.shot("desktop_other_car")
	MSTheme.set_phone(true)
	cap.set_size(PHONE.x, PHONE.y)
	g = await cap.load_scene(GARAGE)
	await cap.wait_seconds(1.5)
	g.show_car(CAR)
	await cap.wait_seconds(1.5)
	print("CARWIDTH phone_overview %.3f" % car_width_frac(g))
	await cap.shot("phone_overview")
	MSTheme.set_phone(false)
	cap.set_size(1920, 1080)
	GameState.save_path = old_path
	GameState.profile = old_profile
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(TEMP_SAVE + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_SAVE + suffix))
