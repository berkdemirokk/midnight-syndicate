extends "res://tests/test_case.gd"
## Yildirim neighbourhood details: dolmus (minibus), bus shelters, school gate, neighbourhood mosque, market stalls, delivery vans
## (assets_src/world/tracks/istanbul_yildirim/build_details_props.py and build_details_yildirim.py). The pass appended instances to the
## layout and did not move anything: the first PRE_INSTANCES instances (and so the SHATO STEAK HOUSE sign) are unchanged, no new
## prop stands in the road corridor, every GLB loads with a collider and vertex colours, the triangle budgets hold, and the
## CityBuilder scene builds them all (no missing props, every material bound).
## Run at --fixed-fps 60.

const SCENE_PATH: String = "res://world/istanbul_yildirim/istanbul_yildirim.tscn"
const CENTRE_PATH: String = "res://assets/world/istanbul_yildirim/istanbul_yildirim_centerline.json"
const LAYOUT_PATH: String = "res://assets/world/istanbul_yildirim/istanbul_yildirim_layout.json"
const PRE_INSTANCES: int = 1385  ## instances in the layout before the details pass (buildings, LOD2 buildings and props)
const NEW_INSTANCES: int = 14
const CORRIDOR_EXTRA_M: float = 0.3  ## new props stay half the road width plus this away from the centreline
const SHATO_POS: Vector3 = Vector3(-299.476, 1.171, -76.071)  ## three-lane rebuild 2026-12-08
const SHATO_S: float = 307.4
const KIT_DIR: String = "res://assets/world/kits/istanbul/"
const MOSQUE_BUDGET: int = 12000
const PROP_BUDGET: int = 6000
## asset id -> [min, max] instances
const EXPECT: Dictionary = {
	"yd_dolmus": [2, 3],
	"yd_bus_shelter": [2, 2],
	"yd_school_gate": [1, 1],
	"yd_mosque": [1, 1],
	"yd_market_stall_a": [1, 5],
	"yd_market_stall_b": [1, 5],
	"yd_market_stall_c": [1, 5],
	"yd_delivery_van": [1, 3],
	"yd_delivery_van_blue": [1, 3],
}


func _layout() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(LAYOUT_PATH))


func _centre() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(CENTRE_PATH))


func _new_props(l: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for v: Variant in l["instances"]:
		var d: Dictionary = v
		if String(d["asset"]).begins_with("yd_"):
			out.append(d)
	return out


## Plan distance from p to the closed centreline polyline.
func _dist_to_road(c: Dictionary, p: Vector2) -> float:
	var s: Array = c["samples"]
	var best: float = 1.0e9
	for i: int in s.size():
		var a3: Array = (s[i] as Dictionary)["pos"]
		var b3: Array = (s[(i + 1) % s.size()] as Dictionary)["pos"]
		var a := Vector2(float(a3[0]), float(a3[2]))
		var b := Vector2(float(b3[0]), float(b3[2]))
		best = minf(best, Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p))
	return best


## Lane D depth pass (assets_src/world/tracks/istanbul_yildirim/place_depth.py, 2026-12-08) runs after the details pass:
## it takes four first-row blocks and their facade props out for side alleys and appends the alley parts (tagged
## depth_alley), recorded in checks.depth_pass.removed. The original instances keep their order; the details props still
## come after all of them.
func _depth_removed(l: Dictionary, kind: String) -> int:
	return int(((l.get("checks", {}) as Dictionary).get("depth_pass", {}) as Dictionary).get("removed", {}).get(kind, 0))


