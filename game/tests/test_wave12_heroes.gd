extends "res://tests/test_case.gd"
## Wave 12 hero reconstruction (2026-12-06): the six hero cars were rebuilt with their weakest mesh
## characteristics reconstructed - the wheels (the most decimated part on every car), the brake assembly of
## the Revenant (a flat 16-triangle fan became a vented disc, hat and caliper) and the body/interior/glass
## budget rebalanced away from over-dense parts. These are ratchets: they may not fall below what wave 12
## shipped, so a later rebuild cannot quietly give the detail back.
##
## Five of the six come from source GLBs in this checkout. Noctra Sable is the sixth: its source is a retopo
## derivative that no longer reproduces the shipped model (a rebuild replaced a 29k body with an 8k one), so
## it keeps its original files and only its budget floor is guarded here.

const HEROES: Array[Dictionary] = [
	# id, LOD0 visible triangles floor, wheel-rig triangles floor, brake triangles per corner floor
	# Revenant re-sourced 2026-12-07 (6d2be2d9, V12 Goblin shell): LOD0 wheels are undecimated source, 9913 tris.
	{"id": "kestrel_revenant", "lod0": 80000, "wheel_rig": 9900, "brake": 200},
	{"id": "bosfor_yildirim", "lod0": 82000, "wheel_rig": 29000, "brake": 2000},
	{"id": "kestrel_apex", "lod0": 83000, "wheel_rig": 24000, "brake": 1000},
	{"id": "arden_bruiser", "lod0": 87000, "wheel_rig": 19000, "brake": 1000},
	{"id": "noctra_sable", "lod0": 85000, "wheel_rig": 20000, "brake": 2000},
	{"id": "noctra_meridian", "lod0": 84000, "wheel_rig": 25000, "brake": 2000},
]
const LOD0_MAX: int = 90000
const LOD1_MAX: int = 28000
const LOD2_MAX: int = 7000
## The engine material contract (prepare_vehicle.py KNOWN): a hero may use no other name at LOD0.
const ENGINE_MATERIALS: PackedStringArray = [
	"M_Paint", "M_Glass", "M_Lens", "M_LightFront", "M_LightRear", "M_Carbon", "M_Rim", "M_Tire",
	"M_BrakeDisc", "M_Caliper", "M_Trim", "M_Chrome", "M_Interior", "M_Plate", "M_Wood", "M_ReverseLamp",
	# Not in the asset files: CarMaterials._carve splits these out of M_Trim when the car is dressed (CarMaterials.KNOWN, d5f5d4ebf)
	"M_TrimTail", "M_TrimTip", "M_Grille", "M_ChromeSteel",
	"KageroSlat",  # KageroDetails: the Kagero's intake slats and diffuser fins, one extra mesh at LOD0 and LOD1 (d5f5d4ebf)
]
## Cars whose source carries carbon parts: their LOD0 keeps a carbon surface instead of folding it into trim.
## The Revenant's Goblin source has no carbon parts (split.json maps none), so it is not listed.
const HAS_CARBON: PackedStringArray = ["bosfor_yildirim", "kestrel_apex", "noctra_sable", "noctra_meridian"]

var _spawned: Array[Node] = []


func _spawn(id: String) -> Node:
	var packed: PackedScene = load("res://vehicles/%s/%s.tscn" % [id, id]) as PackedScene
	check(packed != null, "%s: scene does not load" % id)
	if packed == null:
		return null
	var car: Node = packed.instantiate()
	add(car)
	_spawned.append(car)
	return car


