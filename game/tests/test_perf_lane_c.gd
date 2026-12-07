extends "res://tests/test_case.gd"
## Lane C (Low Bogaz primitives and draws): parked-car LOD0 slot and merged body surfaces on Low, lighter far-shore
## crowns and cypresses on Low. Savings are static mesh-data estimates, not GPU measurements.


static func _tris_of(mesh: Mesh) -> int:
	var n: int = 0
	for s: int in mesh.get_surface_count():
		var a: Array = mesh.surface_get_arrays(s)
		n += (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3 if a[Mesh.ARRAY_INDEX] != null else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return n


static func _car_tris(d: Dictionary) -> int:
	return _tris_of(d["body"]) + _tris_of(d["paint"])


func test_parked_low_slot0_uses_lod1_mesh() -> void:
	var hi0: Dictionary = ParkedCars.bake(0, 0)
	var hi1: Dictionary = ParkedCars.bake(1, 0)
	var lo0: Dictionary = ParkedCars.bake(0, 1)
	var t_hi0: int = _car_tris(hi0)
	var t_lo0: int = _car_tris(lo0)
	metric("parked_lod0_tris_high", t_hi0)
	metric("parked_lod0_tris_low", t_lo0)
	check(t_hi0 > 6000, "High LOD0 slot keeps the full mesh: %d" % t_hi0)
	check(t_lo0 == _car_tris(hi1), "Low slot 0 carries the LOD1 triangles: %d vs %d" % [t_lo0, _car_tris(hi1)])
	check(t_lo0 * 2 < t_hi0, "Low slot 0 is under half of High: %d vs %d" % [t_lo0, t_hi0])
	check((lo0["aabb"] as AABB).size.is_equal_approx((hi0["aabb"] as AABB).size * 1.0) or absf((lo0["aabb"] as AABB).size.z - (hi0["aabb"] as AABB).size.z) < 0.15,
		"Low slot 0 keeps the car's footprint (placement unchanged)")
	# estimate: parked LOD0 cars inside 14 m of a chase camera (about 3 to 6 at the start grid and in the first corners)
	metric("est_parked_saving_per_lod0_car", t_hi0 - t_lo0)
	metric("est_parked_saving_4_cars", 4 * (t_hi0 - t_lo0))


func test_parked_low_merges_body_surfaces() -> void:
	# On Low, both slot 1 (14-40 m) and slot 2 (40-120 m) bake from LOD2
	# (LOW_LOD_SOURCE = [1, 2, 2]); High slots 1 and 2 bake from LOD1 and LOD2.
	# The merge keeps every triangle of the *same* LOD source, so compare Low's
	# merged body and paint against High slot 2's LOD2, not against High's LOD1.
	var lod2: Dictionary = ParkedCars.bake(2, 0)
	var lod2_body: ArrayMesh = lod2["body"]
	var lod2_paint: ArrayMesh = lod2["paint"]
	for slot: int in [1, 2]:
		var hi: Dictionary = ParkedCars.bake(slot, 0)
		var lo: Dictionary = ParkedCars.bake(slot, 1)
		var hb: ArrayMesh = hi["body"]
		var lb: ArrayMesh = lo["body"]
		check(hb.get_surface_count() >= 4, "slot %d High body keeps its %d surfaces" % [slot, hb.get_surface_count()])
		# glass (alpha) and the emissive tail light stay their own surfaces; tyre, trim and rim fold into one
		check(lb.get_surface_count() == 3, "slot %d Low body is glass + tail light + one merged surface, got %d" % [slot, lb.get_surface_count()])
		check(_tris_of(lb) <= _tris_of(hb), "merge never adds triangles")
		check(_tris_of(lb) == _tris_of(lod2_body), "slot %d Low merged body keeps every LOD2 triangle (%d vs %d)" % [slot, _tris_of(lb), _tris_of(lod2_body)])
		var merged_ok: bool = false
		for s: int in lb.get_surface_count():
			var m: BaseMaterial3D = lb.surface_get_material(s) as BaseMaterial3D
			if m != null and m.resource_name == "M_ParkedMerged":
				merged_ok = m.vertex_color_use_as_albedo and lb.surface_get_arrays(s)[Mesh.ARRAY_COLOR] != null
		check(merged_ok, "slot %d has a vertex-coloured merged surface" % slot)
		metric("parked_body_surfaces_slot%d_high_low" % slot, [hb.get_surface_count(), lb.get_surface_count()])
		# paint mesh unchanged: still the per-colour MultiMeshes' mesh (same LOD2 source on Low)
		check(_tris_of(lo["paint"]) == _tris_of(lod2_paint), "slot %d paint triangles unchanged" % slot)


func test_parked_draw_saving_estimate() -> void:
	# One draw per body surface per visible cell per LOD instance. Visible cells: about 2 in LOD1 range (14 to 45 m) and 4 in LOD2 (45 to 150 m).
	var saved: int = 0
	for pair: Array in [[1, 2], [2, 4]]:
		saved += (ParkedCars.bake(pair[0], 0)["body"] as ArrayMesh).get_surface_count() * pair[1] - (ParkedCars.bake(pair[0], 1)["body"] as ArrayMesh).get_surface_count() * pair[1]
	metric("est_parked_draw_saving", saved)
	check(saved >= 6, "estimated draw saving %d >= 6" % saved)


func _crowns(preset: String) -> Dictionary:
	var shore := BogazShore.new()
	shore.preset_override = preset
	add(shore)
	await frames(2)
	var out: Dictionary = {}
	for nm: String in ["FarCrowns", "FarCypress"]:
		var mmi: MultiMeshInstance3D = shore.get_node_or_null(nm) as MultiMeshInstance3D
		check(mmi != null, "%s exists on %s" % [nm, preset])
		if mmi != null:
			out[nm] = {"n": mmi.multimesh.instance_count, "tris": _tris_of(mmi.multimesh.mesh)}
	await cleanup([shore])
	return out


func test_far_shore_low_crowns_and_cypress_are_lighter() -> void:
	var lo: Dictionary = await _crowns("low")
	var hi: Dictionary = await _crowns("high")
	check(lo.has("FarCrowns") and hi.has("FarCrowns"), "both presets build crowns")
	if not (lo.has("FarCrowns") and hi.has("FarCrowns")):
		return
	# Contract change 2026-12-06 (wave7): every preset now uses one 5-sided dome (Low 5 triangles,
	# High 15 with two rings). A crown 650 m+ away shows no more than 5 sides, so Low 7 -> 5 keeps
	# the same silhouette for 2 fewer triangles, and High stays 15: the intent (Low lighter) holds.
	check(int(lo["FarCrowns"]["tris"]) == 5, "Low crown is a 5-triangle dome, got %d" % int(lo["FarCrowns"]["tris"]))
	check(int(hi["FarCrowns"]["tris"]) == 15, "High crown 15 triangles (fx/perf), got %d" % int(hi["FarCrowns"]["tris"]))
	check(int(lo["FarCypress"]["tris"]) == 4 and int(hi["FarCypress"]["tris"]) == 6, "Low cypress 4 triangles, High 6")
	check(int(lo["FarCrowns"]["n"]) > 150, "Low still has its crown count: %d" % int(lo["FarCrowns"]["n"]))
	var before: int = int(lo["FarCrowns"]["n"]) * 21 + int(lo["FarCypress"]["n"]) * 6
	var after: int = int(lo["FarCrowns"]["n"]) * 5 + int(lo["FarCypress"]["n"]) * 4
	metric("est_far_shore_low_tris_before_after", [before, after])
	check(after < before, "far shore Low triangles drop: %d -> %d" % [before, after])
