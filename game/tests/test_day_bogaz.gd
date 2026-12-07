extends "res://tests/test_case.gd"
## Istanbul Bogaz street dressing (cafe terrace, bollards, chains): draw-call budget per preset, and every placed piece
## stays beside the carriageway (lateral offset from the centreline beyond the road half-width), never on the racing line.
## Budget counts MultiMeshInstance3D nodes under the dressing node: each node is one draw per surface.

const CENTRE_PATH: String = "res://assets/world/istanbul_bogaz/istanbul_bogaz_centerline.json"
const NODES_HIGH: int = 24  ## draw nodes, High (measured in the report)
const NODES_LOW: int = 8  ## draw nodes, Low (budget 250 draws, bogaz night 213 before this lane)
const CLEARANCE_M: float = 0.3  ## a piece's inner edge must be at least this far beyond the road half width


func test_bogaz_dressing_budget_and_off_the_racing_line() -> void:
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

	var node: BogazDressing = BogazDressing.new()
	add(node)
	await frames(2)

	var nodes: int = 0
	var instances: int = 0
	var worst: float = INF
	for c: Node in node.get_children():
		if c is MultiMeshInstance3D:
			nodes += 1
	for xf: Transform3D in node.placed:
		instances += 1
		var p: Vector3 = xf.origin
		var best: int = 0
		var best_d: float = INF
		for k: int in pos.size():
			var d: float = (pos[k].x - p.x) * (pos[k].x - p.x) + (pos[k].z - p.z) * (pos[k].z - p.z)
			if d < best_d:
				best_d = d
				best = k
		var lat: float = absf((p - pos[best]).dot(right[best]))
		worst = minf(worst, lat - half[best])
	var low: bool = Settings.get_preset_id() == "low"
	var limit: int = NODES_LOW if low else NODES_HIGH
	metric("bogaz_dressing_nodes", nodes)
	metric("bogaz_dressing_instances", instances)
	metric("bogaz_dressing_min_clearance_m", snappedf(worst, 0.01))
	check(nodes > 0, "bogaz dressing placed nothing")
	check(nodes <= limit, "bogaz dressing %d draw nodes over the %d budget" % [nodes, limit])
	check(worst >= CLEARANCE_M, "bogaz dressing piece %.2f m from the carriageway edge, need %.2f" % [worst, CLEARANCE_M])
	node.get_parent().remove_child(node)
	node.free()  ## synchronous: the leak check counts nodes still in the tree
