extends "res://tests/test_case.gd"
## Player driver, touch zones and chase camera, on a flat world with a default ArcadeCar.

const FlatWorld = preload("res://tests/helpers/flat_world.gd")
const KMH_PER_MS: float = 3.6
const SETTLE_FRAMES: int = 60
const STRAIGHT_FRAMES: int = 300
const TEST_SPEED_KMH: float = 200.0
const REF_SPEED_KMH: float = 30.0
const STEER_TICKS: int = 6
const HIT_IMPULSE_TEST: float = 8000.0  ## 0.4 of hit_impulse_full
const ORBIT_FRAMES: int = 60
const ORBIT_TOL_M: float = 0.05
const ACTIONS: PackedStringArray = ["accelerate", "brake", "steer_left", "steer_right", "handbrake", "nitro"]

var _car: ArcadeCar = null
var _driver: PlayerDriver = null
var _cam: ChaseCamera = null
var _nodes: Array[Node] = []


func _rig(with_camera: bool) -> void:
	_nodes.append(add(FlatWorld.make_ground()))
	_car = ArcadeCar.new()
	_car.position = Vector3(0.0, 0.8, 0.0)
	_driver = PlayerDriver.new()
	_car.add_child(_driver)
	_nodes.append(add(_car))
	if with_camera:
		_cam = ChaseCamera.new()
		_cam.target = _car
		# a scratch store that is never written: the rig starts on DEFAULT_VIEW, whatever view the user's profile saved
		# (a saved "bumper" put the hood test's camera 2.35 m out at the nose)
		_cam.view_store_path = VIEW_UNSAVED_STORE
		_nodes.append(add(_cam))


func _finish() -> void:
	for a: String in ACTIONS:
		Input.action_release(a)
	await cleanup(_nodes)
	_nodes.clear()


## Lets the car rest with the driver off (auto accelerate would otherwise drive it away).
func _settle() -> void:
	_driver.enabled = false
	await frames(SETTLE_FRAMES)
	_driver.enabled = true


## Re-runs the camera update with zero delta, so its pose matches the car pose read right after.
## Without this, the camera pose and the car pose can come from different physics ticks.
func _sync_camera() -> void:
	_cam._process(0.0)


func _settings_node() -> Node:
	return tree.root.get_node_or_null("Settings")


