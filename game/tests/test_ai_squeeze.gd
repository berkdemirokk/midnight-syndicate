extends "res://tests/test_case.gd"
## AIDriver lane and speed rules found by the race-start probe (r10, 2026-12-11), driven on the sensing list directly:
## a rival alongside and ahead that leaves no room to the road edge makes us drop back behind it (Bogaz: 11 s of kerb
## riding beside a car that ran wide), and a pass in progress still brakes for a fixed obstacle in its lane (Taksim:
## the autopilot ran into the tram at 212 km/h mid-pass).


var _made: Array[Node] = []  ## nodes built outside the tree (no physics tick, nothing overwrites forward_speed), freed by _done


func _done() -> void:
	for n: Node in _made:
		n.free()
	_made.clear()


func _driver(speed_ms: float, lat: float, lane_limit: float) -> AIDriver:
	var car := ArcadeCar.new()
	car.forward_speed = speed_ms  # read by the clearance
	var ai := AIDriver.new()
	_made.append_array([car, ai])
	ai._car = car
	ai._lane_limit = lane_limit  # _last_s < 0: the flat +-limit, no track needed
	ai._lat_me = lat
	ai._pass_ok = false
	return ai


func _near(ai: AIDriver, along: float, lat: float, speed_ms: float, obstacle: bool = false) -> AIDriver.NearCar:
	var n := AIDriver.NearCar.new()
	n.car = Node3D.new()
	_made.append(n.car)
	n.obstacle = obstacle
	n.along = along
	n.lat = lat
	n.dl = lat - ai._lat_me
	n.speed = speed_ms
	var closing: float = ai._car.forward_speed - speed_ms
	n.ttc = maxf(along - ai.car_length, 0.0) / closing if (along > 0.0 and closing > 0.05) else INF
	ai._near.append(n)
	ai._near_n = ai._near.size()
	return n


class BrakeApproach extends AIDriver:
	func _car_corner_speed(offset: float) -> float:
		return 40.0 if offset >= 80.0 and offset < 90.0 else 70.0


func test_braking_point_is_visible_before_the_current_speed_limit_drops() -> void:
	var ai := BrakeApproach.new()
	var target := ai._planned_speed(0.0, 60.0)
	check(is_equal_approx(target, sqrt(40.0 * 40.0 + 2.0 * ai.brake_plan_decel * 80.0)), "allow enough braking distance for the bend")
	check(is_equal_approx(ai._planned_speed(100.0, 60.0), 70.0), "no speed cut on a clear straight")
	ai.free()


func test_squeezed_against_the_edge_by_a_car_ahead_drops_back() -> void:
	var ai: AIDriver = _driver(40.0, -3.5, 3.6)
	_near(ai, 3.0, -0.5, 41.0)  # alongside, 3 m ahead, 3 m to our right: its clearance (3.3 m) puts us at -3.8, past the -3.6 limit
	var lane: float = ai._clamp_lane(-0.8)
	check(is_equal_approx(lane, -3.6), "the lane stays at the road limit (%.2f)" % lane)
	check(ai._squeeze != null, "the car ahead is the squeeze")
	var cap: float = ai._traffic_cap(40.0)
	check(is_equal_approx(cap, 41.0 - ai.squeeze_yield_ms), "speed capped under the squeezing car's (%.2f)" % cap)
	_done()


func test_squeeze_from_behind_or_with_room_does_not_slow_us() -> void:
	var ai: AIDriver = _driver(40.0, -3.5, 3.6)
	_near(ai, -3.0, -0.5, 41.0)  # the same car 3 m behind: it is the one to give way
	ai._clamp_lane(-0.8)
	check(ai._squeeze == null and is_inf(ai._traffic_cap(40.0)), "a car alongside and behind is not yielded to")
	var roomy: AIDriver = _driver(40.0, -3.5, 4.5)
	_near(roomy, 3.0, -0.5, 41.0)  # room to keep the clearance inside the limit
	roomy._clamp_lane(-0.8)
	check(roomy._squeeze == null and is_inf(roomy._traffic_cap(40.0)), "clearance that fits inside the road is not a squeeze")
	_done()


