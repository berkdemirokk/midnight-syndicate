extends "res://tests/test_case.gd"
## Wave 11 racing AI: per-driver personalities (ai/ai_driver.gd derive_personality), the corner-type trade,
## early defence cover, bounded lapses, and the production rival setup (race/race_scene.gd configure_rival).
## A full field race checks that the personalities do not cost contacts, stuck recoveries or uprightness.

const SPEC_PATH: String = "res://vehicles/specs/noctra_sable.tres"
const TestTrack = preload("res://tests/helpers/test_track.gd")
const HZ: float = 60.0
const MAX_RACE_S: float = 220.0
const START_H: float = 0.47
const TELEPORT_M: float = 5.0
const START_WINDOW_S: float = 8.0  ## the launch pile-up window: contacts counted after GO


func _make_car(skill: float, lane: float, seed_value: int) -> ArcadeCar:
	var car := ArcadeCar.new()
	car.spec = load(SPEC_PATH) as CarSpec
	add(car)
	var d := AIDriver.new()
	d.name = "AIDriver"
	d.skill = skill
	d.lane_offset = lane
	d.noise_seed = seed_value
	car.add_child(d)
	return car


func _place(track: Track, car: ArcadeCar, o: float, lat: float = 0.0) -> void:
	var c: Vector3 = track.get_point_at(o)
	var t: Vector3 = track.get_tangent_at(o)
	var right: Vector3 = Vector3(-t.z, 0.0, t.x)
	car.reset_to(Transform3D(Basis(right, Vector3.UP, -t), c + right * lat + Vector3.UP * START_H))


func _driver(car: ArcadeCar) -> AIDriver:
	return car.get_node("AIDriver") as AIDriver


func _wait_racing(manager: RaceManager) -> void:
	var ticks: int = 0
	while manager.state != RaceManager.State.RACING and ticks < roundi(6.0 * HZ):
		await frames(1)
		ticks += 1


# ----------------------------------------------------------------------------------------------------------------
# Traits
# ----------------------------------------------------------------------------------------------------------------

## Without the personality switch every trait is zero: the base driver is exactly the driver of yesterday.
func test_personality_defaults_off() -> void:
	var d := AIDriver.new()
	check(not d.personality, "personality must default OFF (base behaviour for scripted tests and the autopilot)")
	d.derive_personality()
	check(is_zero_approx(d._p_lane) and is_zero_approx(d._p_risk) and is_zero_approx(d._p_kind), "personality off: traits stay zero")
	check(is_equal_approx(d._brake_decel(), d.brake_plan_decel), "personality off: the brake plan is the base one")
	d.free()


## The same seed gives the same driver; different seeds give different ones; every trait is in its band.
func test_personality_is_seeded_and_bounded() -> void:
	var lanes: Array[float] = []
	var same: bool = true
	for seed_i: int in range(1, 9):
		var d := AIDriver.new()
		d.personality = true
		d.noise_seed = seed_i
		d.derive_personality()
		lanes.append(d._p_lane)
		check_range(d._p_lane, -1.0, 1.0, "lane taste of seed %d" % seed_i)
		check_range(d._p_risk, -1.0, 1.0, "risk of seed %d" % seed_i)
		check_range(d._p_aggr, -1.0, 1.0, "aggression of seed %d" % seed_i)
		check_range(d._p_def, 0.0, 1.0, "defence appetite of seed %d" % seed_i)
		check_range(d._p_nitro, -1.0, 1.0, "nitro of seed %d" % seed_i)
		check_range(d._p_mistake, 0.0, 1.0, "mistake rate of seed %d" % seed_i)
		check_range(d._p_kind, -1.0, 1.0, "corner kind of seed %d" % seed_i)
		check(d._lapse_wait > 0.0, "seed %d never schedules a lapse" % seed_i)
		var e := AIDriver.new()
		e.personality = true
		e.noise_seed = seed_i
		e.derive_personality()
		same = same and is_equal_approx(e._p_lane, d._p_lane) and is_equal_approx(e._p_kind, d._p_kind)
		e.free()
		d.free()
	check(same, "the same noise seed did not give the same traits")
	var distinct: int = 0
	for i: int in lanes.size():
		var unique: bool = true
		for j: int in i:
			if is_equal_approx(lanes[i], lanes[j]):
				unique = false
		if unique:
			distinct += 1
	check(distinct >= 5, "eight seeds gave only %d distinct lane tastes" % distinct)


