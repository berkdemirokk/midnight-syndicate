extends "res://tests/test_case.gd"
## Galata identity pass (assets_src/world/tracks/istanbul_galata/place_identity.py): stone apartment blocks of the modular Istanbul kit
## stand in for the first-generation market shophouses of Bankalar (most), Kule and Kaldirim (about half); Rihtim and Pazar keep their
## market / warehouse blocks. Same pose: the footprints do not overlap each other, the front corners keep the old clearance to the
## centreline, and the signs of the swapped blocks hang on the new blocks' facades.

const LAYOUT_PATH: String = "res://assets/world/istanbul_galata/istanbul_galata_layout.json"
const CENTRE_PATH: String = "res://assets/world/istanbul_galata/istanbul_galata_centerline.json"
const KIT_CATALOG: String = "res://assets/world/yildirim/kit/catalog.json"
const NEW_TYPES: Array[String] = ["bld_tk_a1", "bld_tk_a2", "bld_tk_a3", "bld_ns_a1", "bld_ns_a2", "bld_ns_a3", "bld_ns_a4", "bld_apt_a1", "bld_dd_g1", "bld_dd_g2"]
const MARKET: Array[String] = ["bld_market_01_a", "bld_market_01_b", "bld_market_02_a", "bld_market_02_b"]
const MIN_FIRST_ROW: Dictionary = {"bankalar": 15, "kule": 4, "kaldirim": 8}
const MAX_BASELINE_OVERLAPS: int = 30  ## first-row / LOD2-only filler pairs that already overlapped in the generated layout (lane ends)
const MIN_FRONT_CLEARANCE_M: float = 8.4
const MIN_SIGNS_ON_NEW: int = 25
const MAX_RUN_OF_ONE_TYPE: int = 2


func _json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


func _local(b: Dictionary, p: Array) -> Vector3:
	var bp: Array = b["position"]
	var yaw: float = float(b["yaw"])
	var dx: float = float(p[0]) - float(bp[0])
	var dz: float = float(p[2]) - float(bp[2])
	return Vector3(dx * cos(yaw) - dz * sin(yaw), float(p[1]) - float(bp[1]), dx * sin(yaw) + dz * cos(yaw))


func _corners(b: Dictionary) -> Array[Vector2]:
	var bp: Array = b["position"]
	var yaw: float = float(b["yaw"])
	var w: float = float(b["width_m"])
	var d: float = float(b["depth_m"])
	var out: Array[Vector2] = []
	for c: Vector2 in [Vector2(-w / 2.0, 0.0), Vector2(w / 2.0, 0.0), Vector2(w / 2.0, -d), Vector2(-w / 2.0, -d)]:
		out.append(Vector2(float(bp[0]) + cos(yaw) * c.x + sin(yaw) * c.y, float(bp[2]) - sin(yaw) * c.x + cos(yaw) * c.y))
	return out


func _overlap(a: Array[Vector2], b: Array[Vector2]) -> bool:
	for poly: Array[Vector2] in [a, b]:
		for i: int in 4:
			var e: Vector2 = poly[(i + 1) % 4] - poly[i]
			var n: Vector2 = Vector2(-e.y, e.x).normalized()
			var amin: float = INF
			var amax: float = -INF
			var bmin: float = INF
			var bmax: float = -INF
			for p: Vector2 in a:
				amin = minf(amin, p.dot(n))
				amax = maxf(amax, p.dot(n))
			for p: Vector2 in b:
				bmin = minf(bmin, p.dot(n))
				bmax = maxf(bmax, p.dot(n))
			if amax <= bmin or bmax <= amin:
				return false
	return true


func test_swap_counts_per_district() -> void:
	var lay: Dictionary = _json(LAYOUT_PATH)
	var first: Dictionary = {}
	var market: Dictionary = {}
	var second_new: int = 0
	for v: Variant in lay.get("instances", []):
		var d: Dictionary = v
		var kind: String = String(d["kind"])
		if not kind.begins_with("building"):
			continue
		var a: String = String(d["asset"])
		var dist: String = String(d["district"])
		if kind == "building":
			if NEW_TYPES.has(a):
				first[dist] = int(first.get(dist, 0)) + 1
			elif MARKET.has(a):
				market[dist] = int(market.get(dist, 0)) + 1
		elif NEW_TYPES.has(a):
			second_new += 1
	metric("galata_first_row_swapped", first)
	metric("galata_first_row_market_left", market)
	for dist: String in MIN_FIRST_ROW:
		check(int(first.get(dist, 0)) >= int(MIN_FIRST_ROW[dist]), "%s has %d stone apartment blocks in the first row, expected at least %d" % [dist, int(first.get(dist, 0)), int(MIN_FIRST_ROW[dist])])
	check(int(first.get("rihtim", 0)) == 0 and int(first.get("pazar", 0)) == 0, "rihtim and pazar keep their market blocks, got %s" % str(first))
	check(int(market.get("rihtim", 0)) > 0 and int(market.get("pazar", 0)) > 0, "market blocks remain in rihtim and pazar")
	check(second_new >= 20, "second row got %d stone blocks, expected at least 20" % second_new)