func test_layout_appends_without_moving_anything() -> void:
	var l: Dictionary = _layout()
	var inst: Array = []
	for v: Variant in l["instances"]:
		if not (v as Dictionary).get("depth_alley", false):
			inst.append(v)
	var new_props: Array[Dictionary] = _new_props(l)
	var gone: int = _depth_removed(l, "building") + _depth_removed(l, "prop") + _depth_removed(l, "building_lod2_only")
	var pre_n: int = PRE_INSTANCES - gone
	metric("instances_total", inst.size())
	metric("new_instances", new_props.size())
	metric("depth_pass_removed", gone)
	check(inst.size() == pre_n + NEW_INSTANCES, "layout has %d instances, expected %d + %d" % [inst.size(), pre_n, NEW_INSTANCES])
	check(new_props.size() == NEW_INSTANCES, "%d new prop instances, expected %d" % [new_props.size(), NEW_INSTANCES])
	# new instances come last, so every earlier index is untouched
	for i: int in range(mini(pre_n, inst.size())):
		if String((inst[i] as Dictionary)["asset"]).begins_with("yd_"):
			check(false, "a new prop sits at index %d, inside the pre-existing range" % i)
			break
	var counts: Dictionary = {}
	for d: Dictionary in new_props:
		counts[String(d["asset"])] = int(counts.get(String(d["asset"]), 0)) + 1
	for a: String in EXPECT.keys():
		var n: int = int(counts.get(a, 0))
		var lim: Array = EXPECT[a]
		check(n >= int(lim[0]) and n <= int(lim[1]), "%s: %d instances, expected %d..%d" % [a, n, int(lim[0]), int(lim[1])])
	# the six prop families
	var fam: Dictionary = {"dolmus": 0, "shelter": 0, "school": 0, "mosque": 0, "stall": 0, "van": 0}
	for d: Dictionary in new_props:
		var a: String = String(d["asset"])
		for k: String in fam.keys():
			if a.contains(k) or (k == "shelter" and a.contains("shelter")):
				fam[k] = int(fam[k]) + 1
	for k: String in fam.keys():
		check(int(fam[k]) > 0, "no %s placed" % k)
	# schema of every new instance: the keys the existing props carry
	for d: Dictionary in new_props:
		for key: String in ["kind", "asset", "file", "position", "yaw", "district", "side", "s_offset_m", "category", "tris_lod0", "tris_lod1", "materials"]:
			check(d.has(key), "%s misses key %s" % [String(d["asset"]), key])
		check(String(d["kind"]) == "prop", "%s is not kind prop" % String(d["asset"]))
	# the SHATO STEAK HOUSE sign: one instance, same place
	var shato: int = 0
	for i: int in range(mini(pre_n, inst.size())):
		var d: Dictionary = inst[i]
		if String(d["asset"]) == "sign_shato":
			shato += 1
			var p: Array = d["position"]
			check(Vector3(float(p[0]), float(p[1]), float(p[2])).distance_to(SHATO_POS) < 0.001, "the SHATO sign moved")
			check(absf(float(d["s_offset_m"]) - SHATO_S) < 0.001, "the SHATO sign s offset changed")
	check(shato == 1, "%d SHATO sign instances in the pre-existing range, expected 1" % shato)
	var pre_kinds: Dictionary = {}
	for i: int in range(mini(pre_n, inst.size())):
		var k: String = String((inst[i] as Dictionary)["kind"])
		pre_kinds[k] = int(pre_kinds.get(k, 0)) + 1
	metric("pre_buildings", int(pre_kinds.get("building", 0)))
	metric("pre_lod2_buildings", int(pre_kinds.get("building_lod2_only", 0)))
	var b_n: int = 214 - _depth_removed(l, "building")
	var l2_n: int = 379 - _depth_removed(l, "building_lod2_only")
	check(int(pre_kinds.get("building", 0)) == b_n and int(pre_kinds.get("building_lod2_only", 0)) == l2_n, "building counts changed: %s" % str(pre_kinds))
	check(int(pre_kinds.get("prop", 0)) == pre_n - b_n - l2_n, "prop count changed: %s" % str(pre_kinds))


