extends "res://tests/test_case.gd"
## Dolapdere identity pass: the auto-repair workshop (bld_dd_f4), the metalworks (bld_dd_f5) and the narrow tyre-shop block (bld_dd_g3)
## in the modular kit, their place in the Dolapdere layout, and the stone retaining walls along the building-free hill stretches.
## Every file loads, the GLBs have the kit structure (LOD0/LOD1/LOD2, one collider, anchors), triangle budgets hold (LOD0 within the
## 12k kit budget), each new block is no wider or deeper than the block it replaces, signs sit inside the facade, and the walls stand
## off the road.

const KIT_DIR: String = "res://assets/world/yildirim/kit/"
const KIT_CATALOG: String = KIT_DIR + "catalog.json"
const LAYOUT_PATH: String = "res://assets/world/istanbul_dolapdere/istanbul_dolapdere_layout.json"
const CENTRE_PATH: String = "res://assets/world/istanbul_dolapdere/istanbul_dolapdere_centerline.json"
const NEW_BUILDINGS: Array[String] = ["bld_dd_f4", "bld_dd_f5", "bld_dd_g3"]
## the block each new variant stands in for (same pose in the layout), so its footprint may not exceed that block's
const REPLACES: Dictionary = {"bld_dd_f4": "bld_dd_f2", "bld_dd_f5": "bld_dd_f1", "bld_dd_g3": "bld_dd_g2"}
const LOD0_BUDGET: int = 12000
const LOD0_MIN: int = 3000
const LOD1_RATIO_MAX: float = 0.30
const FOOTPRINT_SLACK_M: float = 0.1
const MIN_PER_VARIANT_FIRST_ROW: int = 5
const MIN_WALLS: int = 8
const WALL_MIN_ROAD_M: float = 7.0  ## wall origin (front plane at the top) to the nearest centreline sample


func _json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


func _by_id(items: Array) -> Dictionary:
	var out: Dictionary = {}
	for v: Variant in items:
		var d: Dictionary = v
		out[String(d["id"])] = d
	return out


func _tris(mi: MeshInstance3D) -> int:
	return mi.mesh.get_faces().size() / 3


func _instance(path: String) -> Node:
	check(ResourceLoader.exists(path), "%s does not exist / is not imported" % path)
	var ps: PackedScene = load(path) as PackedScene
	check(ps != null, "%s does not load as a PackedScene" % path)
	return ps.instantiate() if ps != null else null


func _count_class(root: Node, cls: String) -> int:
	var n: int = 0
	for c: Node in root.find_children("*", cls, true, false):
		n += 1
	return n


func test_new_blocks_in_catalog_and_budget() -> void:
	var ents: Dictionary = _by_id(_json(KIT_CATALOG).get("buildings", []))
	var rep: Dictionary = _json(KIT_DIR + "report.json")
	for id: String in NEW_BUILDINGS:
		check(ents.has(id), "catalog has no entry %s" % id)
		if not ents.has(id):
			continue
		var e: Dictionary = ents[id]
		check(String(e["type"]) == "bld_dd", "%s type is %s" % [id, String(e["type"])])
		check(FileAccess.file_exists(KIT_DIR + String(e["file"])), "%s file is missing" % id)
		var t: Dictionary = e["tris"]
		metric(id + "_tris", [int(t["LOD0"]), int(t["LOD1"]), int(t["LOD2"])])
		check(int(t["LOD0"]) >= LOD0_MIN and int(t["LOD0"]) <= LOD0_BUDGET, "%s LOD0 %d tris outside %d..%d" % [id, int(t["LOD0"]), LOD0_MIN, LOD0_BUDGET])
		check(float(t["LOD1"]) <= LOD1_RATIO_MAX * float(t["LOD0"]), "%s LOD1 %d is more than %.0f%% of LOD0 %d" % [id, int(t["LOD1"]), LOD1_RATIO_MAX * 100.0, int(t["LOD0"])])
		check(int(t["LOD2"]) == 10, "%s LOD2 impostor has %d tris" % [id, int(t["LOD2"])])
		for tx: Variant in e["impostor_textures"]:
			check(FileAccess.file_exists((KIT_DIR + String(tx)).simplify_path()), "%s impostor texture %s is missing" % [id, String(tx)])
		for m: Variant in e["materials"]:
			check(MaterialLibrary.is_bound(String(m)), "%s uses material %s that MaterialLibrary does not know" % [id, String(m)])
		var signs: int = 0
		for a: Variant in e["anchors"]:
			if String((a as Dictionary)["name"]).begins_with("anchor_sign_"):
				signs += 1
		check(signs >= 1, "%s has no anchor_sign_*" % id)
		var r: Dictionary = (rep.get("buildings", {}) as Dictionary).get(id, {})
		check(bool(r.get("lod1_ok", false)) and bool(r.get("lod0_in_budget", false)), "%s report flags are not true: %s" % [id, str(r)])
		var old: Dictionary = ents[REPLACES[id]]
		check(float(e["width"]) <= float(old["width"]) + FOOTPRINT_SLACK_M, "%s is %.2f m wide, the %s it replaces %.2f" % [id, float(e["width"]), REPLACES[id], float(old["width"])])
		check(float(e["depth"]) <= float(old["depth"]) + FOOTPRINT_SLACK_M, "%s is %.2f m deep, the %s it replaces %.2f" % [id, float(e["depth"]), REPLACES[id], float(old["depth"])])


