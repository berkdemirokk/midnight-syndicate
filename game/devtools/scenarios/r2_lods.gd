extends "res://devtools/scenarios/car_audit.gd"
## Far-LOD review: for every car of --cars=a,b,c on the Vanta stage in its factory paint, the rear three-quarter at LOD0, LOD1 and LOD2
## (same framing, forced), plus LOD2 and LOD1 at a rival's real distance (--far=<m>, default 40) with the phone lens, and a tail view
## from behind-above at 8 m (the chase camera's angle). Shots (evidence/screens/r2_lods/): <id>_l0|l1|l2, <id>_far_l2, <id>_far_l1, <id>_tail_l0|l1|l2.
##   -- --capture=r2_lods --cars=kestrel_lynx,noctra_sable [--far=40]


func run() -> void:
	var ids: PackedStringArray = []
	var far_m: float = 40.0
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--cars="):
			ids = a.trim_prefix("--cars=").split(",")
		if a.begins_with("--far="):
			far_m = float(a.trim_prefix("--far="))
	_root = Node3D.new()
	tree.root.add_child(_root)
	var we := WorldEnvironment.new()
	we.environment = ShowroomSet.make_environment()
	_root.add_child(we)
	_set = ShowroomSet.new()
	_root.add_child(_set)
	_set.build_studio()
	_cam = Camera3D.new()
	_cam.fov = CAM_FOV
	_cam.far = 300.0
	_root.add_child(_cam)
	_cam.current = true
	for id: String in ids:
		var packed: PackedScene = load(CarCatalog.scene_path(id)) as PackedScene
		_car = packed.instantiate() as CarLod
		_car.paint_colour = BrandPaint.maker_paint(id, PAINTS[0])
		_car.force_lod0 = false
		_root.add_child(_car)
		_car.set_forced(0)
		await cap.wait_frames(SETTLE_FRAMES)
		var box: AABB = _lod0_box(_car)
		var centre: Vector3 = box.get_center()
		var dist: float = AUDIT_LENGTHS * maxf(box.size.z, box.size.x * 2.0)
		var quick: bool = OS.get_cmdline_user_args().has("--quick")  # rear 3/4 at LOD1 and LOD2 only
		for lod: int in ([1, 2] if quick else [0, 1, 2]):
			_car.set_forced(lod)
			_aim_at(_eye(centre, dist, 143.0, 10.0), centre)
			await cap.wait_frames(SHOT_SETTLE_FRAMES)
			await cap.shot("%s_l%d" % [id, lod])
			if quick:
				continue
			var tail_c: Vector3 = Vector3(centre.x, centre.y - 0.15, box.position.z + 0.3)
			_aim_at(_eye(tail_c, 3.6, 165.0, 12.0), tail_c)
			await cap.wait_frames(SHOT_SETTLE_FRAMES)
			await cap.shot("%s_tail_l%d" % [id, lod])
		_cam.fov = 50.0
		for lod: int in ([] if quick else [2, 1]):
			_car.set_forced(lod)
			_aim_at(centre + Vector3(sin(deg_to_rad(150.0)), 0.04, cos(deg_to_rad(150.0))) * far_m, centre)
			await cap.wait_frames(SHOT_SETTLE_FRAMES)
			await cap.shot("%s_far_l%d" % [id, lod])
		_cam.fov = CAM_FOV
		_car.queue_free()
		await cap.wait_frames(SHOT_SETTLE_FRAMES)
