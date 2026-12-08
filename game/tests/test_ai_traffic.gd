extends "res://tests/test_case.gd"
## Rival AI and ambient civilian traffic (AIDriver.set_ambient): a rival behind a slow TrafficCar on the start
## straight passes or follows it without contact, and reset spots are never picked on a traffic car.

const TestTrack = preload("res://tests/helpers/test_track.gd")
const SPEC_PATH: String = "res://vehicles/specs/noctra_sable.tres"
const HZ: float = 60.0
const START_H: float = 0.47
const RIVAL_O: float = 20.0  ## m along the line
const RIVAL_SPEED_MS: float = 12.0
const TRAFFIC_O: float = 90.0  ## 75 before the feel pass: the faster launch reached it 0.3 s sooner, mid lane shift
const TRAFFIC_SPEED_MS: float = 5.0
const TRAFFIC_LAT_M: float = 0.4  ## in the rival's path
const RUN_S: float = 6.0  ## the rival closes the gap in about 4 s and the straight is 200 m
const CONTACT_CENTRE_M: float = 4.4  ## centre gap in the same lane below which the bodies overlap


func _make_rival(track: Track) -> ArcadeCar:
	var car := ArcadeCar.new()
	car.spec = load(SPEC_PATH) as CarSpec
	add(car)
	var d := AIDriver.new()
	d.name = "AIDriver"
	d.skill = 0.9
	d.noise_seed = 3
	car.add_child(d)
	d.setup(track)
	return car


func _make_traffic(track: Track, o: float, lat: float, speed: float) -> TrafficCar:
	var t := TrafficCar.new()
	t.lat = lat
	t.cruise = speed
	add(t)
	t.place(track, o)
	return t


func _place_rival(track: Track, car: ArcadeCar) -> void:
	var c: Vector3 = track.get_point_at(RIVAL_O)
	var tg: Vector3 = track.get_tangent_at(RIVAL_O)
	var right: Vector3 = Vector3(-tg.z, 0.0, tg.x)
	car.reset_to(Transform3D(Basis(right, Vector3.UP, -tg), c + Vector3.UP * START_H))
	car.linear_velocity = tg * RIVAL_SPEED_MS


func test_rival_does_not_hit_slow_traffic_car() -> void:
	var track: Track = TestTrack.build()
	add(track)
	var rival: ArcadeCar = _make_rival(track)
	var driver: AIDriver = rival.get_node("AIDriver") as AIDriver
	var slow: TrafficCar = _make_traffic(track, TRAFFIC_O, TRAFFIC_LAT_M, TRAFFIC_SPEED_MS)
	var ambient: Array[TrafficCar] = [slow]
	var racers: Array[ArcadeCar] = [rival]
	driver.set_traffic(racers)
	driver.set_ambient(ambient)
	_place_rival(track, rival)
	driver.set_racing(true)
	var contact: bool = false
	var min_gap: float = INF
	var rival_s: float = 0.0
	for i: int in roundi(RUN_S * HZ):
		await frames(1)
		slow.drive(track, 1.0 / HZ, TRAFFIC_SPEED_MS, TRAFFIC_LAT_M)
		rival_s = track.get_progress(rival.global_position, rival_s)
		var dz: float = rival.global_position.distance_to(slow.global_position)
		min_gap = minf(min_gap, dz)
		if rival.get_colliding_bodies().has(slow):
			contact = true
	metric("traffic_pass_min_centre_gap_m", snappedf(min_gap, 0.01))
	metric("traffic_pass_rival_s", snappedf(rival_s, 0.1))
	check(not contact, "rival touched the slow traffic car")
	check(min_gap > CONTACT_CENTRE_M * 0.6, "rival came within %.2f m of the traffic car" % min_gap)
	check(rival_s > RIVAL_O + 20.0, "rival did not make progress behind the traffic car (s = %.1f)" % rival_s)
	var nodes: Array[Node] = [rival, slow, track]
	await cleanup(nodes)


func test_spot_free_counts_ambient_cars() -> void:
	var track: Track = TestTrack.build()
	add(track)
	var rival: ArcadeCar = _make_rival(track)
	var driver: AIDriver = rival.get_node("AIDriver") as AIDriver
	var parked: TrafficCar = _make_traffic(track, 120.0, 0.0, 0.0)
	var ambient: Array[TrafficCar] = [parked]
	var spot: Vector3 = track.get_point_at(120.0)
	check(driver._spot_free(spot), "spot reported blocked with no ambient list")
	driver.set_ambient(ambient)
	check(not driver._spot_free(spot), "spot next to a traffic car reported free")
	check(driver._spot_free(track.get_point_at(120.0 + driver.reset_clear_m * 3.0)), "spot far from the traffic car reported blocked")
	var nodes: Array[Node] = [rival, parked, track]
	await cleanup(nodes)
