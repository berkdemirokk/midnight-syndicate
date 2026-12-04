extends SceneTree
func _initialize() -> void:
	await process_frame
	get_root().get_node("/root/Settings").call("set_preset", "low")
	for key in ["bogaz", "taksim", "dolapdere"]:
		for tod in ["night", "day"]:
			for m in [false, true]:
				MeshSplitter.merge_neighbours = m
				var t: Node = (load("res://world/istanbul_%s/istanbul_%s.tscn" % [key, key]) as PackedScene).instantiate()
				t.set("time_of_day", tod)
				get_root().add_child(t)
				await process_frame
				var mis := 0
				for n in t.find_children("*", "MeshInstance3D", true, false):
					if (n as MeshInstance3D).mesh != null: mis += 1
				print("SPLIT %s %s merge=%s split_meshes=%s pieces=%s lights=%s dropped=%s meshes=%d" % [key, tod, m, t.stats.get("split_meshes"), t.stats.get("split_pieces"), t.stats.get("lights"), t.stats.get("lights_dropped"), mis])
				t.free()
	quit()
