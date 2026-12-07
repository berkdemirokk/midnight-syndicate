extends "res://tests/test_case.gd"
## Taksim (bld_tk_*) and Nisantasi (bld_ns_*) building families of assets_src/world/kit_istanbul_modular (city_plan.py, city_families.py).
## Every GLB loads with the node structure of bld_apt_a1 (LOD0/LOD1/LOD2 impostor, one collider, anchors), the triangle budgets hold, the
## catalog and report match the files, every material is known to MaterialLibrary, each family carries the elements that define it
## (cast-iron or wrought-iron balconies, rusticated stone, hotel podium with lit canopy and name letters, mansard attic, chamfered
## corner, showroom glass front with cars), and the earlier blocks are untouched.

const KIT_DIR: String = "res://assets/world/yildirim/kit/"
const KIT_CATALOG: String = KIT_DIR + "catalog.json"
const LOD0_MAX: int = 9500
const LOD0_MIN: int = 3000
const LOD1_RATIO_MAX: float = 0.30
const OLD_BUILDINGS: Array[String] = ["bld_apt_a1", "bld_apt_a2", "bld_apt_b1", "bld_apt_b2", "bld_apt_c1", "bld_apt_c2", "bld_apt_d1", "bld_apt_d2", "bld_apt_e1",
		"bld_apt_e2", "bld_dd_f1", "bld_dd_f2", "bld_dd_g1", "bld_dd_g2", "bld_dd_h1", "bld_dd_h2"]
## id -> [family, storeys, required materials (what makes the family read as itself), LOD2 triangles]
const FAMILIES: Dictionary = {
	"bld_tk_a1": ["tkstone", 7, ["M_Iron_Black", "M_Stone_Ashlar", "M_Paint_Shutter_Green"], 10],
	"bld_tk_a2": ["tkstone", 6, ["M_Iron_Black", "M_Stone_Dark", "M_Paint_Door_Blue"], 10],
	"bld_tk_a3": ["tkstone", 7, ["M_Iron_Black", "M_Stone_Ashlar", "M_Paint_Shutter_Green"], 10],
	"bld_tk_b1": ["tkslab", 9, ["M_Stone_Travertine", "M_Frame", "M_ShopInterior"], 10],
	"bld_tk_c1": ["tkhotel", 11, ["M_Neon_Letters_Warm", "M_Lamp_Warm", "M_Brass", "M_Floor_Polished"], 20],
	"bld_tk_c2": ["tkhotel", 10, ["M_Neon_Letters_Warm", "M_Lamp_Warm", "M_Brass", "M_Floor_Polished"], 20],
	"bld_tk_a4": ["tkstone", 6, ["M_Plaster_Stucco_Sand", "M_Stone_Dark", "M_Paint_Door_Blue"], 10],
	"bld_tk_a5": ["tkstone", 7, ["M_Plaster_Stucco_Cream", "M_Stone_Travertine", "M_Iron_Black"], 10],
	"bld_tk_a6": ["tkstone", 6, ["M_Brick_Red", "M_Stone_Ashlar", "M_Iron_Black"], 10],
	"bld_ns_a1": ["nsbelle", 6, ["M_Roof_Zinc", "M_Brass", "M_Iron_Black", "M_Mannequin", "M_Floor_Polished"], 10],
	"bld_ns_a2": ["nsbelle", 5, ["M_Roof_Zinc", "M_Brass", "M_Iron_Black", "M_Mannequin"], 10],
	"bld_ns_a3": ["nsbelle", 6, ["M_Roof_Zinc", "M_Brass", "M_Mannequin"], 10],
	"bld_ns_a4": ["nsbelle", 5, ["M_Roof_Zinc", "M_Brass", "M_Mannequin"], 10],
	"bld_ns_b2": ["nsdeco", 6, ["M_Stone_Travertine", "M_Metal_Dark", "M_Brass"], 10],
	"bld_ns_b1": ["nsdeco", 7, ["M_Stone_Travertine", "M_Metal_Dark", "M_Brass"], 10],
	"bld_ns_s1": ["nsshow", 2, ["M_Car_Silver", "M_Car_Blue", "M_Neon_Letters_Gold", "M_Floor_Polished"], 10],
}
const SHOP_FAMILIES: Array[String] = ["tkstone", "tkslab", "tkhotel", "nsbelle", "nsdeco"]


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
	var ents: Dictionary = _by_id(_json(KIT_CATALOG).get("buildings", []))
	for id: String in OLD_BUILDINGS:
		check(ents.has(id), "existing catalog entry %s is gone" % id)
	var rep: Dictionary = _json(KIT_DIR + "report.json")
	var ns: int = 0
	var tk: int = 0
	for id: String in FAMILIES:
		check(ents.has(id), "catalog has no entry %s" % id)
		if not ents.has(id):
			continue
		var e: Dictionary = ents[id]
		check(String(e["file"]) == id + ".glb" and FileAccess.file_exists(KIT_DIR + String(e["file"])), "%s file missing or misnamed" % id)
		check(String(e["type"]) == id.substr(0, 6), "%s type is %s" % [id, String(e["type"])])
		check(int(e["storeys"]) == int((FAMILIES[id] as Array)[1]), "%s storeys %d, expected %d" % [id, int(e["storeys"]), int((FAMILIES[id] as Array)[1])])
		for t: Variant in e["impostor_textures"]:
			var p: String = (KIT_DIR + String(t)).simplify_path()
			check(FileAccess.file_exists(p), "%s impostor texture %s is missing" % [id, p])
		var signs: int = 0
		for a: Variant in e["anchors"]:
			if String((a as Dictionary)["name"]).begins_with("anchor_sign_"):
				signs += 1
		if (SHOP_FAMILIES as Array).has(String((FAMILIES[id] as Array)[0])):
			check(signs >= 1, "%s has no anchor_sign_* for the shop signs" % id)
		for m: Variant in e["materials"]:
			check(MaterialLibrary.is_bound(String(m)), "%s uses material %s that MaterialLibrary does not know" % [id, String(m)])
		for m: String in (FAMILIES[id] as Array)[2]:
			check((e["materials"] as Array).has(m), "%s is missing %s, which defines the family" % [id, m])
		check((rep.get("buildings", {}) as Dictionary).has(id), "report.json has no entry %s" % id)
		if id.begins_with("bld_ns_"):
			ns += 1
		else:
			tk += 1
	check(ns >= 4 and tk >= 4, "need at least four Nisantasi and four Taksim ids, have %d and %d" % [ns, tk])
	check((rep.get("summary", {}) as Dictionary).get("all_lod1_ok", false) == true and (rep.get("summary", {}) as Dictionary).get("all_lod0_in_budget", false) == true, "report summary flags are not all true")


