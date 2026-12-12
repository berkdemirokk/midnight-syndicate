extends "res://devtools/capture_scenario.gd"
## Debug: the garage overview with every visible car mesh in its own flat colour, to name what a shape in the frame belongs to.

const GARAGE: String = "res://ui/garage/garage.tscn"
const TEMP_SAVE: String = "user://capture_aaa_garage_id_save.json"
const CAR: String = "bosfor_yildirim"


func run() -> void:
	var old_path: String = GameState.save_path
	var old_profile: Dictionary = GameState.profile.duplicate(true)
	GameState.open_profile(TEMP_SAVE)
	GameState.reset_profile()
	GameState.profile["cash"] = 900000
	GameState.buy_car(CAR, 0)
	GameState.select_car(CAR)
	Settings.set_language("en")
	cap.set_size(1920, 1080)
	var g: Variant = await cap.load_scene(GARAGE)
	await cap.wait_seconds(1.5)
	g.show_car(CAR)
	await cap.wait_seconds(1.5)
	g.orbit.touch()
	var cols: Array[Color] = [Color(0.2, 0.2, 0.2), Color(0.6, 0.6, 0.6), Color(0.5, 0.25, 0), Color(0, 0.5, 0), Color(1, 0, 0), Color(0, 1, 0), Color(0, 0, 1), Color(1, 1, 0), Color(1, 0, 1), Color(0, 1, 1), Color(1, 0.5, 0), Color(0.5, 0, 1), Color(1, 1, 1)]
	var k: int = 0
	var stack: Array[Node] = [g.car]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi == null or mi.mesh == null or not mi.is_visible_in_tree():
			continue
		if not str(mi.get_path()).contains("/LOD0/"):
			mi.visible = false
			continue
		for si: int in mi.mesh.get_surface_count():
			var orig: Material = mi.get_active_material(si)
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color = cols[k % cols.size()]
			mi.set_surface_override_material(si, m)
			var arr: Array = mi.mesh.surface_get_arrays(si)
			var colr: Variant = arr[Mesh.ARRAY_COLOR]
			if colr != null and (colr as PackedColorArray).size() > 0:
				var cm: PackedColorArray = colr
				var lo: float = 9.0
				var hi: float = -9.0
				for c: Color in cm:
					lo = minf(lo, c.r)
					hi = maxf(hi, c.r)
				print("COL %s s%d r range %.3f..%.3f n=%d" % [mi.name, si, lo, hi, cm.size()])
			var sm: StandardMaterial3D = orig as StandardMaterial3D
			print("ID %s s%d %s -> %d | alb=%s met=%.2f rough=%.2f vc=%s cull=%d emis=%s cc=%s" % [mi.name, si, orig.resource_name if orig else "?", k % cols.size(), str(sm.albedo_color) if sm else "", sm.metallic if sm else -1.0, sm.roughness if sm else -1.0, str(sm.vertex_color_use_as_albedo) if sm else "", sm.cull_mode if sm else -1, str(sm.emission_enabled) if sm else "", str(sm.clearcoat_enabled) if sm else ""])
			k += 1
	await cap.wait_seconds(0.5)
	await cap.shot("id_overview")
	GameState.save_path = old_path
	GameState.profile = old_profile
