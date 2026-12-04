extends SceneTree
func _init() -> void:
	for p: String in ["res://assets/world/istanbul_bogaz/istanbul_bogaz_road.glb", "res://assets/world/istanbul_taksim/istanbul_taksim_road.glb", "res://assets/world/istanbul_dolapdere/istanbul_dolapdere_road.glb"]:
		var r: Node = (load(p) as PackedScene).instantiate()
		var n := 0; var surf := 0; var tris := 0
		var lines: Array = []
		for mi: Node in r.find_children("*", "MeshInstance3D", true, false):
			var m: Mesh = (mi as MeshInstance3D).mesh
			n += 1; surf += m.get_surface_count()
			var t := 0
			for s in m.get_surface_count():
				var a := m.surface_get_arrays(s)
				t += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] != null else a[Mesh.ARRAY_VERTEX].size()) / 3
			tris += t
			var ab: AABB = (mi as MeshInstance3D).get_aabb()
			lines.append("%s surf=%d tris=%d size=%s" % [mi.name, m.get_surface_count(), t, ab.size.round()])
		print(p, " meshes=", n, " surfaces=", surf, " tris=", tris)
		for l in lines.slice(0, 200): print("  ", l)
		r.free()
	quit()
