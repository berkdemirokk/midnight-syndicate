extends "res://tests/test_case.gd"
## AIDriver on a street too narrow for its own clearances: two-way ambient traffic on the 10 m stretch of the Bosphorus
## track (s = 890..1535 m), where pursuit_harbour_chase and pursuit_wharf_survive stalled. The lane target must stay a
## target (not the car's own drifting offset), the oncoming car keeps its clearance, a car nose to nose with traffic by
## the rail is sent to the side that has road, and no pass pulls out toward an oncoming car that is seconds away.
## See docs/art/review/final_production/pursuit/ROOT_CAUSE.md.

const SPEED_MS: float = 40.0  ## 144 km/h, the pace on that stretch
const TRAFFIC_MS: float = 12.0  ## a traffic car at mid cruise speed (TrafficSystem: 9 to 15 m/s)
const ONCOMING_LAT: float = -3.9  ## the two traffic lanes on the 10 m stretch (TrafficSystem: 1.5 m inside the road edges)
const SAME_WAY_LAT: float = 3.1
const EPS: float = 0.01


class NarrowTrack extends Track:
	## 14 m nominal, the road itself is 10 m: the real edges of the Bosphorus street on that stretch.
	func get_road_span(_offset: float) -> Vector2:
		return Vector2(-5.4, 4.6)


var _track: NarrowTrack = null
var _car: ArcadeCar = null


func _driver(v: float, lat: float) -> AIDriver:
	if _track == null:
		_track = NarrowTrack.new()
		_track.width = 14.0
		_car = ArcadeCar.new()
	_car.forward_speed = v
	var ai := AIDriver.new()
	ai._track = _track
	ai._car = _car
	ai._lane_limit = maxf(0.0, _track.width * 0.5 - ai.edge_margin)
	ai._last_s = 1000.0
	ai._lat_me = lat
	return ai


func _free_all(ais: Array[AIDriver]) -> void:
	for a: AIDriver in ais:
		a.free()
	_car.free()
	_track.free()
	_car = null
	_track = null


## The clearance a traffic car is given at this speed (the same sum as in AIDriver._clamp_lane).
func _need_o(ai: AIDriver, v: float) -> float:
	return ai.car_width + ai.side_clearance + ai.side_clearance_per_ms * v + ai.obstacle_side_extra


func test_traffic_on_both_sides_gets_a_target_not_the_current_offset() -> void:
	var outs: Array[float] = []
	var ais: Array[AIDriver] = []
	for lat: float in [-2.5, -1.0, 1.0]:
		var ai: AIDriver = _driver(SPEED_MS, lat)
		ais.append(ai)
		ai._note(null, true, 150.0, ONCOMING_LAT, -TRAFFIC_MS, SPEED_MS)  # 2.8 s away
		ai._note(null, true, 60.0, SAME_WAY_LAT, TRAFFIC_MS, SPEED_MS)  # 2.0 s away
		check(ai._near[0].ttc < ai.obstacle_look_s and ai._near[1].ttc < ai.obstacle_look_s, "test setup: both traffic cars are inside the look time")
		outs.append(ai._clamp_lane(0.0))
	metric("two_way_lane_targets_m", outs)
	check(is_equal_approx(outs[0], outs[1]) and is_equal_approx(outs[1], outs[2]),
		"the lane target follows the car's own offset (%s for offsets -2.5, -1.0, +1.0): a drift is never steered out" % str(outs))
	var need_o: float = _need_o(ais[0], SPEED_MS)
	for out: float in outs:
		check(out - ONCOMING_LAT >= need_o - EPS, "the oncoming car does not keep its clearance: target %.2f is %.2f m from it, %.2f asked" % [out, out - ONCOMING_LAT, need_o])
		check(SAME_WAY_LAT - out >= ais[0].car_width, "the target %.2f is inside the body of the car going our way" % out)
	_free_all(ais)


func test_two_of_a_kind_share_the_gap() -> void:
	var outs: Array[float] = []
	var ais: Array[AIDriver] = []
	for lat: float in [-1.5, 1.5]:
		var ai: AIDriver = _driver(SPEED_MS, lat)
		ais.append(ai)
		ai._note(null, true, 60.0, -2.0, TRAFFIC_MS, SPEED_MS)
		ai._note(null, true, 70.0, 2.5, TRAFFIC_MS, SPEED_MS)
		outs.append(ai._clamp_lane(0.0))
	check(is_equal_approx(outs[0], 0.25) and is_equal_approx(outs[1], 0.25), "two cars going our way with too little room between: the target is the middle of the gap (0.25), got %s" % str(outs))
	_free_all(ais)


