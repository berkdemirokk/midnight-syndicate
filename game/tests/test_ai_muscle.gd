extends "res://tests/test_case.gd"
## Racing AI with a low-grip rear-drive car (Blackridge Outlaw): the car that spun solo at 70-100 km/h in the career bot's resets
## (docs/design/CAREER_PLAYTHROUGH.md, defect 1, second pass). One car, two laps of the test circuit: no recovery, it stays
## on the road, and the AI never sends a brake input at walking pace (the car would reverse).

const SPEC_PATH: String = "res://vehicles/specs/arden_bruiser.tres"
const TestTrack = preload("res://tests/helpers/test_track.gd")
const HZ: float = 60.0
const MAX_RACE_S: float = 200.0
const WALKING_MS: float = 1.0  ## AIDriver.REVERSE_GUARD_MS

var _laps: int = 0


func _on_lap(_car: ArcadeCar, _lap: int, _t: float) -> void:
	_laps += 1


func test_sledge_two_laps_without_recovery() -> void:
	var track: Track = TestTrack.build()
	add(track)
	var car := ArcadeCar.new()
	car.spec = load(SPEC_PATH) as CarSpec
	add(car)
	var d := AIDriver.new()
	d.name = "AIDriver"
	d.skill = 0.97
	d.noise_seed = 2
	car.add_child(d)
	var manager := RaceManager.new()
	manager.total_laps = 2
	add(manager)
	manager.lap_completed.connect(_on_lap)
	var cars: Array[ArcadeCar] = [car]
	manager.setup(track, cars, null, PackedStringArray(["Solo"]))
	manager.start_countdown()
	var max_lat: float = 0.0
	var brake_at_walking_pace: int = 0
	var ticks: int = 0
	while manager.state != RaceManager.State.FINISHED and ticks < roundi(MAX_RACE_S * HZ):
		await frames(1)
		ticks += 1
		if manager.state != RaceManager.State.RACING:
			continue
		max_lat = maxf(max_lat, absf(track.get_lateral_offset(car.global_position)))
		if car.forward_speed < WALKING_MS and car.input.brake > 0.0 and d.stuck_count == 0:
			brake_at_walking_pace += 1
	metric("sledge_max_abs_lateral_m", snappedf(max_lat, 0.01))
	metric("sledge_stuck_events", d.stuck_count)
	check(manager.state == RaceManager.State.FINISHED, "Sledge did not finish 2 laps in %.0f s" % MAX_RACE_S)
	check(d.stuck_count == 0, "Sledge was stuck %d times" % d.stuck_count)
	check(max_lat < track.width * 0.5, "Sledge left the track: max lateral %.2f m" % max_lat)
	check(brake_at_walking_pace == 0, "brake input at walking pace on %d ticks" % brake_at_walking_pace)
	var nodes: Array[Node] = [manager, car, track]
	await cleanup(nodes)


## A car that stands 5.5 m behind a stopped car in its lane: the follow cap asks for a little brake, and a brake input at
## walking pace is the reverse gear (ArcadeCar), so the old AI backed away. It must send no brake and stay put.
func test_no_brake_input_at_walking_pace_behind_a_stopped_car() -> void:
	var track: Track = TestTrack.build()
	add(track)
	var car := ArcadeCar.new()
	car.spec = load(SPEC_PATH) as CarSpec
	add(car)
	var d := AIDriver.new()
	d.name = "AIDriver"
	d.skill = 0.97
	car.add_child(d)
	d.setup(track)
	var blocker := ArcadeCar.new()
	blocker.spec = load(SPEC_PATH) as CarSpec
	add(blocker)
	var racers: Array[ArcadeCar] = [car, blocker]
	d.set_traffic(racers)
	var o: float = 100.0
	var t: Vector3 = track.get_tangent_at(o)
	var right: Vector3 = Vector3(-t.z, 0.0, t.x)
	car.reset_to(Transform3D(Basis(right, Vector3.UP, -t), track.get_point_at(o) + Vector3.UP * 0.47))
	var o2: float = o + 5.5
	var t2: Vector3 = track.get_tangent_at(o2)
	blocker.reset_to(Transform3D(Basis(Vector3(-t2.z, 0.0, t2.x), Vector3.UP, -t2), track.get_point_at(o2) + Vector3.UP * 0.47))
	blocker.freeze = true
	d.set_racing(true)
	var start: Vector3 = car.global_position
	var brake_ticks: int = 0
	var min_speed: float = 0.0
	for i: int in roundi(1.5 * HZ):  # shorter than stuck_time: the recovery reverse is not what is tested
		await frames(1)
		if car.forward_speed < WALKING_MS and car.input.brake > 0.0:
			brake_ticks += 1
		min_speed = minf(min_speed, car.forward_speed)
	var back_m: float = (start - car.global_position).dot(-t)
	metric("stopped_car_brake_ticks", brake_ticks)
	metric("stopped_car_min_forward_ms", snappedf(min_speed, 0.01))
	check(brake_ticks == 0, "brake input at walking pace on %d ticks behind a stopped car" % brake_ticks)
	check(min_speed > -1.0, "car backed away at %.2f m/s behind a stopped car" % min_speed)
	check(back_m < 1.0, "car rolled %.2f m backwards behind a stopped car" % back_m)
	var nodes: Array[Node] = [car, blocker, track]
	await cleanup(nodes)
