extends "res://tests/test_case.gd"
## Garraf massif backdrop (assets_src/world/tracks/coast_hills.py): scenery only, inside the loop, never on the road.

const HILLS: String = "res://assets/world/barcelona_garraf/barcelona_garraf_hills.glb"
const CENTRE: String = "res://assets/world/barcelona_garraf/barcelona_garraf_centerline.json"
const SCENE: String = "res://world/barcelona_garraf/barcelona_garraf.tscn"


func _meshes(n: Node, out: Array[MeshInstance3D]) -> void:
	if n is MeshInstance3D:
		out.append(n as MeshInstance3D)
	for c: Node in n.get_children():
		_meshes(c, out)


func _has_body(n: Node) -> bool:
	if n is CollisionObject3D or n is CollisionShape3D:
		return true
	for c: Node in n.get_children():
		if _has_body(c):
			return true
	return false


func test_hills_are_scenery_off_the_road() -> void:
	var root: Node3D = (load(HILLS) as PackedScene).instantiate() as Node3D
	var ms: Array[MeshInstance3D] = []
	_meshes(root, ms)
	check(not ms.is_empty(), "the hills GLB has a mesh")
	check(not _has_body(root), "no collider: the massif is backdrop only")
	var centre: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CENTRE))
	var road: PackedVector2Array = PackedVector2Array()
	for s: Variant in centre["samples"]:
		var p: Array = (s as Dictionary)["pos"]
		road.append(Vector2(float(p[0]), float(p[2])))
	var tris: int = 0
	var near_raised: int = 0
	var top: float = 0.0
	for mi: MeshInstance3D in ms:
		var mesh: Mesh = mi.mesh
		for si: int in mesh.get_surface_count():
			var arr: Array = mesh.surface_get_arrays(si)
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			tris += idx.size() / 3
			var mat: BaseMaterial3D = mesh.surface_get_material(si) as BaseMaterial3D
			check(mat != null and mat.albedo_texture != null, "textured limestone material, not flat colour")
			for v: Vector3 in arr[Mesh.ARRAY_VERTEX] as PackedVector3Array:
				var w: Vector3 = mi.global_transform * v if mi.is_inside_tree() else mi.transform * v
				top = maxf(top, w.y)
				if w.y > 0.5:
					var best: float = INF
					for q: Vector2 in road:
						best = minf(best, q.distance_squared_to(Vector2(w.x, w.z)))
					if sqrt(best) < 20.0:
						near_raised += 1
	metric("garraf_hills_tris", tris)
	metric("garraf_hills_top_m", snappedf(top, 0.1))
	check(tris > 1000 and tris < 10000, "hills cost %d triangles (want 1k-10k)" % tris)
	check(near_raised == 0, "%d raised hill vertices within 20 m of the road" % near_raised)
	check(top > 40.0, "the massif rises above the rooftops (top %.1f m)" % top)
	root.free()


func test_garraf_scene_instances_the_hills() -> void:
	var txt: String = FileAccess.get_file_as_string(SCENE)
	check(txt.contains("barcelona_garraf_hills.glb") and txt.contains("CoastHills"), "Garraf scene instances the massif")


const MARINA: String = "res://assets/world/barcelona_sitges/barcelona_sitges_marina.glb"
const SITGES_CENTRE: String = "res://assets/world/barcelona_sitges/barcelona_sitges_centerline.json"


func test_marina_is_on_the_water_and_coloured() -> void:
	var root: Node3D = (load(MARINA) as PackedScene).instantiate() as Node3D
	var ms: Array[MeshInstance3D] = []
	_meshes(root, ms)
	check(ms.size() == 2, "boats and pontoons, two meshes (two draws)")
	check(not _has_body(root), "no collider: the marina lies beyond the sea wall")
	var centre: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SITGES_CENTRE))
	var road: PackedVector2Array = PackedVector2Array()
	for s: Variant in centre["samples"]:
		var p: Array = (s as Dictionary)["pos"]
		road.append(Vector2(float(p[0]), float(p[2])))
	var tris: int = 0
	var near: int = 0
	for mi: MeshInstance3D in ms:
		for si: int in mi.mesh.get_surface_count():
			var arr: Array = mi.mesh.surface_get_arrays(si)
			tris += (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
			var mat: BaseMaterial3D = mi.mesh.surface_get_material(si) as BaseMaterial3D
			if mi.name == "marina_boats":
				check(mat != null and mat.vertex_color_use_as_albedo, "boat gelcoat reads its vertex colours (stripes, decks, windows)")
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			for vi: int in range(0, verts.size(), 7):
				var w: Vector3 = mi.transform * verts[vi]
				var best: float = INF
				for q: Vector2 in road:
					best = minf(best, q.distance_squared_to(Vector2(w.x, w.z)))
				if sqrt(best) < 14.0:
					near += 1
	metric("sitges_marina_tris", tris)
	check(tris > 2000 and tris < 20000, "marina costs %d triangles" % tris)
	check(near == 0, "%d marina vertices within 14 m of the road" % near)
	check(FileAccess.get_file_as_string("res://world/barcelona_sitges/barcelona_sitges.tscn").contains("barcelona_sitges_marina.glb"), "Sitges scene instances the marina")
	root.free()


func test_hills_material_reads_vertex_colour() -> void:
	var root: Node3D = (load(HILLS) as PackedScene).instantiate() as Node3D
	var ms: Array[MeshInstance3D] = []
	_meshes(root, ms)
	var mat: BaseMaterial3D = ms[0].mesh.surface_get_material(0) as BaseMaterial3D
	check(mat != null and mat.vertex_color_use_as_albedo and mat.normal_enabled, "limestone: scrub tint from vertex colour, normal map on")
	root.free()


func test_coast_scenery_stays_out_of_the_road_mirror() -> void:
	check(RaceScene.MIRROR_SKIP_ROOTS.has("Marina") and RaceScene.MIRROR_SKIP_ROOTS.has("CoastHills"), "marina and massif skip the planar mirror pass")
	for path: String in ["res://world/barcelona_sitges/barcelona_sitges.tscn", "res://world/barcelona_garraf/barcelona_garraf.tscn"]:
		var txt: String = FileAccess.get_file_as_string(path)
		check(txt.contains('name="Marina"') or txt.contains('name="CoastHills"'), "%s names its coast node as the mirror skip list expects" % path)
