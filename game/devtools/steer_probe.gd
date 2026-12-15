extends SceneTree
## Touch steering probe (r9 feelui). Headless:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path game -s res://devtools/steer_probe.gd -- --cars=noctra_sable,noctra_vela --track=bogaz --out=C:/x.json
## Per car and speed: lateral move of a 0.1 s / 0.3 s pad tap (1.5 s of travel after it), turn-in peak over steady yaw,
## ticks to 90 % lock, ticks from the pad press to the first wheel movement, steady lateral g. --track=flat uses flat ground.
## --drift=1 adds the pad drift ladder (DRIFT pad + steer pad held 2 s at 100/140/187/220 km/h, then released): peak slip, speed lost, lateral metres, seconds to straighten under 10 deg.
const FlatWorld = preload("res://tests/helpers/flat_world.gd")
const BOGAZ_STRAIGHT_S: float = 388.0  ## m, a 200 m straight on Bogaz (curvature < 0.0012)
var _track: Track = null
var _tr: Node = null


func fr(n: int) -> void:
	for i in n:
		await physics_frame


func _arg(key: String, def: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % key):
			return a.substr(key.length() + 3)
	return def


func _initialize() -> void:
	call_deferred("_run")


func _spawn(id: String, kmh: float) -> Array:
	var car := ArcadeCar.new()
	car.spec = load("res://vehicles/specs/%s.tres" % id) as CarSpec
	root.add_child(car)
	var d := PlayerDriver.new()
	car.add_child(d)
	d.touch_device = true
	d._settings = null
	d.steering_mode_fallback = "buttons"
	var xf := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.47, 0.0))
	if _track != null:
		var p: Vector3 = _track.get_point_at(BOGAZ_STRAIGHT_S)
		var t: Vector3 = _track.get_tangent_at(BOGAZ_STRAIGHT_S)
		xf = Transform3D(Basis.looking_at(t, Vector3.UP), p + Vector3(0.0, 0.5, 0.0))
		d.set_track(_track)
	car.reset_to(xf)
	car.linear_velocity = -xf.basis.z * kmh / 3.6
	await fr(20)
	return [car, d]


func _yaw(car: ArcadeCar) -> float:
	return car.angular_velocity.dot(car.global_transform.basis.y)


func _tap(id: String, kmh: float, hold_s: float) -> float:
	var a: Array = await _spawn(id, kmh)
	var car: ArcadeCar = a[0]
	var d: PlayerDriver = a[1]
	var p0: Vector3 = car.global_position
	var right: Vector3 = car.global_transform.basis.x
	d.set_touch_steer(1.0)
	await fr(roundi(hold_s * 60.0))
	d.set_touch_steer(0.0)
	await fr(90)
	var lat: float = (car.global_position - p0).dot(right)
	car.queue_free()
	await fr(2)
	return lat


func _turn_in(id: String, kmh: float) -> Dictionary:
	var a: Array = await _spawn(id, kmh)
	var car: ArcadeCar = a[0]
	var d: PlayerDriver = a[1]
	var ys: Array[float] = []
	var first_wheel: int = -1
	var first_move: int = -1
	var t90: int = -1
	var v_end: float = 0.0
	d.set_touch_steer(1.0)
	for t in 150:
		await fr(1)
		ys.append(absf(_yaw(car)))
		if first_move < 0 and rad_to_deg(absf(car.steer_angle_rad)) > 0.1:
			first_move = t + 1
		if first_wheel < 0 and rad_to_deg(absf(car.steer_angle_rad)) > 1.0:
			first_wheel = t + 1
		if t90 < 0 and d.steer >= 0.9:
			t90 = t + 1
	var steady: float = 0.0
	for i in range(130, 150):
		steady += ys[i]
	steady /= 20.0
	var peak: float = ys.max()
	v_end = car.speed_kmh
	var res: Dictionary = {"peak_over_steady": snappedf(peak / maxf(steady, 0.001), 0.01), "ticks_to_90": t90,
		"press_to_move_ms": snappedf(first_move * 1000.0 / 60.0, 0.1), "press_to_wheel_ms": snappedf(first_wheel * 1000.0 / 60.0, 0.1), "lat_g": snappedf(steady * v_end / 3.6 / 9.81, 0.01),
		"speed_start": snappedf(kmh, 1.0), "speed_end": snappedf(v_end, 1.0), "final_steer": snappedf(d.steer, 0.01)}
	car.queue_free()
	await fr(2)
	return res


