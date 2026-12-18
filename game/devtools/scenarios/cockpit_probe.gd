extends "res://devtools/capture_scenario.gd"
## Every catalog car from its driver's eye, on the starting grid of a real race: which cabins can carry a driver view.
## Args: --event=<id>, --cars=a,b (default all), --size=WxH, --eye=dx,dy,dz (added to the guess), --fov=<vertical deg>, --pitch=<deg>
## --eyes=dx,dy,dz/dx,dy,dz/... shoots each eye in turn (files eye_<car>_<n>)
## --bare also shoots each frame again with the car hidden (eye_..._bare): the difference is the cabin, the rest is the opening

const SCENE: String = "res://race/race_scene.tscn"


func run() -> void:
	var event_id: String = "ortakoy_night"
	var ids: PackedStringArray = PackedStringArray(CarCatalog.available_ids())
	var size := Vector2i(1278, 590)
	var add := Vector3.ZERO
	var fov: float = 55.0
	var pitch: float = -4.5
	var eyes: Array[Vector3] = []
	var bare: bool = false
	var hide: String = ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--event="):
			event_id = a.trim_prefix("--event=")
		elif a.begins_with("--cars="):
			ids = a.trim_prefix("--cars=").split(",")
		elif a.begins_with("--size="):
			var p: PackedStringArray = a.trim_prefix("--size=").split("x")
			size = Vector2i(int(p[0]), int(p[1]))
		elif a.begins_with("--eye="):
			var e: PackedFloat64Array = a.trim_prefix("--eye=").split_floats(",")
			add = Vector3(e[0], e[1], e[2])
		elif a.begins_with("--eyes="):
			for one: String in a.trim_prefix("--eyes=").split("/"):
				var e2: PackedFloat64Array = one.split_floats(",")
				eyes.append(Vector3(e2[0], e2[1], e2[2]))
		elif a.begins_with("--hide="):
			hide = a.trim_prefix("--hide=")
		elif a == "--bare":
			bare = true
		elif a.begins_with("--fov="):
			fov = float(a.trim_prefix("--fov="))
		elif a.begins_with("--pitch="):
			pitch = float(a.trim_prefix("--pitch="))
	var cfg: RaceConfig = EventCatalog.config_for(event_id)
	cfg.autopilot = true
	cfg.use_garage_paint = false
	cfg.tutorial = true
	cap.set_size(size.x, size.y)
	await cap.wait_frames(3)
	var scene: RaceScene = (load(SCENE) as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	tree.root.add_child(scene)
	while scene.race == null or scene.hud == null or scene.player == null:
		await cap.wait_frames(1)
	while scene.race.state != RaceManager.State.RACING:
		await cap.wait_frames(1)
	await cap.wait_seconds(0.5)
	var at: Transform3D = scene.player.global_transform
	scene.process_mode = Node.PROCESS_MODE_DISABLED
	scene.hud.visible = false
	for c: ArcadeCar in scene.cars:
		c.visible = false
	var cam := Camera3D.new()
	cam.near = 0.03
	cam.far = 2000.0
	cam.fov = fov
	tree.root.add_child(cam)
	cam.make_current()
	for id: String in ids:
		var spec: CarSpec = load(CarCatalog.spec_path(id)) as CarSpec
		var car: ArcadeCar = CarFactory.create(CarCatalog.scene_path(id), spec, BrandPaint.maker_paint(id, Color(0.6, 0.02, 0.03)))
		tree.root.add_child(car)
		car.process_mode = Node.PROCESS_MODE_DISABLED
		car.global_transform = at
		var inside := AABB()
		var body := AABB()
		for m: Node in car.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			var path: String = str(car.get_path_to(mi))
			if mi.mesh == null or path.contains("LOD1") or path.contains("LOD2") or path.contains("LOD3"):
				continue
			var box: AABB = (car.global_transform.affine_inverse() * mi.global_transform) * mi.mesh.get_aabb()
			body = box if body.size == Vector3.ZERO else body.merge(box)
			if str(mi.name).to_lower().contains("interior"):
				inside = box if inside.size == Vector3.ZERO else inside.merge(box)
		for n: Node in car.find_children("*", "", true, false):
			if n.has_method("set_forced"):
				n.call("set_forced", 0)
		var cabin: Cockpit = Cockpit.attach(car)
		cabin.process_mode = Node.PROCESS_MODE_DISABLED  # it would switch off at once: this lens is not the race camera
		cabin.set_active(true)
		if cabin.has_wheel():
			cabin.call("_pose", -0.5)
		if hide != "":
			for hn: String in hide.split(","):
				var hm: Node3D = car.find_child(hn, true, false) as Node3D
				if hm != null:
					hm.visible = false
		var list: Array[Vector3] = eyes.duplicate()
		if list.is_empty():
			list.append(add)
		for k: int in list.size():
			var one_eye: Vector3 = list[k]
			var eye: Vector3 = ChaseCamera.driver_eye(spec) + one_eye
			print("WHEEL %s %s" % [id, cabin.has_wheel()])
			print("COCKPIT %s roof %.2f nose %.2f tail %.2f inside x %.2f..%.2f y %.2f..%.2f z %.2f..%.2f eye %s" % [id, body.end.y, body.position.z, body.end.z,
				inside.position.x, inside.end.x, inside.position.y, inside.end.y, inside.position.z, inside.end.z, eye])
			cam.global_transform = car.global_transform * Transform3D(Basis.from_euler(Vector3(deg_to_rad(pitch), 0.0, 0.0)), eye)
			await cap.wait_frames(4)
			await cap.shot("eye_" + id + ("" if eyes.is_empty() else "_%d" % k))
			if bare:
				car.visible = false
				await cap.wait_frames(3)
				await cap.shot("eye_" + id + ("" if eyes.is_empty() else "_%d" % k) + "_bare")
				car.visible = true
		car.queue_free()
		await cap.wait_frames(1)


## Highest body point over (x, z) in car space, LOD0 only.
func _roof_at(car: Node3D, x: float, z: float) -> float:
	var top: float = -INF
	for m: Node in car.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var path: String = str(car.get_path_to(mi))
		if mi.mesh == null or path.contains("LOD1") or path.contains("LOD2") or path.contains("LOD3") or not mi.get_parent_node_3d():
			continue
		var xf: Transform3D = car.global_transform.affine_inverse() * mi.global_transform
		var box: AABB = xf * mi.mesh.get_aabb()
		if x < box.position.x or x > box.end.x or z < box.position.z or z > box.end.z or box.end.y <= top or box.size.z > 8.0:
			continue
		var f: PackedVector3Array = mi.mesh.get_faces()
		var i: int = 0
		while i < f.size():
			var a: Vector3 = xf * f[i]
			var b: Vector3 = xf * f[i + 1]
			var c: Vector3 = xf * f[i + 2]
			i += 3
			var d: float = (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z)
			if absf(d) < 0.0000001:
				continue
			var u: float = ((b.z - c.z) * (x - c.x) + (c.x - b.x) * (z - c.z)) / d
			var v: float = ((c.z - a.z) * (x - c.x) + (a.x - c.x) * (z - c.z)) / d
			if u < 0.0 or v < 0.0 or u + v > 1.0:
				continue
			top = maxf(top, u * a.y + v * b.y + (1.0 - u - v) * c.y)
	return top


## Top line of the car over the driver's seat, front to back.
func _profile(car: Node3D) -> String:
	var out: PackedStringArray = []
	for k: int in 13:
		var z: float = -1.6 + 0.2 * k
		out.append("%.1f:%.2f" % [z, _roof_at(car, -0.36, z)])
	return " ".join(out)
