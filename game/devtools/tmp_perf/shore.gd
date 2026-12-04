extends SceneTree
func _initialize() -> void:
	await process_frame
	for p in ["high", "low"]:
		get_root().get_node("/root/Settings").call("set_preset", p)
		var t: Node = (load("res://world/istanbul_bogaz/istanbul_bogaz.tscn") as PackedScene).instantiate()
		get_root().add_child(t)
		await process_frame
		var fs: Node = t.find_child("FarShore", true, false)
		for c in fs.get_children():
			var tris := 0; var inst := 1; var m: Mesh = null
			if c is MeshInstance3D: m = c.mesh
			elif c is MultiMeshInstance3D: m = c.multimesh.mesh; inst = c.multimesh.instance_count
			if m == null: continue
			for s in m.get_surface_count():
				var a := m.surface_get_arrays(s)
				tris += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] != null else a[Mesh.ARRAY_VERTEX].size()) / 3
			print("SHORE %s %s tris=%d inst=%d total=%d surf=%d" % [p, c.name, tris, inst, tris*inst, m.get_surface_count()])
		t.free()
	quit()
