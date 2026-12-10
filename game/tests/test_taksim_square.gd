extends "res://tests/test_case.gd"
## Taksim meydan square (assets_src/world/kit_landmarks/build_taksim_square.py, plan in tracks/istanbul_taksim/taksim_square_plan.py,
## layout patch apply_square.py): the left side of the apron stretch (s 1915..2050 since the 12.6 m road; 1903..2048 before) is an open city square with a stone apron in six
## tiles, a guard wall of bollards, ONE monument, a short heritage tram line with ONE vintage car, lamp standards, benches, planters and
## kiosks, backed by a row of blocks. Asset contract (files import, one library material per surface, colliders, triangle budgets),
## layout (instances present, the old frontage gone, everything outside the race corridor) and scene (built, no missing prop, no
## unbound material, colliders where they should be).

const SCENE_PATH: String = "res://world/istanbul_taksim/istanbul_taksim.tscn"
const LAYOUT_PATH: String = "res://assets/world/istanbul_taksim/istanbul_taksim_layout.json"
const CENTRE_PATH: String = "res://assets/world/istanbul_taksim/istanbul_taksim_centerline.json"
const REPORT_PATH: String = "res://assets/world/kits/landmarks/landmark_taksim_square_report.json"
const KIT: String = "res://assets/world/kits/istanbul/prop_taksim_square_"
## 12.6 m road and S-bend of 2026-12-08: the plaza moved (taksim_square_plan.py PLAZA_S0/S1, apply_square.py BLD_REMOVE_S)
const PLAZA_S0: float = 1915.0
const PLAZA_S1: float = 2050.4
const BLD_REMOVE_S0: float = 1916.5
const BLD_REMOVE_S1: float = 2048.4
const TILES: int = 6
const BUDGET: Dictionary = {"apron": 4000, "monument": 12000, "tram": 6000, "tramline": 5000, "lamp": 1200, "bench": 600, "planter": 1500, "kiosk": 1000}


func _layout() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(LAYOUT_PATH))


func _square_props() -> Array:
	var out: Array = []
	for v: Variant in _layout()["instances"]:
		var d: Dictionary = v
		if bool(d.get("square", false)) and String(d["kind"]) == "prop":
			out.append(d)
	return out


func _files() -> Array[String]:
	var out: Array[String] = []
	for k: int in TILES:
		out.append("apron_%02d" % k)
	out.append_array(["monument", "tram", "tramline", "lamp", "bench", "planter", "kiosk"])
	return out


func test_assets_import_and_follow_the_kit_contract() -> void:
	var rep: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(REPORT_PATH))["assets"]
	for name: String in _files():
		var path: String = KIT + name + ".glb"
		check(ResourceLoader.exists(path), "%s is not imported" % path)
		if not ResourceLoader.exists(path):
			continue
		var root: Node3D = (load(path) as PackedScene).instantiate() as Node3D
		var surfaces: int = 0
		var shapes: int = 0
		var bad: Array[String] = []
		for n: Node in root.find_children("*", "", true, false):
			if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
				var mesh: Mesh = (n as MeshInstance3D).mesh
				for s: int in mesh.get_surface_count():
					surfaces += 1
					var m: Material = mesh.surface_get_material(s)
					var mn: String = m.resource_name if m != null else ""
					if not MaterialLibrary.is_bound(mn):
						bad.append(mn)
			elif n is CollisionShape3D and (n as CollisionShape3D).shape != null:
				shapes += 1
		root.free()
		check(surfaces >= (2 if name == "bench" else 3), "%s has %d surfaces (a flat single-material prop is not a final asset)" % [name, surfaces])
		check(bad.is_empty(), "%s uses materials with no library slot: %s" % [name, str(bad)])
		var budget: int = int(BUDGET["apron" if name.begins_with("apron") else name])
		var tris: int = int((rep[name] as Dictionary)["lod0"]["tris"])
		metric("tris_" + name, tris)
		check(tris > 100 and tris <= budget, "%s LOD0 %d tris outside 100..%d" % [name, tris, budget])
		if name.begins_with("apron") or name == "monument" or name == "tram":
			check(shapes >= 1, "%s ships no collider (-convcolonly)" % name)
		if rep[name].has("lod1"):
			check(ResourceLoader.exists(KIT + name + "_lod1.glb"), "%s lists a LOD1 that is not imported" % name)
			check(int((rep[name] as Dictionary)["lod1"]["tris"]) < tris, "%s LOD1 is not lighter than LOD0" % name)