func _meshes(root: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for n: Node in root.find_children("*", "MeshInstance3D", true, false):
		out.append(n as MeshInstance3D)
	return out


func _tris(root: Node) -> int:
	var total: int = 0
	for mi: MeshInstance3D in _meshes(root):
		if not mi.visible or mi.mesh == null:
			continue
		var am: ArrayMesh = mi.mesh as ArrayMesh
		for s: int in mi.mesh.get_surface_count():
			var idx: int = am.surface_get_array_index_len(s) if am != null else 0
			if idx == 0 and am != null:
				idx = am.surface_get_array_len(s)
			total += idx / 3
	return total


func _done() -> void:
	await cleanup(_spawned)
	_spawned.clear()


## Every hero keeps its LOD0 detail floor and stays inside the hero budget, and its far LODs stay inside theirs.
func test_hero_lod_budgets_and_floors() -> void:
	for h: Dictionary in HEROES:
		var car: Node = _spawn(str(h["id"]))
		if car == null:
			continue
		await frames(1)
		var t0: int = _tris(car.get_node("LOD0"))
		var t1: int = _tris(car.get_node("LOD1"))
		var t2: int = _tris(car.get_node("LOD2"))
		metric("%s_tris" % h["id"], {"lod0": t0, "lod1": t1, "lod2": t2})
		check(t0 >= int(h["lod0"]), "%s LOD0 fell to %d tris, wave 12 shipped at least %d" % [h["id"], t0, int(h["lod0"])])
		check(t0 <= LOD0_MAX, "%s LOD0 %d tris is over the hero budget %d" % [h["id"], t0, LOD0_MAX])
		check(t1 <= LOD1_MAX, "%s LOD1 %d tris is over %d" % [h["id"], t1, LOD1_MAX])
		check(t2 <= LOD2_MAX, "%s LOD2 %d tris is over %d" % [h["id"], t2, LOD2_MAX])
		await _done()


## The wheel rig (the batched LOD0 wheels and brakes) keeps the reconstructed wheel detail, and every brake
## corner keeps a modelled disc: the Revenant's was a flat 16-triangle fan before wave 12.
func test_wheel_and_brake_detail() -> void:
	for h: Dictionary in HEROES:
		var car: Node = _spawn(str(h["id"]))
		if car == null:
			continue
		await frames(2)
		var rig: MeshInstance3D = car.get_node("LOD0").find_child("wheel_rig", true, false) as MeshInstance3D
		var rig_tris: int = 0
		if rig != null and rig.mesh != null:
			var am: ArrayMesh = rig.mesh as ArrayMesh
			for s: int in rig.mesh.get_surface_count():
				var idx: int = am.surface_get_array_index_len(s) if am != null else 0
				if idx == 0 and am != null:
					idx = am.surface_get_array_len(s)
				rig_tris += idx / 3
		metric("%s_wheel_rig_tris" % h["id"], rig_tris)
		check(rig_tris >= int(h["wheel_rig"]), "%s wheel rig fell to %d tris, wave 12 shipped at least %d" % [h["id"], rig_tris, int(h["wheel_rig"])])
		for nm: String in ["brake_FL", "brake_FR", "brake_RL", "brake_RR"]:
			var b: MeshInstance3D = car.get_node("LOD0").find_child(nm, true, false) as MeshInstance3D
			check(b != null, "%s LOD0 has no %s" % [h["id"], nm])
			if b == null or b.mesh == null:
				continue
			var am2: ArrayMesh = b.mesh as ArrayMesh
			var bt: int = 0
			for s: int in b.mesh.get_surface_count():
				var idx2: int = am2.surface_get_array_index_len(s) if am2 != null else 0
				if idx2 == 0 and am2 != null:
					idx2 = am2.surface_get_array_len(s)
				bt += idx2 / 3
			check(bt >= int(h["brake"]), "%s %s has %d tris, a modelled brake needs at least %d" % [h["id"], nm, bt, int(h["brake"])])
		await _done()


## The LOD0 material contract: only engine names, at most 14, and carbon keeps its own surface where the source has it.
func test_hero_material_contract() -> void:
	for h: Dictionary in HEROES:
		var car: Node = _spawn(str(h["id"]))
		if car == null:
			continue
		await frames(1)
		var names: Dictionary = {}
		var all_names: Dictionary = {}  ## tyres are drawn by a MultiMesh, so M_Tire only shows on the hidden wheel nodes
		for mi: MeshInstance3D in _meshes(car.get_node("LOD0")):
			if mi.name == "col_body" or mi.mesh == null:
				continue
			for s: int in mi.mesh.get_surface_count():
				var m: Material = mi.get_active_material(s)
				if m == null:
					continue
				all_names[m.resource_name] = true
				if mi.visible:
					names[m.resource_name] = true
		metric("%s_lod0_materials" % h["id"], names.size())
		check(names.size() <= 14, "%s LOD0 uses %d materials" % [h["id"], names.size()])
		for nm: String in all_names:
			check(ENGINE_MATERIALS.has(nm), "%s LOD0 uses %s, outside the engine material contract" % [h["id"], nm])
		for nm: String in ["M_Paint", "M_Glass", "M_Rim", "M_Tire", "M_BrakeDisc"]:
			check(all_names.has(nm), "%s LOD0 has no %s" % [h["id"], nm])
		if HAS_CARBON.has(str(h["id"])):
			check(names.has("M_Carbon"), "%s lost its carbon surface" % h["id"])
		await _done()
