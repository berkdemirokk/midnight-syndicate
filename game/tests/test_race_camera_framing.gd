extends "res://tests/test_case.gd"
## Default chase camera in a real Ortakoy (Istanbul Bogaz) race: the autopilot player drives one lap and every sampled
## frame is checked. Car AABB projected inside the viewport with margins and in the lower half; FOV inside its range,
## smoothed and growing with speed; camera never inside geometry; yaw follows with lag (no snap).
## Run at --fixed-fps 60 so frames are physics ticks.

const SCENE_PATH: String = "res://race/race_scene.tscn"
const CITY_SCENE: String = "res://world/istanbul_bogaz/istanbul_bogaz.tscn"
const CAR_SCENE: String = "res://vehicles/noctra_sable/noctra_sable.tscn"
const CAR_SPEC: String = "res://vehicles/specs/noctra_sable.tres"
const HZ: float = 60.0
const RACE_LIMIT_S: float = 150.0
const SAMPLE_EVERY: int = 4
const CAR_HALF_W_M: float = 0.95  ## player car box in car space (forward is -Z)
const CAR_HALF_L_M: float = 2.3
## Measured on the model (2026-12-14): the car origin is 0.36 m above the tyres' contact. The old box (-0.05 to 1.3) hung
## 0.4 m too high: it let the bumper and the tyres be cut by the lower edge, which the owner saw on the phone.
const CAR_TOP_M: float = 0.92
const CAR_BOTTOM_M: float = -0.36
const MARGIN_X: float = 0.04  ## share of the viewport width kept clear on each side
const MARGIN_BOTTOM: float = 0.02
const MARGIN_TOP: float = 0.25  ## the whole car stays below this share of the height
const MIN_CENTRE_Y: float = 0.57  ## car centre below this share of the height = lower half
const MAX_FOV_STEP_DEG: float = 2.0  ## per sample step (SAMPLE_EVERY ticks) = 30 deg/s; the nitro ignition punch (1.5 deg, one tick) is the largest designed step
const MAX_YAW_STEP_DEG: float = 4.0  ## camera yaw per sample step
const CAM_BALL_M: float = 0.2  ## camera body for the penetration test
const MIN_ROAD_CLEAR_M: float = 0.3
const MAX_BAD: int = 0  ## no sample may break a framing rule


func _scene() -> RaceScene:
	var cfg := RaceConfig.new()
	cfg.use_garage_paint = false
	cfg.autopilot = true
	cfg.laps = 1
	cfg.opponent_count = 3
	cfg.track_scene = CITY_SCENE
	cfg.car_scene = CAR_SCENE
	cfg.car_spec_path = CAR_SPEC
	var scene: RaceScene = (load(SCENE_PATH) as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	add(scene)
	return scene


## Screen-space box of the car in viewport shares; ok=false when a corner is behind the lens.
func _projected(cam: Camera3D, car: ArcadeCar) -> Dictionary:
	var xf: Transform3D = car.get_global_transform_interpolated()
	var vp: Vector2 = cam.get_viewport().get_visible_rect().size
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [CAR_BOTTOM_M, CAR_TOP_M]:
			for sz: float in [-1.0, 1.0]:
				var p: Vector3 = xf * Vector3(sx * CAR_HALF_W_M, sy, sz * CAR_HALF_L_M)
				if cam.is_position_behind(p):
					return {"ok": false}
				var s: Vector2 = cam.unproject_position(p) / vp
				lo = Vector2(minf(lo.x, s.x), minf(lo.y, s.y))
				hi = Vector2(maxf(hi.x, s.x), maxf(hi.y, s.y))
	return {"ok": true, "lo": lo, "hi": hi}


## Non-empty when the camera ball overlaps a world collider, the line car -> camera crosses one, or the camera sits on the road.
func _clipping(cam: ChaseCamera, car: ArcadeCar) -> String:
	var space: PhysicsDirectSpaceState3D = cam.get_world_3d().direct_space_state
	var ball := SphereShape3D.new()
	ball.radius = CAM_BALL_M
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.transform = Transform3D(Basis.IDENTITY, cam.global_position)
	q.collision_mask = cam.wall_mask
	q.exclude = [car.get_rid()]
	if not space.intersect_shape(q, 1).is_empty():
		return "camera inside a collider"
	var from: Vector3 = car.get_global_transform_interpolated().origin + Vector3.UP * cam.wall_ray_height_m
	var ray := PhysicsRayQueryParameters3D.create(from, cam.global_position, cam.wall_mask, [car.get_rid()])
	if not space.intersect_ray(ray).is_empty():
		return "wall between car and camera"
	var down := PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position + Vector3.DOWN * 3.0, cam.wall_mask, [car.get_rid()])
	var d: Dictionary = space.intersect_ray(down)
	if not d.is_empty() and cam.global_position.y - (d["position"] as Vector3).y < MIN_ROAD_CLEAR_M:
		return "camera %.2f m above the road" % (cam.global_position.y - (d["position"] as Vector3).y)
	return ""


