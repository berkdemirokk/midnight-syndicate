extends "res://tests/test_case.gd"
## Istanbul Bogaz street dressing (cafe terrace, bollards, chains), on High and Low: the draw-node budget, every piece's
## footprint (its mesh bounds under its transform) beside the carriageway (lateral offset beyond the road half width),
## no origin inside the mosque or pier keep-out, and the bollards present (a missing prop_bollard.glb is a warning, and
## this test then fails on the count). Each MultiMeshInstance3D is one draw per surface.

const CENTRE_PATH: String = "res://assets/world/istanbul_bogaz/istanbul_bogaz_centerline.json"
## Draw-node limits: measured counts plus about 10 % (measured on the headless dev PC, 2026-12-07, run of this test):
## High 14 nodes (1742 instances), Low 4 nodes (87 instances). 14 x 1.1 = 15.4 -> 16, 4 x 1.1 = 4.4 -> 5.
const NODES_HIGH: int = 16
const NODES_LOW: int = 5
const CLEARANCE_M: float = 0.3  ## a piece's footprint must stay this far beyond the road half width


func test_bogaz_dressing_budget_footprint_and_keep_out() -> void:
	var centre: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CENTRE_PATH))
	var pos := PackedVector3Array()
	var right := PackedVector3Array()
	var half := PackedFloat32Array()
	for sv: Variant in centre["samples"]:
		var sd: Dictionary = sv
		var pa: Array = sd["pos"]
		var ra: Array = sd["right"]
		pos.append(Vector3(float(pa[0]), float(pa[1]), float(pa[2])))
		right.append(Vector3(float(ra[0]), 0.0, float(ra[2])).normalized())
		half.append(float(sd["width"]) * 0.5)

	var original: String = Settings.get_preset_id()
	for preset: String in ["high", "low"]:
		Settings.set_preset(preset)
		var node: BogazDressing = BogazDressing.new()
		add(node)
		await frames(2)

		var nodes: int = 0
		var bollards: int = 0
		for c: Node in node.get_children():
			if c is MultiMeshInstance3D:
				nodes += 1
				if c.name.begins_with("Bollard"):
					bollards += 1
		var worst: float = INF
		var keep_out_hits: int = 0
		for i: int in node.placed.size():
			var xf: Transform3D = node.placed[i]
			var aabb: AABB = node.placed_aabb[i]
			## the piece's own centreline sample, from the s it was placed at (the track loops, so a nearest-in-plan search can pick the other pass)
			var s: float = node.placed_s[i]
			var best: int = clampi(roundi(s / 2.0), 0, pos.size() - 1)
			if node._kept_out(s):
				keep_out_hits += 1
			for corner: Vector3 in _corners(aabb):
				var lat: float = absf((xf * corner - pos[best]).dot(right[best]))
				worst = minf(worst, lat - half[best])
		var tag: String = "_" + preset
		metric("bogaz_dressing_nodes" + tag, nodes)
		metric("bogaz_dressing_bollard_nodes" + tag, bollards)
		metric("bogaz_dressing_instances" + tag, node.placed.size())
		metric("bogaz_dressing_min_footprint_clearance_m" + tag, snappedf(worst, 0.01))
		metric("bogaz_dressing_keep_out_origins" + tag, keep_out_hits)
		var limit: int = NODES_LOW if preset == "low" else NODES_HIGH
		check(nodes > 0, "%s: bogaz dressing placed nothing" % preset)
		check(nodes <= limit, "%s: bogaz dressing %d draw nodes over the %d budget" % [preset, nodes, limit])
		check(bollards > 0, "%s: no bollard nodes (prop_bollard.glb missing?)" % preset)
		check(worst >= CLEARANCE_M, "%s: a piece's footprint is %.2f m from the carriageway edge, need %.2f" % [preset, worst, CLEARANCE_M])
		check(keep_out_hits == 0, "%s: %d origins inside the mosque or pier keep-out" % [preset, keep_out_hits])
		node.get_parent().remove_child(node)
		node.free()  ## synchronous: the leak check counts nodes still in the tree
	Settings.set_preset(original)


func _corners(a: AABB) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i: int in 8:
		out.append(a.position + Vector3(a.size.x * float(i & 1), a.size.y * float((i >> 1) & 1), a.size.z * float((i >> 2) & 1)))
	return out
