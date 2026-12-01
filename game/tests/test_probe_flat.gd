extends "res://tests/test_case.gd"
## THROWAWAY probe (not committed): human-like inputs on flat ground.

const FlatWorld = preload("res://tests/helpers/flat_world.gd")
const K: float = 3.6
const CARS: Array[String] = ["noctra_sable", "noctra_vela", "kestrel_gtr", "arden_bruiser", "bosfor_yildirim"]

var steer_state: float = 0.0


func _spawn(spec_name: String, yaw: float = 0.0, pos: Vector3 = Vector3(0, 0.47, 0)) -> ArcadeCar:
	var car := ArcadeCar.new()
	car.spec = load("res://vehicles/specs/%s.tres" % spec_name) as CarSpec
	add(car)
	car.reset_to(Transform3D(Basis(Vector3.UP, yaw), pos))
	return car


# Same ramp as PlayerDriver keyboard steering
func _kb(car: ArcadeCar, target: float, delta: float = 1.0 / 60.0) -> void:
	var high: float = clampf(car.speed_kmh / 286.0, 0.0, 1.0)
	var rate: float = lerpf(6.0, 2.2, high)
	if target == 0.0:
		rate *= 2.5
	steer_state = move_toward(steer_state, target, rate * delta)
	car.input.steer = steer_state


func _launch(car: ArcadeCar, kmh: float) -> void:
	car.linear_velocity = -car.global_transform.basis.z * kmh / K
	steer_state = 0.0


func _p(s: String) -> void:
	print("PROBE ", s)


func _yawrate(car: ArcadeCar) -> float:
	return car.angular_velocity.dot(car.global_transform.basis.y)


func test_step_steer() -> void:
	var g := FlatWorld.make_ground(0.0)
	add(g)
	for name: String in CARS:
		for sp: float in [60.0, 120.0, 200.0]:
			for lift in [false, true]:
				var car := _spawn(name)
				await frames(3)
				_launch(car, sp)
				car.input.throttle = 0.0 if lift else 1.0
				var v0: float = car.speed_kmh
				var yaw_peak := 0.0
				var slip_peak := 0.0
				var t_drift := -1.0
				var t90 := -1.0
				var steady := 0.0
				var drift_ever := false
				var hdg0: float = car.rotation.y
				# 2.5 s full right
				var yaws: Array[float] = []
				for i in 150:
					_kb(car, 1.0)
					await frames(1)
					var y: float = absf(_yawrate(car))
					yaws.append(y)
					yaw_peak = maxf(yaw_peak, y)
					slip_peak = maxf(slip_peak, absf(car.drift_angle_deg))
					if car.is_drifting and t_drift < 0.0:
						t_drift = float(i) / 60.0
				var v_hold: float = car.speed_kmh
				var slip_hold: float = car.drift_angle_deg
				var yaw_hold: float = _yawrate(car)
				var latg: float = absf(yaw_hold) * car.speed_kmh / K / 9.81
				var drift_hold: bool = car.is_drifting
				# release
				var rel_yaw_flip := 0.0
				var rel_slip_peak := 0.0
				var settle_t := -1.0
				var sgn: float = signf(yaw_hold)
				for i in 180:
					_kb(car, 0.0)
					await frames(1)
					var y2: float = _yawrate(car)
					rel_yaw_flip = maxf(rel_yaw_flip, -sgn * y2)
					rel_slip_peak = maxf(rel_slip_peak, absf(car.drift_angle_deg))
					if settle_t < 0.0 and absf(y2) < 0.1 and absf(car.drift_angle_deg) < 3.0:
						settle_t = float(i) / 60.0
				_p("STEP %s v0=%d lift=%s | peakYaw=%.2f holdYaw=%.2f latG=%.2f slipPk=%.1f slipHold=%.1f drift@%.2f holdDrift=%s vHold=%.0f(from %.0f) | release: yawFlip=%.2f slipPk=%.1f settle=%.2fs finalv=%.0f" % [name, int(sp), str(lift), yaw_peak, absf(yaw_hold), latg, slip_peak, slip_hold, t_drift, str(drift_hold), v_hold, v0, rel_yaw_flip, rel_slip_peak, settle_t, car.speed_kmh])
				await cleanup([car])
	await cleanup([g])


