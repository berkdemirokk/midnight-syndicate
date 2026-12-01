extends "res://tests/test_case.gd"
## Bogaz far shore (world/istanbul_bogaz/bogaz_shore.gd): layered terrain, houses, trees, mosques; every mesh face points out
## (a wrongly wound box would light and cull inside out); the draw budget of the shore stays small.

const MAX_DRAWS: int = 12
const MAX_TRIS: int = 120000


func test_shore_builds_layers_and_stays_in_budget() -> void:
	var shore := BogazShore.new()
	add(shore)
	await frames(2)
	check(int(shore.stats.get("houses", 0)) > 800, "far shore has a village, not a handful of boxes: %d" % int(shore.stats.get("houses", 0)))
	check(int(shore.stats.get("mosques", 0)) >= 4, "mosques with minarets on the crests")
	check(int(shore.stats.get("trees", 0)) > 300, "cypress and pine masses")
	var draws: int = 0
	var tris: int = 0
	for n: Node in shore.find_children("*", "GeometryInstance3D", true, false):
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			draws += (n as MeshInstance3D).mesh.get_surface_count()
			tris += _tris((n as MeshInstance3D).mesh)
		elif n is MultiMeshInstance3D:
			var mm: MultiMesh = (n as MultiMeshInstance3D).multimesh
			draws += 1
			tris += _tris(mm.mesh) * mm.instance_count
	metric("bogaz_shore_draws", draws)
	metric("bogaz_shore_tris", tris)
	check(draws <= MAX_DRAWS, "far shore draws %d <= %d" % [draws, MAX_DRAWS])
	check(tris <= MAX_TRIS, "far shore tris %d <= %d" % [tris, MAX_TRIS])
	# three ridges: height is monotone enough that a middle ridge crest stands above the gully in front of it
	var front: float = shore.height_at(BogazShore.X0 + 0.28 * (BogazShore.X1 - BogazShore.X0), 0.0)
	check(front > 25.0, "first ridge rises from the water")
	check_range(shore.height_at(BogazShore.X0, 100.0), 0.0, 1.0, "the shore line is at sea level")
	var hills: MeshInstance3D = shore.get_node("FarHills") as MeshInstance3D
	var norms: PackedVector3Array = (hills.mesh.surface_get_arrays(0) as Array)[Mesh.ARRAY_NORMAL]
	var up: int = 0
	for n3: Vector3 in norms:
		if n3.y > 0.0:
			up += 1
	check(float(up) / float(norms.size()) > 0.97, "terrain faces up (%d of %d)" % [up, norms.size()])
	shore.free()


class FakeConfig extends RefCounted:
	var time_of_day: String = "day"


class FakeRace extends Node3D:
	var config := FakeConfig.new()


## By day the shore carries its own haze (scene fog off, albedo scaled down); at sunset and night the scene fog stays and the albedo is full.
func test_fog_and_albedo_follow_the_hour() -> void:
	for tod: String in ["day", "sunset", "night"]:
		var race := FakeRace.new()
		race.config.time_of_day = tod
		add(race)
		var shore := BogazShore.new()
		race.add_child(shore)
		await frames(2)
		var hills: MeshInstance3D = shore.get_node("FarHills") as MeshInstance3D
		var mat: StandardMaterial3D = hills.material_override as StandardMaterial3D
		check(mat.disable_fog == (tod == "day"), "%s: terrain fog switch" % tod)
		check_range(mat.albedo_color.r, float(BogazShore.ALBEDO_BY_TOD[tod]) - 0.001, float(BogazShore.ALBEDO_BY_TOD[tod]) + 0.001, "%s: terrain albedo scale" % tod)
		var houses: GeometryInstance3D = shore.get_node("FarHouses") as GeometryInstance3D
		var code: String = ((houses.material_override as ShaderMaterial).shader as Shader).code
		check(code.contains("render_mode fog_disabled;") == (tod == "day"), "%s: house shader fog mode" % tod)
		race.free()


func test_unit_meshes_face_outward() -> void:
	var shore := BogazShore.new()
	for pair: Array in [[shore._box_mesh(), Vector3(0.0, 0.5, 0.0)], [shore._gable_mesh(), Vector3(0.0, 0.3, 0.0)], [shore._cone_mesh(), Vector3(0.0, 0.3, 0.0)]]:
		var mesh: Mesh = pair[0]
		var arr: Array = mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var out: int = 0
		for i: int in verts.size():
			if norms[i].dot(verts[i] - (pair[1] as Vector3)) > 0.0:
				out += 1
		check(float(out) / float(verts.size()) > 0.95, "mesh normals point away from the inside (%d of %d)" % [out, verts.size()])
	shore.free()


func _tris(mesh: Mesh) -> int:
	var n: int = 0
	for s: int in mesh.get_surface_count():
		var a: Array = mesh.surface_get_arrays(s)
		n += (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3 if a[Mesh.ARRAY_INDEX] != null else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return n
