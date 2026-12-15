extends "res://tests/test_case.gd"
## StreetDetail merges kit pieces from arrays read once per kind (_kit_of / _place_piece); the vertex-by-vertex SurfaceTool path
## (_append) is the reference: same positions, normals and colours, piece by piece, for a rotation, a uniform scale and a stretch.

const KINDS: PackedStringArray = ["ist_eave_bracket", "ist_roof_vent", "ist_ridge_finial", "ist_chimney_a", "ist_dormer_a", "ist_chimney_b", "ist_parapet_2m", "ist_roof_tank"]


func test_merged_arrays_match_the_surface_tool() -> void:
	var detail := StreetDetail.new()
	var transforms: Array[Transform3D] = [
		Transform3D(Basis(Vector3.UP, 0.7), Vector3(3.0, 2.0, 1.0)),
		Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3.ONE * 0.7), Vector3(-5.0, 9.0, 40.0)),
		Transform3D(Basis(Vector3.UP, 0.3) * Basis.from_scale(Vector3(2.5, 1.0, 1.0)), Vector3(1.0, 1.0, 1.0)),
	]
	var worst: float = 0.0
	var pieces: int = 0
	for kind: String in KINDS:
		var mesh: Mesh = StreetDetail._mesh_of(StreetDetail.DIR + kind + ".glb")
		if mesh == null:
			continue
		var kit: Dictionary = detail._kit_of(kind)
		check(not kit.is_empty(), "%s: kit piece read" % kind)
		for xf: Transform3D in transforms:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			StreetDetail._append(st, mesh, xf)
			var ref: Array = st.commit().surface_get_arrays(0)
			var vs := PackedVector3Array()
			var ns := PackedVector3Array()
			var cs := PackedColorArray()
			StreetDetail._place_piece(kit, xf, vs, ns, cs)
			var rv: PackedVector3Array = ref[Mesh.ARRAY_VERTEX]
			var rn: PackedVector3Array = ref[Mesh.ARRAY_NORMAL]
			var rc: PackedColorArray = ref[Mesh.ARRAY_COLOR]
			check(rv.size() == vs.size() and rn.size() == ns.size() and rc.size() == cs.size(), "%s: %d/%d/%d vs %d/%d/%d vertices" % [kind, vs.size(), ns.size(), cs.size(), rv.size(), rn.size(), rc.size()])
			if rv.size() != vs.size():
				continue
			for i: int in rv.size():
				worst = maxf(worst, maxf(rv[i].distance_to(vs[i]), rn[i].distance_to(ns[i])))
				check(rc[i].is_equal_approx(cs[i]), "%s: colour %d differs" % [kind, i])
			pieces += 1
	check(pieces > 0, "no kit piece compared")
	check(worst < 2.0e-3, "positions and normals differ by %.5f" % worst)  # the SurfaceTool path stores the compressed normal
	metric("worst_diff", snappedf(worst, 0.000001))
	detail.free()