## Trait knobs point the right way: an eager driver asks for nitro earlier, a brave one brakes later.
func test_personality_knobs_point_the_right_way() -> void:
	var d := AIDriver.new()
	d._p_nitro = 1.0
	var eager: float = d._nitro_gap()
	d._p_nitro = -1.0
	var patient: float = d._nitro_gap()
	check(eager < d.nitro_min_gap_ms and patient > d.nitro_min_gap_ms, "nitro trait: eager %.2f, patient %.2f, base %.2f" % [eager, patient, d.nitro_min_gap_ms])
	d._p_risk = 1.0
	var brave: float = d._brake_decel()
	d._p_risk = -1.0
	var cautious: float = d._brake_decel()
	check(brave > d.brake_plan_decel and cautious < d.brake_plan_decel, "risk trait: brave %.2f, cautious %.2f, base %.2f" % [brave, cautious, d.brake_plan_decel])
	d._p_risk = 0.0
	d._lapse_t = 1.0
	check(d._brake_decel() > d.brake_plan_decel, "a lapse does not brake later")
	d.free()


## Over a whole grid the traits average out (nobody is made slower on average), and mistakes are the only
## one-sided trait (they are bounded by design, see the lapse test).
func test_personality_is_not_a_slowdown():
	var lane_sum: float = 0.0
	var risk_sum: float = 0.0
	var kind_sum: float = 0.0
	var def_sum: float = 0.0
	var n: int = 40
	for seed_i: int in range(1, n + 1):
		var d := AIDriver.new()
		d.personality = true
		d.noise_seed = seed_i
		d.derive_personality()
		lane_sum += d._p_lane
		risk_sum += d._p_risk
		kind_sum += d._p_kind
		def_sum += d._p_def
		d.free()
	metric("personality_mean_lane", snappedf(lane_sum / float(n), 0.01))
	metric("personality_mean_risk", snappedf(risk_sum / float(n), 0.01))
	metric("personality_mean_kind", snappedf(kind_sum / float(n), 0.01))
	metric("personality_mean_defence", snappedf(def_sum / float(n), 0.01))
	check_range(risk_sum / float(n), -0.15, 0.15, "mean risk over 40 seeds (must not lean cautious)")
	check_range(lane_sum / float(n), -0.15, 0.15, "mean lane taste over 40 seeds")
	check_range(kind_sum / float(n), -0.15, 0.15, "mean corner kind over 40 seeds")
	check(def_sum / float(n) > 0.3, "defence appetite is added, not taken away")


## The corner-type trade is zero on a straight and swaps speed between a slow bend and a fast one.
func test_corner_trade_keeps_straights_and_swaps_bends() -> void:
	var track: Track = TestTrack.build()
	add(track)
	var slow_o: float = 0.0
	var fast_o: float = 0.0
	var slow_v: float = INF
	var fast_v: float = 0.0
	var straight_o: float = 0.0
	var straight_v: float = 0.0
	var o: float = 0.0
	while o < track.length:
		var k: float = absf(track.get_curvature(o))
		var v: float = track.get_target_speed(o)
		if k < 0.0005 and v > straight_v:
			straight_v = v
			straight_o = o
		if k > 0.002:
			if v < slow_v:
				slow_v = v
				slow_o = o
			if v > fast_v:
				fast_v = v
				fast_o = o
		o += 5.0
	check(fast_v > slow_v + 5.0, "test circuit has no slow bend / fast bend pair")
	var slow_car := AIDriver.new()
	slow_car.personality = true
	slow_car._p_kind = 1.0  ## quick in slow bends
	slow_car._track = track
	var fast_car := AIDriver.new()
	fast_car.personality = true
	fast_car._p_kind = -1.0  ## quick in fast bends
	fast_car._track = track
	var straight_diff: float = slow_car._car_corner_speed(straight_o) - fast_car._car_corner_speed(straight_o)
	var slow_diff: float = slow_car._car_corner_speed(slow_o) - fast_car._car_corner_speed(slow_o)
	var fast_diff: float = slow_car._car_corner_speed(fast_o) - fast_car._car_corner_speed(fast_o)
	metric("trade_straight_diff_ms", snappedf(straight_diff, 0.01))
	metric("trade_slow_corner_diff_ms", snappedf(slow_diff, 0.01))
	metric("trade_fast_corner_diff_ms", snappedf(fast_diff, 0.01))
	check(absf(straight_diff) < 0.001, "the trade moved the top speed on a straight by %.3f m/s" % straight_diff)
	check(slow_diff > 0.05, "the slow-corner car is not quicker in the slow bend (%.3f)" % slow_diff)
	check(fast_diff < -0.05, "the slow-corner car is not slower in the fast bend (%.3f)" % fast_diff)
	slow_car.free()
	fast_car.free()
	await cleanup([track])