func test_default_view_is_the_near_chase() -> void:
	check(ChaseCamera.DEFAULT_VIEW == "near", "DEFAULT_VIEW must be the near chase, is %s" % ChaseCamera.DEFAULT_VIEW)
	var cam := ChaseCamera.new()
	cam.view_store_path = "user://test_racecam_no_such_store.cfg"
	add(cam)
	check(cam.view == "near" and cam.mode == ChaseCamera.Mode.CHASE, "a fresh profile starts on the near chase (view %s)" % cam.view)
	await cleanup([cam])


func test_chase_camera_frames_the_player_through_an_ortakoy_lap() -> void:
	var scene: RaceScene = _scene()
	await frames(2)
	check(not scene.dev_track_used, "real Ortakoy track expected")
	var cam: ChaseCamera = scene.camera
	var car: ArcadeCar = scene.player
	cam.apply_view("near")  # this PC's saved view may be "bumper": the default chase is what is audited
	var ticks: int = 0
	var limit: int = roundi(RACE_LIMIT_S * HZ)
	var n: int = 0
	var bad: PackedStringArray = PackedStringArray()
	var prev_fov: float = -1.0
	var prev_yaw: float = 0.0
	var fov_lo: float = INF
	var fov_hi: float = -INF
	var max_fov_step: float = 0.0
	var max_yaw_step: float = 0.0
	var min_cx: float = INF
	var max_cx: float = -INF
	var max_bottom: float = -INF
	var min_top: float = INF
	var min_centre_y: float = INF
	var slow_fov: float = 0.0
	var fast_fov: float = 0.0
	var slow_kmh: float = INF
	var fast_kmh: float = -INF
	var started: bool = false
	var intro_right: float = -INF  ## countdown: right end of the car, as a share of the 16:9 width
	while scene.race.state != RaceManager.State.FINISHED and ticks < limit:
		await tree.physics_frame
		ticks += 1
		if scene.race.state != RaceManager.State.RACING:
			if cam.intro_active() and cam.intro_progress() > 0.02:  # its first frame still shows the orbit of the grid
				var grid_box: Dictionary = _projected(cam, car)
				# The headless window is square and the lens keeps its height: converted to the same view on a 16:9 screen.
				var to_wide: float = cam.get_viewport().get_visible_rect().size.aspect() / (16.0 / 9.0)
				intro_right = maxf(intro_right, 0.5 + ((grid_box["hi"] as Vector2).x - 0.5) * to_wide if grid_box["ok"] else INF)
			continue
		if not started:
			started = true
			check(cam.mode == ChaseCamera.Mode.CHASE and cam.view == "near", "GO must leave the near chase (mode %d view %s)" % [cam.mode, cam.view])
		if ticks % SAMPLE_EVERY != 0 or cam.intro_active():
			continue
		n += 1
		var pr: Dictionary = _projected(cam, car)
		var t: float = scene.race.race_time
		var s_m: float = scene.track.get_progress(car.global_position)
		if not bool(pr["ok"]):
			bad.append("t=%.1f s=%.0f car corner behind the lens" % [t, s_m])
		else:
			var lo: Vector2 = pr["lo"]
			var hi: Vector2 = pr["hi"]
			min_cx = minf(min_cx, lo.x)
			max_cx = maxf(max_cx, hi.x)
			max_bottom = maxf(max_bottom, hi.y)
			min_top = minf(min_top, lo.y)
			min_centre_y = minf(min_centre_y, (lo.y + hi.y) * 0.5)
			if lo.x < MARGIN_X or hi.x > 1.0 - MARGIN_X:
				bad.append("t=%.1f s=%.0f car x %.2f..%.2f outside the side margins (%.0f km/h)" % [t, s_m, lo.x, hi.x, car.speed_kmh])
			if hi.y > 1.0 - MARGIN_BOTTOM:
				bad.append("t=%.1f s=%.0f car bottom %.2f cut by the lower edge (%.0f km/h)" % [t, s_m, hi.y, car.speed_kmh])
			if lo.y < MARGIN_TOP or (lo.y + hi.y) * 0.5 < MIN_CENTRE_Y:
				bad.append("t=%.1f s=%.0f car y %.2f..%.2f not in the lower half (%.0f km/h)" % [t, s_m, lo.y, hi.y, car.speed_kmh])
		var why: String = _clipping(cam, car)
		if why != "":
			bad.append("t=%.1f s=%.0f %s" % [t, s_m, why])
		fov_lo = minf(fov_lo, cam.fov)
		fov_hi = maxf(fov_hi, cam.fov)
		if car.speed_kmh < slow_kmh:
			slow_kmh = car.speed_kmh
			slow_fov = cam.fov
		if car.speed_kmh > fast_kmh:
			fast_kmh = car.speed_kmh
			fast_fov = cam.fov
		var yaw: float = rad_to_deg(cam.global_rotation.y)
		if prev_fov >= 0.0:
			max_fov_step = maxf(max_fov_step, absf(cam.fov - prev_fov))
			max_yaw_step = maxf(max_yaw_step, absf(wrapf(yaw - prev_yaw, -180.0, 180.0)))
		prev_fov = cam.fov
		prev_yaw = yaw
	metric("countdown_car_right_end", intro_right)
	check(intro_right > 0.0 and intro_right < 0.84, "countdown: the car stays clear of the brake and nitro buttons (right end at %.2f of the width)" % intro_right)
	metric("samples", n)
	metric("top_kmh", snappedf(fast_kmh, 0.1))
	metric("car_x_min_max", "%.3f..%.3f" % [min_cx, max_cx])
	metric("car_bottom_max", snappedf(max_bottom, 0.001))
	metric("car_top_min", snappedf(min_top, 0.001))
	metric("car_centre_y_min", snappedf(min_centre_y, 0.001))
	metric("fov_min_max", "%.2f..%.2f" % [fov_lo, fov_hi])
	metric("fov_max_step_deg", snappedf(max_fov_step, 0.001))
	metric("yaw_max_step_deg", snappedf(max_yaw_step, 0.01))
	metric("violations", bad.size())
	check(n > 200, "too few samples: %d" % n)
	check(scene.race.state == RaceManager.State.FINISHED, "the autopilot lap did not finish in %.0f s" % RACE_LIMIT_S)
	check(bad.size() <= MAX_BAD, "%d framing or clipping violations, first: %s" % [bad.size(), "; ".join(bad.slice(0, 6))])
	check(fov_lo >= cam.fov_rest * 0.9, "FOV fell to %.2f, rest lens is %.1f" % [fov_lo, cam.fov_rest])
	check(fov_hi <= cam.fov_cap_deg() + 0.01, "FOV %.2f above the cap %.2f" % [fov_hi, cam.fov_cap_deg()])
	check(fast_kmh > slow_kmh + 80.0 and absf(fast_fov - slow_fov) < 0.5, "one lens: the FOV must not change with speed: %.2f deg at %.0f km/h vs %.2f at %.0f" % [fast_fov, fast_kmh, slow_fov, slow_kmh])
	check(max_fov_step <= MAX_FOV_STEP_DEG, "FOV jumps %.2f deg in %d ticks (limit %.1f)" % [max_fov_step, SAMPLE_EVERY, MAX_FOV_STEP_DEG])
	check(max_yaw_step <= MAX_YAW_STEP_DEG, "camera yaw snaps %.2f deg in %d ticks (limit %.1f)" % [max_yaw_step, SAMPLE_EVERY, MAX_YAW_STEP_DEG])
	await cleanup([scene])