func _send_touch(index: int, pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = index
	ev.position = tree.root.get_final_transform() * pos  # viewport px -> the coordinates push_input expects
	ev.pressed = pressed
	tree.root.push_input(ev)


func _send_drag(index: int, pos: Vector2) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = index
	ev.position = tree.root.get_final_transform() * pos
	tree.root.push_input(ev)


func test_accelerate_gives_full_throttle() -> void:
	_rig(false)
	await _settle()
	var settings: Node = _settings_node()
	metric("settings_autoload_present", settings != null)
	# Manual mode for the release check: the Settings value wins over the fallback when present.
	_driver.auto_accelerate_fallback = false
	if settings != null:
		settings.set("auto_accelerate", false)
	Input.action_press("accelerate")
	await frames(3)
	check_range(_car.input.throttle, 0.999, 1.0, "throttle with accelerate held")
	Input.action_release("accelerate")
	await frames(3)
	check_range(_car.input.throttle, 0.0, 0.001, "throttle after accelerate released (manual mode)")
	_driver.auto_accelerate_fallback = true
	if settings != null:
		settings.set("auto_accelerate", true)
	await frames(2)
	check_range(_car.input.throttle, 0.999, 1.0, "throttle with auto accelerate and no key")
	await _finish()


func _key_tap(key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.pressed = down
		Input.parse_input_event(event)
	Input.flush_buffered_events()


func test_key_taps_between_physics_ticks_are_consumed_once() -> void:
	_rig(false)
	await _settle()
	_key_tap(KEY_D)
	_key_tap(KEY_SHIFT)
	# The frame signal is before PlayerDriver. Read the output after the input tick.
	await frames(1)
	check(Input.is_action_just_pressed("steer_right") and not Input.is_action_pressed("steer_right"), "one sub-tick tap")
	await frames(1)
	check(_car.input.steer > 0.0 and _car.input.nitro, "brief steer and boost must reach the car")
	await frames(2)
	check(is_zero_approx(_car.input.steer) and not _car.input.nitro, "a tap is not a hold")
	_key_tap(KEY_A)
	_key_tap(KEY_S)
	_key_tap(KEY_SHIFT)
	await frames(2)
	check(_car.input.steer < 0.0 and _car.input.brake > 0.0, "brief countersteer and brake")
	check(not _car.input.nitro and _car.input.throttle == 0.0, "brake wins even for short taps")
	await frames(2)
	check(_car.input.brake == 0.0, "short brake releases")
	Input.action_press("brake", 0.37)
	await frames(2)
	check(is_equal_approx(_car.input.brake, 0.37), "keep analog pedal strength")
	Input.action_release("brake")
	await _finish()


func test_keyboard_steering_ramps_and_is_slower_at_speed() -> void:
	_rig(false)
	await _settle()
	_car.linear_velocity = Vector3.ZERO
	Input.action_press("steer_right")
	await frames(STEER_TICKS)
	var steer_0: float = _driver.steer
	check(steer_0 > 0.0 and steer_0 < 0.95, "steer ramps, not instant, at standstill")
	Input.action_release("steer_right")
	await frames(30)
	check_range(_driver.steer, -0.001, 0.001, "steer returns to centre after release")

	_car.linear_velocity = Vector3(0.0, 0.0, -REF_SPEED_KMH / KMH_PER_MS)
	await frames(1)
	Input.action_press("steer_right")
	await frames(STEER_TICKS)
	var steer_30: float = _driver.steer
	var speed_30: float = _car.speed_kmh
	Input.action_release("steer_right")
	await frames(30)

	_car.linear_velocity = Vector3(0.0, 0.0, -TEST_SPEED_KMH / KMH_PER_MS)
	await frames(1)
	Input.action_press("steer_right")
	await frames(STEER_TICKS)
	var steer_200: float = _driver.steer
	metric("steer_after_0.1s_at_0kmh", steer_0)
	metric("steer_after_0.1s_at_30kmh", steer_30)
	metric("steer_after_0.1s_at_200kmh", steer_200)
	metric("speed_kmh_during_30kmh_steer", speed_30)
	metric("speed_kmh_during_steer_test", _car.speed_kmh)
	check(steer_200 > 0.0, "steer moves at 200 km/h")
	check(steer_200 < steer_30 and steer_30 < steer_0, "steer slows with speed: 200 km/h < 30 km/h < 0 km/h")
	await _finish()


func test_disabled_driver_clears_input() -> void:
	_rig(false)
	await _settle()
	Input.action_press("accelerate")
	Input.action_press("steer_right")
	Input.action_press("handbrake")
	Input.action_press("nitro")
	await frames(5)
	_driver.enabled = false
	await frames(2)
	check(_car.input.throttle == 0.0, "disabled driver: throttle cleared")
	check(_car.input.brake == 0.0, "disabled driver: brake cleared")
	check(_car.input.steer == 0.0, "disabled driver: steer cleared")
	check(not _car.input.handbrake, "disabled driver: handbrake cleared")
	check(not _car.input.nitro, "disabled driver: nitro cleared")
	await _finish()


func test_chase_camera_behind_car_after_five_seconds() -> void:
	_rig(true)
	_cam.apply_view("near")  # This distance contract is specific to the near lens.
	await _settle()
	Input.action_press("accelerate")
	var non_finite: bool = false
	for _i: int in STRAIGHT_FRAMES:
		await frames(1)
		if not _cam.global_position.is_finite():
			non_finite = true
	check(not non_finite, "camera position never NaN or inf during 5 s run")
	# Camera and car must be read at the same instant, so the pose compared is one pose.
	_sync_camera()
	var car_xf: Transform3D = _car.get_global_transform_interpolated()
	var car_p: Vector3 = car_xf.origin
	var cam_p: Vector3 = _cam.global_position
	var fwd: Vector3 = -car_xf.basis.z
	var dist: float = cam_p.distance_to(car_p)
	var behind: float = (cam_p - car_p).dot(fwd)
	check_range(dist, 3.5, 8.8, "camera distance to car after 5 s (m; the near chase stands 8.1 m back at speed since the one-lens rule of 2026-12-15, it was 6.9 with the widening lens)")
	check(behind < -3.0, "camera sits behind the car along its heading")
	check(cam_p.y > car_p.y, "camera above the car")
	var to_car: Vector3 = (car_p - cam_p).normalized()
	var view: Vector3 = -_cam.global_transform.basis.z
	var angle_deg: float = rad_to_deg(acos(clampf(to_car.dot(view), -1.0, 1.0)))
	# Near chase (2026-12-09): the look point 12 m ahead puts the car in the lower third, about 10-18 deg below centre.
	check_range(angle_deg, 0.0, 20.0, "car angle from view centre (deg)")
	check(to_car.dot(_cam.global_transform.basis.y) < 0.0, "car sits below the view centre (road ahead fills the frame)")
	metric("speed_kmh_after_5s", _car.speed_kmh)
	metric("camera_distance_m", dist)
	metric("camera_height_above_car_m", cam_p.y - car_p.y)
	metric("camera_back_m", -behind)
	metric("camera_lateral_m", (cam_p - car_p).dot(car_xf.basis.x))
	metric("car_slip_deg", _car.drift_angle_deg)
	metric("camera_to_ideal_gap_m", cam_p.distance_to(_cam.compute_ideal_position()))
	metric("car_angle_from_view_deg", angle_deg)
	await _finish()


func test_fov_grows_with_speed_and_nitro() -> void:
	_rig(true)
	await _settle()
	var fov_rest: float = _cam.fov
	check_range(fov_rest, _cam.fov_rest - 0.5, _cam.fov_rest + 0.5, "FOV at rest (deg, the preset's rest lens)")
	check_range(_cam.fov_rest, 48.0, 52.0, "rest lens is the calm lens of 2026-12-15 (owner on the iPhone: the 58 deg lens tired the eyes)")
	Input.action_press("accelerate")
	await frames(STRAIGHT_FRAMES)
	var fov_speed: float = _cam.fov
	metric("fov_rest_deg", fov_rest)
	metric("fov_after_5s_deg", fov_speed)
	check(absf(fov_speed - fov_rest) < 0.5, "one lens: the FOV at speed (%.2f) stays at the rest FOV (%.2f), owner rule of 2026-12-15" % [fov_speed, fov_rest])
	Input.action_press("nitro")
	await frames(60)
	check(_car.nitro_active, "nitro active after holding nitro")
	check(_cam.nitro_kick > 0.9, "nitro kick eased to about 1 while nitro is active")
	var fov_kick: float = _cam.fov - _cam.compute_base_fov()
	metric("fov_nitro_kick_deg", fov_kick)
	check(absf(fov_kick) < 0.5, "the lens does not move while nitro is active (%.2f deg): the nitro kick is gone since 2026-12-15" % fov_kick)
	check(_cam.fov <= _cam.fov_cap_deg() + 0.001, "FOV stays under the phone cap at speed plus nitro")
	Input.action_release("nitro")
	await frames(180)
	check(_cam.nitro_kick < 0.05, "nitro kick returns to 0 after nitro release")
	check(absf(_cam.fov - _cam.compute_base_fov()) < 1.0, "FOV comes back after nitro release")
	await _finish()


## DIRECTIVE #055 D: no shake and no lens change from any impact. Hits of every strength: the lens stays put and the camera neither
## rises nor falls; the push-back is one smooth move away from the car (never closer, no oscillation).
func test_hits_do_not_shake_or_widen_the_lens() -> void:
	_rig(true)
	await _settle()
	_driver.enabled = false  # the car stays at rest: no speed lens, no speed shake
	await frames(30)
	var fov0: float = _cam.fov
	var y0: float = _cam.global_position.y
	for impulse: float in [1500.0, 4000.0, 8000.0, 20000.0, 1.0e9]:
		_cam.hit_kick = 0.0
		_cam._hit_push = 0.0
		_car.hit.emit(impulse, Vector3.ZERO)
		check(_cam.impact_punch == 0.0, "hit %.0f: no lens punch" % impulse)
		var prev_push: float = 0.0
		var peak: float = 0.0
		var falling: bool = false
		for i: int in 60:
			await frames(1)
			check(absf(_cam.global_position.y - y0) < 0.005, "hit %.0f: the camera keeps its height on frame %d (%.4f m)" % [impulse, i, _cam.global_position.y - y0])
			check(absf(_cam.fov - fov0) < 0.5, "hit %.0f: lens unchanged on frame %d (%.2f vs %.2f)" % [impulse, i, _cam.fov, fov0])
			var push: float = _cam._hit_push
			if push < prev_push - 0.000001:
				falling = true
			check(not (falling and push > prev_push + 0.000001), "hit %.0f: push-back never oscillates" % impulse)
			check(push >= 0.0, "hit %.0f: push-back never moves the camera closer" % impulse)
			prev_push = push
			peak = maxf(peak, push)
		metric("hit_push_peak_%d" % int(minf(impulse, 99999.0)), snappedf(peak, 0.001))
		if impulse >= 8000.0:
			check(peak > 0.1, "hit %.0f: the camera still moves back a little (%.3f)" % [impulse, peak])
	await _finish()


func test_snap_places_camera_at_ideal_pose() -> void:
	_rig(true)
	_cam.apply_view("near")  # This distance contract is specific to the near lens.
	await _settle()
	_car.linear_velocity = Vector3(0.0, 0.0, -20.0)
	await frames(30)
	_cam.snap()
	var ideal: Vector3 = _cam.compute_ideal_position()
	var err: float = _cam.global_position.distance_to(ideal)
	metric("snap_error_m", err)
	check(err < 0.01, "snap() puts the camera at the ideal pose")
	check_range(_cam.global_position.distance_to(_car.global_position), 4.0, 8.8, "snap distance to car (m; the near chase stands 8.0 m back at rest since the one-lens rule of 2026-12-15 and the per-car distance)")
	await _finish()


func test_hood_mode_sits_at_bonnet() -> void:
	_rig(true)
	await _settle()
	_cam.set_mode(ChaseCamera.Mode.HOOD)
	await frames(3)
	_sync_camera()
	var car_xf: Transform3D = _car.get_global_transform_interpolated()
	var err: float = _cam.global_position.distance_to(car_xf * _cam.hood_offset)
	metric("hood_error_m", err)
	check(err < 0.01, "hood camera sits at the bonnet offset")
	check(_cam.global_position.distance_to(car_xf.origin) < 1.5, "hood camera is close to the car")
	await _finish()


func test_orbit_mode_circles_target_at_set_radius() -> void:
	_rig(true)
	await _settle()
	_cam.set_mode(ChaseCamera.Mode.ORBIT)
	await frames(2)
	_sync_camera()
	var p0: Vector3 = _cam.global_position
	await frames(ORBIT_FRAMES)
	_sync_camera()
	var p1: Vector3 = _cam.global_position
	var car_p: Vector3 = _car.get_global_transform_interpolated().origin
	var flat: Vector2 = Vector2(p1.x - car_p.x, p1.z - car_p.z)
	metric("orbit_radius_m", flat.length())
	metric("orbit_height_m", p1.y - car_p.y)
	check_range(flat.length(), _cam.orbit_radius_m - ORBIT_TOL_M, _cam.orbit_radius_m + ORBIT_TOL_M, "orbit radius (m)")
	check_range(p1.y - car_p.y, _cam.orbit_height_m - ORBIT_TOL_M, _cam.orbit_height_m + ORBIT_TOL_M, "orbit height (m)")
	check(p0.distance_to(p1) > 0.3, "orbit camera moves around the car")
	await _finish()


func test_wall_between_car_and_camera_shortens_distance() -> void:
	_rig(true)
	await _settle()
	_driver.enabled = false
	await frames(SETTLE_FRAMES)
	var before: float = _cam.global_position.distance_to(_car.global_position)
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	wall.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(20.0, 6.0, 0.5)
	cs.shape = box
	wall.add_child(cs)
	wall.position = Vector3(0.0, 3.0, 3.2)  # B rig sits about 4.2 m back, so the wall is closer than for the old 4.5 m rig
	_nodes.append(add(wall))
	await frames(SETTLE_FRAMES)
	var after: float = _cam.global_position.distance_to(_car.global_position)
	metric("distance_before_wall_m", before)
	metric("distance_with_wall_m", after)
	check(after < before - 1.0, "wall between car and camera shortens the distance by over 1 m")
	check(_cam.global_position.is_finite(), "camera position finite with a wall")
	await _finish()


func test_close_wall_overrides_minimum_and_spring_lag() -> void:
	_rig(true)
	await _settle()
	_cam._wall_limit = 1.0
	_cam._side_limit_right_m = 0.4
	_cam._side_limit_left_m = 0.4
	var goal: Vector3 = _cam._goal_offset()
	check(goal.x <= 1.001, "close wall must override the preferred minimum distance")
	var xf: Transform3D = Transform3D.IDENTITY
	var pos: Vector3 = _cam._chase_pos(xf, Vector3.FORWARD, Vector3(4.0, 1.2, 0.0))
	check(pos.z <= 1.001, "camera must pull in before its spring settles")
	check(absf(pos.x) <= 0.401, "camera must not lag through a side wall")
	_cam._orbit_limit = 1.0
	var orbit: Vector3 = _cam._orbit_pos(xf)
	check(Vector2(orbit.x, orbit.z).length() <= 1.001, "orbit must respect a nearby wall")
	await _finish()


func test_diagonal_wall_limits_smoothed_chase_path() -> void:
	_rig(true)
	await _settle()
	_driver.enabled = false
	_car.set_frozen_for_grid(true)
	_cam.set_process(false)
	_cam.set_physics_process(false)
	_cam._dir = Vector3(-0.3, 0.0, -0.954).normalized()
	_cam._off = Vector3(4.0, 0.5, 0.0)
	_cam._initialised = true
	var xf: Transform3D = _car.global_transform
	var anchor: Vector3 = xf.origin + Vector3.UP * _cam.wall_ray_height_m
	var destination: Vector3 = _cam._unoccluded_chase_pos(xf, _cam._dir, _cam._off)
	var wall: StaticBody3D = _add_box(anchor.lerp(destination, 0.55), Vector3(0.4, 3.0, 0.4))
	await frames(2)
	_cam._physics_process(1.0 / 60.0)
	var constrained: Vector3 = _cam._chase_pos(xf, _cam._dir, _cam._off)
	metric("diagonal_camera_fraction", _cam._chase_fraction)
	check(_cam._wall_limit == INF and _cam._side_limit_right_m == INF, "axis probes unexpectedly hit the diagonal-only wall")
	check(_cam._chase_fraction < 0.55, "diagonal wall did not pull the camera in before the wall")
	check(anchor.distance_to(constrained) < anchor.distance_to(wall.position) - 0.1, "camera remains behind the diagonal wall")
	wall.queue_free()
	await frames(2)
	var held: float = _cam._chase_fraction
	_cam._physics_process(1.0 / 60.0)
	check(_cam._chase_fraction > held and _cam._chase_fraction < 1.0, "camera should ease out after the obstacle clears")
	await _finish()


func test_interrupted_pads_do_not_generate_taps() -> void:
	_rig(false)
	var touch := TouchControls.new()
	touch.force_visible = true
	_nodes.append(add(touch))
	touch.bind(_driver)
	await frames(3)
	var left := touch.get_zone_rect(TouchControls.Zone.STEER_LEFT).get_center()
	var nitro := touch.get_zone_rect(TouchControls.Zone.NITRO).get_center()
	_send_touch(0, left, true)
	_send_touch(1, nitro, true)
	const DT := 1.0 / 60.0
	check(_driver._nitro_in(DT, false), "nitro held before cancellation")
	var cancel := InputEventScreenTouch.new()
	cancel.index = 1
	cancel.canceled = true
	touch._input(cancel)
	check(_driver.touch_steer == -1.0, "canceling nitro preserves the steering finger")
	check(not _driver._nitro_in(DT, false), "a canceled tap must not latch nitro")
	_send_touch(1, nitro, true)
	_driver._nitro_in(DT, false)
	_send_touch(2, nitro, true)
	touch._input(cancel)
	check(_driver.touch_nitro, "canceling one of two fingers on nitro keeps the other active")
	touch._notification(Node.NOTIFICATION_PAUSED)
	check(not _driver._nitro_in(DT, false) and _driver.touch_steer == 0.0, "pause cancels pending taps")
	await _finish()


func test_manual_drift_does_not_retrigger_from_brake_release() -> void:
	_rig(false)
	_car.speed_kmh = 100.0
	_driver.set_touch_steer(1.0)
	const DT := 1.0 / 60.0
	for i: int in 30:
		_driver._physics_process(DT)
	check(_car.input.steer > 0.6, "steering hard before braking")
	_driver.set_touch_brake(true)
	for i: int in 6:
		_driver._physics_process(DT)
	_driver.set_touch_handbrake(true)
	for i: int in 30:
		_driver._physics_process(DT)
	_driver.set_touch_brake(false)
	_driver._physics_process(DT)
	check(_car.input.handbrake, "manual drift active after brake release")
	_driver.set_touch_handbrake(false)
	_driver._physics_process(DT)
	check(not _car.input.handbrake, "manual drift ends without another pulse")
	_driver.set_touch_brake(true)
	_driver._physics_process(DT)
	_driver.set_touch_brake(false)
	_driver._physics_process(DT)
	check(_car.input.handbrake, "a fresh deliberate brake tap still triggers drift")
	await _finish()


func test_brake_to_drift_slide_keeps_steering_and_ignores_nitro() -> void:
	_rig(false)
	var touch := TouchControls.new()
	touch.force_visible = true
	_nodes.append(add(touch))
	touch.bind(_driver)
	await frames(3)
	var brake := touch.get_zone_rect(TouchControls.Zone.BRAKE).get_center()
	var drift := touch.get_zone_rect(TouchControls.Zone.DRIFT)
	var nitro := touch.get_zone_rect(TouchControls.Zone.NITRO).get_center()
	_send_touch(0, touch.get_zone_rect(TouchControls.Zone.STEER_LEFT).get_center(), true)
	_send_touch(1, brake, true)
	_send_drag(1, drift.position + Vector2.ONE)
	check(_driver.touch_brake and not _driver.touch_handbrake, "grazing the drift corner keeps braking")
	_send_drag(1, drift.get_center())
	check(_driver.touch_handbrake and not _driver.touch_brake, "sliding onto drift releases the brake")
	_send_drag(1, nitro)
	check(not _driver.touch_nitro and _driver.touch_handbrake, "passing over boost never spends nitro")
	_send_drag(1, brake)
	check(_driver.touch_brake and not _driver.touch_handbrake, "sliding back restores braking")
	_car.speed_kmh = 100.0
	const DT := 1.0 / 60.0
	for i: int in 30:
		_driver._physics_process(DT)
	_send_drag(1, drift.get_center())
	_driver._physics_process(DT)
	_send_drag(1, brake)
	_driver._physics_process(DT)
	_send_touch(1, brake, false)
	_driver._physics_process(DT)
	check(not _car.input.handbrake, "a brief return to brake does not start another drift")
	_send_touch(1, brake, true)
	_send_drag(1, drift.get_center())
	_send_touch(1, drift.get_center(), false)
	check(not _driver.touch_handbrake and not _driver.touch_brake, "lifting releases both pedals")
	check(_driver.touch_steer == -1.0, "the left thumb stays in control")
	_send_touch(0, Vector2.ZERO, false)
	await _finish()


func test_touch_zones_drive_the_driver() -> void:
	_rig(false)
	var touch := TouchControls.new()
	touch.force_visible = true
	_nodes.append(add(touch))
	touch.bind(_driver)
	await frames(3)
	check(touch.visible, "force_visible shows the touch controls")
	var left: Vector2 = touch.get_zone_rect(TouchControls.Zone.STEER_LEFT).get_center()
	var right: Vector2 = touch.get_zone_rect(TouchControls.Zone.STEER_RIGHT).get_center()
	var brake: Vector2 = touch.get_zone_rect(TouchControls.Zone.BRAKE).get_center()
	var nitro: Vector2 = touch.get_zone_rect(TouchControls.Zone.NITRO).get_center()
	var drift: Vector2 = touch.get_zone_rect(TouchControls.Zone.DRIFT).get_center()
	check(left.x > 0.0 and brake.x > left.x, "steer zone left of brake pedal")
	_send_touch(0, left, true)
	check(_driver.touch_steer == -1.0, "left steer zone gives full left steer")
	_send_touch(1, brake, true)
	check(_driver.touch_brake, "brake pedal touch sets brake")
	check(_driver.touch_steer == -1.0, "steer held while a second finger brakes")
	_send_drag(0, right)
	check(_driver.touch_steer == 1.0, "dragging the finger into the right zone steers right")
	_send_drag(0, brake)
	check(_driver.touch_steer == 1.0, "dragging into the brake zone keeps the last steer zone")
	_send_touch(0, right, false)
	check(_driver.touch_steer == 0.0, "lifting the steer finger centres steer")
	_send_touch(1, brake, false)
	check(not _driver.touch_brake, "lifting the brake finger releases brake")
	_send_touch(2, nitro, true)
	check(_driver.touch_nitro, "nitro zone touch sets nitro")
	_send_touch(2, nitro, false)
	check(not _driver.touch_nitro, "lifting the nitro finger releases nitro")
	_send_touch(3, drift, true)
	check(_driver.touch_handbrake, "drift zone touch sets handbrake")
	_send_touch(3, drift, false)
	check(not _driver.touch_handbrake, "lifting the drift finger releases handbrake")
	var hidden := TouchControls.new()
	hidden.force_visible = false
	_nodes.append(add(hidden))
	await frames(2)
	metric("touch_visible_without_force", hidden.visible)
	check(hidden.visible == DisplayServer.is_touchscreen_available(),
		"touch controls hidden unless a touchscreen is available")
	await _finish()


## Touch has no gas zone, so a touch device gets auto throttle even with the Settings toggle off.
func test_touch_device_forces_auto_throttle() -> void:
	_rig(false)
	await _settle()
	var settings: Node = _settings_node()
	_driver.auto_accelerate_fallback = false
	if settings != null:
		settings.set("auto_accelerate", false)
	_driver.touch_device = false
	await frames(2)
	check_range(_car.input.throttle, 0.0, 0.001, "manual mode without a touchscreen: no throttle")
	_driver.touch_device = true
	await frames(2)
	check_range(_car.input.throttle, 0.999, 1.0, "touch device forces auto throttle with the toggle off")
	_driver.auto_accelerate_fallback = true
	if settings != null:
		settings.set("auto_accelerate", true)
	await _finish()


## Static box at centre, size; layer 1 so the camera wall rays see it.
func _add_box(centre: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	body.add_child(cs)
	body.position = centre
	_nodes.append(add(body))
	return body


## Holds the car's yaw rate at yaw for ticks physics frames (the car's yaw damping eats a single kick).
func _hold_yaw(yaw: float, ticks: int) -> void:
	for _i: int in ticks:
		_car.angular_velocity = Vector3(0.0, yaw, 0.0)
		await frames(1)


func test_look_point_moves_toward_corner_inside() -> void:
	_rig(true)
	await _settle()
	await _hold_yaw(1.0, 60)  # positive yaw turns left, so the inside is left
	var xf: Transform3D = _car.get_global_transform_interpolated()
	# Measured in the camera's own travel frame: the lag spring trails the car's heading on purpose (shows its flank).
	var lateral_left: float = (_cam._look_point(xf) - xf.origin).dot(_cam._dir.cross(Vector3.UP))
	metric("look_side_left_turn", _cam.look_side)
	metric("look_lateral_left_turn_m", lateral_left)
	check(_cam.look_side < -0.5, "left turn: look shift goes left (look_side %.2f)" % _cam.look_side)
	check(lateral_left < -0.3, "left turn: look point is left of the car (%.2f m)" % lateral_left)
	await _hold_yaw(-1.0, 120)
	xf = _car.get_global_transform_interpolated()
	var lateral_right: float = (_cam._look_point(xf) - xf.origin).dot(_cam._dir.cross(Vector3.UP))
	check(lateral_right > 0.3, "right turn: look point is right of the car (%.2f m)" % lateral_right)
	await _hold_yaw(0.0, 240)
	check(absf(_cam.look_side) < 0.05, "straight road: look shift returns to centre")
	await _finish()


func test_roll_leans_into_turn_within_limit_and_zero_in_grid() -> void:
	_rig(true)
	await _settle()
	await _hold_yaw(1.0, 60)
	var max_rad: float = deg_to_rad(_cam.max_roll_deg)
	metric("roll_deg_left_turn", rad_to_deg(_cam.roll_rad))
	check(absf(_cam.roll_rad) <= max_rad + 0.0001, "roll stays within max_roll_deg")
	check(_cam.roll_rad < -0.5 * max_rad, "left turn rolls the camera left (negative)")
	var right0: Vector3 = (-_cam.global_transform.basis.z).cross(Vector3.UP).normalized()
	var tilt: float = _cam.global_transform.basis.y.dot(right0)
	check(tilt < -0.5 * sin(max_rad), "camera horizon tilts left on a left turn (tilt %.4f)" % tilt)
	check(absf(tilt) <= sin(max_rad) + 0.001, "applied roll matches roll_rad")
	_cam.set_mode(ChaseCamera.Mode.ORBIT)
	await _hold_yaw(1.0, 240)
	metric("roll_deg_in_grid", rad_to_deg(_cam.roll_rad))
	check(absf(_cam.roll_rad) < 0.0005, "no roll in ORBIT (grid and finish)")
	await _finish()


func test_g_lean_follows_centripetal_accel_not_speed() -> void:
	_rig(true)
	await _settle()
	# 70 m/s with a gentle 0.06 rad/s yaw: 4.2 m/s^2 centripetal, about a third of the full G lean.
	for _i: int in 90:
		_car.linear_velocity = -_car.global_transform.basis.z * 70.0
		_car.angular_velocity = Vector3(0.0, 0.06, 0.0)
		await frames(1)
	var yaw_only: float = 0.06 / _cam.yaw_full_rad_s * _cam.max_roll_deg
	var roll_deg: float = rad_to_deg(_cam.roll_rad)
	metric("roll_deg_gentle_fast_turn", roll_deg)
	check(roll_deg < -yaw_only, "G lean adds to the yaw roll in a fast turn (%.3f deg)" % roll_deg)
	check(roll_deg > -(yaw_only + 0.9), "a gentle turn gives a partial G lean, not the full 1.5 deg (%.3f deg)" % roll_deg)
	await _finish()


func test_brake_dives_view_and_throttle_keeps_framing() -> void:
	_rig(true)
	await _settle()
	for i: int in 40:  # 18 m/s^2 deceleration from 70 m/s
		_car.linear_velocity = -_car.global_transform.basis.z * (70.0 - 0.3 * i)
		await frames(1)
	metric("pitch_deg_braking", rad_to_deg(_cam.pitch_rad))
	check(_cam.accel_n < -0.5 and _cam.pitch_rad < -deg_to_rad(0.5), "braking pitches the view down (negative)")
	for i: int in 40:  # 18 m/s^2 acceleration from 20 m/s
		_car.linear_velocity = -_car.global_transform.basis.z * (20.0 + 0.3 * i)
		await frames(1)
	metric("pitch_deg_accelerating", rad_to_deg(_cam.pitch_rad))
	check(_cam.accel_n > 0.5 and absf(_cam.pitch_rad) < deg_to_rad(0.05), "accelerating adds no pitch (car stays framed)")
	await _finish()


func test_nitro_ignition_kicks_camera_back_and_eases_out() -> void:
	_rig(true)
	await _settle()
	_car.nitro_started.emit()
	await frames(1)
	metric("kick_back_at_ignition_m", _cam.kick_back_m)
	# 1.2 m until the night of 2026-12-14: with the camera 6 m back (not 4.5) that push made the car too small under nitro
	check_range(_cam.kick_back_m, _cam.nitro_kick_back_m - 0.01, _cam.nitro_kick_back_m + 0.01, "nitro ignition pushes the camera back nitro_kick_back_m")
	await frames(24)  # 0.4 s is about 0.36 of nitro_kick_back_s
	metric("kick_back_at_half_m", _cam.kick_back_m)
	check_range(_cam.kick_back_m, _cam.nitro_kick_back_m * 0.65, _cam.nitro_kick_back_m * 0.717, "push-back eases on a smoothstep (0.32 eased at 0.38 of its time)")
	await frames(60)
	check(absf(_cam.kick_back_m) < 0.001, "push-back fully eased after nitro_kick_back_s")
	await _finish()


func test_speed_lowers_camera() -> void:
	_rig(true)
	await _settle()
	await frames(2)
	var h_rest: float = _cam.compute_ideal_position().y - _car.global_position.y
	_car.linear_velocity = Vector3(0.0, 0.0, -70.0)  # 252 km/h
	await frames(30)
	var h_fast: float = _cam.compute_ideal_position().y - _car.global_position.y
	metric("speed_kmh", _car.speed_kmh)
	metric("camera_height_drop_m", h_rest - h_fast)
	check(_car.speed_kmh > 200.0, "car reached 200 km/h for the speed test")
	check(h_rest - h_fast > 0.02, "camera lowers with speed (%.3f m)" % (h_rest - h_fast))
	check(h_rest - h_fast <= _cam.speed_drop_m + 0.001, "lowering stays within speed_drop_m")
	await _finish()


func test_ceiling_keeps_camera_under_roof() -> void:
	_rig(true)
	await _settle()
	var roof_y: float = _car.global_position.y + 1.6
	_add_box(Vector3(0.0, roof_y + 0.2, 0.0), Vector3(60.0, 0.4, 60.0))  # slab bottom at roof_y
	await frames(30)
	_sync_camera()
	metric("camera_y_under_roof_m", roof_y - _cam.global_position.y)
	check(_cam.global_position.y < roof_y - 0.1, "camera stays below the ceiling")
	check(_cam.global_position.y > _car.global_position.y, "camera still above the car under the roof")
	await _finish()


func test_side_wall_limits_camera_swing() -> void:
	_rig(true)
	await _settle()
	_driver.enabled = false
	_add_box(Vector3(1.2, 1.5, 0.0), Vector3(0.3, 3.0, 40.0))  # near face at x = 1.05
	await frames(30)
	var limit: float = _cam._side_limit_right_m
	metric("side_limit_right_m", limit)
	check_range(limit, 0.6, 0.85, "side probe finds the wall face (limit to the right)")
	check(_cam._goal_offset().y <= limit + 0.001, "goal swing stays inside the side wall")
	_sync_camera()
	var xf: Transform3D = _car.get_global_transform_interpolated()
	var lateral: float = (_cam.global_position - xf.origin).dot(xf.basis.x)
	check(lateral < 1.05, "camera is not inside the side wall (lateral %.2f m)" % lateral)
	await _finish()


func test_nitro_ignition_blur_is_nitro_only() -> void:
	# The speed blur was removed on 2026-11-30 (owner: smeared screen edges at speed). Since the 2026-12-09 speed-feel lane the
	# blur taps serve a nitro-only edge blur: none at 250 km/h without nitro, a burst at ignition where the preset has taps.
	var fx := PostFx.new()
	_nodes.append(add(fx))
	await frames(2)
	fx.set_speed(250.0, false)
	await frames(2)
	var mat: ShaderMaterial = fx._rect.material as ShaderMaterial
	var before: float = mat.get_shader_parameter("blur")
	check(before == 0.0, "no screen blur at 250 km/h without nitro, got %.3f" % before)
	fx.set_speed(250.0, true)
	await frames(1)
	var shown: float = mat.get_shader_parameter("blur")
	metric("blur_at_ignition", shown)
	if fx._taps > 0:
		check(shown > 0.2, "nitro ignition shows the edge blur, got %.3f" % shown)
	else:
		check(shown == 0.0, "no blur taps on this preset, got %.3f" % shown)
	await _finish()


func test_finish_orbit_keeps_the_lens_on_the_open_side_of_a_low_rail() -> void:
	_rig(true)
	_add_box(Vector3(3.0, 0.8, 0.0), Vector3(0.4, 1.6, 60.0)).collision_layer = TrackGuard.GUARD_LAYER
	await _settle()
	_driver.enabled = false
	_cam.start_finish_orbit()
	await frames(3)
	check(_cam.global_position.x < _car.global_position.x, "finish camera must open away from pedestrians beyond the guard rail")
	_cam._orbit_angle += PI
	_sync_camera()
	check(_cam.global_position.x < _car.global_position.x, "leaving results open must not sweep behind the rail")
	_cam.set_mode(ChaseCamera.Mode.CHASE)
	check(is_inf(_cam._finish_mid), "the next drive must not inherit the finish framing")
	await _finish()


func test_finish_orbit_avoids_a_rail_after_coasting() -> void:
	_rig(true)
	await _settle()
	_driver.enabled = false
	_cam.h_offset = RaceScene.FINISH_SHIFT_M
	_cam.start_finish_orbit()
	_sync_camera()
	var side := signf(_cam.global_position.x - _car.global_position.x)
	_add_box(Vector3(side * 3.0, 0.8, 0.0), Vector3(0.4, 1.6, 60.0)).collision_layer = TrackGuard.GUARD_LAYER
	await frames(4)
	_sync_camera()
	check((_cam.global_position.x - _car.global_position.x) * side < 0.0, "a new guard must not split the camera from the car")
	await _finish()


func test_finish_orbit_sees_low_rival_bodies_in_front_of_the_car() -> void:
	_rig(true)
	_add_box(Vector3(-2.0, 0.8, 0.0), Vector3(0.4, 1.6, 60.0)).collision_layer = TrackGuard.GUARD_LAYER
	await _settle()
	_driver.enabled = false
	var offset := Vector3(3.15, 0.0, -4.4)
	var rival := _add_box(_car.global_position + offset, Vector3(1.95, 0.5, 4.6))
	rival.collision_layer = ChaseCamera.VEHICLE_MASK
	await frames(2)
	_cam.h_offset = RaceScene.FINISH_SHIFT_M
	_cam.start_finish_orbit()
	_sync_camera()
	var lens := _cam.get_camera_transform().origin
	check(lens.x > _car.global_position.x, "do not escape to the far side of the rail")
	check(lens.z > rival.global_position.z + 2.3, "the low rival must not cover the player at the reveal")
	await _finish()


func test_finish_orbit_circles_car_at_orbit_radius() -> void:
	_rig(true)
	await _settle()
	_cam.start_finish_orbit()
	check(_cam.mode == ChaseCamera.Mode.ORBIT, "finish orbit sets ORBIT mode")
	await frames(ORBIT_FRAMES)
	_sync_camera()
	var car_p: Vector3 = _car.get_global_transform_interpolated().origin
	var flat: Vector2 = Vector2(_cam.global_position.x - car_p.x, _cam.global_position.z - car_p.z)
	check_range(flat.length(), _cam.orbit_radius_m - ORBIT_TOL_M, _cam.orbit_radius_m + ORBIT_TOL_M, "finish orbit radius (m)")
	await _finish()


const VIEW_TEST_STORE: String = "user://test_camera_view.cfg"
const VIEW_UNSAVED_STORE: String = "user://test_camera_view_unsaved.cfg"  ## no test saves here: _rig starts on DEFAULT_VIEW


func test_camera_view_cycles_and_is_saved() -> void:
	_rig(true)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(VIEW_TEST_STORE))
	_cam.view_store_path = VIEW_TEST_STORE
	_cam.apply_view("near")
	_cam.set_mode(ChaseCamera.Mode.CHASE)
	await _settle()
	var near_d: float = _cam.distance_rest_m
	var near_h: float = _cam.height_m
	var seen: PackedStringArray = []
	for _i: int in ChaseCamera.VIEWS.size():
		_cam.toggle_mode()  # what C, pad Y and the touch camera button do
		seen.append(_cam.view)
		await frames(2)
		check(_cam.global_position.is_finite(), "camera pose finite in view %s" % _cam.view)
		check(ChaseCamera.ViewStore.load_view("", VIEW_TEST_STORE) == _cam.view, "view %s saved" % _cam.view)
		if _cam.view == "far":
			check(_cam.distance_rest_m > near_d + 0.5 and _cam.height_m > near_h, "far chase sits further back and higher than near")
			check(_cam.mode == ChaseCamera.Mode.CHASE, "far is a chase view")
		elif ChaseCamera.MOUNTED.has(_cam.view):
			check(_cam.mode == ChaseCamera.Mode.HOOD, "%s is a car-mounted view" % _cam.view)
			_sync_camera()
			var xf: Transform3D = _car.get_global_transform_interpolated()
			check(_cam.global_position.distance_to(xf * _cam.hood_offset) < 0.01, "%s camera on its mount" % _cam.view)
	check(",".join(seen) == "far,driver,hood,bumper,near", "views cycle far, driver, hood, bumper, back to near")
	_cam.apply_view("bumper")
	var bumper_z: float = _cam.hood_offset.z
	_cam.apply_view("hood")
	check(bumper_z < _cam.hood_offset.z - 1.0, "bumper mount sits at the nose, well ahead of the bonnet mount")
	var sable_y: float = _cam.hood_offset.y
	_car.spec = (load("res://vehicles/specs/bosfor_galata.tres") as CarSpec)
	_cam.apply_view("hood")
	check(_cam.hood_offset.y > _car.spec.bonnet_top_m + 0.1 and _cam.hood_offset.y > sable_y, "hood mount clears the bonnet of a taller car")
	_cam.apply_view("nonsense")
	check(_cam.view == ChaseCamera.DEFAULT_VIEW, "unknown saved view falls back to the default")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(VIEW_TEST_STORE))
	await _finish()


func test_near_chase_puts_car_in_lower_third() -> void:
	_rig(true)
	_cam.apply_view("near")
	_cam.set_mode(ChaseCamera.Mode.CHASE)
	await _settle()
	Input.action_press("accelerate")
	await frames(STRAIGHT_FRAMES)
	_sync_camera()
	var car_xf: Transform3D = _car.get_global_transform_interpolated()
	var vp: Vector2 = _cam.get_viewport().get_visible_rect().size
	var car_y: float = _cam.unproject_position(car_xf.origin).y / vp.y
	var tail_y: float = _cam.unproject_position(car_xf * _cam.tail_local).y / vp.y
	metric("near_car_centre_screen_y", car_y)
	metric("near_tail_screen_y", tail_y)
	check(car_y > 0.63, "car centre in the lower third of the frame (%.2f of the height)" % car_y)
	check(tail_y < 1.0, "rear bumper stays inside the frame (%.2f)" % tail_y)
	await _finish()


func test_grid_intro_flies_by_and_lands_on_the_chase_pose() -> void:
	_rig(true)
	_cam.apply_view("near")
	await _settle()
	_driver.enabled = false
	var xf: Transform3D = _car.get_global_transform_interpolated()
	var fwd: Vector3 = -xf.basis.z
	_cam.start_grid_intro(xf.origin - fwd * 30.0 + Vector3.UP * 12.0, xf.origin + Vector3.UP, 2.0)
	await frames(60)  # half way
	var mid: Vector3 = _cam.global_position - xf.origin
	metric("intro_mid_lateral_m", mid.dot(xf.basis.x))
	check(mid.dot(xf.basis.x) > 2.0, "intro swings out to the car's side mid-way (%.2f m)" % mid.dot(xf.basis.x))
	check(_cam.intro_active(), "intro still running mid-way")
	await frames(70)
	check(not _cam.intro_active(), "intro ends after its duration")
	_sync_camera()
	var gap: float = _cam.global_position.distance_to(_cam.compute_ideal_position())
	metric("intro_end_gap_m", gap)
	check(gap < 0.3, "intro hands over on the chase pose (gap %.3f m)" % gap)
	await _finish()


## The bumper lens stood 10 cm ahead of the nose, so in a nose-to-tail fight it looked out of the rival's boot.
func test_bumper_lens_never_enters_the_car_ahead() -> void:
	_rig(true)
	_cam.apply_view("bumper")
	_cam.set_mode(ChaseCamera.Mode.CHASE)
	await _settle()
	var xf: Transform3D = _car.global_transform
	var nose_y: float = (xf.affine_inverse() * _cam.global_position).y
	var rival := ArcadeCar.new()
	rival.spec = _car.spec
	rival.freeze = true
	add(rival)
	rival.global_transform = xf.translated(-xf.basis.z * (_car.spec.body_size.z + 0.02))  # bumper to bumper
	await frames(6)
	var lens: Vector3 = _cam.global_position
	var box := AABB(-rival.spec.body_size * 0.5, rival.spec.body_size)
	check(not box.grow(0.05).has_point(rival.global_transform.affine_inverse() * lens), "bumper lens is inside the car ahead")
	check((_car.global_transform.affine_inverse() * lens).y > nose_y + 0.3, "bumper lens rises over the nose behind a car")
	rival.global_position += Vector3(0.0, 0.0, -60.0)
	await frames(120)
	check(absf((_car.global_transform.affine_inverse() * _cam.global_position).y - nose_y) < 0.06, "bumper lens comes back down on a free road")
	rival.free()
	await _finish()


## Every car on sale: the driver's eye is measured, sits inside the car's outline, and the wheel (if any) is in front of it.
func test_every_car_has_a_driver_seat() -> void:
	for id: String in CarCatalog.available_ids():
		var spec: CarSpec = load(CarCatalog.spec_path(id)) as CarSpec
		check(spec.driver_eye != Vector3.ZERO, "%s has no driver_eye" % id)
		check(absf(spec.driver_eye.x) < spec.body_size.x * 0.5 and spec.driver_eye.y > 0.35 and spec.driver_eye.y < 1.35 and absf(spec.driver_eye.z) < 1.0, "%s driver_eye %s outside the cabin" % [id, spec.driver_eye])
		if spec.steer_wheel != Vector3.ZERO:
			check(spec.steer_wheel.z < spec.driver_eye.z - 0.2 and spec.steer_wheel.y < spec.driver_eye.y, "%s steering wheel is not in front of the driver" % id)


func test_go_keeps_a_saved_car_mounted_view() -> void:
	_rig(true)
	_cam.apply_view("bumper")
	_cam.set_mode(ChaseCamera.Mode.ORBIT)  # the grid, as race_scene does
	await _settle()
	_cam.set_mode(ChaseCamera.Mode.CHASE)  # what race_scene._on_race_started does at GO
	check(_cam.mode == ChaseCamera.Mode.HOOD, "GO keeps the bumper view (mode %d)" % _cam.mode)
	_cam.apply_view("near")
	_cam.set_mode(ChaseCamera.Mode.CHASE)
	check(_cam.mode == ChaseCamera.Mode.CHASE, "GO gives the chase on a chase view")
	_cam.set_mode(ChaseCamera.Mode.ORBIT)
	check(_cam.mode == ChaseCamera.Mode.ORBIT, "ORBIT is kept for the finish")
	await _finish()


## Owner 2026-12-14: a frame at 82 km/h and one at 173 km/h looked the same. The near chase must open its lens and sink by a
## visible step between them, at real speeds and not only near the top; the Steady style does the same, gentler.
func test_speed_changes_the_picture_where_the_race_is_driven() -> void:
	_rig(true)
	_cam.apply_view("near")
	await _settle()
	_cam.set_physics_process(false)
	_car.set_physics_process(false)
	var old_style: String = Settings.camera_style
	var step: Dictionary = {}
	var late: Dictionary = {}  ## 120 to 173 km/h, where most of a race is driven
	for style: String in ["dynamic", "steady"]:
		Settings.camera_style = style
		var lens: Array[float] = []
		var high: Array[float] = []
		for kmh: float in [0.0, 60.0, 82.0, 120.0, 173.0, 200.0, 230.0]:
			_car.speed_kmh = kmh
			_cam.snap()
			lens.append(_cam.compute_base_fov())
			high.append(_cam._chase_height())
		for i: int in range(1, lens.size()):
			check(absf(lens[i] - lens[i - 1]) < 0.5 and high[i] < high[i - 1], "%s: the lens moves or the height does not follow speed at step %d" % [style, i])
		step[style] = lens[4] - lens[2]
		late[style] = lens[4] - lens[3]
		metric("%s_lens_82_to_173_deg" % style, snappedf(step[style], 0.01))
		metric("%s_sink_m" % style, snappedf(high[0] - high[-1], 0.001))
	Settings.camera_style = old_style
	# One lens since the evening of 2026-12-15 (owner rule): speed shows in the camera height only, the lens must not move.
	check(absf(step["dynamic"]) < 0.5 and absf(late["dynamic"]) < 0.5, "the lens opens %.2f deg between 82 and 173 km/h: it must not move" % step["dynamic"])
	check(absf(step["steady"]) < 0.5, "steady style: the lens opens %.2f deg" % step["steady"])
	await _finish()


func test_upshift_nudges_the_camera_and_dies_out() -> void:
	_rig(true)
	await _settle()
	_driver.enabled = false
	_cam.set_physics_process(false)
	_car.set_physics_process(false)
	_car.speed_kmh = 120.0
	_car.gear = 2
	_cam.snap()
	var before: float = _cam._goal_offset().x
	_car.gear = 3
	_cam._sample_vehicle_motion(1.0 / 60.0)
	check(_cam.shift_kick == 1.0 and _cam._goal_offset().x > before + 0.15, "an up-shift does not push the camera back")
	_car.gear = 2
	_cam._update_feel(1.0)
	_cam._sample_vehicle_motion(1.0 / 60.0)
	check(_cam.shift_kick < 0.01, "the nudge is still there after a second, or a down-shift gives one (%.3f)" % _cam.shift_kick)
	await _finish()


## Owner 2026-12-15: the driver view cut from a low shot beside the door into the cabin at GO. It starts in the seat.
func test_driver_view_has_no_grid_flyby_but_the_others_keep_theirs() -> void:
	_rig(true)
	await _settle()
	_driver.enabled = false
	var xf: Transform3D = _car.get_global_transform_interpolated()
	_cam.apply_view("driver")
	_cam.start_grid_intro(xf.origin + Vector3(3.0, 1.0, 12.0), xf.origin, 2.0)
	check(not _cam.intro_active(), "the driver view starts a flyby")
	check(_cam.mode == ChaseCamera.Mode.HOOD, "the driver view is not mounted at the start (mode %d)" % _cam.mode)
	for v: String in ["near", "far"]:
		_cam.apply_view(v)
		_cam.start_grid_intro(xf.origin + Vector3(3.0, 1.0, 12.0), xf.origin, 2.0)
		check(_cam.intro_active(), "%s lost its flyby" % v)
		_cam._intro_t = -1.0
	await _finish()


## The driver's eye keeps the wheel in front of it and inside the cabin after the shift that frees the roof and road.
func test_shifted_driver_eye_stays_in_the_cabin() -> void:
	for id: String in CarCatalog.available_ids():
		var spec: CarSpec = load(CarCatalog.spec_path(id)) as CarSpec
		var eye: Vector3 = ChaseCamera.driver_eye(spec)
		check(eye.is_equal_approx(spec.driver_eye + ChaseCamera.DRIVER_EYE_SHIFT), "%s: the eye is not the spec eye plus the shift" % id)
		if spec.steer_wheel != Vector3.ZERO:
			check(spec.steer_wheel.z < eye.z - 0.2 and spec.steer_wheel.y < eye.y - 0.2, "%s: the wheel is not %.2f m ahead of and below the eye" % [id, 0.2])


## Cockpit dresses the cabin in dark trim while the driver view is on and gives the car back its own materials after.
func test_cockpit_darkens_the_cabin_only_while_active() -> void:
	var spec: CarSpec = load(CarCatalog.spec_path("noctra_sable")) as CarSpec
	var car: ArcadeCar = CarFactory.create(CarCatalog.scene_path("noctra_sable"), spec, Color(0.6, 0.02, 0.03))
	add(car)
	var cabin: Cockpit = Cockpit.attach(car)
	var lod0: Node = car.find_child("LOD0", true, false)
	var interior: MeshInstance3D = lod0.find_child("interior", true, false) as MeshInstance3D
	var body: MeshInstance3D = lod0.find_child("body", true, false) as MeshInstance3D
	var rest: Material = interior.get_active_material(0)
	cabin.set_active(true)
	var dark: StandardMaterial3D = interior.get_active_material(0) as StandardMaterial3D
	check(dark != rest and dark.albedo_color.v < (rest as StandardMaterial3D).albedo_color.v * 0.5, "the interior is not darker in the driver view")
	check(body.material_overlay != null, "the pillars get no dark inside")
	cabin.set_active(false)
	check(interior.get_active_material(0) == rest and body.material_overlay == null, "the cabin keeps the dark trim outside the driver view")
	await cleanup([car])


## The driver's lens stays between 48 and 55 degrees (vertical) at rest, at top speed, with nitro and hits, and never widens.
func test_driver_lens_stays_narrow_in_every_state() -> void:
	var cam := ChaseCamera.new()
	for fov: float in [cam.driver_fov_rest, cam.driver_fov_top, cam.driver_fov_max]:
		check(fov >= 48.0 and fov <= 55.0, "the driver lens %.1f is outside 48-55 degrees" % fov)
	check(cam.driver_fov_rest <= cam.driver_fov_top and cam.driver_fov_top <= cam.driver_fov_max, "the driver lens narrows with speed")
	cam.free()


## The steering wheel in the cabin follows the input inside three frames at 60 fps (95 % of a step), and the cabin display
## shows the gear and the revs only: the speed is the HUD's.
func test_cockpit_wheel_follows_fast_and_display_has_no_speed() -> void:
	check(1.0 - exp(-Cockpit.WHEEL_FOLLOW_HZ * 3.0 / 60.0) >= 0.95, "the cabin wheel is slower than three frames behind the input")
	var spec: CarSpec = load(CarCatalog.spec_path("noctra_sable")) as CarSpec
	var car: ArcadeCar = CarFactory.create(CarCatalog.scene_path("noctra_sable"), spec, Color(0.6, 0.02, 0.03))
	add(car)
	var cabin: Cockpit = Cockpit.attach(car)
	var digits: int = 0
	for l: Node in car.find_children("*", "Label3D", true, false):
		digits += 1
	check(digits == 1, "the cabin display shows %d texts: only the gear is meant to" % digits)
	await cleanup([car])