func test_new_glbs_have_the_kit_structure() -> void:
	var ents: Dictionary = _by_id(_json(KIT_CATALOG).get("buildings", []))
	var ref: Node = _instance(KIT_DIR + "bld_dd_f1.glb")
	var ref_kids: Array[String] = []
	if ref != null:
		for c: Node in ref.get_child(0).get_children():
			if not String(c.name).begins_with("anchor_"):
				ref_kids.append(String(c.name).replace("bld_dd_f1", "ID"))
	ref_kids.sort()
	for id: String in NEW_BUILDINGS:
		var root: Node = _instance(KIT_DIR + id + ".glb")
		if root == null or not ents.has(id):
			continue
		var e: Dictionary = ents[id]
		var kids: Array[String] = []
		for c: Node in root.get_child(0).get_children():
			if not String(c.name).begins_with("anchor_"):
				kids.append(String(c.name).replace(id, "ID"))
		kids.sort()
		check(kids == ref_kids, "%s children %s differ from bld_dd_f1 %s" % [id, str(kids), str(ref_kids)])
		var lods: Array[MeshInstance3D] = []
		for k: int in 3:
			var mi: MeshInstance3D = root.find_child("LOD%d" % k, true, false) as MeshInstance3D
			check(mi != null and mi.mesh != null, "%s has no LOD%d mesh" % [id, k])
			if mi != null and mi.mesh != null:
				lods.append(mi)
		if lods.size() == 3:
			check(_tris(lods[0]) == int((e["tris"] as Dictionary)["LOD0"]), "%s LOD0 %d tris, catalog says %d" % [id, _tris(lods[0]), int((e["tris"] as Dictionary)["LOD0"])])
			check(_tris(lods[1]) == int((e["tris"] as Dictionary)["LOD1"]), "%s LOD1 %d tris, catalog says %d" % [id, _tris(lods[1]), int((e["tris"] as Dictionary)["LOD1"])])
			var box: AABB = lods[0].get_aabb()
			check(absf(box.size.x - float(e["width"])) < 0.06 and absf(box.size.y - float(e["height"])) < 0.06 and absf(box.size.z - float(e["depth"])) < 0.06,
					"%s LOD0 AABB %s differs from the catalog %.2f x %.2f x %.2f" % [id, str(box.size), float(e["width"]), float(e["height"]), float(e["depth"])])
		check(_count_class(root, "StaticBody3D") == 1 and _count_class(root, "CollisionShape3D") == 1, "%s needs exactly one collider body" % id)
		for a: Variant in e["anchors"]:
			check(root.find_child(String((a as Dictionary)["name"]), true, false) != null, "%s anchor %s is not in the GLB" % [id, String((a as Dictionary)["name"])])
		root.free()
	if ref != null:
		ref.free()