func test_view_switch_is_valid_on_the_first_frame() -> void:
	var scene: RaceScene = _scene()
	await frames(2)
	var cam: ChaseCamera = scene.camera
	var car: ArcadeCar = scene.player
	cam.view_store_path = "user://test_racecam_switch_store.cfg"  # scratch: cycling must not rewrite this PC's saved view
	cam.apply_view("near")
	while scene.race.state != RaceManager.State.RACING:
		await tree.physics_frame
	await frames(240)
	for expected: String in ["far", "driver", "hood", "bumper", "near"]:
		var got: String = cam.cycle_view()
		check(got == expected, "cycle gave %s, expected %s" % [got, expected])
		await tree.physics_frame
		var d: float = cam.global_position.distance_to(car.get_global_transform_interpolated().origin)
		check(not is_nan(cam.fov) and cam.fov >= (cam.driver_fov_rest if expected == "driver" else cam.fov_rest * 0.9) and cam.fov <= cam.fov_cap_deg() + 0.01, "%s: FOV %.2f outside its range on the first frame" % [expected, cam.fov])
		if expected == "near" or expected == "far":
			check(cam.mode == ChaseCamera.Mode.CHASE, "%s must be a chase mode" % expected)
			check(d > 2.4 and d < 12.0, "%s: camera %.2f m from the car on the first frame (the far chase stands 8.9 m back at speed since the one-lens rule of 2026-12-15, plus the per-car distance)" % [expected, d])
			var pr: Dictionary = _projected(cam, car)
			check(bool(pr["ok"]), "%s: car behind the lens on the first frame" % expected)
			if bool(pr["ok"]):
				var lo: Vector2 = pr["lo"]
				var hi: Vector2 = pr["hi"]
				check(lo.x >= MARGIN_X and hi.x <= 1.0 - MARGIN_X and hi.y <= 1.0 - MARGIN_BOTTOM and (lo.y + hi.y) * 0.5 >= MIN_CENTRE_Y,
					"%s: car box %s..%s off its place on the first frame" % [expected, str(lo), str(hi)])
		else:
			check(cam.mode == ChaseCamera.Mode.HOOD, "%s must be the car-mounted mode" % expected)
			check(d < 3.0, "%s: mounted camera %.2f m from the car" % [expected, d])
		check(_clipping(cam, car) == "" or ChaseCamera.MOUNTED.has(expected), "%s: camera clipping on the first frame: %s" % [expected, _clipping(cam, car)])
		await frames(30)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(cam.view_store_path))
	await cleanup([scene])


