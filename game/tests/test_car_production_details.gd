extends "res://tests/test_case.gd"
## The rotor and caliper share a draw but belong to different bones. Check the
## generated rig, so a GLB import that strips the UV or merges it cannot pass.

const CARS: PackedStringArray = [
	"noctra_sable", "arden_havoc", "noctra_azure", "kestrel_apex", "kestrel_revenant",
	"kestrel_vanta", "bosfor_yildirim", "kestrel_marten", "kestrel_gtr", "noctra_meridian",
	"noctra_titan", "kestrel_strike",
]


func test_rotor_turns_with_each_wheel_and_caliper_stays_on_its_upright() -> void:
	for id: String in CARS:
		var car: CarLod = (load(CarCatalog.scene_path(id)) as PackedScene).instantiate() as CarLod
		add(car)
		var rig := car.get_node("LOD0").find_child(CarWheelBatch.RIG_NAME, true, false) as MeshInstance3D
		check(rig != null, id + " has no wheel batch")
		if rig != null:
			_check_rig(id, rig)
		await cleanup([car])


func _check_rig(id: String, rig: MeshInstance3D) -> void:
	var skeleton := rig.get_parent() as Skeleton3D
	var surfaces := 0
	var counts := {}
	for s: int in rig.mesh.get_surface_count():
		var mat := rig.get_active_material(s) as StandardMaterial3D
		if mat == null or mat.resource_name != "M_BrakeDisc":
			continue
		surfaces += 1
		var arrays := rig.mesh.surface_get_arrays(s)
		check(mat.albedo_texture != null and mat.albedo_texture.resource_path.ends_with("/car_rotor.png"),
			id + " lost the rotor map")
		check(arrays[Mesh.ARRAY_TEX_UV] != null, id + " lost the rotor UV")
		if arrays[Mesh.ARRAY_TEX_UV] == null:
			continue
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var wrong := 0
		for k: int in uv.size():
			var part := String(skeleton.get_bone_name(bones[k * 4]))
			counts[part] = int(counts.get(part, 0)) + 1
			if not part.begins_with("brake_" if uv[k].is_zero_approx() else "wheel_"):
				wrong += 1
		check(wrong == 0, "%s: %d disc or caliper vertices use the wrong bone" % [id, wrong])
	check(surfaces == 1 and rig.mesh.get_surface_count() == 2, id + " needs one rim and one brake draw")
	for corner: String in ["FL", "FR", "RL", "RR"]:
		check(counts.has("brake_" + corner) and counts.has("wheel_" + corner), id + " missing brake on " + corner)
	metric(id + "_brake_vertices", counts)


func test_night_halos_sit_on_the_actual_headlamps() -> void:
	for id: String in CARS:
		var car := (load(CarCatalog.scene_path(id)) as PackedScene).instantiate() as CarLod
		add(car)
		var head := car.get_node("LOD0").find_child("lights_front", true, false) as MeshInstance3D
		check(head != null, id + " missing headlamp assembly")
		if head != null:
			var to_car := Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) * head.transform
			var lamps := LampGlow.lamp_centres(head, to_car, true)
			var faces: PackedVector3Array = to_car * head.mesh.get_faces()
			check(lamps.size() == 2, id + " needs two headlamp halos")
			for p: Vector3 in lamps:
				check(faces.has(p), id + " halo floats off the lamp mesh")
				check(absf(p.x) > 0.40 and p.z < -1.3 and p.y > 0.46, id + " halo misses the front lens")
			if lamps.size() == 2:
				check(lamps[0].x < 0.0 and lamps[1].x > 0.0, id + " lamp sides")
				metric(id + "_halo_depth", -lamps[0].z)
		await cleanup([car])


func test_lumessa_uses_one_emblem_surface_and_no_extra_outer_lining() -> void:
	var car := (load(CarCatalog.scene_path("kestrel_vanta")) as PackedScene).instantiate() as CarLod
	add(car)
	CarMaterials.add_shell_liner(car)
	check(car.get_node_or_null("LOD0/body/ShellLiner") == null, "black slivers over Lumessa's lamp band")
	var decals := CarBadge.attach(car, "kestrel_vanta", true)
	check(decals.size() == 2, "missing maker decal")
	if decals.size() == 2:
		var rear := decals[1]
		# The mount is at -2.081 m and the backing is at -2.045 m.
		check(absf(rear.position.z + 2.081) < rear.size.y * 0.5, "emblem misses mount")
		check(rear.position.z + rear.size.y * 0.5 < -2.045, "second emblem on the grille behind the mount")
	await cleanup([car])


func _outer_edge(mi: MeshInstance3D, side: float, y: float, z: float) -> float:
	var arr := mi.mesh.surface_get_arrays(0)
	var p: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var origin := Vector3(1.3 * side, y, z)
	var outer := 0.0
	for i: int in range(0, idx.size(), 3):
		var hit: Variant = Geometry3D.ray_intersects_triangle(origin, Vector3.LEFT * side,
			p[idx[i]], p[idx[i + 1]], p[idx[i + 2]])
		if hit != null:
			outer = maxf(outer, hit.x * side)
	return outer


func test_windmere_door_lining_clears_the_crease_on_both_lods() -> void:
	var car := (load(CarCatalog.scene_path("noctra_azure")) as PackedScene).instantiate() as CarLod
	add(car)
	CarMaterials.add_shell_liner(car)
	check(car.get_node_or_null("LOD0/body/ShellLiner") == null, "second lining cuts through the sill")
	for level: String in ["LOD0", "LOD1"]:
		var body := car.get_node(level + "/body") as MeshInstance3D
		var lining := car.get_node(level + "/interior") as MeshInstance3D
		for side: float in [-1.0, 1.0]:
			var at := Vector2(0.35, 0.17)
			var inside := _outer_edge(lining, side, at.x, at.y)
			var outside := _outer_edge(body, side, at.x, at.y)
			check(inside > 0.8 and outside - inside > 0.005, "%s door skin %.3f vs liner %.3f" % [level, outside, inside])
			metric("clearance_%s_%d" % [level, int(side)], outside - inside)
	await cleanup([car])
