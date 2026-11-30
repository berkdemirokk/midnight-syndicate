extends "res://tests/test_case.gd"
## Maslak office tower kit (assets_src/world/kit_towers_maslak): the 17 bld_mt_* GLBs ship with LOD0/LOD1/LOD2 and a collider,
## their materials resolve in MaterialLibrary, and the Maslak layout really uses them with varied heights (not one box scaled).

const CATALOG: String = "res://assets/world/kits/towers/catalog.json"
const LAYOUT: String = "res://assets/world/istanbul_maslak/istanbul_maslak_layout.json"
const ISTANBUL_DIR: String = "res://assets/world/kits/istanbul/"
const FAMILIES: PackedStringArray = ["slab", "stepped", "sloped", "drum", "twin", "mid"]
const LOD0_MAX_TRIS: int = 21000
const LOD1_MAX_RATIO: float = 0.30


func _towers() -> Array:
	var cat: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CATALOG))
	var out: Array = []
	for b: Variant in cat["buildings"]:
		if String((b as Dictionary)["id"]).begins_with("bld_mt_"):
			out.append(b)
	return out


func test_catalog_has_every_family_with_variants() -> void:
	var towers: Array = _towers()
	metric("tower_assets", towers.size())
	check(towers.size() >= 17, "only %d bld_mt_ buildings in the catalog" % towers.size())
	for fam: String in FAMILIES:
		var n: int = 0
		for b: Variant in towers:
			if String((b as Dictionary)["id"]).begins_with("bld_mt_%s_" % fam):
				n += 1
		check(n >= 2, "family %s has %d variants" % [fam, n])


func test_glbs_have_lods_collider_and_budget() -> void:
	for b: Variant in _towers():
		var d: Dictionary = b
		var id: String = String(d["id"])
		var path: String = ISTANBUL_DIR + id + ".glb"
		check(ResourceLoader.exists(path), "%s missing" % path)
		var ps: PackedScene = load(path) as PackedScene
		check(ps != null, "%s does not load" % id)
		if ps == null:
			continue
		var root: Node = ps.instantiate()
		check(root.find_child("LOD0", true, false) != null and root.find_child("LOD1", true, false) != null and root.find_child("LOD2", true, false) != null, "%s lacks a LOD node" % id)
		var tris: Dictionary = d["tris"]
		check(int(tris["LOD0"]) <= LOD0_MAX_TRIS, "%s LOD0 %d tris" % [id, int(tris["LOD0"])])
		check(float(tris["LOD1"]) <= float(tris["LOD0"]) * LOD1_MAX_RATIO, "%s LOD1 %d of %d" % [id, int(tris["LOD1"]), int(tris["LOD0"])])
		check(d.has("collider") and (d["collider"] as Dictionary)["type"] == "box", "%s has no box collider" % id)
		for suffix: String in ["basecolor", "emissive"]:
			var tex: String = "res://assets/world/kits/buildings/textures/impostor_%s_%s.png" % [id, suffix]
			check(ResourceLoader.exists(tex), "impostor %s missing" % tex)
		root.free()


func test_materials_resolve() -> void:
	var known: PackedStringArray = MaterialLibrary.known_names()
	for b: Variant in _towers():
		for m: Variant in (b as Dictionary)["materials"]:
			check(known.has(String(m)), "%s uses unknown material %s" % [String((b as Dictionary)["id"]), String(m)])


func test_layout_uses_varied_towers() -> void:
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT))
	var counts: Dictionary = {}
	var heights: Array[float] = []
	var first: int = 0
	for v: Variant in layout["instances"]:
		var d: Dictionary = v
		if String(d["kind"]) != "building":
			continue
		first += 1
		var a: String = String(d["asset"])
		counts[a] = int(counts.get(a, 0)) + 1
		heights.append(float(d["height_m"]))
	var mt: int = 0
	var biggest: int = 0
	for a: String in counts.keys():
		if a.begins_with("bld_mt_"):
			mt += 1
		biggest = maxi(biggest, int(counts[a]))
	heights.sort()
	var spread: float = heights[heights.size() - 1] - heights[0]
	metric("first_row", first)
	metric("distinct_tower_assets", mt)
	metric("max_share_pct", snappedf(100.0 * biggest / float(maxi(1, first)), 0.1))
	metric("height_spread_m", snappedf(spread, 0.1))
	check(mt >= 12, "only %d distinct bld_mt_ assets in the Maslak layout" % mt)
	check(float(biggest) / float(maxi(1, first)) <= 0.15, "one building makes %d of %d first-row placements" % [biggest, first])
	check(spread >= 80.0, "building height spread only %.1f m" % spread)