# ---- Regression block: guard interplay, frame rates, scenarios, car sizes, jitter (flat world, scripted input) ----

const FlatWorld = preload("res://tests/helpers/flat_world.gd")
const SCRATCH_STORE: String = "user://test_racecam_rig_store.cfg"
const FPS_SET: Array[int] = [30, 60, 120]
const MAX_PITCH_STEP_DEG: float = 1.5  ## per camera frame, any fps
const JITTER_EPS_DEG: float = 0.08  ## pitch deltas below this are tremor, not a direction change
const MAX_FLIPS_PER_S: float = 1.0  ## pitch direction changes per second on a steady straight, tremor off, above JITTER_EPS_DEG
const STRAIGHT_PITCH_SPAN_DEG: float = 1.5  ## peak-to-peak pitch over 3 s of a straight with the designed tremor on (measured 0.95-1.0: slow settling plus 0.12 deg rumble)
const RIG_MARGIN_BOTTOM: float = 0.01

var _nodes: Array[Node] = []


## Car on flat ground with a hand-stepped chase camera (its own _process is off; the test calls it at the chosen fps).
func _rig(spec_id: String) -> Array:
	_nodes.append(add(FlatWorld.make_ground()))
	var car := ArcadeCar.new()
	car.spec = load(CarCatalog.spec_path(spec_id)) as CarSpec
	car.position = Vector3(0.0, 0.8, 0.0)
	_nodes.append(add(car))
	var cam := ChaseCamera.new()
	cam.target = car
	cam.view_store_path = SCRATCH_STORE
	_nodes.append(add(cam))
	cam.apply_view("near")
	cam.set_mode(ChaseCamera.Mode.CHASE)
	cam.set_process(false)
	cam.make_current()
	return [car, cam]


