extends "res://tests/test_case.gd"
## RailPanels (fx/r3-facades): the LOD1 railing boxes of the side-district kits get tagged UVs (rail_panel.gdshader cuts
## balusters into them), other faces keep their UVs, and the four side districts really swap their LOD1 rails.

const DISTRICTS: Array[String] = ["res://world/istanbul_taksim/istanbul_taksim.tscn", "res://world/istanbul_yildirim/istanbul_yildirim.tscn"]


## One quad of w x h metres facing +Z at height y0 (two triangles, own vertices), appended to the arrays.
func _quad(pos: PackedVector3Array, uv: PackedVector2Array, idx: PackedInt32Array, w: float, h: float, y0: float, x0: float) -> void:
	var b: int = pos.size()
	for p: Vector3 in [Vector3(x0, y0, 0), Vector3(x0 + w, y0, 0), Vector3(x0 + w, y0 + h, 0), Vector3(x0, y0 + h, 0)]:
		pos.append(p)
		uv.append(Vector2(p.x, p.y))
	idx.append_array(PackedInt32Array([b, b + 1, b + 2, b, b + 2, b + 3]))


func test_tag_marks_only_rail_sized_faces() -> void:
	var pos := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	_quad(pos, uv, idx, 2.4, 1.02, 3.0, 0.0)    # balcony railing panel
	_quad(pos, uv, idx, 3.0, 2.8, 0.0, 5.0)     # a wall piece: too tall
	_quad(pos, uv, idx, 0.3, 1.0, 3.0, 9.0)     # a post: too narrow
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pos
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	check(RailPanels.tag(arr) == 1, "exactly the railing panel is tagged")
	var out: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	check(is_equal_approx(out[0].y, 100.0) and is_equal_approx(out[2].y, 101.0), "panel v runs 100..101 bottom to top")
	check(is_equal_approx(out[1].x - out[0].x, 2.4), "panel u is metres along the rail")
	check(out[4] == Vector2(5.0, 0.0) and out[8] == Vector2(9.0, 3.0), "other faces keep their UVs")


func test_districts_swap_lod1_rails() -> void:
	for path: String in DISTRICTS:
		var t: CityBuilder = (load(path) as PackedScene).instantiate() as CityBuilder
		add(t)
		await frames(2)
		var cut: int = 0
		for n: Node in t.find_children("LOD1", "MeshInstance3D", true, false):
			var mi: MeshInstance3D = n as MeshInstance3D
			for s: int in mi.mesh.get_surface_count():
				var m: Material = mi.get_surface_override_material(s)
				if m != null and m.resource_name.ends_with("_RailCut"):
					cut += 1
		metric(path.get_file().get_basename() + "_rail_cut_surfaces", cut)
		check(int(t.stats.get("rail_lod1_meshes", 0)) > 0, "%s: some LOD1 mesh has railing panels" % path.get_file())
		check(cut > 0, "%s: LOD1 railings use the cut-out material" % path.get_file())
		await cleanup([t])


## impostor_walls (fx/r4-lowdist): a side-district impostor takes the wall of its own LOD1, the wet_facade material with
## the largest area there (Yildirim apt a1: the cream stucco, not the stained concrete plinth); off by default.
func test_impostor_wall_is_the_largest_lod1_facade() -> void:
	var t: CityBuilder = (load("res://world/istanbul_yildirim/istanbul_yildirim.tscn") as PackedScene).instantiate() as CityBuilder
	check(t.impostor_walls, "Yildirim turns impostor walls on")
	check(t._largest_facade("bld_apt_a1") == "M_Plaster_Apt_Cream", "apt a1 impostor wall is M_Plaster_Apt_Cream, got %s" % t._largest_facade("bld_apt_a1"))
	t.impostor_walls = false
	check(t._impostor_wall("bld_apt_a1").is_empty(), "off: no impostor wall")
	t.free()
	check(not CityBuilder.new().impostor_walls, "impostor walls are off by default")