func test_no_new_prop_in_the_road_corridor_or_the_forbidden_stretches() -> void:
	var l: Dictionary = _layout()
	var c: Dictionary = _centre()
	var half: float = float((c["samples"][0] as Dictionary)["width"]) * 0.5
	var worst: float = 1.0e9
	var shato_p: Vector2 = Vector2(SHATO_POS.x, SHATO_POS.z)
	var mosque_d: float = 0.0
	for d: Dictionary in _new_props(l):
		var p: Array = d["position"]
		var pp := Vector2(float(p[0]), float(p[2]))
		var dist: float = _dist_to_road(c, pp)
		worst = minf(worst, dist)
		check(dist > half + CORRIDOR_EXTRA_M, "%s at s=%.1f is %.2f m from the centreline, inside the road corridor (limit %.2f)" % [String(d["asset"]), float(d["s_offset_m"]), dist, half + CORRIDOR_EXTRA_M])
		var s: float = float(d["s_offset_m"])
		check(s >= 40.0 and s <= 1500.0, "%s at s=%.1f is on the start straight" % [String(d["asset"]), s])
		if String(d["side"]) == "left":
			check(s < 280.0 or s > 330.0, "%s at s=%.1f stands in front of the SHATO sign stretch (left, 280..330)" % [String(d["asset"]), s])
		check(pp.distance_to(shato_p) > 25.0, "%s is %.1f m from the SHATO sign" % [String(d["asset"]), pp.distance_to(shato_p)])
		if String(d["asset"]) == "yd_mosque":
			mosque_d = dist
			check(dist > 15.0, "the mosque is %.1f m from the road: not a back position" % dist)
			check(pp.distance_to(shato_p) > 150.0, "the mosque is %.0f m from the SHATO sign" % pp.distance_to(shato_p))
	metric("min_new_prop_distance_to_centreline_m", snappedf(worst, 0.01))
	metric("mosque_distance_to_centreline_m", snappedf(mosque_d, 0.1))
	# y follows the road: within 2.5 m of the centreline height at the same s (the mosque stands on terrain, the rest on the pavement)
	for d: Dictionary in _new_props(l):
		var s2: float = float(d["s_offset_m"])
		var y_road: float = float(((c["samples"] as Array)[int(s2 / float(c["sample_spacing_m"])) % (c["samples"] as Array).size()] as Dictionary)["pos"][1])
		var y: float = float((d["position"] as Array)[1])
		check(absf(y - y_road) < 2.5, "%s y=%.2f but the road is at %.2f" % [String(d["asset"]), y, y_road])


func _mesh_tris(root: Node) -> int:
	var n: int = 0
	if root is MeshInstance3D and (root as MeshInstance3D).mesh != null:
		n += (root as MeshInstance3D).mesh.get_faces().size() / 3
	for ch: Node in root.get_children():
		n += _mesh_tris(ch)
	return n


func _has_color(root: Node) -> bool:
	if root is MeshInstance3D and (root as MeshInstance3D).mesh != null:
		var m: Mesh = (root as MeshInstance3D).mesh
		for s: int in m.get_surface_count():
			var arr: Array = m.surface_get_arrays(s)
			if arr[Mesh.ARRAY_COLOR] == null:
				return false
		return true
	for ch: Node in root.get_children():
		if _has_color(ch):
			return true
	return false


func _count_shapes(root: Node) -> int:
	var n: int = 0
	if root is CollisionShape3D and (root as CollisionShape3D).shape != null:
		n += 1
	for ch: Node in root.get_children():
		n += _count_shapes(ch)
	return n