func _free_rig() -> void:
	await cleanup(_nodes)
	_nodes.clear()


func _launch(car: ArcadeCar, kmh: float) -> void:
	car.linear_velocity = -car.global_basis.z * kmh / 3.6


## Box of the car in viewport shares, from its spec body size (plus the lap test's height range).
func _box(cam: Camera3D, car: ArcadeCar) -> Dictionary:
	var xf: Transform3D = car.get_global_transform_interpolated()
	var vp: Vector2 = cam.get_viewport().get_visible_rect().size
	var hw: float = car.spec.body_size.x * 0.5
	var hl: float = car.spec.body_size.z * 0.5
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [CAR_BOTTOM_M, CAR_TOP_M]:
			for sz: float in [-1.0, 1.0]:
				var p: Vector3 = xf * Vector3(sx * hw, sy, sz * hl)
				if cam.is_position_behind(p):
					return {"ok": false}
				var s: Vector2 = cam.unproject_position(p) / vp
				lo = Vector2(minf(lo.x, s.x), minf(lo.y, s.y))
				hi = Vector2(maxf(hi.x, s.x), maxf(hi.y, s.y))
	return {"ok": true, "lo": lo, "hi": hi}


## Runs `seconds` of physics. `script` (Callable(t: float)) sets the car's input / state each tick. The camera is stepped at
## `fps` (30: every second tick, 120: twice per tick). Returns per-camera-frame stats.
func _drive(car: ArcadeCar, cam: ChaseCamera, seconds: float, fps: int, script: Callable, skip_s: float = 0.0) -> Dictionary:
	var st: Dictionary = {"frames": 0, "bad": [], "max_pitch_step": 0.0, "max_fov_step": 0.0, "max_yaw_step": 0.0,
		"flips": 0, "min_centre": INF, "max_bottom": -INF, "min_x": INF, "max_x": -INF, "pitch": [], "tail_over": 0.0}
	var dt: float = 1.0 / float(fps)
	var acc: float = 0.0
	var t: float = 0.0
	var prev_pitch: float = NAN
	var prev_fov: float = NAN
	var prev_yaw: float = NAN
	var last_sign: float = 0.0
	var ticks: int = roundi(seconds * HZ)
	for i: int in ticks:
		script.call(t)
		await tree.physics_frame
		t += 1.0 / HZ
		acc += 1.0 / HZ
		while acc >= dt - 0.0001:
			acc -= dt
			cam._process(dt)
			if t < skip_s:
				continue
			st["frames"] += 1
			var pitch: float = rad_to_deg(cam.global_rotation.x)
			var yaw: float = rad_to_deg(cam.global_rotation.y)
			(st["pitch"] as Array).append(pitch)
			if not is_nan(prev_pitch):
				var dp: float = pitch - prev_pitch
				st["max_pitch_step"] = maxf(st["max_pitch_step"], absf(dp))
				st["max_fov_step"] = maxf(st["max_fov_step"], absf(cam.fov - prev_fov))
				st["max_yaw_step"] = maxf(st["max_yaw_step"], absf(wrapf(yaw - prev_yaw, -180.0, 180.0)))
				if absf(dp) > JITTER_EPS_DEG:
					if last_sign != 0.0 and signf(dp) != last_sign:
						st["flips"] += 1
					last_sign = signf(dp)
			prev_pitch = pitch
			prev_fov = cam.fov
			prev_yaw = yaw
			var b: Dictionary = _box(cam, car)
			if not bool(b["ok"]):
				(st["bad"] as Array).append("t=%.2f car behind the lens" % t)
				continue
			var lo: Vector2 = b["lo"]
			var hi: Vector2 = b["hi"]
			st["min_x"] = minf(st["min_x"], lo.x)
			st["max_x"] = maxf(st["max_x"], hi.x)
			st["max_bottom"] = maxf(st["max_bottom"], hi.y)
			st["min_centre"] = minf(st["min_centre"], (lo.y + hi.y) * 0.5)
			if lo.x < MARGIN_X or hi.x > 1.0 - MARGIN_X or hi.y > 1.0 - RIG_MARGIN_BOTTOM or (lo.y + hi.y) * 0.5 < MIN_CENTRE_Y or lo.y < MARGIN_TOP:
				(st["bad"] as Array).append("t=%.2f %.0f km/h box %s..%s" % [t, car.speed_kmh, str(lo), str(hi)])
	return st


