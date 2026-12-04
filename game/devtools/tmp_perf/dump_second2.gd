extends SceneTree
func _initialize() -> void:
	await process_frame
	get_root().get_node("/root/Settings").call("set_preset", "low")
	for key in ["taksim", "dolapdere", "nisantasi", "yildirim"]:
		var t: Node = (load("res://world/istanbul_%s/istanbul_%s.tscn" % [key, key]) as PackedScene).instantiate()
		get_root().add_child(t)
		await process_frame
		var sr: Node = t.get_node("Geometry/SecondRow")
		var tot := 0; var inst := 0; var assets := {}
		for mmi: MultiMeshInstance3D in sr.find_children("*", "MultiMeshInstance3D", true, false):
			var m: Mesh = mmi.multimesh.mesh
			var tris := 0
			for s in m.get_surface_count():
				var a := m.surface_get_arrays(s)
				tris += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] != null else a[Mesh.ARRAY_VERTEX].size()) / 3
			tot += tris * mmi.multimesh.instance_count; inst += mmi.multimesh.instance_count
			assets[String(mmi.name).get_slice("_LOD2", 0)] = tris
		print("SR %s mmis=%d instances=%d total_tris=%d lap=%.0f assets=%s" % [key, sr.get_child_count(), inst, tot, t.get("lap_length") if "lap_length" in t else -1.0, assets])
		t.free()
	quit()