func test_footprints_and_facade_line() -> void:
	var lay: Dictionary = _json(LAYOUT_PATH)
	var cl: Dictionary = _json(CENTRE_PATH)
	var cat: Dictionary = {}
	for v: Variant in _json(KIT_CATALOG).get("buildings", []):
		cat[String((v as Dictionary)["id"])] = v
	var pts: Array[Vector2] = []
	for sv: Variant in cl.get("samples", []):
		var p: Array = (sv as Dictionary)["pos"]
		pts.append(Vector2(float(p[0]), float(p[2])))
	var all: Array[Dictionary] = []
	var firsts: Array[Dictionary] = []
	for v: Variant in lay.get("instances", []):
		var d: Dictionary = v
		if String(d["kind"]).begins_with("building"):
			all.append(d)
			if String(d["kind"]) == "building":
				firsts.append(d)
			if NEW_TYPES.has(String(d["asset"])):
				var e: Dictionary = cat[String(d["asset"])]
				check(absf(float(d["width_m"]) - float(e["width"])) < 0.01 and absf(float(d["depth_m"]) - float(e["depth"])) < 0.01 and absf(float(d["height_m"]) - float(e["height"])) < 0.01, "%s record dimensions match the catalog" % String(d["asset"]))
	var rects: Array = []
	for d: Dictionary in all:
		rects.append(_corners(d))
	var overlaps: int = 0
	var first_overlaps: int = 0
	for i: int in all.size():
		for j: int in range(i + 1, all.size()):
			if _overlap(rects[i], rects[j]):
				overlaps += 1
				if String(all[i]["kind"]) == "building" and String(all[j]["kind"]) == "building":
					first_overlaps += 1
	metric("galata_footprint_overlaps", [first_overlaps, overlaps])
	check(first_overlaps == 0, "%d first-row footprints overlap each other" % first_overlaps)
	check(overlaps <= MAX_BASELINE_OVERLAPS, "%d footprint overlaps, the generated layout had %d (lane-end fillers)" % [overlaps, MAX_BASELINE_OVERLAPS])
	var worst: float = INF
	for d: Dictionary in firsts:
		var c: Array[Vector2] = _corners(d)
		for k: int in 2:
			var best: float = INF
			for p: Vector2 in pts:
				best = minf(best, p.distance_to(c[k]))
			worst = minf(worst, best)
	metric("galata_min_front_corner_clearance_m", snappedf(worst, 0.01))
	check(worst >= MIN_FRONT_CLEARANCE_M, "a first-row front corner is %.2f m from the centreline, the facade line must stay at %.1f m or more" % [worst, MIN_FRONT_CLEARANCE_M])


func test_no_long_runs_of_one_type() -> void:
	var lay: Dictionary = _json(LAYOUT_PATH)
	var rows: Dictionary = {}
	for v: Variant in lay.get("instances", []):
		var d: Dictionary = v
		if String(d["kind"]) == "building" and String(d["district"]) == "bankalar":
			var key: String = String(d["side"])
			if not rows.has(key):
				rows[key] = []
			(rows[key] as Array).append([float(d["s_offset_m"]), String(d["asset"])])
	for side: String in rows:
		var arr: Array = rows[side]
		arr.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
		var run: int = 1
		var worst: int = 1
		for i: int in range(1, arr.size()):
			run = run + 1 if String((arr[i] as Array)[1]) == String((arr[i - 1] as Array)[1]) else 1
			worst = maxi(worst, run)
		check(worst <= MAX_RUN_OF_ONE_TYPE, "bankalar %s side has a run of %d blocks of one type" % [side, worst])


func test_signs_hang_on_new_facades() -> void:
	var lay: Dictionary = _json(LAYOUT_PATH)
	var news: Array[Dictionary] = []
	var signs: Array[Dictionary] = []
	for v: Variant in lay.get("instances", []):
		var d: Dictionary = v
		if String(d["kind"]) == "building" and NEW_TYPES.has(String(d["asset"])):
			news.append(d)
		elif String(d["kind"]) == "prop" and bool(d.get("sign", false)) and not bool(d.get("rooftop", false)):
			signs.append(d)
	var on_new: int = 0
	for s: Dictionary in signs:
		for b: Dictionary in news:
			if String(b["side"]) != String(s["side"]):
				continue
			var l: Vector3 = _local(b, s["position"])
			if absf(l.x) <= float(b["width_m"]) / 2.0 and l.z >= -0.1 and l.z <= 1.8:
				on_new += 1
				check(absf(l.x) <= float(b["width_m"]) / 2.0 - 0.3, "a sign sits at the edge of its block (x %.2f of half width %.2f)" % [l.x, float(b["width_m"]) / 2.0])
				check(l.y > 2.5 and l.y < float(b["height_m"]), "a sign sits at height %.2f on a %.1f m block" % [l.y, float(b["height_m"])])
				break
	metric("galata_signs_on_new_blocks", on_new)
	check(on_new >= MIN_SIGNS_ON_NEW, "%d signs on the new blocks, expected at least %d" % [on_new, MIN_SIGNS_ON_NEW])
	# no sign or facade air-conditioner is left floating inside a new block's footprint behind its facade
	for b: Dictionary in news:
		for v: Variant in lay.get("instances", []):
			var p: Dictionary = v
			if String(p["kind"]) != "prop" or String(p["asset"]) != "street_ac_unit":
				continue
			var l: Vector3 = _local(b, p["position"])
			check(not (absf(l.x) < float(b["width_m"]) / 2.0 - 0.1 and l.z < -0.3 and l.z > -float(b["depth_m"]) + 0.1 and l.y < float(b["height_m"])), "an air-conditioner stands inside the new block %s at s %.1f" % [String(b["asset"]), float(b["s_offset_m"])])