func test_oncoming_traffic_outranks_a_rival_alongside() -> void:
	var ais: Array[AIDriver] = []
	for rival_along: float in [3.0, -3.0]:
		var ai: AIDriver = _driver(SPEED_MS, -1.0)
		ais.append(ai)
		ai._note(null, false, rival_along, 1.2, SPEED_MS, SPEED_MS)  # a rival 2.2 m to our right, level with us
		ai._note(null, true, 150.0, ONCOMING_LAT, -TRAFFIC_MS, SPEED_MS)
		var out: float = ai._clamp_lane(0.0)
		check(out - ONCOMING_LAT >= _need_o(ai, SPEED_MS) - EPS, "a rival on the right takes the oncoming car's clearance away: target %.2f (rival %s)" % [out, "ahead" if rival_along > 0.0 else "behind"])
		if rival_along > 0.0:
			check(ai._squeeze != null and not ai._squeeze.obstacle, "the rival ahead that leaves no room beside the oncoming car is not given the place (no squeeze: we do not drop back behind it)")
		else:
			check(ai._squeeze == null, "a rival behind us is yielded to")
	_free_all(ais)


func test_oncoming_closure_uses_the_body_instead_of_the_target_lane() -> void:
	var drivers: Array[AIDriver] = []
	for side: float in [-1.0, 1.0]:
		var ai := _driver(54.0, side * 2.5)
		drivers.append(ai)
		ai._note(null, true, 35.0, side * 3.9, -15.0, 54.0)
		ai._lane_cmd = -side * 0.4
		_car.linear_velocity = Vector3(0.0, 0.0, -54.0)
		check(ai._traffic_cap(54.0) < 54.0 and ai._follow_brake > 0.0, "brake before a head-on when still in its path")
		_car.linear_velocity.x = -side * 3.0
		check(is_inf(ai._traffic_cap(54.0)) and ai._follow_brake == 0.0, "keep pace if the body will clear before contact")
	_free_all(drivers)


func test_pass_commit_does_not_exempt_an_oncoming_car() -> void:
	var drivers: Array[AIDriver] = []
	var traffic := Node3D.new()
	for side: int in [-1, 1]:
		var ai := _driver(51.5, side * 2.0)
		drivers.append(ai)
		ai._pass_car = traffic
		ai._pass_side = -side
		ai._lane_cmd = -side * 0.3
		ai._note(traffic, true, 47.7, side * 3.8, -18.2, 51.5)
		_car.linear_velocity = Vector3(-side * 0.4, 0, -51.5)
		check(ai._traffic_cap(51.5) < 51.5 and ai._follow_brake > 0.0, "a planned pass cannot cancel head-on braking")
		check(ai._oncoming_ahead > 0.0 and ai._oncoming_ahead < 47.7, "steer before the meeting point")
		_car.linear_velocity.x = -side * 3.0
		ai._traffic_cap(51.5)
		check(is_inf(ai._oncoming_ahead), "release the short steering target after clearing the oncoming lane")
	traffic.free()
	_free_all(drivers)


func test_allow_for_outward_slide_before_oncoming_traffic() -> void:
	var drivers: Array[AIDriver] = []
	for side: float in [-1.0, 1.0]:
		var ai := _driver(56.0, side * 1.58)
		drivers.append(ai)
		ai._note(null, true, 46.0, side * 5.0, -16.4, 56.0)
		_car.linear_velocity = Vector3(0.0, 0.0, -56.0)
		var straight := ai._clamp_lane(side * 0.82)
		_car.linear_velocity = Vector3(side * 2.6, 0.0, -56.0)
		var away := ai._clamp_lane(side * 0.82)
		check((straight - away) * side > 1.0, "steer away before drifting across the oncoming lane")
		_car.linear_velocity = Vector3(-side * 2.6, 0.0, -56.0)
		check(is_equal_approx(ai._clamp_lane(side * 0.82), straight), "do not keep pushing a car already leaving danger")
	_free_all(drivers)


func test_traffic_nose_to_nose_by_the_rail_sends_us_to_the_road_side() -> void:
	var ai: AIDriver = _driver(3.0, -4.2)  # pushed against the left rail, the oncoming car's nose 4.7 m ahead (centres)
	ai._note(null, true, 4.7, ONCOMING_LAT, -3.0, 3.0)
	var out: float = ai._clamp_lane(0.0)
	metric("nose_to_nose_lane_target_m", snappedf(out, 0.01))
	check(out >= ONCOMING_LAT + ai.car_width, "nose to nose with an oncoming car by the left rail the lane target is %.2f: not clear of the car (%.2f) on the side that has road" % [out, ONCOMING_LAT])
	var ais: Array[AIDriver] = [ai]
	_free_all(ais)


func test_no_pass_toward_oncoming_traffic_seconds_away() -> void:
	var ai: AIDriver = _driver(SPEED_MS, 0.0)
	ai._note(null, true, 150.0, ONCOMING_LAT, -TRAFFIC_MS, SPEED_MS)  # beyond the 27 m window, 2.8 s away
	# _side_free skips the car being passed: any node that is not one of the noted cars (their car is null here) stands in for it
	check(not ai._side_free(-1, 0.0, _car), "the left side reads free with an oncoming car 2.8 s away in it")
	check(ai._side_free(1, 0.0, _car), "the right side is free: nothing is there")
	ai._near_n = 0
	ai._note(null, true, 400.0, ONCOMING_LAT, -TRAFFIC_MS, SPEED_MS)  # 7.6 s away: beyond obstacle_look_s
	check(ai._side_free(-1, 0.0, _car), "an oncoming car beyond the look time blocks the pass side")
	var ais: Array[AIDriver] = [ai]
	_free_all(ais)