func test_lane_change() -> void:
	var g := FlatWorld.make_ground(0.0)
	add(g)
	for name: String in ["noctra_sable", "kestrel_gtr", "arden_bruiser"]:
		for sp: float in [80.0, 140.0, 200.0, 250.0]:
			for amt: float in [1.0, 0.5]:
				var car := _spawn(name)
				await frames(3)
				_launch(car, sp)
				car.input.throttle = 1.0
				var slip_pk := 0.0
				var drift_ever := false
				var yawmax := 0.0
				var x_max := 0.0
				var seq: Array = [[amt, 24], [-amt, 40], [0.0, 90]]
				for st in seq:
					for i in int(st[1]):
						_kb(car, st[0])
						await frames(1)
						slip_pk = maxf(slip_pk, absf(car.drift_angle_deg))
						drift_ever = drift_ever or car.is_drifting
						yawmax = maxf(yawmax, absf(_yawrate(car)))
						x_max = maxf(x_max, absf(car.global_position.x))
				var hdg: float = rad_to_deg(car.rotation.y)
				_p("LANE %s v=%d amt=%.1f | latOffsetMax=%.1fm finalHdg=%.1fdeg slipPk=%.1f drift=%s yawMax=%.2f finalSlip=%.1f v=%.0f" % [name, int(sp), amt, x_max, hdg, slip_pk, str(drift_ever), yawmax, car.drift_angle_deg, car.speed_kmh])
				await cleanup([car])
	await cleanup([g])


func test_brake() -> void:
	var g := FlatWorld.make_ground(0.0)
	add(g)
	for name: String in CARS:
		for sp: float in [100.0, 200.0]:
			for steer_amt: float in [0.0, 0.5]:
				var car := _spawn(name)
				await frames(3)
				_launch(car, sp)
				await frames(2)
				car.input.brake = 1.0
				var d := 0.0
				var t := 0.0
				var p0 := car.global_position
				var slip_pk := 0.0
				var yaw_pk := 0.0
				var guard := 0
				while (car.speed_kmh > 3.0 or guard < 5) and guard < 60 * 20:
					_kb(car, steer_amt)
					await frames(1)
					guard += 1
					slip_pk = maxf(slip_pk, absf(car.drift_angle_deg))
					yaw_pk = maxf(yaw_pk, absf(_yawrate(car)))
				d = p0.distance_to(car.global_position)
				var dec_g: float = (sp / K) / (float(guard) / 60.0) / 9.81
				_p("BRAKE %s v=%d steer=%.1f | dist=%.1fm time=%.2fs avgDecel=%.2fg slipPk=%.1f yawPk=%.2f" % [name, int(sp), steer_amt, d, float(guard) / 60.0, dec_g, slip_pk, yaw_pk])
				await cleanup([car])
	await cleanup([g])


func test_handbrake() -> void:
	var g := FlatWorld.make_ground(0.0)
	add(g)
	for name: String in ["noctra_sable", "kestrel_gtr", "arden_bruiser", "bosfor_yildirim"]:
		for sp: float in [60.0, 120.0, 180.0]:
			var car := _spawn(name)
			await frames(3)
			_launch(car, sp)
			car.input.throttle = 1.0
			# steer right + handbrake tap 0.5s then release hbrake, keep steer 1.0s then countersteer neutral
			var slip_pk := 0.0
			var spin_t := -1.0
			var drift_start := -1.0
			var drift_end := -1.0
			var yaw_total := 0.0
			var rot0: float = car.rotation.y
			var prev_rot := car.rotation.y
			for i in 400:
				var t: float = float(i) / 60.0
				car.input.handbrake = t >= 0.3 and t < 0.8
				_kb(car, 1.0 if t < 1.2 else 0.0)
				await frames(1)
				slip_pk = maxf(slip_pk, absf(car.drift_angle_deg))
				var dr: float = wrapf(car.rotation.y - prev_rot, -PI, PI)
				yaw_total += dr
				prev_rot = car.rotation.y
				if car.is_drifting and drift_start < 0.0:
					drift_start = t
				if drift_start >= 0.0 and not car.is_drifting and drift_end < 0.0:
					drift_end = t
			_p("HANDBRAKE %s v=%d | slipPk=%.1f driftStart=%.2f driftEnd=%.2f totalYaw=%.0fdeg endSlip=%.1f endV=%.0f" % [name, int(sp), slip_pk, drift_start, drift_end, rad_to_deg(yaw_total), car.drift_angle_deg, car.speed_kmh])
			await cleanup([car])
	await cleanup([g])


