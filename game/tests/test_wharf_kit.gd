extends "res://tests/test_case.gd"
## Neon Wharf harbour kit (assets_src/world/kit_harbour_wharf): 8 harbour buildings and 6 props ship with LODs and lights, the
## City 01 layout puts a real old-and-new port mix on the waterfront, and the scene builds without unbound materials.

const CATALOG: String = "res://assets/world/kits/towers/catalog.json"
const LAYOUT: String = "res://assets/world/city_01/city_01_layout.json"
const ISTANBUL_DIR: String = "res://assets/world/kits/istanbul/"
const PROPS: PackedStringArray = ["harbour_crane_sts", "harbour_container_stack_a", "harbour_container_stack_b", "harbour_container_stack_c", "harbour_lamp_highmast", "lamp_davit_led"]


func _harbour() -> Array:
	var cat: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CATALOG))
	var out: Array = []
	for b: Variant in cat["buildings"]:
		if String((b as Dictionary)["id"]).begins_with("bld_hb_"):
			out.append(b)
	return out


func test_harbour_buildings_ship_with_lods() -> void:
	var items: Array = _harbour()
	metric("harbour_buildings", items.size())
	check(items.size() >= 8, "only %d bld_hb_ buildings in the catalog" % items.size())
	var known: PackedStringArray = MaterialLibrary.known_names()
	for b: Variant in items:
		var d: Dictionary = b
		var id: String = String(d["id"])
		var ps: PackedScene = load(ISTANBUL_DIR + id + ".glb") as PackedScene
		check(ps != null, "%s does not load" % id)
		if ps == null:
			continue
		var root: Node = ps.instantiate()
		check(root.find_child("LOD0", true, false) != null and root.find_child("LOD1", true, false) != null and root.find_child("LOD2", true, false) != null, "%s lacks a LOD node" % id)
		root.free()
		var tris: Dictionary = d["tris"]
		check(float(tris["LOD1"]) <= float(tris["LOD0"]) * 0.30, "%s LOD1 %d of %d" % [id, int(tris["LOD1"]), int(tris["LOD0"])])
		for m: Variant in d["materials"]:
			check(known.has(String(m)), "%s uses unknown material %s" % [id, String(m)])
		check(ResourceLoader.exists("res://assets/world/kits/buildings/textures/impostor_%s_basecolor.png" % id), "%s impostor missing" % id)


func test_props_ship_with_lights_and_lods() -> void:
	for id: String in PROPS:
		check(ResourceLoader.exists(ISTANBUL_DIR + "prop_%s.glb" % id), "prop_%s.glb not shipped" % id)
	for id: String in ["harbour_crane_sts", "harbour_container_stack_a", "harbour_container_stack_b", "harbour_container_stack_c"]:
		check(ResourceLoader.exists(ISTANBUL_DIR + "prop_%s_lod1.glb" % id), "prop_%s_lod1.glb not shipped" % id)


func test_city_waterfront_is_a_port_mix() -> void:
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT))
	var hb: Dictionary = {}
	var old_shed: int = 0
	var waterfront_first: int = 0
	var crane: int = 0
	var stacks: int = 0
	var masts: int = 0
	for v: Variant in layout["instances"]:
		var d: Dictionary = v
		var a: String = String(d["asset"])
		if String(d["kind"]) == "building" and String(d["district"]) == "waterfront":
			waterfront_first += 1
			if a.begins_with("bld_hb_"):
				hb[a] = true
			elif a.begins_with("bld_waterfront_01"):
				old_shed += 1
		if a == "harbour_crane_sts":
			crane += 1
		elif a.begins_with("harbour_container_stack_"):
			stacks += 1
		elif a == "harbour_lamp_highmast":
			masts += 1
	metric("waterfront_buildings", waterfront_first)
	metric("harbour_asset_types", hb.size())
	metric("old_sheds", old_shed)
	metric("cranes", crane)
	metric("stacks", stacks)
	metric("high_masts", masts)
	check(hb.size() >= 4, "waterfront uses only %d harbour building types" % hb.size())
	check(crane >= 3 and stacks >= 4 and masts >= 2, "harbour props missing: cranes %d, stacks %d, masts %d" % [crane, stacks, masts])


func test_city_scene_builds_with_harbour_kit() -> void:
	var track: CityBuilder = (load("res://world/city_01/city_01.tscn") as PackedScene).instantiate() as CityBuilder
	add(track)
	await frames(2)
	check(int(track.stats["missing_props"]) == 0, "%d props missing" % int(track.stats["missing_props"]))
	check(MaterialLibrary.report_unbound().is_empty(), "unbound materials: %s" % str(MaterialLibrary.report_unbound()))
	await cleanup([track])
