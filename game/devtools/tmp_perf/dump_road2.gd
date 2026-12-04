extends SceneTree
func _init() -> void:
	for p in ["res://assets/world/istanbul_bogaz/istanbul_bogaz_road.glb", "res://assets/world/istanbul_taksim/istanbul_taksim_road.glb"]:
		var r: Node = (load(p) as PackedScene).instantiate()
		var mats := {}
		for mi: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
			var names: Array = []
			for s in mi.mesh.get_surface_count():
				var m: Material = mi.mesh.surface_get_material(s)
				var k: String = m.resource_name if m else "null"
				names.append(k)
				mats[k] = mats.get(k, 0) + 1
			if mi.name.ends_with("_08") or mi.name.ends_with("_07"): print(mi.name, " ", names, " layers=", mi.layers, " children=", mi.get_child_count())
		print(p, mats)
		r.free()
	quit()
