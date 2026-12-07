extends "res://tests/test_case.gd"
## Dolapdere building families and props (assets_src/world/kit_istanbul_modular bld_dd_*, assets_src/world/tracks/istanbul_dolapdere props):
## F workshop shed rows, G late-Ottoman stone/brick blocks, H 1970s apartman; twelve Turkish fascia signs, workshop props, stone retaining walls
## and a stepped lane. Every file loads, the building GLBs have the same node structure as bld_apt_a1 (LOD0/LOD1/LOD2, collider, anchors),
## triangle budgets hold, the catalogs match the files, and the old bld_apt entries are still there.

const KIT_DIR: String = "res://assets/world/yildirim/kit/"
const PROP_DIR: String = "res://assets/world/kits/props/"
const KIT_CATALOG: String = KIT_DIR + "catalog.json"
const PROP_CATALOG: String = "res://assets/world/istanbul_dolapdere/catalog.json"
const BUILDINGS: Array[String] = ["bld_dd_f1", "bld_dd_f2", "bld_dd_g1", "bld_dd_g2", "bld_dd_h1", "bld_dd_h2"]
const OLD_BUILDINGS: Array[String] = ["bld_apt_a1", "bld_apt_a2", "bld_apt_b1", "bld_apt_b2", "bld_apt_c1", "bld_apt_c2", "bld_apt_d1", "bld_apt_d2", "bld_apt_e1", "bld_apt_e2"]
const LOD0_MAX: int = 9500
const LOD0_MIN: int = 3000
const LOD1_RATIO_MAX: float = 0.30
const LOD2_TRIS: int = 10
const SIGNS: Dictionary = {
	"sign_box_dd_yesilvadi_oto_yedek_8m": "Yeşilvadi Oto Yedek",
	"sign_box_dd_arslantas_egzoz_8m": "Arslantaş Egzoz",
	"sign_box_dd_bereket_lastik_4m": "Bereket Lastik",
	"sign_box_dd_kirmizi_cekic_kaporta_8m": "Kırmızı Çekiç Kaporta",
	"sign_box_dd_dereboyu_bakkal_4m": "Dereboyu Bakkal",
	"sign_box_dd_ustalar_cay_ocagi_8m": "Ustalar Çay Ocağı",
	"sign_box_dd_gunes_rot_balans_8m": "Güneş Rot Balans",
	"sign_box_dd_karakus_yedek_parca_8m": "Karakuş Yedek Parça",
	"sign_box_dd_tepebasi_ekmek_firini_8m": "Tepebaşı Ekmek Fırını",
	"sign_box_dd_cinaralti_kirtasiye_8m": "Çınaraltı Kırtasiye",
	"sign_box_dd_nalbant_kaynak_atolyesi_8m": "Nalbant Kaynak Atölyesi",
	"sign_box_dd_sazlidere_oto_elektrik_8m": "Sazlıdere Oto Elektrik",
}
const PROPS: Array[String] = ["dd_tyre_stack_3", "dd_tyre_stack_5", "dd_tyre_stack_8", "dd_oil_drum_group", "dd_parts_shelf", "dd_hand_cart",
		"dd_engine_block_pallet", "dd_retaining_wall_2m", "dd_retaining_wall_4m", "dd_stepped_lane"]
const COLLIDER_PROPS: Array[String] = ["dd_tyre_stack_3", "dd_tyre_stack_5", "dd_tyre_stack_8", "dd_oil_drum_group", "dd_parts_shelf", "dd_hand_cart",
		"dd_engine_block_pallet", "dd_retaining_wall_2m", "dd_retaining_wall_4m", "dd_stepped_lane"]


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


func _find(root: Node, node_name: String) -> Node:
	return root.find_child(node_name, true, false)


func _count_class(root: Node, cls: String) -> int:
	var n: int = 0
	for c: Node in root.find_children("*", cls, true, false):
		n += 1
	return n