## The impact punch (camera/chase_camera.gd _on_car_hit: up to 4 deg of lens at once, plus trauma shake) is a designed snap.
const CRASH_MAX_FOV_STEP_DEG: float = 4.5
const CRASH_MAX_PITCH_STEP_DEG: float = 4.0


## Turns off the designed tremor (speed shake, road rumble, sway), so a pitch sign flip can only come from the guards or the springs.
func _calm(cam: ChaseCamera) -> void:
	cam.speed_shake_m = 0.0
	cam.road_rumble_m = 0.0
	cam.road_rumble_pitch_deg = 0.0
	cam.speed_sway_m = 0.0
	cam.bump_rumble_m = 0.0


func _check_stats(label: String, st: Dictionary, fps: int, max_yaw: float = MAX_YAW_STEP_DEG, max_fov: float = MAX_FOV_STEP_DEG, max_pitch: float = MAX_PITCH_STEP_DEG) -> void:
	var bad: Array = st["bad"]
	check(int(st["frames"]) > 10, "%s: no frames sampled" % label)
	check(bad.is_empty(), "%s @%d fps: %d unframed frames, first: %s" % [label, fps, bad.size(), "; ".join(PackedStringArray(bad.slice(0, 3)))])
	check(float(st["max_pitch_step"]) <= max_pitch, "%s @%d fps: pitch jumps %.2f deg in one frame" % [label, fps, st["max_pitch_step"]])
	check(float(st["max_fov_step"]) <= max_fov, "%s @%d fps: FOV jumps %.2f deg in one frame" % [label, fps, st["max_fov_step"]])
	check(float(st["max_yaw_step"]) <= max_yaw, "%s @%d fps: yaw jumps %.2f deg in one frame" % [label, fps, st["max_yaw_step"]])


func _full_throttle(car: ArcadeCar) -> Callable:
	return func(_t: float) -> void:
		car.input.throttle = 1.0


func test_guards_do_not_fight_or_oscillate() -> void:
	var r: Array = _rig("noctra_sable")
	var car: ArcadeCar = r[0]
	var cam: ChaseCamera = r[1]
	_launch(car, 200.0)
	# stress: the low-car guard asked for far more than the frame allows, so both guards are active every frame
	cam.car_low_min_share = 0.8
	_calm(cam)
	var st: Dictionary = await _drive(car, cam, 4.0, 60, _full_throttle(car), 1.0)
	metric("fight_flips", st["flips"])
	metric("fight_pitch_step", snappedf(st["max_pitch_step"], 0.001))
	check(int(st["flips"]) == 0, "pitch flips direction %d times while both guards are active" % st["flips"])
	check(float(st["max_pitch_step"]) <= MAX_PITCH_STEP_DEG, "pitch steps %.2f deg per tick with both guards active" % st["max_pitch_step"])
	# the tail guard wins: the rear bumper stays in the frame even then
	var xf: Transform3D = car.get_global_transform_interpolated()
	var v: Vector3 = cam.global_transform.affine_inverse() * (xf * cam.tail_local)
	var ndc: float = (v.y / -v.z) / tan(deg_to_rad(cam.fov) * 0.5)
	check(ndc > -cam.tail_max_ndc - 0.02, "tail sits at NDC %.3f, below its limit %.2f: the low-car guard won" % [ndc, cam.tail_max_ndc])
	await _free_rig()


