extends "res://tests/test_case.gd"
## World lane, round 2 (2026-12-15): the manhole cover gets per-disc UVs (centre 0.5, rim 0.5 out), the far-box street front
## is on in the three side districts that had flat boxes, and the pavement crowd node is in the districts with empty pavements.


## A triangle fan of r metres around c in the XZ plane, 14 sides, own vertices per triangle (as the road decals).
func _disc(pos: PackedVector3Array, c: Vector3, r: float) -> void:
	for q: int in 14:
		var a1: float = TAU * float(q) / 14.0
		var a2: float = TAU * float(q + 1) / 14.0
		pos.append(c)
		pos.append(c + Vector3(r * cos(a1), 0.0, r * sin(a1)))
		pos.append(c + Vector3(r * cos(a2), 0.0, r * sin(a2)))


func test_manhole_cover_uvs() -> void:
	var pos := PackedVector3Array()
	_disc(pos, Vector3(10.0, 0.0, 4.0), 0.35)
	_disc(pos, Vector3(-30.0, 0.1, 80.0), 0.35)
	var uv := PackedVector2Array()
	uv.resize(pos.size())
	uv.fill(Vector2(0.0, 1.0))
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pos
	arr[Mesh.ARRAY_TEX_UV] = uv
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := StandardMaterial3D.new()
	mat.resource_name = "M_Manhole"
	mesh.surface_set_material(0, mat)
	var out: ArrayMesh = MaterialLibrary.map_cover_uvs(mesh)
	if out == mesh:
		print("test_world_r2: the dummy renderer keeps no vertex data, UV mapping not checked")
		return
	var m_uv: PackedVector2Array = out.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
	check(m_uv.size() == pos.size(), "every vertex keeps a UV")
	check(m_uv[0].distance_to(Vector2(0.5, 0.5)) < 0.02, "the first disc's centre sits at (0.5, 0.5)")
	check(m_uv[42].distance_to(Vector2(0.5, 0.5)) < 0.02, "the second disc's centre sits at (0.5, 0.5) too")
	check(absf(m_uv[1].distance_to(Vector2(0.5, 0.5)) - 0.5) < 0.02, "a rim vertex is 0.5 from the centre")
	check(out.surface_get_material(0) == mat, "the surface keeps its material")


func test_side_districts_use_the_street_front_and_the_crowd() -> void:
	for d: String in ["bogaz", "galata", "dolapdere"]:
		var text: String = FileAccess.get_file_as_string("res://world/istanbul_%s/istanbul_%s.tscn" % [d, d])
		check(text.contains("\"front_mode\": 1.0"), "%s: the far boxes take the procedural street front" % d)
	for d: String in ["dolapdere", "yildirim", "maslak"]:
		var text: String = FileAccess.get_file_as_string("res://world/istanbul_%s/istanbul_%s.tscn" % [d, d])
		check(text.contains("pavement_crowd.gd"), "%s: the pavement crowd is in the scene" % d)
