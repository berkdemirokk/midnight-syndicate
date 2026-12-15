extends "res://tests/test_case.gd"
## Remote cars over an internet-like link (game/net/net_race_glue.gd). A car drives a 80 m circle at 55 m/s and sends
## its state at SNAP_HZ; the link delays every packet (one-way delay plus jitter), loses some and drops late ones the
## way ENet's unreliable channel does. The glue's own sampling code then draws the car at 60 fps. Measured: how far the
## drawn car moves per frame against the 0.92 m it should. No sockets: the link is simulated, seeded, repeatable.

const SPEED_MS: float = 55.0
const RADIUS_M: float = 80.0
const RACE_S: float = 30.0
const FPS: float = 60.0
const JUMP_FACTOR: float = 2.0  ## a frame step above this many ideal steps is a visible jump
const FREEZE_FACTOR: float = 0.1  ## a frame step below this share of the ideal step is a visible freeze


func _true_xf(t: float) -> Transform3D:
	var a: float = SPEED_MS * t / RADIUS_M
	return Transform3D(Basis(Vector3.UP, -a), Vector3(sin(a) * RADIUS_M, 0.0, cos(a) * RADIUS_M))


## Arrival list [[arrival_s, seq, xf], ...] in arrival order for one race over the link.
func _arrivals(one_way_ms: float, jitter_ms: float, loss: float, seed_value: int, burst_every: int = 0) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var out: Array = []
	var newest: float = -1.0
	var step: float = 1.0 / NetConfig.SNAP_HZ
	for i: int in int(RACE_S * NetConfig.SNAP_HZ):
		var jitter: float = rng.randf() * jitter_ms
		var lost: bool = rng.randf() < loss
		if burst_every > 0 and (i % burst_every == burst_every - 1 or i % burst_every == burst_every - 2):
			lost = true  # two snapshots in a row gone: what a Wi-Fi hiccup does
		var arrival: float = float(i) * step + (one_way_ms * 2.0 + jitter) / 1000.0  # client to server to client
		if lost or arrival <= newest:
			continue
		newest = arrival
		out.append([arrival, i, _true_xf(float(i) * step)])
	return out


## Draws the car at 60 fps through NetRaceGlue and returns {"jumps", "freezes", "max_step_m", "frames"}.
func _draw(arrivals: Array) -> Dictionary:
	var buffer := NetRaceGlue.RemoteBuffer.new()
	var ideal: float = SPEED_MS / FPS
	var next: int = 0
	var prev: Vector3 = Vector3.ZERO
	var has_prev: bool = false
	var jumps: int = 0
	var freezes: int = 0
	var max_step: float = 0.0
	var frames_n: int = 0
	var first_arrival: float = float((arrivals[0] as Array)[0])
	var last_arrival: float = float((arrivals[arrivals.size() - 1] as Array)[0])
	for f: int in int((RACE_S + 1.0) * FPS):
		var now: float = float(f) / FPS
		while next < arrivals.size() and float((arrivals[next] as Array)[0]) <= now:
			buffer.push(float((arrivals[next] as Array)[0]), int((arrivals[next] as Array)[1]), (arrivals[next] as Array)[2])
			next += 1
		if buffer.is_empty():
			continue
		var pos: Vector3 = buffer.sample(now).origin
		# judged only while states are flowing: before the first and after the last one the car rightly stands
		if has_prev and now > first_arrival + 0.5 and now < last_arrival - 0.5:
			var step: float = pos.distance_to(prev)
			frames_n += 1
			max_step = maxf(max_step, step)
			if step > ideal * JUMP_FACTOR:
				jumps += 1
			elif step < ideal * FREEZE_FACTOR:
				freezes += 1
		prev = pos
		has_prev = true
	return {"jumps": jumps, "freezes": freezes, "max_step_m": snappedf(max_step, 0.01), "frames": frames_n}