func test_hairpin() -> void:
	var g := FlatWorld.make_ground(0.0)
	add(g)
	# Approach 180km/h, brake 1.2s while straight, release, full lock, throttle held, hold 4s
	for name: String in ["noctra_sable", "kestrel_gtr", "arden_bruiser"]:
		for variant in ["lift_and_turn", "brake_while_turning", "throttle_turn"]:
			var car := _spawn(name)
			await frames(3)
			_launch(car, 180.0)
			var rot_total := 0.0
			var prev := car.rotation.y
			var minv := 999.0
			var slip_pk := 0.0
			var drift := false
			for i in 360:
				var t: float = float(i) / 60.0
				var steer_t: float = 0.0
				match variant:
					"lift_and_turn":
						car.input.throttle = 0.0 if t < 1.6 else 1.0
						car.input.brake = 1.0 if t < 1.2 else 0.0
						steer_t = 1.0 if t >= 1.2 else 0.0
					"brake_while_turning":
						car.input.throttle = 0.0 if t < 2.0 else 1.0
						car.input.brake = 1.0 if t < 2.0 else 0.0
						steer_t = 1.0 if t >= 0.8 else 0.0
					"throttle_turn":
						car.input.throttle = 1.0
						car.input.brake = 0.0
						steer_t = 1.0 if t >= 0.5 else 0.0
				_kb(car, steer_t)
				await frames(1)
				rot_total += wrapf(car.rotation.y - prev, -PI, PI)
				prev = car.rotation.y
				minv = minf(minv, car.speed_kmh)
				slip_pk = maxf(slip_pk, absf(car.drift_angle_deg))
				drift = drift or car.is_drifting
			var r: float = 0.0
			_p("HAIRPIN %s %s | headingChange=%.0fdeg minV=%.0f endV=%.0f slipPk=%.1f drift=%s endPos=(%.0f,%.0f)" % [name, variant, rad_to_deg(rot_total), minv, car.speed_kmh, slip_pk, str(drift), car.global_position.x, car.global_position.z])
			await cleanup([car])
	await cleanup([g])


func test_wall_brush() -> void:
	var g := FlatWorld.make_ground(0.0)
	add(g)
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	wall.collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.5, 6.0, 600.0)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	wall.add_child(cs)
	wall.position = Vector3(3.25, 3.0, 0.0)
	add(wall)
	for name: String in ["noctra_sable", "kestrel_gtr", "arden_bruiser"]:
		for sp: float in [60.0, 120.0, 200.0]:
			for ang: float in [15.0, 30.0, 60.0]:
				for steer_mode in ["none", "away", "into"]:
					var car := _spawn(name, -deg_to_rad(ang), Vector3(-2.0, 0.47, 100.0))
					await frames(3)
					_launch(car, sp)
					car.input.throttle = 1.0
					var hits := 0
					var first_hit := -1.0
					var minv := 999.0
					var ends := 0.0
					var stuck_t := 0.0
					var yaw_pk := 0.0
					var upright_min := 1.0
					var xmax := -99.0
					var cnt := [0]
					var cb := func(_i: float, _p2: Vector3) -> void: cnt[0] += 1
					car.hit.connect(cb)
					var vmax_after := 0.0
					var v_at_hit := 0.0
					var stuck := false
					var z_start := car.global_position.z
					for i in 240:
						var st := 0.0
						if steer_mode == "away":
							st = -1.0
						elif steer_mode == "into":
							st = 1.0
						_kb(car, st if i > 10 else 0.0)
						await frames(1)
						if cnt[0] > 0 and first_hit < 0.0:
							first_hit = float(i) / 60.0
							v_at_hit = car.speed_kmh
						if first_hit >= 0.0:
							minv = minf(minv, car.speed_kmh)
							if car.speed_kmh < 8.0:
								stuck_t += 1.0 / 60.0
						yaw_pk = maxf(yaw_pk, absf(_yawrate(car)))
						upright_min = minf(upright_min, car.global_transform.basis.y.y)
						xmax = maxf(xmax, car.global_position.x)
					_p("WALL %s v=%d ang=%d steer=%s | hits=%d firstHit=%.2fs vAtHit=%.0f minV=%.0f endV=%.0f stuckSec=%.2f yawPk=%.2f upright=%.2f xmax=%.2f endSlip=%.0f travel=%.0fm" % [name, int(sp), int(ang), steer_mode, cnt[0], first_hit, v_at_hit, minv, car.speed_kmh, stuck_t, yaw_pk, upright_min, xmax, car.drift_angle_deg, absf(car.global_position.z - z_start)])
					car.hit.disconnect(cb)
					await cleanup([car])
	await cleanup([wall, g])