func test_layout_has_the_square_and_not_the_old_frontage() -> void:
	var props: Array = _square_props()
	var count: Dictionary = {}
	for v: Variant in props:
		var k: String = String((v as Dictionary)["asset"]).trim_prefix("taksim_square_")
		if k.begins_with("apron"):
			k = "apron"
		count[k] = int(count.get(k, 0)) + 1
	metric("square_props", props.size())
	check(int(count.get("apron", 0)) == TILES, "apron tiles %d" % int(count.get("apron", 0)))
	check(int(count.get("monument", 0)) == 1, "exactly one monument, got %d" % int(count.get("monument", 0)))
	check(int(count.get("tram", 0)) == 1, "exactly one tram car, got %d" % int(count.get("tram", 0)))
	check(int(count.get("tramline", 0)) == 1, "one tram line, got %d" % int(count.get("tramline", 0)))
	check(int(count.get("lamp", 0)) >= 6, "lamp standards %d" % int(count.get("lamp", 0)))
	check(int(count.get("planter", 0)) >= 4, "planters %d" % int(count.get("planter", 0)))
	check(int(count.get("bench", 0)) >= 4, "benches %d" % int(count.get("bench", 0)))
	check(int(count.get("kiosk", 0)) >= 1, "kiosks %d" % int(count.get("kiosk", 0)))
	var lay: Dictionary = _layout()
	var backdrop: int = 0
	var old_frontage: int = 0
	var lights: int = 0
	for v: Variant in lay["instances"]:
		var d: Dictionary = v
		if String(d["kind"]) == "building" or String(d["kind"]) == "building_lod2_only":
			var s: float = float(d["s_offset_m"])
			if bool(d.get("backdrop", false)):
				backdrop += 1
			elif String(d.get("side", "")) == "left" and String(d.get("district", "")) == "meydan" and s > BLD_REMOVE_S0 and s < BLD_REMOVE_S1:
				old_frontage += 1
		elif String(d["kind"]) == "prop" and String(d.get("side", "")) == "left" and not bool(d.get("square", false)):
			var s2: float = float(d["s_offset_m"])
			if String(d.get("category", "")) in ["sign", "street", "street_far", "street_wall"] and s2 > PLAZA_S0 and s2 < BLD_REMOVE_S1:
				old_frontage += 1
	for lt: Variant in lay["lights"]:
		if String((lt as Dictionary).get("source", "")) == "square_accent":
			lights += 1
	metric("backdrop_blocks", backdrop)
	check(old_frontage == 0, "%d left-side frontage buildings / shop signs / street props still stand on the square" % old_frontage)
	check(backdrop >= 8, "only %d backdrop blocks frame the square" % backdrop)
	check(lights == 2, "the monument needs its two accent spots, got %d" % lights)


## Everything of the square keeps clear of the race corridor: tile and prop origins, the guard wall line and the backdrop blocks.
func test_square_is_clear_of_the_corridor() -> void:
	var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CENTRE_PATH))
	var samples: Array = c["samples"]
	var lay: Dictionary = _layout()
	var worst: float = INF
	var n: int = 0
	for v: Variant in lay["instances"]:
		var d: Dictionary = v
		if not bool(d.get("square", false)):
			continue
		var p: Array = d["position"]
		var best: float = INF
		for sv: Variant in samples:
			var q: Array = (sv as Dictionary)["pos"]
			best = minf(best, Vector2(float(p[0]) - float(q[0]), float(p[2]) - float(q[2])).length())
		n += 1
		worst = minf(worst, best)
		var min_d: float = 9.0 if String(d["kind"]) == "prop" else 40.0  # blocks stand far back on the other side of the square
		check(best >= min_d, "%s at s=%.0f is only %.1f m from the centreline (min %.0f)" % [d["asset"], float(d["s_offset_m"]), best, min_d])
	metric("square_instances_checked", n)
	metric("closest_to_centreline_m", snappedf(worst, 0.1))


func _load_track() -> CityBuilder:
	var t: CityBuilder = (load(SCENE_PATH) as PackedScene).instantiate() as CityBuilder
	add(t)
	return t