func test_post_exit_traffic_does_not_close_the_roadblock_gap() -> void:
	var ai := _driver(50.0, 2.1, 4.0)
	ai._track = Track.new()
	ai._track.length = 1000.0
	ai.roadblock = Roadblock.new()
	_made.append_array([ai._track, ai.roadblock])
	ai.roadblock.progress = ai._last_s + 60.0
	ai.roadblock.gap_lateral = 2.65
	var traffic := _near(ai, 130.0, 3.3, 14.0, true)
	check(is_equal_approx(ai._clamp_lane(2.65), 2.65), "pass after the exit, not through the barrier")
	traffic.along = 85.0
	check(ai._clamp_lane(2.65) < 2.0, "keep avoiding traffic in the exit")
	traffic.along = 130.0
	traffic.speed = -14.0
	check(ai._clamp_lane(2.65) < 2.0, "keep avoiding approaching traffic")
	ai._near.clear()
	ai._near_n = 0
	_near(ai, 8.0, -1.5, 45.0)
	check(ai._traffic_cap(50.0) < 45.0, "leave space for the other lane to merge")
	ai.roadblock = null
	check(is_inf(ai._traffic_cap(50.0)), "normal passing resumes once the opening is gone")
	_done()


func test_oncoming_traffic_beyond_the_exit_does_not_steer_into_boards() -> void:
	var ai := _driver(51.0, -1.88, 6.0)
	ai._track = Track.new()
	ai._track.length = 1000.0
	ai.roadblock = Roadblock.new()
	_made.append_array([ai._track, ai.roadblock])
	ai.roadblock.progress = ai._last_s + 101.0
	ai.roadblock.gap_lateral = -5.63
	_near(ai, 227.0, -4.9, -16.0, true)
	check(is_equal_approx(ai._clamp_lane(-5.63), -5.63), "the oncoming car will still be beyond the exit")
	ai._car.forward_speed = 24.0
	check(ai._clamp_lane(-5.63) > -3.0, "a slower arrival conflicts with the oncoming car")
	ai.roadblock = null
	ai._car.forward_speed = 51.0
	check(ai._clamp_lane(-5.63) > -3.0, "no gap means normal avoidance")
	_done()


func test_wider_gate_does_not_pull_the_car_against_the_approach_rail() -> void:
	var ai := _driver(51.0, 0.0, 3.92)
	ai._track = Track.new()
	ai._track.length = 1000.0
	ai.roadblock = Roadblock.new()
	_made.append_array([ai._track, ai.roadblock])
	ai.roadblock.progress = ai._last_s + 80.0
	for side: float in [-1.0, 1.0]:
		ai._car.forward_speed = 51.0
		ai._lane_limit = 3.92
		var gap := 4.78 * side
		ai.roadblock.gap_lateral = gap
		var aim := ai._clamp_lane(gap)
		check(is_equal_approx(aim * side, ai._lane_limit + ai.edge_margin - ai.kerb_margin), "leave room for the body on the narrow approach")
		ai._car.forward_speed = 15.0
		check(is_equal_approx(ai._clamp_lane(gap), side * ai._lane_limit), "avoid a premature sidestep at low speed")
		ai._car.forward_speed = 51.0
		ai._lane_limit = 5.8
		check(is_equal_approx(ai._clamp_lane(gap), gap), "take the full opening once the road widens")
	_done()


func test_do_not_turn_into_barrier_for_a_distant_oncoming_car() -> void:
	for side: int in [-1, 1]:
		var ai := _driver(28.0, side * 3.4, 6.0)
		ai._track = Track.new()
		ai._track.length = 1000.0
		ai.roadblock = Roadblock.new()
		_made.append_array([ai._track, ai.roadblock])
		ai.roadblock.progress = ai._last_s + 35.8
		var gap := side * 5.3
		ai.roadblock.gap_lateral = gap
		_near(ai, 145.3, side * 4.9, -16.1, true)
		check(is_equal_approx(ai._clamp_lane(gap), gap), "finish the merge when the opposing lane is clear past the exit")
		_near(ai, 95.0, side * 4.9, -16.1, true)
		check(absf(ai._clamp_lane(gap)) < 3.0, "a car reaching the exit still blocks the lane")
	_done()