func test_catalog_entries_match_files() -> void:
	var cat: Dictionary = _json(KIT_CATALOG)
	var ents: Dictionary = _by_id(cat.get("buildings", []))
	for id: String in OLD_BUILDINGS:
		check(ents.has(id), "existing catalog entry %s is gone" % id)
	check(ents.size() >= OLD_BUILDINGS.size() + BUILDINGS.size(), "catalog has %d buildings, expected at least %d" % [ents.size(), OLD_BUILDINGS.size() + BUILDINGS.size()])   # later families (bld_tk_*, bld_ns_*) are added beside them
	var kinds: Dictionary = {}
	for id: String in BUILDINGS:
		check(ents.has(id), "catalog has no entry %s" % id)
		if not ents.has(id):
			continue
		var e: Dictionary = ents[id]
		check(String(e["file"]) == id + ".glb", "%s file field is %s" % [id, String(e["file"])])
		check(FileAccess.file_exists(KIT_DIR + String(e["file"])), "%s file is missing" % id)
		check(String(e["type"]) == "bld_dd", "%s type is %s" % [id, String(e["type"])])
		for t: Variant in e["impostor_textures"]:
			var p: String = (KIT_DIR + String(t)).simplify_path()
			check(FileAccess.file_exists(p), "%s impostor texture %s is missing" % [id, p])
		var anchors: Array = e["anchors"]
		var signs: int = 0
		for a: Variant in anchors:
			if String((a as Dictionary)["name"]).begins_with("anchor_sign_"):
				signs += 1
		check(signs >= 1, "%s has no anchor_sign_* for the shop signs" % id)
		for m: Variant in e["materials"]:
			check(MaterialLibrary.is_bound(String(m)), "%s uses material %s that MaterialLibrary does not know" % [id, String(m)])
		kinds[id.substr(7, 1)] = true
	check(kinds.size() == 3, "families present: %s, expected f, g, h" % str(kinds.keys()))
	var rep: Dictionary = _json(KIT_DIR + "report.json")
	for id: String in BUILDINGS:
		check((rep.get("buildings", {}) as Dictionary).has(id), "report.json has no entry %s" % id)


func test_building_glbs_have_the_kit_structure() -> void:
	var cat: Dictionary = _json(KIT_CATALOG)
	var ents: Dictionary = _by_id(cat.get("buildings", []))
	var ref: Node = _instance(KIT_DIR + "bld_apt_a1.glb")
	var ref_kids: Array[String] = []
	var ref_inner: Node = ref.get_child(0)
	for c: Node in ref_inner.get_children():
		if not String(c.name).begins_with("anchor_"):
			ref_kids.append(String(c.name).replace("bld_apt_a1", "ID"))
	ref_kids.sort()
	for id: String in BUILDINGS:
		var root: Node = _instance(KIT_DIR + id + ".glb")
		if root == null:
			continue
		var e: Dictionary = ents[id]
		var inner: Node = root.get_child(0)
		var kids: Array[String] = []
		for c: Node in inner.get_children():
			if not String(c.name).begins_with("anchor_"):
				kids.append(String(c.name).replace(id, "ID"))
		kids.sort()
		check(kids == ref_kids, "%s children %s differ from bld_apt_a1 %s" % [id, str(kids), str(ref_kids)])
		var lods: Array[MeshInstance3D] = []
		for k: int in 3:
			var mi: MeshInstance3D = _find(root, "LOD%d" % k) as MeshInstance3D
			check(mi != null and mi.mesh != null, "%s has no LOD%d mesh" % [id, k])
			if mi != null and mi.mesh != null:
				lods.append(mi)
		if lods.size() == 3:
			var t0: int = _tris(lods[0])
			var t1: int = _tris(lods[1])
			var t2: int = _tris(lods[2])
			metric(id + "_tris", [t0, t1, t2])
			check(t0 == int((e["tris"] as Dictionary)["LOD0"]), "%s LOD0 %d tris, catalog says %d" % [id, t0, int((e["tris"] as Dictionary)["LOD0"])])
			check(t1 == int((e["tris"] as Dictionary)["LOD1"]), "%s LOD1 %d tris, catalog says %d" % [id, t1, int((e["tris"] as Dictionary)["LOD1"])])
			check(t0 >= LOD0_MIN and t0 < LOD0_MAX, "%s LOD0 %d tris outside %d..%d" % [id, t0, LOD0_MIN, LOD0_MAX])
			check(float(t1) <= LOD1_RATIO_MAX * float(t0), "%s LOD1 %d tris is more than %.0f%% of LOD0 %d" % [id, t1, LOD1_RATIO_MAX * 100.0, t0])
			check(t2 == LOD2_TRIS, "%s LOD2 impostor has %d tris, expected %d" % [id, t2, LOD2_TRIS])
			var box: AABB = lods[0].get_aabb()
			check(absf(box.size.x - float(e["width"])) < 0.06 and absf(box.size.y - float(e["height"])) < 0.06 and absf(box.size.z - float(e["depth"])) < 0.06,
					"%s LOD0 AABB %s differs from catalog %.2f x %.2f x %.2f" % [id, str(box.size), float(e["width"]), float(e["height"]), float(e["depth"])])
		check(_count_class(root, "StaticBody3D") == 1 and _count_class(root, "CollisionShape3D") == 1, "%s needs exactly one collider body" % id)
		for a: Variant in e["anchors"]:
			check(_find(root, String((a as Dictionary)["name"])) != null, "%s anchor %s is not in the GLB" % [id, String((a as Dictionary)["name"])])
		root.free()
	ref.free()


