extends "res://tests/test_case.gd"
## MeshSplitter keeps custom vertex channels: the road GLB carries CUSTOM0/CUSTOM1, and without their format bits in the
## add_surface_from_arrays flags every split road piece of Taksim and Nisantasi was rejected (missing road chunks and
## "surface_set_name: Index p_idx = 0 is out of bounds" 220-285 times per race load). Loads both tracks and checks that
## lights really split meshes there and that no mesh under the track came out empty.

const TRACKS: Array[String] = ["res://world/istanbul_taksim/istanbul_taksim.tscn", "res://world/istanbul_nisantasi/istanbul_nisantasi.tscn"]


func test_custom_flags_keep_the_channel_bits() -> void:
	var fmt: int = (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RG_FLOAT << (Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT + Mesh.ARRAY_FORMAT_CUSTOM_BITS)) | Mesh.ARRAY_FORMAT_VERTEX
	var f: int = MeshSplitter._custom_flags(fmt)
	check(f & Mesh.ARRAY_FORMAT_VERTEX == 0, "only custom bits are passed")
	check((f >> Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) & Mesh.ARRAY_FORMAT_CUSTOM_MASK == Mesh.ARRAY_CUSTOM_RGBA_FLOAT, "CUSTOM0 format kept")
	check((f >> (Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT + Mesh.ARRAY_FORMAT_CUSTOM_BITS)) & Mesh.ARRAY_FORMAT_CUSTOM_MASK == Mesh.ARRAY_CUSTOM_RG_FLOAT, "CUSTOM1 format kept")


func test_split_tracks_have_no_empty_meshes() -> void:
	for path: String in TRACKS:
		var t: CityBuilder = (load(path) as PackedScene).instantiate() as CityBuilder
		add(t)
		await frames(2)
		var empty: int = 0
		for n: Node in t.find_children("*", "MeshInstance3D", true, false):
			var mi: MeshInstance3D = n as MeshInstance3D
			if mi.mesh is ArrayMesh and (mi.mesh as ArrayMesh).get_surface_count() == 0:
				empty += 1
		metric(path.get_file().get_basename() + "_split_pieces", int(t.stats.get("split_pieces", 0)))
		check(int(t.stats.get("split_pieces", 0)) > 0, "%s: lights should split meshes here (the case that broke)" % path.get_file())
		check(empty == 0, "%s: %d meshes came out of the splitter with no surface" % [path.get_file(), empty])
		await cleanup([t])


## Neighbour merge (fx/perf): pieces whose joint box is still under the light limit become one piece, so a long road strip
## splits into fewer draws, and no piece ever goes over the limit.
func test_merge_neighbours_fewer_pieces_none_over() -> void:
	var counts: Array[int] = []
	for merge: bool in [false, true]:
		var pm := PlaneMesh.new()
		pm.size = Vector2(400.0, 8.0)
		pm.subdivide_width = 199
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, pm.get_mesh_arrays())
		var mi := MeshInstance3D.new()
		mi.mesh = am
		add(mi)
		var lights: Array = []
		for i: int in 24:  # lamps bunched at one end: the halving leaves empty quarter cells next to the empty half
			lights.append({"type": "omni", "pos": Vector3(-198.0 + i * 3.0, 3.0, 0.0), "range": 4.0})
		MeshSplitter.merge_neighbours = merge
		var n: int = MeshSplitter.split(mi, lights)
		MeshSplitter.merge_neighbours = true
		counts.append(n)
		for p: Node in mi.get_children():
			var piece: MeshInstance3D = p as MeshInstance3D
			check(not MeshSplitter._over(piece.global_transform * piece.mesh.get_aabb(), lights), "merge=%s: piece %s over the light limit" % [merge, piece.name])
		await cleanup([mi])
	metric("strip_pieces_unmerged_merged", counts)
	check(counts[0] > 1 and counts[1] > 0, "the strip splits: %s" % [counts])
	check(counts[1] < counts[0], "merge leaves fewer pieces: %s" % [counts])


## far_m (fx/perf): the source keeps its whole mesh as the far HLOD past far_m + half its diagonal, the pieces draw only
## nearer (visibility_parent), and the far source is marked so the light budget does not count it as a lit volume.
func test_far_hlod_keeps_source_mesh() -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(400.0, 8.0)
	pm.subdivide_width = 199
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, pm.get_mesh_arrays())
	var mi := MeshInstance3D.new()
	mi.mesh = am
	add(mi)
	var lights: Array = []
	for i: int in 24:
		lights.append({"type": "omni", "pos": Vector3(-198.0 + i * 3.0, 3.0, 0.0), "range": 4.0})
	var n: int = MeshSplitter.split(mi, lights, 0, 120.0)
	check(n > 1, "the strip splits: %d" % n)
	check(mi.mesh == am, "the source keeps its mesh as the far HLOD")
	check(mi.visibility_range_begin > 120.0 + 190.0, "far HLOD begins past far_m plus half the diagonal: %.1f" % mi.visibility_range_begin)
	check(mi.has_meta(MeshSplitter.FAR_META), "far source is marked")
	for p: Node in mi.get_children():
		check((p as GeometryInstance3D).visibility_parent == NodePath(".."), "piece %s draws only while the far mesh does not" % p.name)
	await cleanup([mi])