func _run(label: String, one_way_ms: float, jitter_ms: float, loss: float, burst_every: int = 0) -> Dictionary:
	var out: Dictionary = _draw(_arrivals(one_way_ms, jitter_ms, loss, 20261129, burst_every))
	metric(label, out)
	return out


func test_clean_link_is_smooth() -> void:
	var r: Dictionary = _run("lan_1ms", 0.5, 0.0, 0.0)
	check(int(r["jumps"]) == 0 and int(r["freezes"]) == 0, "a clean link draws no jump and no freeze, got %s" % str(r))


func test_internet_link_draws_no_jumps() -> void:
	for row: Array in [["rtt80_loss2", 20.0, 10.0, 0.02], ["rtt150_loss2", 37.5, 20.0, 0.02], ["rtt150_jitter40_loss5", 37.5, 40.0, 0.05]]:
		var r: Dictionary = _run(str(row[0]), float(row[1]), float(row[2]), float(row[3]))
		check(int(r["jumps"]) == 0, "%s: %d frames jumped (largest step %.2f m, ideal %.2f m)" % [row[0], int(r["jumps"]), float(r["max_step_m"]), SPEED_MS / FPS])
		check(int(r["freezes"]) == 0, "%s: the car froze for %d frames" % [row[0], int(r["freezes"])])


func test_two_lost_snapshots_in_a_row_draw_no_jump() -> void:
	var r: Dictionary = _run("rtt150_burst2", 37.5, 10.0, 0.0, 40)
	check(int(r["jumps"]) == 0, "a two-snapshot gap every 2 s: %d frames jumped (largest step %.2f m)" % [int(r["jumps"]), float(r["max_step_m"])])
	check(int(r["freezes"]) == 0, "a two-snapshot gap every 2 s: the car froze for %d frames" % int(r["freezes"]))


func test_late_duplicate_and_restarted_snapshots() -> void:
	var buffer := NetRaceGlue.RemoteBuffer.new()
	for i: int in range(100, 110):
		buffer.push(float(i) * 0.05 + 0.08, i, _true_xf(float(i) * 0.05))
	var before: Vector3 = buffer.sample(109.0 * 0.05 + 0.08).origin
	buffer.push(109.0 * 0.05 + 0.09, 105, Transform3D(Basis.IDENTITY, Vector3(999.0, 0.0, 0.0)))  # late copy of an old state
	buffer.push(109.0 * 0.05 + 0.09, 109, Transform3D(Basis.IDENTITY, Vector3(999.0, 0.0, 0.0)))  # duplicate
	check(buffer.sample(109.0 * 0.05 + 0.08).origin.distance_to(before) < 0.001, "a late or duplicate snapshot does not move the car")
	# the sender started again (a rejoin): its sequence is far back, and the car must follow the new states
	var restart := Transform3D(Basis.IDENTITY, Vector3(5.0, 0.0, 5.0))
	buffer.push(6.0, 1, restart)
	check(buffer.sample(6.0 + NetConfig.INTERP_DELAY_S).origin.distance_to(restart.origin) < 0.001, "a restarted sender replaces the old states")


func test_a_car_that_stops_sending_stands_still() -> void:
	var buffer := NetRaceGlue.RemoteBuffer.new()
	for i: int in 10:
		buffer.push(float(i) * 0.05, i, _true_xf(float(i) * 0.05))
	var at_limit: Vector3 = buffer.sample(0.45 + NetConfig.INTERP_DELAY_S + NetConfig.EXTRAPOLATE_MAX_S).origin
	var later: Vector3 = buffer.sample(0.45 + NetConfig.INTERP_DELAY_S + NetConfig.EXTRAPOLATE_MAX_S + 5.0).origin
	check(at_limit.distance_to(later) < 0.001, "after the extrapolation limit the car stands still")
	check(at_limit.distance_to(_true_xf(0.45).origin) <= SPEED_MS * NetConfig.EXTRAPOLATE_MAX_S + 0.01, "it coasts no further than the limit allows")


