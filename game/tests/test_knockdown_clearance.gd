extends "res://tests/test_case.gd"
## Real Jolt contacts at 177 km/h. Sample the pass itself, not just the final AI speed.
const TestTrack = preload("res://tests/helpers/test_track.gd")
const HZ: int = 60


func _car(spec_id: String, x: float, z: float, kmh: float) -> ArcadeCar:
	var car := ArcadeCar.new()
	car.spec = load("res://vehicles/specs/%s.tres" % spec_id) as CarSpec
	add(car)
	car.reset_to(Transform3D(Basis.IDENTITY, Vector3(x, 0.47, z)))
	car.linear_velocity = Vector3.FORWARD * kmh / 3.6
	return car


func _run_pass(label: String, lane: float, offset: float, straight: bool) -> void:
	var track: Track = TestTrack.build()
	if straight:
		# The default lead-in has a small bend. Take the handles out for the mirrored lane checks.
		var line: Curve3D = (track.get_node("RacingLine") as Path3D).curve
		line.set_point_out(0, Vector3.FORWARD * 60.0)
		line.set_point_in(1, Vector3.BACK * 60.0)
	add(track)
	if straight:
		TrackGuard.build(track)
	var player: ArcadeCar = _car("kestrel_revenant", lane, -15.0, 177.0)
	var rival: ArcadeCar = _car("noctra_sable", lane + offset, -23.0, 125.0)
	var ai := AIDriver.new()
	ai.name = "AIDriver"
	rival.add_child(ai)
	ai.setup(track)
	ai.set_traffic([player, rival])
	ai.set_racing(true)
	var race := RaceManager.new()
	race.state = RaceManager.State.RACING
	var kd := Knockdown.new()
	add(kd)
	kd.setup(player, [rival], track, race)
	player.input.throttle = 1.0
	var contact_ticks: int = 0
	var blocked_ticks: int = 0
	var peak_heading: float = 0.0
	var min_speed: float = INF
	var cleared: int = -1
	var fired_at: int = -1
	var peak_deviation: float = 0.0
	for tick: int in 3 * HZ:
		await frames(1)
		if kd.fired == 0:
			continue
		if fired_at < 0:
			fired_at = tick
		var d: Vector3 = rival.global_position - player.global_position
		var angle: float = rad_to_deg((-rival.global_basis.z).angle_to(Vector3.FORWARD))
		var contact: bool = player.get_colliding_bodies().has(rival)
		if contact:
			contact_ticks += 1
		if angle > 50.0 and d.z <= 0.0 and d.z >= -6.0 and absf(d.x) < 3.0:
			blocked_ticks += 1
		if d.z > 4.8 and cleared == -1:
			cleared = tick - fired_at
		peak_heading = maxf(peak_heading, angle)
		min_speed = minf(min_speed, player.speed_kmh)
		if straight and tick - fired_at < HZ:
			peak_deviation = maxf(peak_deviation, absf(player.position.x - lane))
	print("PASSAGE %s fired=%d blocked=%d contact=%d clear=%d peak=%.1f min=%.1f ai=%.1f reset=%d" % [label, kd.fired, blocked_ticks, contact_ticks, cleared, peak_heading, min_speed, rival.speed_kmh, ai.reset_count])
	metric(label + "_blocked_ticks", blocked_ticks)
	metric(label + "_peak_heading_deg", peak_heading)
	check(peak_deviation < 2.0, label + ": car pulled out of lane after a straight hit")
	metric(label + "_contact_ticks", contact_ticks)
	metric(label + "_clear_ticks", cleared)
	metric(label + "_player_min_kmh", min_speed)
	check(min_speed > 120.0, label + ": a rear impact killed the player speed")
	check(kd.fired == 1, label + ": the cars must actually collide and trigger one knockdown")
	check(blocked_ticks <= 18, label + ": a sideways rival blocked the player over 300 ms")
	check(contact_ticks <= 36, label + ": more than 600 ms pushing one rival")
	check(cleared >= 0 and cleared <= 90, label + ": the pass was not complete in 1.5 s")
	check(ai.enabled and ai.reset_count == 0 and rival.speed_kmh > 30.0, label + ": the rival did not drive away cleanly")
	race.free()
	await cleanup([kd, rival, player, track])


func test_rear_hit_on_a_bend() -> void:
	await _run_pass("bend", 0.0, 0.0, false)


func test_rear_hit_between_guards() -> void:
	await _run_pass("centre", 0.0, 0.0, true)
	await _run_pass("left", 0.0, -0.35, true)
	await _run_pass("right", 0.0, 0.35, true)
	await _run_pass("kerb_l", -5.3, -0.2, true)
	await _run_pass("kerb_r", 5.3, 0.2, true)


func test_recovery_never_drops_a_rival_onto_the_player() -> void:
	var track: Track = TestTrack.build()
	add(track)
	var player: ArcadeCar = _car("kestrel_revenant", 0.0, -25.0, 0.0)
	var rival: ArcadeCar = _car("noctra_sable", 0.0, -20.0, 0.0)
	var ai := AIDriver.new()
	ai.name = "AIDriver"
	rival.add_child(ai)
	ai.setup(track)
	ai.set_traffic([player, rival])
	var race := RaceManager.new()
	var kd := Knockdown.new()
	add(kd)
	kd.setup(player, [rival], track, race)
	var start: Vector3 = rival.global_position
	kd._put_back(rival)
	check(start.is_equal_approx(rival.global_position), "recovery used an occupied lane")
	race.state = RaceManager.State.RACING
	race._finish_deadline = 1.5
	check(not kd.check_hit(rival, 12.0, 45.0, 160.0), "a finished driver earned another hit")
	race.free()
	await cleanup([kd, rival, player, track])