## Lapses are short, rare and bounded: the brake plan never moves more than p_risk_max + p_lapse_risk.
func test_lapse_is_short_and_bounded() -> void:
	var d := AIDriver.new()
	d.personality = true
	d.noise_seed = 3
	d.derive_personality()
	d._p_mistake = 1.0
	d._lapse_wait = 0.0
	var lapse_ticks: int = 0
	var lapses: int = 0
	var worst_decel: float = 0.0
	var was_lapsing: bool = false
	for i: int in roundi(120.0 * HZ):
		d._tick_lapse(1.0 / HZ)
		var lapsing: bool = d._lapse_t > 0.0
		if lapsing:
			lapse_ticks += 1
			if not was_lapsing:
				lapses += 1
		was_lapsing = lapsing
		worst_decel = maxf(worst_decel, d._brake_decel())
	var share: float = float(lapse_ticks) / (120.0 * HZ)
	metric("lapse_share", snappedf(share, 0.001))
	metric("lapse_count_120s", lapses)
	metric("lapse_worst_decel", snappedf(worst_decel, 0.01))
	check(lapses > 0, "a mistake-prone driver never lapsed in 120 s")
	check(share < 0.2, "lapses took %.1f %% of the time" % (share * 100.0))
	check(worst_decel <= d.brake_plan_decel * 1.25 + 0.001, "a lapse planned a brake %.2f m/s^2 over the base plan" % (worst_decel - d.brake_plan_decel))
	var calm := AIDriver.new()
	calm.personality = true
	calm.noise_seed = 3
	calm.derive_personality()
	calm._p_mistake = 0.0
	for i: int in roundi(60.0 * HZ):
		calm._tick_lapse(1.0 / HZ)
	check(calm._lapse_t <= 0.0, "a flawless driver lapsed")
	d.free()
	calm.free()


# ----------------------------------------------------------------------------------------------------------------
# Defence
# ----------------------------------------------------------------------------------------------------------------

## A faster car behind in our lane is covered while it is still outside the alongside window (a move made
## then is not cancelled by the lane clamp), and the cover is released once it is alongside.
func test_defence_covers_early_and_releases() -> void:
	var track: Track = TestTrack.build()
	add(track)
	var defender: ArcadeCar = _make_car(0.8, 0.0, 4)
	var attacker: ArcadeCar = _make_car(1.0, 0.0, 5)
	var dd: AIDriver = _driver(defender)
	var ad: AIDriver = _driver(attacker)
	var traffic: Array[ArcadeCar] = [defender, attacker]
	dd.defence_shift = 1.5
	dd.defence_range_m = 25.0
	dd.setup(track)
	dd.set_traffic(traffic)
	ad.setup(track)
	ad.set_traffic(traffic)
	_place(track, defender, 60.0, 0.0)
	_place(track, attacker, 42.0, 1.0)
	attacker.linear_velocity = track.get_tangent_at(42.0) * 16.0
	dd.set_racing(true)
	ad.set_racing(true)
	ad.enabled = false
	var commanded: float = 0.0
	var moved: float = 0.0
	for i: int in roundi(1.5 * HZ):
		await frames(1)
		commanded = maxf(commanded, absf(dd.get_defence_shift()))
		moved = maxf(moved, absf(track.get_lateral_offset(defender.global_position)))
	metric("defence_cover_commanded_m", snappedf(commanded, 0.01))
	metric("defence_cover_moved_m", snappedf(moved, 0.01))
	check(commanded >= 0.3, "no cover commanded for an attacker 18 m behind (%.2f m)" % commanded)
	check(moved > 0.2, "the cover was clamped to nothing: the car moved %.2f m" % moved)
	# Alongside: the cover must be released instead of turning into a block.
	_place(track, attacker, track.get_progress(defender.global_position) + 5.0, 0.0)
	await frames(3)
	check(is_zero_approx(dd.get_defence_shift()), "the defence was still commanded with the attacker alongside")
	var nodes: Array[Node] = [defender, attacker, track]
	await cleanup(nodes)


# ----------------------------------------------------------------------------------------------------------------
# Production setup and a full field race
# ----------------------------------------------------------------------------------------------------------------

