extends "res://devtools/capture_scenario.gd"
## Primitive attribution for the Yildirim Loop (works headless): for a camera at several points along the line, sums the
## triangles of every node that is visible, inside its visibility range and inside the frustum (no shadow passes), grouped
## by node path, and prints the biggest groups. Dev tool: its numbers are an estimate, the capture harness is the evidence.

const SCENE: String = "res://race/race_scene.tscn"
const CAR_SCENE: String = "res://vehicles/noctra_sable/noctra_sable.tscn"
const CAR_SPEC: String = "res://vehicles/specs/noctra_sable.tres"
const TRACK: String = "res://world/istanbul_yildirim/istanbul_yildirim.tscn"
const S_LIST: Array[float] = [150.0, 1500.0]

var _tri_cache: Dictionary = {}


func run() -> void:
	var cfg := RaceConfig.new()
	cfg.use_garage_paint = false
	cfg.autopilot = true
	cfg.laps = 2
	cfg.opponent_count = 3
	cfg.rival_mix = true
	cfg.track_scene = TRACK
	cfg.car_scene = CAR_SCENE
	cfg.car_spec_path = CAR_SPEC
	cfg.time_of_day = "day"
	var race: RaceScene = (load(SCENE) as PackedScene).instantiate() as RaceScene
	race.config = cfg
	tree.root.add_child(race)
	await cap.wait_frames(200)
	var cam := Camera3D.new()
	cam.fov = 62.0
	race.add_child(cam)
	for s: float in S_LIST:
		var p: Vector3 = race.track.get_point_at(s)
		var t: Vector3 = race.track.get_tangent_at(s)
		t.y = 0.0
		t = t.normalized()
		var eye: Vector3 = p - t * 6.0 + Vector3.UP * 2.4
		cam.global_transform = Transform3D(Basis.looking_at(t + Vector3.DOWN * 0.08, Vector3.UP), eye)
		cam.make_current()
		await cap.wait_frames(40)
		_report(race, cam, s)
	race.queue_free()
	await cap.wait_frames(3)


func _tris(mesh: Mesh) -> int:
	if mesh == null:
		return 0
	if _tri_cache.has(mesh):
		return _tri_cache[mesh]
	var n: int = 0
	for i: int in mesh.get_surface_count():
		var a: Array = mesh.surface_get_arrays(i)
		var idx: Variant = a[Mesh.ARRAY_INDEX]
		if idx != null and (idx as PackedInt32Array).size() > 0:
			n += (idx as PackedInt32Array).size() / 3
		else:
			n += (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	_tri_cache[mesh] = n
	return n


func _in_frustum(planes: Array[Plane], box: AABB) -> bool:
	for pl: Plane in planes:
		var out: bool = true
		for k: int in 8:
			if pl.distance_to(box.get_endpoint(k)) <= 0.0:
				out = false
				break
		if out:
			return false
	return true


func _report(race: Node, cam: Camera3D, s: float) -> void:
	var planes: Array[Plane] = cam.get_frustum()
	var eye: Vector3 = cam.global_position
	var re := RegEx.create_from_string("[0-9]+")
	var groups: Dictionary = {}
	var draws: Dictionary = {}
	var total: int = 0
	var total_draws: int = 0
	var stack: Array[Node] = [race]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c: Node in n.get_children():
			stack.push_back(c)
		if not (n is GeometryInstance3D) or not (n as Node3D).is_visible_in_tree():
			continue
		var gi: GeometryInstance3D = n as GeometryInstance3D
		var box: AABB = gi.global_transform * gi.get_aabb()
		if n is MultiMeshInstance3D:
			var mm: MultiMesh = (n as MultiMeshInstance3D).multimesh
			if mm == null or mm.instance_count == 0:
				continue
			box = _multimesh_world_box(n as MultiMeshInstance3D)
		var centre: Vector3 = box.get_center()
		var d: float = eye.distance_to(centre)
		if gi.visibility_range_end > 0.0 and d > gi.visibility_range_end:
			continue
		if gi.visibility_range_begin > 0.0 and d < gi.visibility_range_begin:
			continue
		if not _in_frustum(planes, box):
			continue
		var tris: int = 0
		var surf: int = 0
		if n is MeshInstance3D:
			tris = _tris((n as MeshInstance3D).mesh)
			surf = (n as MeshInstance3D).mesh.get_surface_count() if (n as MeshInstance3D).mesh != null else 0
		elif n is MultiMeshInstance3D:
			var mm2: MultiMesh = (n as MultiMeshInstance3D).multimesh
			var vis: int = mm2.visible_instance_count if mm2.visible_instance_count >= 0 else mm2.instance_count
			tris = _tris(mm2.mesh) * vis
			surf = mm2.mesh.get_surface_count() if mm2.mesh != null else 0
		else:
			continue
		total += tris
		var path: String = String(race.get_path_to(n))
		var parts: PackedStringArray = path.split("/")
		var deep: bool = parts.size() > 3 and parts[3] in ["Props", "FirstRow", "Road", "ParkedCars"]
		var key: String = "/".join(parts.slice(0, mini(parts.size(), 7 if deep else 4)))
		key = re.sub(key, "#", true)
		groups[key] = int(groups.get(key, 0)) + tris
		total_draws += surf
		var dkey: String = "/".join(parts.slice(0, mini(parts.size(), 4)))
		dkey = re.sub(dkey, "#", true)
		if parts.size() > 4 and (parts[3] == "Props" or parts[3] == "SecondRow"):
			dkey = parts[3] + "/" + re.sub(String(parts[parts.size() - 1]), "#", true)
		draws[dkey] = int(draws.get(dkey, 0)) + surf
	var keys: Array = groups.keys()
	keys.sort_custom(func(a: Variant, b: Variant) -> bool: return int(groups[a]) > int(groups[b]))
	print("PRIMS s=%d total=%d draws=%d" % [int(s), total, total_draws])
	for i: int in mini(8, keys.size()):
		print("  %8d  %s" % [int(groups[keys[i]]), keys[i]])
	var dk: Array = draws.keys()
	dk.sort_custom(func(a: Variant, b: Variant) -> bool: return int(draws[a]) > int(draws[b]))
	for i: int in mini(26, dk.size()):
		print("  DRAWS %4d  %s" % [int(draws[dk[i]]), dk[i]])


func _multimesh_world_box(m: MultiMeshInstance3D) -> AABB:
	var mm: MultiMesh = m.multimesh
	var local: AABB = mm.get_aabb()
	if local.size.length() > 0.01:
		return m.global_transform * local
	var mb: AABB = mm.mesh.get_aabb() if mm.mesh != null else AABB()
	var first: bool = true
	var box := AABB()
	for i: int in mm.instance_count:
		var b: AABB = m.global_transform * (mm.get_instance_transform(i) * mb)
		box = b if first else box.merge(b)
		first = false
	return box