func test_remote_wheels_follow_rendered_motion_and_reject_jumps() -> void:
	var car := ArcadeCar.new()
	car.spec = CarSpec.new()
	car.spec.wheel_radius_front = 0.3
	car.spec.wheel_radius_rear = 0.4
	var buffer := NetRaceGlue.RemoteBuffer.new()
	buffer.push(0.1, 2, Transform3D.IDENTITY, 0.5)
	buffer.push(0.11, 1, Transform3D.IDENTITY, -1.0)
	buffer.sample(0.1 + NetConfig.INTERP_DELAY_S)
	check(buffer.steer == 0.5, "late snapshots cannot steer the wheels")
	var travel := Vector3.FORWARD * 0.3
	NetRaceGlue.update_remote_wheels(car, travel, Vector3.FORWARD, buffer.steer, 0.02)
	check(is_equal_approx(car.speed_kmh, 54.0) and car.steer_angle_rad > 0.0, "forward motion and steering")
	check(is_equal_approx(car.wheel_spin_rad[0], 1.0) and is_equal_approx(car.wheel_spin_rad[3], 0.75), "per-axle rolling radii")
	NetRaceGlue.update_remote_wheels(car, travel * 100.0, Vector3.FORWARD, 0.0, 0.02)
	check(is_equal_approx(car.wheel_spin_rad[0], 1.0) and car.speed_kmh == 0.0, "reset cannot spin remote wheels")
	NetRaceGlue.update_remote_wheels(car, -travel, Vector3.FORWARD, 0.0, 0.02)
	check(is_zero_approx(sin(car.wheel_spin_rad[0])) and car.forward_speed < 0.0, "reverse unwinds the wheels")
	buffer.push(0.15, 3, Transform3D(Basis.IDENTITY, Vector3.FORWARD), NAN, false, 0.8, Vector3.FORWARD * 20.0)
	var middle := buffer.sample(0.125 + NetConfig.INTERP_DELAY_S)
	check(is_equal_approx(buffer.brake, 0.4) and is_equal_approx(buffer.velocity.z, -10.0), "brake lamps and chassis match the sampled pose")
	check(NetProtocol.brake_input(null) == 0.0 and NetProtocol.brake_input(NAN) == 0.0 and NetProtocol.brake_input("1") == 0.0, "missing or invalid brake never lights lamps")
	check(NetProtocol.brake_input(2.0) == 1.0 and NetProtocol.brake_input(-0.1) == 0.0, "remote brake stays within pedal range")
	check(is_equal_approx(middle.origin.z, -0.5) and is_equal_approx(buffer.steer, 0.25), "steering and chassis sample the same instant")
	buffer.sample(0.16 + NetConfig.INTERP_DELAY_S)
	check(buffer.steer == 0.0, "non-finite steering cannot reach the wheel basis")
	car.free()


func test_remote_reset_never_sweeps_the_street() -> void:
	for flagged in [true, false]:
		var buffer := NetRaceGlue.RemoteBuffer.new()
		var landing := Transform3D(Basis.IDENTITY, Vector3.RIGHT * (6.0 if flagged else 80.0))
		buffer.push(0.05, 1, Transform3D.IDENTITY)
		buffer.push(0.1, 2, landing, 0.0, flagged)
		check(buffer.sample(0.075 + NetConfig.INTERP_DELAY_S).origin.is_zero_approx(), "no sideways flight before respawn")
		check(buffer.sample(0.14 + NetConfig.INTERP_DELAY_S).origin.is_equal_approx(landing.origin), "no overshoot after respawn")
		buffer.push(0.15, 3, landing.translated(Vector3.FORWARD))
		check(is_equal_approx(buffer.sample(0.125 + NetConfig.INTERP_DELAY_S).origin.z, -0.5), "regular interpolation resumes immediately")