func test_building_glbs_have_the_kit_structure_and_budgets() -> void:
	var ents: Dictionary = _by_id(_json(KIT_CATALOG).get("buildings", []))
	var ref: Node = _instance(KIT_DIR + "bld_apt_a1.glb")
	var ref_kids: Array[String] = []
	for c: Node in ref.get_child(0).get_children():
		if not String(c.name).begins_with("anchor_"):
			ref_kids.append(String(c.name).replace("bld_apt_a1", "ID"))
	ref_kids.sort()
	for id: String in FAMILIES:
		if not ents.has(id):
			continue
		var root: Node = _instance(KIT_DIR + id + ".glb")
		if root == null:
			continue
		var e: Dictionary = ents[id]
		var kids: Array[String] = []
		for c: Node in root.get_child(0).get_children():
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
			var cat_t: Dictionary = e["tris"]
			metric(id + "_tris", [t0, t1, t2])
			check(t0 == int(cat_t["LOD0"]) and t1 == int(cat_t["LOD1"]), "%s tris %d/%d differ from the catalog %d/%d" % [id, t0, t1, int(cat_t["LOD0"]), int(cat_t["LOD1"])])
			check(t0 >= LOD0_MIN and t0 <= LOD0_MAX, "%s LOD0 %d tris outside %d..%d" % [id, t0, LOD0_MIN, LOD0_MAX])
			check(float(t1) <= LOD1_RATIO_MAX * float(t0), "%s LOD1 %d tris is more than %.0f%% of LOD0 %d" % [id, t1, LOD1_RATIO_MAX * 100.0, t0])
			check(t2 == int((FAMILIES[id] as Array)[3]), "%s LOD2 impostor has %d tris, expected %d" % [id, t2, int((FAMILIES[id] as Array)[3])])
			var box: AABB = lods[0].get_aabb()
			check(absf(box.size.x - float(e["width"])) < 0.06 and absf(box.size.y - float(e["height"])) < 0.06 and absf(box.size.z - float(e["depth"])) < 0.06,
					"%s LOD0 AABB %s differs from catalog %.2f x %.2f x %.2f" % [id, str(box.size), float(e["width"]), float(e["height"]), float(e["depth"])])
			check(float(e["height"]) > 8.0 and float(e["width"]) >= 8.0, "%s footprint/height implausible" % id)
		check(_count_class(root, "StaticBody3D") == 1 and _count_class(root, "CollisionShape3D") == 1, "%s needs exactly one collider body" % id)
		for a: Variant in e["anchors"]:
			check(_find(root, String((a as Dictionary)["name"])) != null, "%s anchor %s is not in the GLB" % [id, String((a as Dictionary)["name"])])
		root.free()
	ref.free()