func test_gate_approach_needs_body_clearance_on_both_sides() -> void:
	var ai := _driver(41.0, 0.95, 4.0)
	ai.roadblock = Roadblock.new()
	_made.append(ai.roadblock)
	ai.roadblock.gap_width = 4.0
	for side: float in [-1.0, 1.0]:
		ai.roadblock.gap_lateral = 2.53 * side
		ai._lane_cmd = ai.roadblock.gap_lateral
		ai._lat_me = 0.95 * side
		check(ai._gap_speed_cap(20.0) < 41.0, "brake for the remaining lateral move")
		check(ai._gap_speed_cap(120.0) > 41.0, "do not slow an early approach")
		check(ai._gap_speed_cap(2.0) == ai.obstacle_creep_ms, "keep rolling to steer")
		ai._lat_me = 2.2 * side
		check(is_inf(ai._gap_speed_cap(10.0)), "clear cars carry speed through the opening")
		ai._car.forward_speed = 58.0
		ai.roadblock.gap_lateral = 4.78 * side
		ai._lat_me = 3.4 * side
		check(ai._gap_speed_cap(39.0, -1.3 * side) < 58.0, "brake while drifting away from the opening")
		check(ai._gap_speed_cap(39.0, 1.3 * side) > 58.0, "do not penalise a car already moving into the gap")
		ai._car.forward_speed = 41.0
	_done()


func test_fast_approach_does_not_abandon_the_gap_in_the_last_seconds() -> void:
	var ai := _driver(54.0, -2.8, 4.3)
	ai._track = Track.new()
	ai._track.length = 1000.0
	ai.roadblock = Roadblock.new()
	_made.append_array([ai._track, ai.roadblock])
	ai.roadblock.progress = ai._last_s + 87.0
	ai.roadblock.gap_lateral = -3.5
	_near(ai, 200.5, -4.0, -16.1, true)
	check(is_equal_approx(ai._clamp_lane(-3.5), -3.5), "keep aiming through the gap at speed")
	ai._car.forward_speed = 33.9
	ai.roadblock.progress = ai._last_s + 39.1
	_near(ai, 125.1, -3.9, -16.1, true)
	check(is_equal_approx(ai._clamp_lane(-3.5), -3.5), "an entire car can clear the exit before opposing traffic arrives")
	_done()


func test_follow_the_rival_through_a_single_opening() -> void:
	var ai := _driver(34.0, -2.3, 4.5)
	ai._track = Track.new()
	ai._track.length = 1000.0
	ai.roadblock = Roadblock.new()
	_made.append_array([ai._track, ai.roadblock])
	ai.roadblock.progress = ai._last_s + 21.1
	ai.roadblock.gap_lateral = -3.5
	var rival := _near(ai, 17.5, -3.6, 20.0)
	check(is_equal_approx(ai._clamp_lane(-3.5), -3.5), "queue behind the leader in the gap instead of steering into boards")
	check(ai._traffic_cap(34.0) < 34.0 and ai._follow_brake > 0.0, "brake behind the slower car")
	rival.along = 6.6
	check(is_equal_approx(ai._clamp_lane(-3.5), -3.5), "a car fully ahead shares our lane through the opening")
	rival.along = ai.car_length * 0.5
	check(ai._clamp_lane(-3.5) > -2.0, "actual side overlap still needs separation")
	_done()


func test_closing_on_a_merging_leader_does_not_release_the_brake() -> void:
	var ai := _driver(53.0, -1.1, 4.5)
	ai._track = Track.new()
	ai._track.length = 1000.0
	ai.roadblock = Roadblock.new()
	_made.append_array([ai._track, ai.roadblock])
	ai.roadblock.progress = ai._last_s + 71.0
	ai.roadblock.gap_lateral = -3.5
	_near(ai, 22.5, -4.1, 42.5)
	ai._pass_ok = true
	ai._traffic_cap(53.0)
	check(ai._follow_brake > 0.0, "the slower car occupies the same upcoming opening")
	ai.roadblock = null
	ai._traffic_cap(53.0)
	check(ai._follow_brake == 0.0, "separate lanes remain available without a barrier")
	_done()