func test_headon_recover() -> void:
	var g := FlatWorld.make_ground(0.0)
	add(g)
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	wall.collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = Vector3(600.0, 6.0, 0.5)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	wall.add_child(cs)
	wall.position = Vector3(0, 3.0, -30.25)
	add(wall)
	for name: String in ["noctra_sable", "arden_bruiser"]:
		for sp: float in [60.0, 120.0]:
			var car := _spawn(name)
			await frames(3)
			_launch(car, sp)
			car.input.throttle = 1.0
			var t_stop := -1.0
			var vmax_back := 0.0
			var min_z := 0.0
			for i in 180:
				await frames(1)
				if car.speed_kmh < 5.0 and t_stop < 0.0:
					t_stop = float(i) / 60.0
			var stop_z := car.global_position.z
			var upright: float = car.global_transform.basis.y.y
			# phase 2: keep throttle for 2 s (keyboard held against wall)
			var v_wall := 0.0
			for i in 120:
				await frames(1)
				v_wall = maxf(v_wall, car.speed_kmh)
			# phase 3: brake -> reverse
			car.input.throttle = 0.0
			car.input.brake = 1.0
			var t_rev := -1.0
			for i in 240:
				await frames(1)
				vmax_back = maxf(vmax_back, -car.forward_speed * K)
				if t_rev < 0.0 and car.global_position.z - stop_z > 3.0:
					t_rev = float(i) / 60.0
			_p("HEADON %s v=%d | stopAt=%.2fs upright=%.2f jitterSpeedWhilePinned=%.1f reverse3mAt=%.2fs maxRev=%.0fkmh dz=%.1f" % [name, int(sp), t_stop, upright, v_wall, t_rev, vmax_back, car.global_position.z - stop_z])
			await cleanup([car])
	await cleanup([wall, g])


func test_nitro_steer() -> void:
	var g := FlatWorld.make_ground(0.0)
	add(g)
	for name: String in ["noctra_sable", "kestrel_gtr"]:
		var car := _spawn(name)
		await frames(3)
		_launch(car, 100.0)
		car.input.throttle = 1.0
		car.input.nitro = true
		# run up to speed
		for i in 600:
			await frames(1)
		var v: float = car.speed_kmh
		# tap steer at nitro top speed: 0.2s right, then release
		var slip_pk := 0.0
		var yaw_pk := 0.0
		for i in 120:
			_kb(car, 1.0 if i < 12 else 0.0)
			await frames(1)
			slip_pk = maxf(slip_pk, absf(car.drift_angle_deg))
			yaw_pk = maxf(yaw_pk, absf(_yawrate(car)))
		var hdg: float = rad_to_deg(car.rotation.y)
		_p("NITRO_TAP %s v=%.0f | tap0.2s heading=%.1fdeg slipPk=%.1f yawPk=%.2f nitroLeft=%.2f" % [name, v, hdg, slip_pk, yaw_pk, car.nitro_amount])
		await cleanup([car])
	await cleanup([g])