func test_every_new_asset_glb_loads_with_collider_lod1_and_budget() -> void:
	var l: Dictionary = _layout()
	var seen: Dictionary = {}
	for d: Dictionary in _new_props(l):
		var asset: String = String(d["asset"])
		if seen.has(asset):
			continue
		seen[asset] = true
		var file: String = String(d["file"]).get_file()
		var path: String = CityBuilder._prop_path(file)
		check(ResourceLoader.exists(path), "%s: GLB not found for CityBuilder (%s)" % [asset, file])
		var ps: PackedScene = load(path) as PackedScene
		check(ps != null, "%s: GLB does not load" % asset)
		if ps == null:
			continue
		var root: Node = ps.instantiate()
		var tris: int = _mesh_tris(root)
		var budget: int = MOSQUE_BUDGET if asset == "yd_mosque" else PROP_BUDGET
		check(tris > 100 and tris < budget, "%s: %d LOD0 triangles, budget %d" % [asset, tris, budget])
		check(tris == int(d["tris_lod0"]), "%s: layout says %d LOD0 tris, the GLB has %d" % [asset, int(d["tris_lod0"]), tris])
		check(_count_shapes(root) >= 1, "%s: no collision shape imported" % asset)
		check(_has_color(root), "%s: no vertex colours in the GLB" % asset)
		metric("tris_lod0_" + asset, tris)
		root.free()
		var lod_path: String = path.replace(".glb", "_lod1.glb")
		check(ResourceLoader.exists(lod_path), "%s: no LOD1 file" % asset)
		var lps: PackedScene = load(lod_path) as PackedScene
		if lps != null:
			var lroot: Node = lps.instantiate()
			var lt: int = _mesh_tris(lroot)
			check(lt > 0 and lt <= int(float(tris) * 0.25), "%s: LOD1 has %d tris, over 25 %% of the %d LOD0 triangles" % [asset, lt, tris])
			check(lt == int(d["tris_lod1"]), "%s: layout says %d LOD1 tris, the GLB has %d" % [asset, int(d["tris_lod1"]), lt])
			metric("tris_lod1_" + asset, lt)
			lroot.free()
		else:
			check(false, "%s: LOD1 does not load" % asset)
	check(seen.size() == EXPECT.size(), "%d distinct new assets, expected %d" % [seen.size(), EXPECT.size()])


func test_scene_builds_the_details_without_missing_props_or_unbound_materials() -> void:
	var track: CityBuilder = (load(SCENE_PATH) as PackedScene).instantiate() as CityBuilder
	add(track)
	await frames(2)
	var st: Dictionary = track.stats
	var l: Dictionary = _layout()
	var props: int = 0
	for v: Variant in l["instances"]:
		if String((v as Dictionary)["kind"]) == "prop":
			props += 1
	metric("prop_instances", int(st["prop_instances"]))
	metric("signs_dropped_overlap", int(st.get("signs_dropped_overlap", 0)))
	metric("missing_props", int(st["missing_props"]))
	check(int(st["missing_props"]) == 0, "CityBuilder reports %d missing props" % int(st["missing_props"]))
	check(int(st["prop_instances"]) + int(st.get("signs_dropped_overlap", 0)) == props, "CityBuilder built %d prop instances (+%d dropped signs) of %d in the layout" % [int(st["prop_instances"]), int(st.get("signs_dropped_overlap", 0)), props])
	check(MaterialLibrary.report_unbound().is_empty(), "unbound materials: %s" % str(MaterialLibrary.report_unbound()))
	for m: String in ["M_YD_Yellow", "M_YD_Turquoise", "M_YD_Cream", "M_YD_VanWhite", "M_YD_VanBlue", "M_YD_Glass", "M_YD_BoardBlue", "M_YD_Lead", "M_YD_FruitRed"]:
		check(MaterialLibrary.is_bound(m), "material %s is not wired into MaterialLibrary" % m)
	# the new props really became multimeshes in the Props node
	var names: int = 0
	for n: Node in track.get_node("Geometry/Props").get_children():
		if String(n.name).contains("prop_yd_"):
			names += 1
	metric("yd_multimesh_nodes", names)
	check(names >= 9 * 2, "only %d prop_yd_ multimesh nodes (each of the 9 assets has a near and a far LOD1 node)" % names)
	await cleanup([track])
