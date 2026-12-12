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
const CAR_TOP_M: float = 1.3
const CAR_BOTTOM_M: float = -0.05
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
	while scene.race.state != RaceManager.State.FINISHED and ticks < limit:
		await tree.physics_frame
		ticks += 1
		if scene.race.state != RaceManager.State.RACING:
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
	check(fast_kmh > slow_kmh + 80.0 and fast_fov > slow_fov + 2.0, "FOV does not grow with speed: %.1f deg at %.0f km/h vs %.1f at %.0f" % [fast_fov, fast_kmh, slow_fov, slow_kmh])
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
	for expected: String in ["far", "bumper", "hood", "near"]:
		var got: String = cam.cycle_view()
		check(got == expected, "cycle gave %s, expected %s" % [got, expected])
		await tree.physics_frame
		var d: float = cam.global_position.distance_to(car.get_global_transform_interpolated().origin)
		check(not is_nan(cam.fov) and cam.fov >= cam.fov_rest * 0.9 and cam.fov <= cam.fov_cap_deg() + 0.01, "%s: FOV %.2f outside its range on the first frame" % [expected, cam.fov])
		if expected == "near" or expected == "far":
			check(cam.mode == ChaseCamera.Mode.CHASE, "%s must be a chase mode" % expected)
			check(d > 2.4 and d < 10.5, "%s: camera %.2f m from the car on the first frame" % [expected, d])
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
		check(_clipping(cam, car) == "" or expected == "bumper" or expected == "hood", "%s: camera clipping on the first frame: %s" % [expected, _clipping(cam, car)])
		await frames(30)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(cam.view_store_path))
	await cleanup([scene])
