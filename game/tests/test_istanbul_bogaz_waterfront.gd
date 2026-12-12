extends "res://tests/test_case.gd"
## Bogaz sea-side dressing (world/istanbul_bogaz/bogaz_waterfront.gd): waterside yali on the sea side of the railing, never on
## the mosque quay or a ferry pier, a quay shelf along the open stretches, every kit surface mapped to a material, the
## draw and triangle cost small, and the kit meshes themselves sane.

const KNOWN: PackedStringArray = ["M_Timber", "M_Trim", "M_Stone", "M_Paving", "M_Roof", "M_Glass", "M_Dark", "M_Iron", "M_Photo"]
const MAX_DRAWS_ALL_LODS: int = 140  ## every instance, every LOD counted (the camera sees one LOD per house at a time)
const MAX_QUAY_TRIS: int = 40000


func test_waterfront_builds_on_the_sea_side() -> void:
	var wf := BogazWaterfront.new()
	add(wf)
	await frames(2)
	check(int(wf.stats.get("yali", 0)) >= 3, "yali placed: %d" % int(wf.stats.get("yali", 0)))
	check(int(wf.stats.get("quay", 0)) >= 8, "quay modules placed: %d" % int(wf.stats.get("quay", 0)))
	var keep: Array = BogazWaterfront.KEEP_OUT
	for n: Node in wf.get_children():
		if not n.name.begins_with("Yali_"):
			continue
		var y: Node3D = n as Node3D
		var variant: String = String(n.name).get_slice("_", 1)
		var s: float = float(String(n.name).get_slice("_", 2))
		var half: float = float(BogazWaterfront.SHELF_HALF_M[variant])
		for iv: Array in keep:
			check(s + half <= float(iv[0]) or s - half >= float(iv[1]), "%s stays off the mosque quay and the piers" % n.name)
		# the sea is on the left of the race direction: local -Z (seaward) must point to +X on this straight, local +X along the road
		check(y.global_transform.basis.z.x < -0.9, "%s seaward axis points to the water (+X)" % n.name)
		check(y.global_position.x > 300.0 and y.global_position.x < 350.0, "%s stands on the sea side of the straight: x=%.1f" % [n.name, y.global_position.x])
	# a quay module is stretched over its span: on the bend at s 178 the fixed 12 m modules left 1 m of open water between them
	var span: Transform3D = wf._span(178.0, 190.0)
	check((span * Vector3(-6.0, 0.0, 0.0)).distance_to(wf.frame_at(178.0).origin) < 0.01 and (span * Vector3(6.0, 0.0, 0.0)).distance_to(wf.frame_at(190.0).origin) < 0.01,
		"a quay module meets the shelf edge at both ends of its span")
	wf.free()


func test_waterfront_materials_and_cost() -> void:
	var wf := BogazWaterfront.new()
	add(wf)
	await frames(2)
	var draws: int = 0
	var tris: int = 0
	var quay_tris: int = 0
	var photo_surfaces: int = 0
	for n: Node in wf.find_children("*", "GeometryInstance3D", true, false):
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			var mi: MeshInstance3D = n as MeshInstance3D
			draws += mi.mesh.get_surface_count()
			tris += _tris(mi.mesh)
			if String(mi.get_path()).contains("DistantFerry"):
				continue  # the ferry kit carries its own materials
			for i: int in mi.mesh.get_surface_count():
				var m: Material = mi.get_surface_override_material(i)
				var base: String = m.resource_name.get_slice("/", 0) if m != null else ""
				check(KNOWN.has(base), "surface %d of %s has a known material (%s)" % [i, mi.get_path(), base])
				if base == "M_Photo":  # LOD2: the photo elevation and its night light must be loaded, or the house is white
					var pm: ShaderMaterial = m as ShaderMaterial
					check(pm != null and pm.get_shader_parameter("photo_tex") is Texture2D and pm.get_shader_parameter("light_tex") is Texture2D,
						"photo surface of %s has its day picture and night light" % mi.get_path())
					photo_surfaces += 1
		elif n is MultiMeshInstance3D:
			var mm: MultiMesh = (n as MultiMeshInstance3D).multimesh
			draws += mm.mesh.get_surface_count()
			quay_tris += _tris(mm.mesh) * mm.instance_count
			tris += _tris(mm.mesh) * mm.instance_count
	check(photo_surfaces >= int(wf.stats.get("yali", 0)), "every yali has a photo surface on LOD2: %d" % photo_surfaces)
	metric("bogaz_waterfront_draws_all_lods", draws)
	metric("bogaz_waterfront_tris_all_lods", tris)
	check(draws <= MAX_DRAWS_ALL_LODS, "waterfront surfaces %d <= %d" % [draws, MAX_DRAWS_ALL_LODS])
	check(quay_tris <= MAX_QUAY_TRIS, "quay tris %d <= %d" % [quay_tris, MAX_QUAY_TRIS])
	wf.free()


func test_yali_kit_is_closed_and_has_lods() -> void:
	for v: String in ["a", "b", "c", "d"]:
		var tri: Array[int] = []
		for lod: int in 3:
			var path: String = "res://assets/world/kits/landmarks/landmark_yali_%s_lod%d.glb" % [v, lod]
			check(ResourceLoader.exists(path), "%s exists" % path)
			var inst: Node3D = (load(path) as PackedScene).instantiate() as Node3D
			var t: int = 0
			var lo := Vector3(1e9, 1e9, 1e9)
			var hi := Vector3(-1e9, -1e9, -1e9)
			for mi: Node in inst.find_children("*", "MeshInstance3D", true, false):
				t += _tris((mi as MeshInstance3D).mesh)
				var bb: AABB = (mi as MeshInstance3D).mesh.get_aabb()
				lo = lo.min(bb.position)
				hi = hi.max(bb.end)
			tri.append(t)
			# Godot frame: x along the road, y up, -z seaward; the module is house plus a 3 m shelf, 9 to 14 m tall roof
			check(hi.y > 9.0 and hi.y < 18.0, "yali %s lod%d height %.1f m" % [v, lod, hi.y])
			check(lo.z < -13.0 and hi.z > -0.1 and hi.z < 5.0, "yali %s lod%d spans the shelf and the house in z: %.1f..%.1f" % [v, lod, lo.z, hi.z])
			inst.free()
		check(tri[0] > tri[1] and tri[1] > tri[2], "yali %s triangle counts fall with LOD: %s" % [v, str(tri)])
		check(tri[0] <= 9000, "yali %s LOD0 %d tris <= 9000" % [v, tri[0]])


func _tris(mesh: Mesh) -> int:
	var n: int = 0
	for s: int in mesh.get_surface_count():
		var a: Array = mesh.surface_get_arrays(s)
		n += (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3 if a[Mesh.ARRAY_INDEX] != null else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return n