func test_families_are_distinct_architecture() -> void:
	# footprints and heights differ between ids of one family, so a row of them never repeats a neighbour; heights match the brief
	var ents: Dictionary = _by_id(_json(KIT_CATALOG).get("buildings", []))
	var seen: Dictionary = {}
	for id: String in FAMILIES:
		if not ents.has(id):
			continue
		var e: Dictionary = ents[id]
		var key: String = "%.1f|%.1f|%.1f" % [float(e["width"]), float(e["depth"]), float(e["height"])]
		check(not seen.has(key), "%s has the same footprint and height as %s" % [id, String(seen.get(key, ""))])
		seen[key] = id
		var fam: String = String((FAMILIES[id] as Array)[0])
		var st: int = int(e["storeys"])
		if fam == "tkstone":
			check(st >= 6 and st <= 7, "%s: pre-1950 Taksim stone apartments are 6-7 storeys" % id)
		elif fam == "tkslab":
			check(st >= 8 and st <= 10, "%s: the travertine slab is 8-10 storeys" % id)
		elif fam == "tkhotel":
			check(st >= 10 and st <= 12, "%s: the hotel is 10-12 storeys" % id)
		elif fam == "nsbelle":
			check(st >= 5 and st <= 7, "%s: Nisantasi apartments are 5-7 storeys" % id)
	var s1: Dictionary = ents.get("bld_ns_s1", {})
	check(s1.has("width") and absf(float(s1["width"]) - 12.0) < 0.4 and float(s1["depth"]) > 13.8 and float(s1["depth"]) < 16.0, "the showroom footprint should be 12 x 14 m plus the 1.5 m canopy")
	var notes: String = String((ents.get("bld_tk_c1", {}) as Dictionary).get("notes", "")) + String((ents.get("bld_tk_c2", {}) as Dictionary).get("notes", "")) + String((ents.get("bld_ns_s1", {}) as Dictionary).get("notes", ""))
	check(notes.contains("KUZEY YILDIZI") and notes.contains("TEPE PALAS") and notes.contains("Hunkar Motor Salonu"), "hotel and showroom names missing from the catalog notes")
	var b1: Dictionary = ents.get("bld_ns_b1", {})
	check(b1.has("tags") and (b1["tags"] as Array).has("chamfer"), "bld_ns_b1 should carry the chamfer tag")


const TK_SIGNS: Dictionary = {
	"sign_box_tk_akasya_eczanesi_4m": "Akasya Eczanesi", "sign_box_tk_sedef_kirtasiye_8m": "Sedef Kırtasiye", "sign_box_tk_basaran_optik_4m": "Başaran Optik",
	"sign_box_tk_lale_pastanesi_8m": "Lale Pastanesi", "sign_box_tk_kalender_doner_evi_8m": "Kalender Döner Evi", "sign_box_tk_ceylan_saat_tamir_4m": "Ceylan Saat Tamir",
	"sign_box_tk_gunes_gazete_bayii_8m": "Güneş Gazete Bayii", "sign_box_tk_ada_sigorta_acentesi_8m": "Ada Sigorta Acentesi", "sign_box_tk_yildiz_simitcisi_8m": "Yıldız Simitçisi",
	"sign_box_tk_karanfil_cicekcilik_8m": "Karanfil Çiçekçilik", "sign_box_tk_deniz_kuruyemis_4m": "Deniz Kuruyemiş", "sign_box_tk_bora_ayakkabi_tamiri_8m": "Bora Ayakkabı Tamiri",
	"sign_box_tk_pinar_kuafor_4m": "Pınar Kuaför"}