func test_framing_holds_at_30_60_120_fps() -> void:
	for fps: int in FPS_SET:
		var r: Array = _rig("noctra_sable")
		var car: ArcadeCar = r[0]
		var cam: ChaseCamera = r[1]
		_launch(car, 120.0)
		var st: Dictionary = await _drive(car, cam, 6.0, fps, func(t: float) -> void:
			car.input.throttle = 1.0
			car.input.nitro = t > 2.0 and t < 4.5, 1.0)
		metric("fps%d_centre_min" % fps, snappedf(st["min_centre"], 0.001))
		metric("fps%d_pitch_step" % fps, snappedf(st["max_pitch_step"], 0.001))
		_check_stats("accel+nitro", st, fps)
		await _free_rig()


func test_scenarios_stay_framed_at_every_frame_rate() -> void:
	for fps: int in FPS_SET:
		# hard corner
		var r: Array = _rig("noctra_sable")
		var car: ArcadeCar = r[0]
		var cam: ChaseCamera = r[1]
		_launch(car, 160.0)
		var st: Dictionary = await _drive(car, cam, 5.0, fps, func(t: float) -> void:
			car.input.throttle = 0.6
			car.input.steer = 1.0 if t > 0.5 and t < 3.0 else 0.0, 0.5)
		metric("corner_fps%d_yaw_step" % fps, snappedf(st["max_yaw_step"], 0.01))
		_check_stats("hard corner", st, fps)
		await _free_rig()
		# hard brake from 230 km/h
		r = _rig("noctra_sable")
		car = r[0]
		cam = r[1]
		_launch(car, 230.0)
		st = await _drive(car, cam, 5.0, fps, func(t: float) -> void:
			car.input.throttle = 1.0 if t < 0.5 else 0.0
			car.input.brake = 1.0 if t >= 0.5 else 0.0, 0.5)
		metric("brake_fps%d_centre_min" % fps, snappedf(st["min_centre"], 0.001))
		_check_stats("hard brake", st, fps)
		await _free_rig()
		# nitro ignition at 150 km/h
		r = _rig("noctra_sable")
		car = r[0]
		cam = r[1]
		_launch(car, 150.0)
		st = await _drive(car, cam, 4.0, fps, func(t: float) -> void:
			car.input.throttle = 1.0
			car.input.nitro = t > 1.0, 0.5)
		_check_stats("nitro ignition", st, fps)
		await _free_rig()
		# wall hit at 150 km/h (a wall 40 m ahead, then the wreck rests against it)
		r = _rig("noctra_sable")
		car = r[0]
		cam = r[1]
		var wall := StaticBody3D.new()
		wall.collision_layer = 1
		wall.collision_mask = 0
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(40.0, 4.0, 1.0)
		cs.shape = bx
		wall.add_child(cs)
		wall.position = Vector3(0.0, 2.0, -40.0)
		_nodes.append(add(wall))
		_launch(car, 150.0)
		st = await _drive(car, cam, 5.0, fps, _full_throttle(car), 0.5)
		metric("crash_fps%d_centre_min" % fps, snappedf(st["min_centre"], 0.001))
		_check_stats("wall hit", st, fps, MAX_YAW_STEP_DEG * 2.0, CRASH_MAX_FOV_STEP_DEG, CRASH_MAX_PITCH_STEP_DEG)
		await _free_rig()
		# reset / respawn at 180 km/h: the race does reset_to() then camera.snap()
		r = _rig("noctra_sable")
		car = r[0]
		cam = r[1]
		_launch(car, 180.0)
		st = await _drive(car, cam, 2.0, fps, _full_throttle(car), 0.5)
		car.reset_to(Transform3D(Basis(Vector3.UP, deg_to_rad(137.0)), Vector3(300.0, 0.8, -200.0)))
		cam.snap()
		cam._process(1.0 / float(fps))
		var b: Dictionary = _box(cam, car)
		check(bool(b["ok"]), "respawn @%d fps: car behind the lens on the first frame" % fps)
		if bool(b["ok"]):
			var lo: Vector2 = b["lo"]
			var hi: Vector2 = b["hi"]
			check(lo.x >= MARGIN_X and hi.x <= 1.0 - MARGIN_X and hi.y <= 1.0 - RIG_MARGIN_BOTTOM and (lo.y + hi.y) * 0.5 >= MIN_CENTRE_Y, "respawn @%d fps: car box %s..%s off its place on the first frame" % [fps, str(lo), str(hi)])
		st = await _drive(car, cam, 2.0, fps, _full_throttle(car), 0.0)
		_check_stats("after respawn", st, fps)
		await _free_rig()