func test_old_blocks_keep_their_numbers() -> void:
	# the existing blocks keep their catalog numbers (the Yildirim layout depends on them)
	# LOD1 984 -> 1420 on 2026-12-07: Low-preset window reveals, heads and sills (dd_families.lod1_*); LOD0 and footprint unchanged
	var ents: Dictionary = _by_id(_json(KIT_CATALOG).get("buildings", []))
	var a1: Dictionary = ents.get("bld_apt_a1", {})
	check(a1.has("tris") and int((a1["tris"] as Dictionary)["LOD0"]) == 5984 and int((a1["tris"] as Dictionary)["LOD1"]) == 1420, "bld_apt_a1 triangle count changed")
	check(a1.has("width") and absf(float(a1["width"]) - 11.4) < 0.001, "bld_apt_a1 width changed")


func test_signs_load_with_lod1() -> void:
	var cat: Dictionary = _json(PROP_CATALOG)
	var items: Dictionary = _by_id(cat.get("items", []))
	for sid: String in SIGNS:
		check(items.has(sid), "prop catalog has no %s" % sid)
		if not items.has(sid):
			continue
		var it: Dictionary = items[sid]
		var f: String = String(it["file"])
		check(f == "prop_" + sid + ".glb", "%s file field is %s" % [sid, f])
		check(String(it["category"]) == "sign", "%s category %s" % [sid, String(it["category"])])
		check(String(it["notes"]).contains(String(SIGNS[sid])), "%s notes do not carry the name '%s': %s" % [sid, String(SIGNS[sid]), String(it["notes"])])
		check(it["lod1_file"] != null and ResourceLoader.exists(PROP_DIR + String(it["lod1_file"])), "%s has no LOD1 file" % sid)
		var w: float = 8.0 if sid.ends_with("_8m") else 4.0
		check(absf(float((it["size"] as Array)[0]) - w) < 0.05, "%s is %.2f m wide, name says %.0f" % [sid, float((it["size"] as Array)[0]), w])
		var root: Node = _instance(PROP_DIR + f)
		if root == null:
			continue
		var tris: int = 0
		for mi: Node in root.find_children("*", "MeshInstance3D", true, false):
			tris += _tris(mi as MeshInstance3D)
		check(tris == int(it["tris"]), "%s has %d tris, catalog says %d" % [sid, tris, int(it["tris"])])
		check(tris > 0 and tris < 4000, "%s %d tris" % [sid, tris])
		check(bool(it["emissive"]), "%s should be emissive neon" % sid)
		root.free()
		var lod: Node = _instance(PROP_DIR + String(it["lod1_file"]))
		if lod != null:
			var t1: int = 0
			for mi: Node in lod.find_children("*", "MeshInstance3D", true, false):
				t1 += _tris(mi as MeshInstance3D)
			check(t1 == int(it["lod1_tris"]) and t1 > 0 and t1 < tris, "%s LOD1 %d tris (catalog %d, LOD0 %d)" % [sid, t1, int(it["lod1_tris"]), tris])
			lod.free()
	check(SIGNS.size() == 12, "twelve Dolapdere names expected")