const NS_SIGNS: Dictionary = {
	"sign_box_ns_maison_serce_4m": "Maison Serçe", "sign_box_ns_kuzgun_lale_4m": "Kuzgun & Lale", "sign_box_ns_atelier_ilgaz_4m": "Atelier Ilgaz",
	"sign_box_ns_mehtap_kuyum_4m": "Mehtap Kuyum", "sign_box_ns_sarkac_saatcilik_8m": "Sarkaç Saatçilik", "sign_box_ns_patisserie_cinar_8m": "Patisserie Çınar",
	"sign_box_ns_bonbon_lalezar_8m": "Bonbon Lalezar", "sign_box_ns_ebru_parfum_4m": "Ebru Parfüm", "sign_box_ns_galeri_pervane_8m": "Galeri Pervane",
	"sign_box_ns_otel_sedir_han_8m": "Otel Sedir Han"}


func _check_signs(cat_path: String, signs: Dictionary) -> void:
	var items: Dictionary = _by_id(_json(cat_path).get("items", []))
	for sid: String in signs:
		check(items.has(sid), "%s has no %s" % [cat_path, sid])
		if not items.has(sid):
			continue
		var it: Dictionary = items[sid]
		check(String(it["category"]) == "sign" and bool(it["emissive"]), "%s should be an emissive sign" % sid)
		check(String(it["notes"]).contains(String(signs[sid])), "%s notes do not carry '%s'" % [sid, String(signs[sid])])
		check(it["lod1_file"] != null and ResourceLoader.exists("res://assets/world/kits/props/" + String(it["lod1_file"])), "%s has no LOD1 file" % sid)
		var root: Node = _instance("res://assets/world/kits/props/" + String(it["file"]))
		if root != null:
			var tris: int = 0
			for mi: Node in root.find_children("*", "MeshInstance3D", true, false):
				tris += _tris(mi as MeshInstance3D)
			check(tris == int(it["tris"]) and tris > 0 and tris < 4000, "%s has %d tris, catalog says %d" % [sid, tris, int(it["tris"])])
			root.free()


func test_city_signs_load() -> void:
	_check_signs("res://assets/world/istanbul_taksim/catalog.json", TK_SIGNS)
	_check_signs("res://assets/world/istanbul_nisantasi/catalog.json", NS_SIGNS)


func _layout_mix(path: String, prefixes: Array[String]) -> Array:
	var d: Dictionary = _json(path)
	var distinct: Dictionary = {}
	var fam: int = 0
	var total: int = 0
	for v: Variant in d.get("instances", []):
		var i: Dictionary = v
		if String(i["kind"]) != "building":
			continue
		total += 1
		for p: String in prefixes:
			if String(i["asset"]).begins_with(p):
				fam += 1
				distinct[String(i["asset"])] = true
	return [distinct.size(), fam, total]


func test_layouts_use_the_new_families() -> void:
	var tk: Array = _layout_mix("res://assets/world/istanbul_taksim/istanbul_taksim_layout.json", ["bld_tk_"])
	metric("taksim_layout_family_types_family_buildings_total", tk)
	check(int(tk[0]) >= 5 and float(tk[1]) >= 0.7 * float(tk[2]), "Taksim layout: %d Taksim types, %d of %d buildings" % [int(tk[0]), int(tk[1]), int(tk[2])])
	var ns: Array = _layout_mix("res://assets/world/istanbul_nisantasi/istanbul_nisantasi_layout.json", ["bld_ns_"])
	metric("nisantasi_layout_family_types_family_buildings_total", ns)
	check(int(ns[0]) >= 4 and float(ns[1]) >= 0.7 * float(ns[2]), "Nisantasi layout: %d Nisantasi types, %d of %d buildings" % [int(ns[0]), int(ns[1]), int(ns[2])])
	var dd: Array = _layout_mix("res://assets/world/istanbul_dolapdere/istanbul_dolapdere_layout.json", ["bld_dd_"])
	metric("dolapdere_layout_family_types_family_buildings_total", dd)
	check(int(dd[0]) >= 5 and float(dd[1]) >= 0.6 * float(dd[2]), "Dolapdere layout: %d Dolapdere types, %d of %d buildings" % [int(dd[0]), int(dd[1]), int(dd[2])])