func _drift(id: String, kmh: float) -> Dictionary:
	var a: Array = await _spawn(id, kmh)
	var car: ArcadeCar = a[0]
	var d: PlayerDriver = a[1]
	var p0: Vector3 = car.global_position
	var right: Vector3 = car.global_transform.basis.x
	var peak: float = 0.0
	var max_lat: float = 0.0
	d.set_touch_steer(1.0)
	d.set_touch_handbrake(true)
	for i in 120:
		await fr(1)
		peak = maxf(peak, absf(car.drift_angle_deg))
		max_lat = maxf(max_lat, absf((car.global_position - p0).dot(right)))
	var v_hold: float = car.speed_kmh
	d.set_touch_steer(0.0)
	d.set_touch_handbrake(false)
	var straight_s: float = -1.0
	for i in 120:
		await fr(1)
		max_lat = maxf(max_lat, absf((car.global_position - p0).dot(right)))
		if straight_s < 0.0 and absf(car.drift_angle_deg) < 10.0:
			straight_s = (i + 1) / 60.0
	var res: Dictionary = {"peak_slip_deg": snappedf(peak, 0.1), "speed_after_2s": snappedf(v_hold, 1.0), "lost_pct": snappedf((1.0 - v_hold / kmh) * 100.0, 0.1),
		"max_lateral_m": snappedf(max_lat, 0.1), "straight_after_release_s": straight_s}
	car.queue_free()
	await fr(2)
	return res


func _run() -> void:
	var mode: String = _arg("track", "bogaz")
	if mode == "bogaz":
		_tr = (load("res://world/istanbul_bogaz/istanbul_bogaz.tscn") as PackedScene).instantiate()
		root.add_child(_tr)
		await fr(30)
		var q: Array = [_tr]
		while q.size() > 0 and _track == null:
			var n: Node = q.pop_back()
			if n is Track:
				_track = n
			else:
				q.append_array(n.get_children())
	else:
		root.add_child(FlatWorld.make_ground(0.0))
		await fr(5)
	var out: Dictionary = {"track": mode}
	for id: String in _arg("cars", "noctra_sable").split(","):
		var spec: CarSpec = load("res://vehicles/specs/%s.tres" % id) as CarSpec
		var r: Dictionary = {"top_speed_kmh": spec.top_speed_kmh, "steer_speed": spec.steer_speed, "tap": {}, "turn_in": {}}
		for k: float in [60.0, 120.0, 150.0, 200.0]:
			if k > spec.top_speed_kmh * 0.93:
				continue
			var row: Dictionary = {}
			if k >= 120.0:
				row["tap_0.00s_m"] = snappedf(await _tap(id, k, 0.0), 0.01)
				row["tap_0.05s_m"] = snappedf(await _tap(id, k, 0.05), 0.01)
				row["tap_0.10s_m"] = snappedf(await _tap(id, k, 0.1), 0.01)
				row["tap_0.30s_m"] = snappedf(await _tap(id, k, 0.3), 0.01)
			r["tap"][str(int(k))] = row
			if k == 60.0 or k == 120.0 or k == 200.0:
				r["turn_in"][str(int(k))] = await _turn_in(id, k)
		if _arg("drift", "0") == "1":
			r["drift"] = {}
			for k: float in [100.0, 140.0, 187.0, 220.0]:
				if k <= spec.top_speed_kmh * 0.97:
					r["drift"][str(int(k))] = await _drift(id, k)
		out[id] = r
		print("PROBE ", id, " ", JSON.stringify(r))
	var path: String = _arg("out", "")
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(JSON.stringify(out, "  "))
		f.close()
	quit(0)