## Smallest, median and largest car of the catalog by spec footprint (width x length).
func _size_picks() -> PackedStringArray:
	var ids: Array[String] = CarCatalog.available_ids()
	var sized: Array = []
	for id: String in ids:
		var sp: CarSpec = load(CarCatalog.spec_path(id)) as CarSpec
		if sp != null:
			sized.append([sp.body_size.x * sp.body_size.z, id])
	sized.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return PackedStringArray([sized[0][1], sized[sized.size() / 2][1], sized[sized.size() - 1][1]])


func test_small_median_and_large_cars_stay_framed() -> void:
	var picks: PackedStringArray = _size_picks()
	metric("size_picks", ",".join(picks))
	check(picks.size() == 3 and picks[0] != picks[2], "catalog gave no spread of car sizes: %s" % ",".join(picks))
	for id: String in picks:
		var r: Array = _rig(id)
		var car: ArcadeCar = r[0]
		var cam: ChaseCamera = r[1]
		_launch(car, 100.0)
		var st: Dictionary = await _drive(car, cam, 7.0, 60, func(t: float) -> void:
			car.input.throttle = 1.0
			car.input.nitro = t > 2.0 and t < 5.0
			car.input.steer = 0.8 if t > 5.5 else 0.0, 0.8)
		metric("%s_top_kmh" % id, snappedf(car.speed_kmh, 1.0))
		metric("%s_centre_min" % id, snappedf(st["min_centre"], 0.001))
		_check_stats(id, st, 60)
		await _free_rig()


func test_steady_straight_has_no_pitch_jitter() -> void:
	for fps: int in FPS_SET:
		var r: Array = _rig("noctra_sable")
		var car: ArcadeCar = r[0]
		var cam: ChaseCamera = r[1]
		_launch(car, 220.0)
		var tremor: Dictionary = await _drive(car, cam, 5.0, fps, _full_throttle(car), 2.0)
		var pr: Array = tremor["pitch"]
		var lo_p: float = INF
		var hi_p: float = -INF
		for a: float in pr:
			lo_p = minf(lo_p, a)
			hi_p = maxf(hi_p, a)
		var span: float = hi_p - lo_p
		metric("straight_fps%d_pitch_span_deg" % fps, snappedf(span, 0.001))
		check(span <= STRAIGHT_PITCH_SPAN_DEG, "@%d fps: pitch wanders %.2f deg on a steady straight (limit %.1f)" % [fps, span, STRAIGHT_PITCH_SPAN_DEG])
		await _free_rig()
		r = _rig("noctra_sable")
		car = r[0]
		cam = r[1]
		_calm(cam)
		_launch(car, 220.0)
		var st: Dictionary = await _drive(car, cam, 5.0, fps, _full_throttle(car), 2.0)
		var secs: float = float(st["frames"]) / float(fps)
		metric("straight_fps%d_flips_per_s" % fps, snappedf(float(st["flips"]) / secs, 0.01))
		metric("straight_fps%d_pitch_step" % fps, snappedf(st["max_pitch_step"], 0.001))
		check(float(st["flips"]) / secs <= MAX_FLIPS_PER_S, "@%d fps: pitch flips %.1f times/s on a steady straight (limit %.0f)" % [fps, float(st["flips"]) / secs, MAX_FLIPS_PER_S])
		check(float(st["max_pitch_step"]) <= MAX_PITCH_STEP_DEG / 3.0, "@%d fps: pitch steps %.3f deg per frame on a steady straight" % [fps, st["max_pitch_step"]])
		await _free_rig()