func test_signs_fit_the_new_facades() -> void:
	# every anchor_sign_* has room for the narrowest box sign (4 m) inside the facade, the generator's own limit
	var ents: Dictionary = _by_id(_json(KIT_CATALOG).get("buildings", []))
	for id: String in NEW_BUILDINGS:
		if not ents.has(id):
			continue
		var e: Dictionary = ents[id]
		var fitting: int = 0
		for a: Variant in e["anchors"]:
			var ad: Dictionary = a
			if String(ad["name"]).begins_with("anchor_sign_") and absf(float((ad["position"] as Array)[0])) + 2.0 <= float(e["width"]) / 2.0 - 0.5:
				fitting += 1
		check(fitting >= 1, "%s has no sign anchor with room for a 4 m sign" % id)


func test_layout_uses_the_new_blocks_and_walls() -> void:
	var lay: Dictionary = _json(LAYOUT_PATH)
	var first: Dictionary = {}
	var second: Dictionary = {}
	var walls: Array[Dictionary] = []
	var signs_on_new: int = 0
	for v: Variant in lay.get("instances", []):
		var d: Dictionary = v
		var a: String = String(d["asset"])
		match String(d["kind"]):
			"building":
				first[a] = int(first.get(a, 0)) + 1
			"building_lod2_only":
				second[a] = int(second.get(a, 0)) + 1
			"prop":
				if a.begins_with("dd_retaining_wall_"):
					walls.append(d)
	for id: String in NEW_BUILDINGS:
		check(int(first.get(id, 0)) >= MIN_PER_VARIANT_FIRST_ROW, "%s is in the layout %d times (first row), expected at least %d" % [id, int(first.get(id, 0)), MIN_PER_VARIANT_FIRST_ROW])
		check(int(second.get(id, 0)) >= 1, "%s is not in the second row" % id)
	metric("first_row_new_blocks", [int(first.get("bld_dd_f4", 0)), int(first.get("bld_dd_f5", 0)), int(first.get("bld_dd_g3", 0))])
	check(walls.size() >= MIN_WALLS, "%d retaining wall instances, expected at least %d" % [walls.size(), MIN_WALLS])
	var n2: int = 0
	var n4: int = 0
	for w: Dictionary in walls:
		if String(w["asset"]).ends_with("4m"):
			n4 += 1
		else:
			n2 += 1
	metric("retaining_walls_2m_4m", [n2, n4])
	check(n4 >= 3 and n2 >= 3, "walls: %d of 2 m and %d of 4 m, both heights expected" % [n2, n4])
	var cl: Dictionary = _json(CENTRE_PATH)
	var pts: Array[Vector2] = []
	for sv: Variant in cl.get("samples", []):
		var p: Array = (sv as Dictionary)["pos"]
		pts.append(Vector2(float(p[0]), float(p[2])))
	var worst: float = INF
	for w: Dictionary in walls:
		var pos: Array = w["position"]
		var q: Vector2 = Vector2(float(pos[0]), float(pos[2]))
		var best: float = INF
		for p: Vector2 in pts:
			best = minf(best, q.distance_to(p))
		worst = minf(worst, best)
		check(String(w["file"]).get_file().begins_with("prop_dd_retaining_wall_"), "wall file %s" % String(w["file"]))
	metric("wall_min_distance_to_centreline_m", snappedf(worst, 0.01))
	check(worst >= WALL_MIN_ROAD_M, "a retaining wall stands %.2f m from the centreline, limit %.1f" % [worst, WALL_MIN_ROAD_M])
	for v: Variant in lay.get("instances", []):
		var d: Dictionary = v
		if bool(d.get("sign", false)) and String(d["asset"]).begins_with("sign_box_dd_"):
			signs_on_new += 1
	check(signs_on_new > 100, "only %d Dolapdere box signs in the layout" % signs_on_new)