func test_fixed_obstacle_requires_actual_clearance() -> void:
	var ai := _driver(74.0, -2.5, 4.2)
	var tram := _near(ai, 45.0, 0.0, 0.0, true)
	ai._static_obstacles.append(tram.car)
	ai._lane_cmd = -4.2
	ai._traffic_cap(74.0)
	check(ai._follow_brake > 0.0, "a clear lane target cannot cancel braking before lateral clearance")
	tram.dl = 4.2
	check(is_inf(ai._traffic_cap(74.0)) and ai._follow_brake == 0.0, "clear of tram, release brake")
	_done()


func test_a_pass_still_brakes_for_a_fixed_obstacle_in_its_lane() -> void:
	var ai: AIDriver = _driver(40.0, 0.0, 4.0)
	var rival: AIDriver.NearCar = _near(ai, 10.0, 0.0, 20.0)  # the car being passed, in our lane: the pass answers it
	ai._pass_side = 1
	ai._pass_car = rival.car
	check(is_inf(ai._traffic_cap(40.0)), "a rival being passed does not slow us")
	_near(ai, 30.0, 0.0, 0.0, true)  # a stopped tram 30 m ahead in our lane
	var cap: float = ai._traffic_cap(40.0)
	check(cap <= ai.obstacle_creep_ms + 0.001 and ai._follow_brake >= 1.0, "the pass brakes for the obstacle (cap %.1f, brake %.2f)" % [cap, ai._follow_brake])
	_done()


func test_pass_waits_for_reachable_clearance_and_tracks_other_rivals() -> void:
	var ai := _driver(79.0, 0.0, 4.0)
	ai._track = preload("res://tests/helpers/test_track.gd").build()
	_made.append(ai._track)
	ai._last_s = 70.0
	var lead := _near(ai, 12.0, 1.1, 67.0)
	ai._update_shift(70.0, 79.0, 1.0 / 60.0)
	check(ai._pass_car == null, "the cars would touch before the lateral shift clears their bodies")
	check(ai._traffic_cap(79.0) < 79.0 and ai._follow_brake > 0.0, "brake while there is no pass")
	ai._clear_pass()
	lead.along = 29.0
	lead.ttc = (lead.along - ai.car_length) / 12.0
	ai._update_shift(70.0, 79.0, 1.0 / 60.0)
	check(ai._pass_car == lead.car, "a safe opening still starts a pass")
	var other := _near(ai, 9.0, 0.4, 65.0)
	check(ai._traffic_cap(79.0) < 79.0 and ai._follow_brake > 0.0, "another rival cuts in during the pass")
	other.dl = 3.5
	check(is_inf(ai._traffic_cap(79.0)) and ai._follow_brake == 0.0, "a clear adjacent lane keeps race pace")
	lead.along = 8.0
	lead.speed = 58.0
	lead.ttc = (lead.along - ai.car_length) / (79.0 - lead.speed)
	ai._traffic_cap(79.0)
	check(ai._pass_car == lead.car and ai._follow_brake > 0.0, "brake without steering back into the slowing lead")
	_done()


class TightBend extends Track:
	var turn: float = 0.0

	func get_curvature(offset: float) -> float:
		return turn if offset >= 12.0 and offset <= 16.0 else 0.0


func test_hairpin_keeps_the_inside_wheel_clear_and_yields_when_squeezed() -> void:
	for sign_side: float in [-1.0, 1.0]:
		var ai := _driver(8.0, 0.0, 5.0)
		var curve := TightBend.new()
		_made.append(curve)
		ai._track = curve
		ai._car.spec = CarSpec.new()
		ai._last_s = 0.0
		curve.turn = sign_side / 5.5
		var min_radius := ai._car.spec.wheelbase / tan(deg_to_rad(ai._car.spec.steer_angle_low_deg))
		var rival := _near(ai, 5.0, -sign_side, 7.0)
		var aim := ai._clamp_lane(sign_side * 4.0)
		check(5.5 - sign_side * aim - ai.car_width * 0.5 >= min_radius - 0.001, "inside path exceeds steering lock")
		check(ai._squeeze == rival and ai._traffic_cap(8.0) < rival.speed, "yield when the inside lane disappears")
		check(ai._lane_limits(24.0).is_equal_approx(Vector2(-5.0, 5.0)), "straight keeps the full lane")
	_done()
