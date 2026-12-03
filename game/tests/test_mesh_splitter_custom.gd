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