func test_workshop_and_stone_props_load_with_colliders() -> void:
	var items: Dictionary = _by_id(_json(PROP_CATALOG).get("items", []))
	for pid: String in PROPS:
		check(items.has(pid), "prop catalog has no %s" % pid)
		if not items.has(pid):
			continue
		var it: Dictionary = items[pid]
		var root: Node = _instance(PROP_DIR + String(it["file"]))
		if root == null:
			continue
		var tris: int = 0
		for mi: Node in root.find_children("*", "MeshInstance3D", true, false):
			tris += _tris(mi as MeshInstance3D)
		check(tris == int(it["tris"]), "%s has %d tris, catalog says %d" % [pid, tris, int(it["tris"])])
		check(tris > 100 and tris < 2000, "%s %d tris outside 100..2000" % [pid, tris])
		if COLLIDER_PROPS.has(pid):
			check(_count_class(root, "CollisionShape3D") >= 1, "%s has no collision shape" % pid)
			check(int(it["collider_tris"]) > 0, "%s catalog collider_tris is 0" % pid)
		if it["lod1_file"] != null:
			check(ResourceLoader.exists(PROP_DIR + String(it["lod1_file"])), "%s LOD1 file missing" % pid)
		for m: Variant in it["materials"]:
			if String(m) != "M_Collider":
				check(MaterialLibrary.is_bound(String(m)), "%s uses material %s that MaterialLibrary does not know" % [pid, String(m)])
		root.free()
	# sizes the layout relies on
	var w2: Array = (items["dd_retaining_wall_2m"] as Dictionary)["size"]
	var w4: Array = (items["dd_retaining_wall_4m"] as Dictionary)["size"]
	check(absf(float(w2[1]) - 2.0) < 0.05 and absf(float(w2[0]) - 8.0) < 0.2, "2 m wall size %s" % str(w2))
	check(absf(float(w4[1]) - 4.0) < 0.05 and absf(float(w4[0]) - 8.0) < 0.2, "4 m wall size %s" % str(w4))
	var lane: Array = (items["dd_stepped_lane"] as Dictionary)["size"]
	check(absf(float(lane[0]) - 1.2) < 0.02, "stepped lane width %s" % str(lane))


func test_stepped_lane_riser_height_is_17_cm() -> void:
	# the collider is one box per step: read the riser from the shapes
	var root: Node = _instance(PROP_DIR + "prop_dd_stepped_lane.glb")
	if root == null:
		return
	var tops: Array[float] = []
	for cs: Node in root.find_children("*", "CollisionShape3D", true, false):
		var c: CollisionShape3D = cs as CollisionShape3D
		if c.shape is ConcavePolygonShape3D:
			var top: float = -INF
			for p: Vector3 in (c.shape as ConcavePolygonShape3D).get_faces():
				top = maxf(top, p.y)
			tops.append(top)
	check(not tops.is_empty(), "no concave collider on the stepped lane")
	if not tops.is_empty():
		metric("lane_collider_top_m", snappedf(tops[0], 0.001))
		check(absf(tops[0] - 10.0 * 0.17) < 0.02, "lane collider rises %.3f m, expected 1.70 (10 risers of 17 cm)" % tops[0])
	root.free()
