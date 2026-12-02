extends "res://tests/test_case.gd"
## Nisantasi landmark: bld_ns_l1 "Beyaz Konak", one corner limestone mansion block (arched boutique ground floor, piano nobile balcony,
## mansard attic, domed corner turret) placed once at the Valikonagi hairpin. Asset contract (LODs, collider name, budget, materials),
## layout (exactly one instance, on the right side of the route) and scene (built into the first row, clear of the race corridor).

const SCENE_PATH: String = "res://world/istanbul_nisantasi/istanbul_nisantasi.tscn"
const LAYOUT_PATH: String = "res://assets/world/istanbul_nisantasi/istanbul_nisantasi_layout.json"
const KIT_DIR: String = "res://assets/world/yildirim/kit/"
const ID: String = "bld_ns_l1"
const LOD0_BUDGET: int = 12000
const MAX_PUSH_M: float = 6.0  ## a landmark pushed further than this from its slot would leave a hole in the building line


func _catalog_entry() -> Dictionary:
	var cat: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(KIT_DIR + "catalog.json"))
	for b: Variant in cat["buildings"]:
		if String((b as Dictionary)["id"]) == ID:
			return b
	return {}


func test_asset_contract() -> void:
	var e: Dictionary = _catalog_entry()
	check(not e.is_empty(), "%s is not in the shipped kit catalog" % ID)
	if e.is_empty():
		return
	var tris: Dictionary = e["tris"]
	metric("lod0_tris", int(tris["LOD0"]))
	metric("lod1_tris", int(tris["LOD1"]))
	metric("lod2_tris", int(tris["LOD2"]))
	check(int(tris["LOD0"]) <= LOD0_BUDGET and int(tris["LOD0"]) >= 3000, "LOD0 %d tris outside the 3000..%d kit budget" % [int(tris["LOD0"]), LOD0_BUDGET])
	check(float(tris["LOD1"]) <= 0.30 * float(tris["LOD0"]), "LOD1 %d is more than 30%% of LOD0 %d" % [int(tris["LOD1"]), int(tris["LOD0"])])
	check(int(tris["LOD2"]) <= 12, "LOD2 impostor %d tris" % int(tris["LOD2"]))
	check(int(e["storeys"]) >= 6 and int(e["storeys"]) <= 7, "storeys %d" % int(e["storeys"]))
	check(float(e["height"]) > 30.0, "a landmark rises above the 22-31 m blocks, got %.1f m" % float(e["height"]))
	var col: Dictionary = e["collider"]
	check(String(col["name"]) == ID + "-colonly" and String(col["type"]) == "box", "collider naming/type: %s" % str(col))
	var sz: Array = col["size"]
	check(float(sz[0]) < 26.0 and float(sz[2]) < 24.0, "collider footprint %s too large for one block slot" % str(sz))
	var mats: Array = e["materials"]
	for needed: String in ["M_Plaster_Limestone", "M_Stone_Ashlar", "M_Plaster_Stone_White", "M_Roof_Zinc", "M_Brass", "M_Iron_Black", "M_ShopGlass", "M_WindowAtlas", "M_ImpostorAtlas"]:
		check(needed in mats, "material %s missing (the landmark must use the textured limestone/stone slots)" % needed)
	check(not ("M_Plaster_Apt_Cream" in mats and not ("M_Plaster_Limestone" in mats)), "wall must be the limestone slot")
	var path: String = KIT_DIR + ID + ".glb"
	check(ResourceLoader.exists(path), "%s is not imported" % path)
	for tex: String in ["basecolor", "emissive"]:
		check(ResourceLoader.exists("res://assets/world/kits/buildings/textures/impostor_%s_%s.png" % [ID, tex]), "impostor %s atlas missing" % tex)
	var root: Node3D = (load(path) as PackedScene).instantiate() as Node3D
	var names: Dictionary = {}
	for n: Node in root.find_children("*", "", true, false):
		names[String(n.name)] = true
	for lod: String in ["LOD0", "LOD1", "LOD2"]:
		check(names.has(lod), "%s node missing in the GLB" % lod)
	var bodies: Array[Node] = root.find_children(ID, "StaticBody3D", true, false)  # the importer turns the "-colonly" box into a StaticBody3D named without the suffix
	check(bodies.size() == 1 and bodies[0].find_child("CollisionShape3D", true, false) != null, "%s-colonly did not import as a StaticBody3D with a CollisionShape3D" % ID)
	var lod0: MeshInstance3D = root.find_child("LOD0", true, false) as MeshInstance3D
	if lod0 != null and lod0.mesh != null:
		var bb: AABB = lod0.mesh.get_aabb()
		metric("aabb_x", snappedf(bb.size.x, 0.1))
		metric("aabb_y", snappedf(bb.size.y, 0.1))
		# origin on the street facade: the front is +Z (nothing in front of it) and the body extends back along -Z
		check(bb.position.z + bb.size.z > 0.2 and bb.position.z < -10.0, "front/back along Z wrong: z %.1f..%.1f" % [bb.position.z, bb.position.z + bb.size.z])
		check(bb.position.z + bb.size.z < 2.5, "projections reach %.1f m in front of the facade line" % (bb.position.z + bb.size.z))
		check(bb.position.y > -0.5 and bb.size.y > 30.0, "sits on the pavement and is tall: y %.1f height %.1f" % [bb.position.y, bb.size.y])
	root.free()