## The production rival setup gives every rival a personality, the cover move, launch room and real passes;
## two rivals of the same skill are not the same driver.
func test_production_rival_setup() -> void:
	var track: Track = TestTrack.build()
	add(track)
	var cars: Array[ArcadeCar] = []
	for i: int in 4:
		cars.append(_make_car(0.9, 0.0, i + 1))
	var manager := RaceManager.new()
	manager.total_laps = 1
	add(manager)
	manager.setup(track, cars, null, PackedStringArray(["A", "B", "C", "D"]))
	for car: ArcadeCar in cars:
		var d: AIDriver = _driver(car)
		RaceScene.configure_rival(d, 0.9)
		check(d.personality, "rival personality not enabled")
		check(d.defence_shift > 0.0, "rival defence not enabled")
		check(d.pass_held, "rival pass on a held car not enabled")
		check(is_equal_approx(d.overtake_shift, RaceScene.RIVAL_OVERTAKE_SHIFT), "rival pass shift not applied")
		check(is_equal_approx(d.start_gap_m, RaceScene.RIVAL_START_GAP_M), "launch room not applied")
		check(is_equal_approx(d.skill, 0.9 * RaceScene.RIVAL_DEFAULT_SKILL), "a rival without an event row takes the default share of its skill, got %.3f" % d.skill)
	var a: AIDriver = _driver(cars[0])
	var b: AIDriver = _driver(cars[1])
	check(not is_equal_approx(a._p_lane, b._p_lane) or not is_equal_approx(a._p_kind, b._p_kind), "two rivals got the same personality")
	var boss: AIDriver = _driver(cars[2])
	boss.rubber_band_max = 0.08
	RaceScene.configure_rival(boss, 0.9, true)
	check(is_equal_approx(boss.rubber_band_max, RaceScene.BOSS_RUBBER_BAND_MAX), "boss rubber band not applied")
	var nodes: Array[Node] = [manager, track]
	for car: ArcadeCar in cars:
		nodes.append(car)
	await cleanup(nodes)


## Six cars, two laps, each with the production personality setup: the race finishes, nobody is stuck or
## teleported, no car ends upside down or leaves the track, and the launch window is contact free.
func test_full_field_race_is_clean() -> void:
	var track: Track = TestTrack.build()
	add(track)
	var cars: Array[ArcadeCar] = []
	for i: int in 6:
		cars.append(_make_car(0.93 - 0.01 * float(i), 0.0, i + 1))
	var manager := RaceManager.new()
	manager.total_laps = 2
	add(manager)
	manager.setup(track, cars, null, PackedStringArray(["A", "B", "C", "D", "E", "F"]))
	for car: ArcadeCar in cars:
		RaceScene.configure_rival(_driver(car), _driver(car).skill)
	var contacts: Array[int] = [0]
	var start_contacts: Array[int] = [0]
	var racing_at: Array[float] = [-1.0]
	for car: ArcadeCar in cars:
		car.hit.connect(func(_impulse: float, _pos: Vector3) -> void:
			contacts[0] += 1
			if racing_at[0] >= 0.0 and manager.race_time < START_WINDOW_S:
				start_contacts[0] += 1)
	manager.race_started.connect(func() -> void: racing_at[0] = 0.0)
	manager.start_countdown()
	var min_up: Array[float] = [1.0, 1.0, 1.0, 1.0, 1.0, 1.0]
	var max_lat: float = 0.0
	var teleports: int = 0
	var last_pos: Array[Vector3] = []
	for car: ArcadeCar in cars:
		last_pos.append(car.global_position)
	var ticks: int = 0
	while manager.state != RaceManager.State.FINISHED and ticks < roundi(MAX_RACE_S * HZ):
		await frames(1)
		ticks += 1
		for i: int in cars.size():
			var car: ArcadeCar = cars[i]
			min_up[i] = minf(min_up[i], car.global_transform.basis.y.y)
			max_lat = maxf(max_lat, absf(track.get_lateral_offset(car.global_position)))
			if car.global_position.distance_to(last_pos[i]) > TELEPORT_M:
				teleports += 1
			last_pos[i] = car.global_position
	var stuck: int = 0
	for car: ArcadeCar in cars:
		stuck += _driver(car).stuck_count
	var resets: int = 0
	for car: ArcadeCar in cars:
		resets += _driver(car).reset_count
	var worst_up: float = 1.0
	for u: float in min_up:
		worst_up = minf(worst_up, u)
	metric("field_race_s", snappedf(manager.race_time, 0.01))
	metric("field_contacts", contacts[0])
	metric("field_start_contacts", start_contacts[0])
	metric("field_stuck", stuck)
	metric("field_teleports", teleports)
	metric("field_resets", resets)
	metric("field_min_up_y", snappedf(worst_up, 0.001))
	metric("field_max_abs_lateral_m", snappedf(max_lat, 0.01))
	check(manager.state == RaceManager.State.FINISHED, "the field race did not finish in %.0f s" % MAX_RACE_S)
	check(stuck == 0, "%d stuck recoveries in the field race" % stuck)
	check(teleports == 0, "%d teleports in the field race" % teleports)
	check(worst_up > 0.5, "a car went upside down (min up.y %.2f)" % worst_up)
	check(max_lat < track.width * 0.5, "a car left the track (max lateral %.2f m)" % max_lat)
	check(start_contacts[0] == 0, "%d contacts in the first %.0f s after GO" % [start_contacts[0], START_WINDOW_S])
	var nodes: Array[Node] = [manager, track]
	for car: ArcadeCar in cars:
		nodes.append(car)
	await cleanup(nodes)