func test_scene_builds_the_square_with_colliders() -> void:
	var track: CityBuilder = await _load_track()
	await frames(2)
	var st: Dictionary = track.stats
	check(int(st["missing_props"]) == 0, "%d props missing" % int(st["missing_props"]))
	check(MaterialLibrary.report_unbound().is_empty(), "unbound materials: %s" % str(MaterialLibrary.report_unbound()))
	var pushed: Array = []
	for pv: Variant in st["corridor_pushes"]:
		var pd: Dictionary = pv
		var s: float = float(pd["s"])
		if s > PLAZA_S0 - 30.0 and s < PLAZA_S1 + 30.0:
			pushed.append(pd)
	metric("corridor_pushes_near_square", pushed.size())
	check(pushed.is_empty(), "the corridor pushed blocks near the square: %s" % str(pushed))
	var seen: Dictionary = {}
	for mm: Node in track.find_children("*", "MultiMeshInstance3D", true, false):
		var nm: String = String(mm.name)
		if nm.contains("taksim_square_"):
			seen[nm] = true
	var names: String = ",".join(PackedStringArray(seen.keys()))
	for needed: String in ["prop_taksim_square_monument", "prop_taksim_square_tram_", "prop_taksim_square_tramline", "prop_taksim_square_apron_00", "prop_taksim_square_apron_05", "prop_taksim_square_lamp", "prop_taksim_square_kiosk"]:
		check(names.contains(needed), "no MultiMesh built for %s" % needed)
	var layout: Dictionary = _layout()
	var mon: Vector3 = Vector3.ZERO
	var tram: Vector3 = Vector3.ZERO
	for v: Variant in layout["instances"]:
		var d: Dictionary = v
		if String(d["asset"]) == "taksim_square_monument":
			var p: Array = d["position"]
			mon = Vector3(float(p[0]), float(p[1]), float(p[2]))
		elif String(d["asset"]) == "taksim_square_tram":
			var p2: Array = d["position"]
			tram = Vector3(float(p2[0]), float(p2[1]), float(p2[2]))
	var space: PhysicsDirectSpaceState3D = track.get_world_3d().direct_space_state
	var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(mon + Vector3(0.0, 12.0, 0.0), mon + Vector3(0.0, -2.0, 0.0)))
	check(not hit.is_empty() and (hit["position"] as Vector3).y > mon.y + 4.0, "the monument pedestal has no collider: %s" % str(hit))
	var hit2: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(tram + Vector3(0.0, 8.0, 0.0), tram + Vector3(0.0, -2.0, 0.0)))
	check(not hit2.is_empty() and (hit2["position"] as Vector3).y > tram.y + 2.0, "the tram car has no collider: %s" % str(hit2))
	# the guard wall: the road already has a kerb wall (lateral 7.1 on the 12.6 m road), so cast from the plaza side: a ray from
	# lateral 11 at 1 m height towards the road, every 4 m across the square, must stop at the new wall (lateral 10.15..10.55) first
	var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CENTRE_PATH))
	var step: float = float(c["sample_spacing_m"])
	var tested: int = 0
	var gaps: int = 0
	var lo: float = INF
	var hi: float = 0.0
	var s_m: float = PLAZA_S0 + 1.0
	while s_m < PLAZA_S1 - 1.0:
		var sd: Dictionary = (c["samples"] as Array)[int(round(s_m / step)) % (c["samples"] as Array).size()]
		var pa: Array = sd["pos"]
		var ra: Array = sd["right"]
		var right: Vector3 = Vector3(float(ra[0]), 0.0, float(ra[2])).normalized()
		var o: Vector3 = Vector3(float(pa[0]), float(pa[1]) + 1.0, float(pa[2])) - right * 11.0
		var h: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + right * 8.0))
		tested += 1
		if h.is_empty():
			gaps += 1
		else:
			var lateral: float = 11.0 - o.distance_to(h["position"] as Vector3)
			lo = minf(lo, lateral)
			hi = maxf(hi, lateral)
		s_m += 4.0
	metric("guard_wall_rays", tested)
	metric("guard_wall_lateral_min_m", snappedf(lo, 0.01))
	metric("guard_wall_lateral_max_m", snappedf(hi, 0.01))
	check(gaps == 0, "%d of %d rays across the square found no guard wall" % [gaps, tested])
	check(lo >= 10.05 and hi <= 10.6, "the guard wall stands at lateral %.2f..%.2f m, expected 10.05..10.6" % [lo, hi])
	await cleanup([track])
