extends SceneTree
func _initialize() -> void:
	await process_frame
	var key: String = "taksim"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--track="): key = a.trim_prefix("--track=")
	get_root().get_node("/root/Settings").call("set_preset", "low")
	var t: Node = (load("res://world/istanbul_%s/istanbul_%s.tscn" % [key, key]) as PackedScene).instantiate()
	get_root().add_child(t)
	await process_frame
	await process_frame
	var geo: Node = t.get_node("Geometry")
	for grp in ["SecondRow", "Props"]:
		var sr: Node = geo.get_node_or_null(grp)
		if sr == null: continue
		var mats := {}
		var n := 0
		for mmi: MultiMeshInstance3D in sr.find_children("*", "MultiMeshInstance3D", true, false):
			n += 1
			var m: Mesh = mmi.multimesh.mesh
			var names: Array = []
			for s in m.get_surface_count():
				var mat: Material = mmi.material_override if mmi.material_override else m.surface_get_material(s)
				var k: String = (mat.resource_name if mat else "null") + "@" + str(mat.get_instance_id() if mat else 0)
				names.append(k); mats[k] = mats.get(k, 0) + 1
			if grp == "SecondRow" and n < 40: print(grp, " ", mmi.name, " inst=", mmi.multimesh.instance_count, " ", names, " vr=", mmi.visibility_range_end)
		print(grp, " mmis=", n, " materials=", mats.size(), " ", mats)
	quit()
