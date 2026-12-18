extends "res://tests/test_case.gd"
## The picture is calm (owner, 2026-12-15: "the camera jitters"): bumps move the car in the frame and not the frame, a hill leaves no lag,
## a tap of the steering hardly moves the lens, and nothing shakes the camera on purpose.

const DT: float = 1.0 / 60.0
const RIPPLE_M: float = 0.03
const RIPPLE_HZ: float = 6.0
const RIPPLE_SLOPE: float = 0.02  ## rise over run of the nose on that ripple


func test_bumps_move_the_car_not_the_picture() -> void:
	var cam := add(ChaseCamera.new()) as ChaseCamera
	var lo := Vector2(INF, INF)  # height, slope
	var hi := Vector2(-INF, -INF)
	for i: int in 240:
		var a: float = TAU * RIPPLE_HZ * float(i) * DT
		var xf := Transform3D(Basis.looking_at(Vector3(0.0, RIPPLE_SLOPE * cos(a), -1.0)), Vector3(0.0, RIPPLE_M * sin(a), -50.0 * float(i) * DT))
		var calm: Transform3D = cam._calm_xf(xf, DT)
		if i >= 60:
			var now := Vector2(calm.origin.y, -calm.basis.z.y)
			lo = lo.min(now)
			hi = hi.max(now)
	metric("height_left_of_6hz_bumps", snappedf((hi.x - lo.x) / (2.0 * RIPPLE_M), 0.001))
	metric("slope_left_of_6hz_bumps", snappedf((hi.y - lo.y) / (2.0 * RIPPLE_SLOPE), 0.001))
	check(hi.x - lo.x < 0.35 * 2.0 * RIPPLE_M, "the lens follows %.0f %% of the bumps' height" % (100.0 * (hi.x - lo.x) / (2.0 * RIPPLE_M)))
	check(hi.y - lo.y < 0.3 * 2.0 * RIPPLE_SLOPE, "the lens follows %.0f %% of the car's pitching" % (100.0 * (hi.y - lo.y) / (2.0 * RIPPLE_SLOPE)))
	await cleanup([cam])


func test_a_long_hill_leaves_no_lag() -> void:
	var cam := add(ChaseCamera.new()) as ChaseCamera
	var gap: float = 0.0
	for i: int in 180:
		var z: float = -60.0 * float(i) * DT
		var xf := Transform3D(Basis.looking_at(Vector3(0.0, 0.08, -1.0)), Vector3(0.0, -0.08 * z, z))
		gap = cam._calm_xf(xf, DT).origin.y - xf.origin.y
	metric("lag_on_an_8_percent_hill_at_216_kmh_m", snappedf(gap, 0.0001))
	check(absf(gap) < 0.01, "the lens hangs %.3f m behind the car's height on a hill" % gap)
	await cleanup([cam])


func test_a_tap_hardly_moves_the_lens_a_corner_does() -> void:
	check(ChaseCamera.corner_ease(0.15) < 0.07, "a lane correction moves the lens by %.2f of a corner" % ChaseCamera.corner_ease(0.15))
	check(is_equal_approx(ChaseCamera.corner_ease(1.0), 1.0), "a held corner moves the lens fully")
	var prev: float = -INF
	for i: int in range(-20, 21):
		var x: float = float(i) / 20.0
		var v: float = ChaseCamera.corner_ease(x)
		check(v > prev and is_equal_approx(v, -ChaseCamera.corner_ease(-x)), "corner_ease rises and is the same to both sides (%.2f)" % x)
		prev = v


## At speed, through the start, a nitro burst and a gear change: the camera may glide, it never goes to and fro.
func test_nothing_shakes_the_camera() -> void:
	var car := add(ArcadeCar.new()) as ArcadeCar
	var cam := add(ChaseCamera.new()) as ChaseCamera
	car.speed_kmh = 220.0
	cam.target = car
	cam.snap()
	cam.launch()
	car.nitro_started.emit()
	cam.shift_kick = 1.0
	var flips: int = 0
	var prev := cam.global_position
	var sign_y: float = 0.0
	for i: int in 180:
		cam._process(DT)
		var d: Vector3 = cam.global_position - prev
		prev = cam.global_position
		check(absf(d.x) < 0.0001, "frame %d: the camera moves %.4f m sideways on a straight" % [i, d.x])
		if absf(d.y) > 0.0001:
			flips += 1 if sign_y != 0.0 and signf(d.y) != sign_y else 0
			sign_y = signf(d.y)
	check(flips <= 1, "the camera goes up and down %d times" % flips)
	cam.target = null
	await cleanup([cam, car])


func test_sport_drift_respects_motion_and_has_speed_travel_above_200() -> void:
	var car := add(ArcadeCar.new()) as ArcadeCar
	var cam := add(ChaseCamera.new()) as ChaseCamera
	var old_style: String = Settings.camera_style
	var old_motion: String = Settings.reduced_motion
	Settings.camera_style = "sport"
	cam.target = car
	cam.apply_view("near")
	car.drift_angle_deg = cam.drift_swing_norm_deg
	var offsets: Array[float] = []
	for level: String in ["off", "low", "high"]:
		Settings.reduced_motion = level
		offsets.append(absf(cam._goal_offset().y))
	check(is_zero_approx(offsets[0]) and is_equal_approx(offsets[1], offsets[2] * 0.5) and offsets[2] > 0.0, "drift must respect motion level")
	metric("drift_offset_m", offsets)
	var distances: Array[float] = []
	for speed: float in [100.0, 150.0, 200.0, 250.0]:
		car.speed_kmh = speed
		var dist := cam._goal_offset().x
		check(distances.is_empty() or dist > distances[-1], "Sport camera stopped responding at %.0f km/h" % speed)
		check(is_equal_approx(cam.compute_base_fov(), cam.fov_rest), "speed changed the fixed lens")
		distances.append(dist)
	metric("sport_distance_m", distances)
	Settings.reduced_motion = old_motion
	Settings.camera_style = old_style
	cam.target = null
	await cleanup([cam, car])
