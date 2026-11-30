extends Node
## Headless listing of the drawn surfaces of every catalog car at LOD0 (or --lod=N): node, surface, material name.
## godot --headless --path game res://devtools/car_surfaces.tscn [-- --car=id --lod=0 --v]

func _ready() -> void:
	var only: String = ""
	var lod: int = 0
	var verbose: bool = false
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--car="):
			only = a.trim_prefix("--car=")
		elif a.begins_with("--lod="):
			lod = int(a.trim_prefix("--lod="))
		elif a == "--v":
			verbose = true
	var ids: Array[String] = []
	for d: Dictionary in CarCatalog.DEFAULT_CARS:
		ids.append(String(d["id"]))
	for id: String in ids:
		if only != "" and id != only:
			continue
		var car: CarLod = (load(CarCatalog.scene_path(id)) as PackedScene).instantiate() as CarLod
		car.force_lod = lod
		add_child(car)
		await get_tree().process_frame
		await get_tree().process_frame
		var total: int = 0
		var rows: PackedStringArray = []
		var mats: Dictionary = {}
		for n: Node in car.find_children("*", "GeometryInstance3D", true, false):
			var g: GeometryInstance3D = n as GeometryInstance3D
			if not g.is_visible_in_tree() or g.layers == 0 or g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
				continue
			var mesh: Mesh = null
			if g is MeshInstance3D:
				mesh = (g as MeshInstance3D).mesh
			elif g is MultiMeshInstance3D:
				mesh = (g as MultiMeshInstance3D).multimesh.mesh
			if mesh == null:
				continue
			for s: int in mesh.get_surface_count():
				var m: Material = g.get_active_material(s) if g is MeshInstance3D else (g.material_override if g.material_override != null else mesh.surface_get_material(s))
				var mn: String = m.resource_name if m != null else "?"
				total += 1
				mats[mn] = int(mats.get(mn, 0)) + 1
				var idx: int = mesh.surface_get_array_index_len(s)
				rows.append("   %s[%d] %s tris=%d" % [n.name, s, mn, (idx if idx > 0 else mesh.surface_get_array_len(s)) / 3])
		if "--all" in OS.get_cmdline_user_args():
			for n2: Node in car.find_children("*", "GeometryInstance3D", true, false):
				var g2: GeometryInstance3D = n2 as GeometryInstance3D
				print("   ALL %s/%s vis=%s layers=%d cast=%d range=%.0f-%.0f" % [n2.get_parent().name, n2.name, g2.is_visible_in_tree(), g2.layers, g2.cast_shadow, g2.visibility_range_begin, g2.visibility_range_end])
		print("CAR %s lod%d surfaces=%d mats=%s" % [id, lod, total, mats])
		if verbose:
			for r: String in rows:
				print(r)
		car.queue_free()
		await get_tree().process_frame
	get_tree().quit()
