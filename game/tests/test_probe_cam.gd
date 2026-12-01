extends "res://tests/test_case.gd"
const FlatWorld = preload("res://tests/helpers/flat_world.gd")
const K: float = 3.6
var st: float = 0.0

func _kb(car: ArcadeCar, target: float) -> void:
	var rate: float = lerpf(6.0, 2.2, clampf(car.speed_kmh / 286.0, 0.0, 1.0))
	if target == 0.0:
		rate *= 2.5
	st = move_toward(st, target, rate / 60.0)
	car.input.steer = st

func test_cam() -> void:
	var g := FlatWorld.make_ground(0.0)
	add(g)
	for cs: Array in [["arden_bruiser", 120.0], ["noctra_sable", 200.0]]:
		var car := ArcadeCar.new()
		car.spec = load("res://vehicles/specs/%s.tres" % cs[0]) as CarSpec
		add(car)
		car.reset_to(Transform3D(Basis.IDENTITY, Vector3(0, 0.47, 0)))
		var cam := ChaseCamera.new()
		add(cam)
		cam.target = car
		cam.current = true
		await frames(3)
		cam.snap()
		car.linear_velocity = -car.global_transform.basis.z * float(cs[1]) / K
		car.input.throttle = 1.0
		st = 0.0
		var prev_yaw := cam.global_rotation.y
		var max_rate := 0.0
		var max_when := 0.0
		var min_vis := 1.0
		var line := ""
		for i in 420:
			var t := float(i) / 60.0
			_kb(car, 1.0 if t < 1.5 else 0.0)
			await frames(1)
			var cy: float = cam.global_rotation.y
			var rate: float = absf(wrapf(cy - prev_yaw, -PI, PI)) * 60.0
			prev_yaw = cy
			if rate > max_rate:
				max_rate = rate
				max_when = t
			# how well the car is framed: angle between camera forward and direction to car
			var to_car: Vector3 = (car.global_position - cam.global_position).normalized()
			var fwd: Vector3 = -cam.global_transform.basis.z
			var ang: float = rad_to_deg(acos(clampf(fwd.dot(to_car), -1.0, 1.0)))
			var carfwd: Vector3 = -car.global_transform.basis.z
			var rel: float = rad_to_deg(acos(clampf(Vector3(fwd.x, 0, fwd.z).normalized().dot(Vector3(carfwd.x, 0, carfwd.z).normalized()), -1.0, 1.0)))
			if i % 30 == 0:
				line += "t%.1f camVsCarYaw=%.0f frame=%.0f slip=%.0f | " % [t, rel, ang, car.drift_angle_deg]
		print("PROBE CAMSPIN %s %d maxCamYawRate=%.0fdeg/s at t=%.2f | %s" % [cs[0], int(cs[1]), rad_to_deg(max_rate), max_when, line])
		# reset 180 teleport
		car.reset_to(Transform3D(Basis(Vector3.UP, PI), Vector3(300, 0.47, 300)))
		var pos0 := cam.global_position
		var jumps: Array[String] = []
		var prevp := cam.global_position
		var maxstep := 0.0
		for i in 60:
			await frames(1)
			var d: float = cam.global_position.distance_to(prevp)
			prevp = cam.global_position
			maxstep = maxf(maxstep, d)
			if i < 40 and i % 5 == 0:
				var to_car2: Vector3 = (car.global_position - cam.global_position)
				jumps.append("t%.2f dist=%.1f" % [float(i) / 60.0, to_car2.length()])
		print("PROBE CAMRESET %s teleport 424m + 180deg: camera distance to car over time: %s maxStep=%.1f" % [cs[0], ", ".join(jumps), maxstep])
		await cleanup([car, cam])
	await cleanup([g])
