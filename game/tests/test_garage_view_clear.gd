extends "res://tests/test_case.gd"
## Nothing of the garage room may stand between the camera and the car. For every car in the garage, every preset view on every
## screen (the fitted camera reaches 10.5 m for the longest cars), rays run from the camera to the car's silhouette sample
## points; none may hit room geometry (props, columns, guards, the lift, racks). The room shell (walls, floor, ceiling) is
## exempt. A 20-degree sweep of free orbit poses is run too and its blockers printed (VIEWCLEAR), not asserted: a player who
## drags the camera round behind the lift or a wall rack is looking through it, which no layout can prevent.

const SCREENS: Array[String] = ["garage", "modify", "upgrades", "paint", "rims", "collection"]
const SHELL_SKIP: Array[String] = ["Floor", "Ceiling", "WallGradient", "BackWall", "Walls", "FloorMarks", "OilStains", "TyreMarks", "FloorLines", "WindowSpill", "StreetGround"]
const SWEEP_DIST: float = 10.5
const MARGIN: float = 0.3  ## the ray stops this far short of each sample point (the car's own paint, plinth-free floor)

var _hits: Dictionary = {}
var _max_cam: float = 0.0
var _preset_fail: int = 0
var _preset_hits: Dictionary = {}
var _cur: Dictionary = {}
var _cams: Dictionary = {}


func _is_room_mesh(mi: MeshInstance3D) -> bool:
	if mi.mesh == null or not mi.is_visible_in_tree():
		return false
	var n: String = String(mi.name)
	for s: String in SHELL_SKIP:
		if n == s:
			return false
	return true


func _add_colliders(g: Node3D) -> Array[StaticBody3D]:
	var out: Array[StaticBody3D] = []
	var shell: Node = g.find_child("ShowroomShell", true, false)
	for n: Node in shell.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		if not _is_room_mesh(mi):
			continue
		var sb := StaticBody3D.new()
		sb.name = "TestBody_" + String(mi.name)
		sb.set_meta("room_mesh", String(mi.name))
		var cs := CollisionShape3D.new()
		cs.shape = mi.mesh.create_trimesh_shape()
		sb.add_child(cs)
		mi.add_child(sb)
		out.append(sb)
	return out


func _blocked(g: Node3D, pts: PackedVector3Array, cam_pos: Vector3, tag: String) -> int:
	_max_cam = maxf(_max_cam, Vector2(cam_pos.x, cam_pos.z).length())
	var space: PhysicsDirectSpaceState3D = g.get_world_3d().direct_space_state
	var count: int = 0
	var step: int = maxi(1, pts.size() / 24)
	var i: int = 0
	while i < pts.size():
		var p: Vector3 = pts[i]
		i += step
		var to: Vector3 = cam_pos + (p - cam_pos).normalized() * maxf(0.0, cam_pos.distance_to(p) - MARGIN)
		var q := PhysicsRayQueryParameters3D.create(cam_pos, to)
		var r: Dictionary = space.intersect_ray(q)
		if not r.is_empty():
			var nm: String = String((r["collider"] as Node).get_meta("room_mesh", "?"))
			_cur[nm] = int(_cur.get(nm, 0)) + 1
			count += 1
	return count


func test_no_room_geometry_between_camera_and_car() -> void:
	MSTheme.set_phone(false)
	var sv := SubViewport.new()
	sv.size = Vector2i(1920, 1080)
	sv.own_world_3d = true
	tree.root.add_child(sv)
	var g: Node3D = (load("res://ui/garage/garage.tscn") as PackedScene).instantiate() as Node3D
	sv.add_child(g)
	await frames(6)
	var bodies: Array[StaticBody3D] = _add_colliders(g)
	check(bodies.size() > 20, "room colliders built (%d)" % bodies.size())
	await tree.physics_frame
	await tree.physics_frame
	var failed: int = 0
	var failures_txt: Array[String] = []
	for id: String in CarCatalog.garage_ids():
		g.show_car(id)
		await frames(4)
		_cur = _preset_hits
		for screen: String in SCREENS:
			g.get_hud().go_screen(screen, false)
			await frames(6)
			for view: String in GarageOrbit.PRESETS:
				g.go_view(view)
				var guard: int = 0
				while g.orbit.is_preset_moving() and guard < 400:
					await tree.process_frame
					guard += 1
				await frames(2)
				var pts: PackedVector3Array = g.silhouette_points(true)
				var lp: Vector3 = g.find_child("ShowroomShell", true, false).to_local(g.get_camera().global_position)
				var key: String = view
				var cur: Array = _cams.get(key, [Vector3(99, 0, 99), Vector3(-99, 0, -99)])
				cur[0] = Vector3(minf(cur[0].x, lp.x), 0, minf(cur[0].z, lp.z))
				cur[1] = Vector3(maxf(cur[1].x, lp.x), 0, maxf(cur[1].z, lp.z))
				_cams[key] = cur
				var b: int = _blocked(g, pts, g.get_camera().global_position, "%s %s %s" % [id, screen, view])
				if b > 0:
					_preset_fail += 1
					failed += 1
					if failures_txt.size() < 12:
						failures_txt.append("%s %s %s: %d rays blocked (%s)" % [id, screen, view, b, _preset_hits])
		_cur = _hits
		# free orbit: every 20 degrees round the car at the zoom limit and at 7 m, low and high
		g.get_hud().go_screen("garage", false)
		await frames(4)
		for d: float in [7.0, SWEEP_DIST]:
			for pitch: float in [4.0, 14.0]:
				for k: int in 18:
					g.orbit.set_pose(TAU * float(k) / 18.0, pitch, d)
					g._update_camera(-1.0)
					var b2: int = _blocked(g, g.silhouette_points(true), g.get_camera().global_position, "sweep")
					if b2 > 0:
						failed += 1
						if failures_txt.size() < 12:
							failures_txt.append("%s sweep yaw %d pitch %d dist %.1f: %d rays blocked (%s)" % [id, k * 20, int(pitch), d, b2, _hits])
	print("VIEWCLEAR camera x/z ranges (shell frame) by view: %s" % [_cams])
	print("VIEWCLEAR preset poses blocked: %d; by mesh: %s" % [_preset_fail, _preset_hits])
	print("VIEWCLEAR blocked poses: %d; farthest camera %.2f m from the car; blockers by mesh: %s" % [failed, _max_cam, _hits])
	for t: String in failures_txt:
		print("VIEWCLEAR   " + t)
	check(_preset_fail == 0, "%d preset camera poses have room geometry between camera and car: %s" % [_preset_fail, _preset_hits])
	sv.queue_free()
	await frames(1)