func test_layout_has_exactly_one_landmark() -> void:
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT_PATH))
	var hits: Array = []
	var second_row: int = 0
	for d: Variant in layout["instances"]:
		var dd: Dictionary = d
		if String(dd["asset"]) == ID:
			if String(dd["kind"]) == "building":
				hits.append(dd)
			else:
				second_row += 1
	check(hits.size() == 1, "expected exactly one %s first-row instance, got %d" % [ID, hits.size()])
	check(second_row == 0, "the landmark must not be repeated as a second-row impostor")
	if hits.size() == 1:
		var h: Dictionary = hits[0]
		metric("landmark_s_offset_m", float(h["s_offset_m"]))
		check(String(h["side"]) == "right" and String(h["district"]) == "valikonagi", "placed %s/%s" % [str(h["side"]), str(h["district"])])
		check(float(h["s_offset_m"]) > 420.0 and float(h["s_offset_m"]) < 450.0, "s offset %.1f is not at the hairpin" % float(h["s_offset_m"]))
		# no shop-sign prop floats in front of the landmark (the b1 signs it replaced were removed)
		var p: Array = h["position"]
		var near_signs: int = 0
		for d: Variant in layout["instances"]:
			var dd: Dictionary = d
			if String(dd["kind"]) != "prop" or not String(dd["asset"]).begins_with("sign_box"):
				continue
			var q: Array = dd["position"]
			if Vector2(float(q[0]) - float(p[0]), float(q[2]) - float(p[2])).length() < 8.0:
				near_signs += 1
		check(near_signs == 0, "%d sign box props still hang at the landmark's footprint" % near_signs)


func test_landmark_builds_into_the_first_row_clear_of_the_corridor() -> void:
	var track: CityBuilder = (load(SCENE_PATH) as PackedScene).instantiate() as CityBuilder
	add(track)
	await frames(2)
	var found: int = 0
	var first: Node = track.find_child("FirstRow", true, false)
	if first != null:
		for c: Node in first.get_children():
			if String(c.name).begins_with(ID):
				found += 1
	check(found == 1, "FirstRow holds %d %s nodes, expected 1" % [found, ID])
	var pushed: float = 0.0
	for pv: Variant in track.stats["corridor_pushes"]:
		var pd: Dictionary = pv
		if String(pd["asset"]) == ID:
			pushed = float(pd["push_m"])
	metric("landmark_corridor_push_m", snappedf(pushed, 0.01))
	check(pushed <= MAX_PUSH_M, "the landmark was pushed %.2f m off its slot to clear the race corridor, limit %.1f" % [pushed, MAX_PUSH_M])
	check(MaterialLibrary.report_unbound().is_empty(), "unbound materials: %s" % str(MaterialLibrary.report_unbound()))
	for m: String in ["M_Plaster_Limestone", "M_Stone_Ashlar", "M_Roof_Zinc", "M_Brass"]:
		check(MaterialLibrary.is_bound(m), "%s is not bound in MaterialLibrary" % m)
	await cleanup([track])
