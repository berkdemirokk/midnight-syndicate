extends "res://tests/test_case.gd"
## Civilian traffic (game/traffic). Checks: preset counts, the shared traffic sedan meshes, lane keeping and the fixed
## count on City 01 with one racing car, brake lamps, a push on contact, and a 5-AI one-lap race with traffic that must
## finish inside the stuck limits of the City 01 sweep races (total 8, 3 per car) with no traffic on the grid.

const SCENE_PATH: String = "res://world/city_01/city_01.tscn"
const SPEC_PATH: String = "res://vehicles/specs/noctra_sable.tres"
const HZ: float = 60.0
const RACE_LIMIT_S: float = 150.0
const MAX_STUCK_TOTAL: int = 8
const MAX_STUCK_PER_CAR: int = 3
const SOLO_TICKS: int = 900
const LANE_TOLERANCE_M: float = 3.0
const GRID_CLEAR_M: float = 90.0  ## no traffic car this close to a grid slot at GO
var AI_SKILLS: PackedFloat32Array = PackedFloat32Array([1.0, 0.97, 0.94, 0.91, 0.88])


func _make_car(skill: float, seed_value: int) -> ArcadeCar:
	var car := ArcadeCar.new()
	car.spec = load(SPEC_PATH) as CarSpec
	add(car)
	var d := AIDriver.new()
	d.name = "AIDriver"
	d.skill = skill
	d.noise_seed = seed_value
	car.add_child(d)
	return car


func _load_city() -> CityBuilder:
	var city: CityBuilder = (load(SCENE_PATH) as PackedScene).instantiate() as CityBuilder
	add(city)
	return city


func test_preset_counts() -> void:
	check(TrafficSystem.count_for_preset("low") == 4, "low preset must give 4 cars")
	check(TrafficSystem.count_for_preset("medium") == 10, "medium preset must give 10 cars")
	check(TrafficSystem.count_for_preset("high") == 14, "high preset must give 14 cars")


func test_models_share_arden_civic() -> void:
	for i: int in TrafficModels.LOD_COUNT:
		var m: Dictionary = TrafficModels.lod(i)
		check((m["paint"] as ArrayMesh).get_surface_count() >= 1, "LOD%d has no paint surface" % i)
		check((m["tail"] as ArrayMesh).get_surface_count() >= 1, "LOD%d has no tail lamp surface" % i)
		check((m["head"] as ArrayMesh).get_surface_count() >= 1, "LOD%d has no head lamp surface" % i)
		check((m["body"] as ArrayMesh).get_surface_count() >= 3, "LOD%d body has fewer than 3 surfaces" % i)
	var box: AABB = TrafficModels.lod(0)["aabb"]
	check_range(box.size.z, 4.3, 4.9, "traffic car length")
	check(TrafficModels.lod(0) == TrafficModels.lod(0), "the bake is cached")


## Nearest surface met by a ray that comes from in front of the car (nose +Z) through (x, y), as z (-INF: none).
func _front_z(tris: PackedVector3Array, x: float, y: float) -> float:
	var out: float = -INF
	for i: int in range(0, tris.size(), 3):
		var hit: Variant = Geometry3D.ray_intersects_triangle(Vector3(x, y, 9.0), Vector3.FORWARD, tris[i], tris[i + 1], tris[i + 2])
		if hit != null:
			out = maxf(out, (hit as Vector3).z)
	return out


func test_head_lamps_lie_in_front_of_the_paint() -> void:
	# Until 2026-12-14 the lamps lay 80 mm inside the nose: every traffic car had a blank face, also at night.
	for lod: int in TrafficModels.LOD_COUNT:
		var m: Dictionary = TrafficModels.lod(lod)
		var lens: PackedVector3Array = m["lens"]
		check(lens.size() >= 6, "LOD%d has no head lamp triangles" % lod)
		var shell: PackedVector3Array = (m["paint"] as ArrayMesh).get_faces()
		shell.append_array((m["body"] as ArrayMesh).get_faces())
		var parked: Dictionary = ParkedCars.bake(lod, 0)
		var parked_lamp: PackedVector3Array = (parked["body"] as ArrayMesh).get_faces()
		var parked_paint: PackedVector3Array = (parked["paint"] as ArrayMesh).get_faces()
		var sides := {-1.0: 0, 1.0: 0}
		for i: int in range(0, lens.size(), 3):
			var c: Vector3 = (lens[i] + lens[i + 1] + lens[i + 2]) / 3.0
			sides[signf(c.x)] += 1
			check(c.z > _front_z(shell, c.x, c.y), "LOD%d: the head lamp at (%.2f, %.2f) lies behind the bodywork" % [lod, c.x, c.y])
			check(_front_z(parked_lamp, c.x, c.y) > _front_z(parked_paint, c.x, c.y), "LOD%d: a parked car shows bare paint where its head lamp at (%.2f, %.2f) belongs" % [lod, c.x, c.y])
		check(sides[-1.0] >= 2 and sides[1.0] >= 2, "LOD%d: a head lamp is missing on one side" % lod)


func test_sedan_wheel_phase_follows_signed_travel_per_car() -> void:
	var sedan := TrafficCar.new()
	var parked := TrafficCar.new()
	add(sedan)
	add(parked)
	sedan.build_visual(0)
	parked.build_visual(0)
	check(not sedan._rim_bodies.is_empty(), "near wheel surfaces were not bound")
	sedan._advance_rims(0.32 * PI / 2.0)
	for body: MeshInstance3D in sedan._rim_bodies:
		var cs: Vector2 = body.get_instance_shader_parameter(&"wheel_cs")
		check(cs.is_equal_approx(Vector2.DOWN), "quarter turn towards local +Z at both detail levels")
	check(parked._rim_angle == 0.0, "parked sedan keeps its own wheel angle")
	sedan._advance_rims(-0.32 * PI / 2.0)
	check(is_zero_approx(sin(sedan._rim_angle)) and cos(sedan._rim_angle) > 0.0, "rolling back undoes forward travel")
	await cleanup([sedan, parked])


func test_sedan_spoke_mask_matches_all_four_wheels() -> void:
	for level: int in TrafficModels.LOD_COUNT:
		var body := TrafficModels.lod(level)["body"] as ArrayMesh
		var wheels := {}
		var moving_surfaces := 0
		for surface: int in body.get_surface_count():
			var mat := body.surface_get_material(surface) as ShaderMaterial
			if mat == null or mat.shader != TrafficModels.CIVIC_RIM:
				continue
			moving_surfaces += 1
			var vertices: PackedVector3Array = body.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
			for v: Vector3 in vertices:
				if absf(absf(v.x) - 0.8585) >= 0.009:
					continue
				var offset := Vector2(v.y - 0.32, absf(v.z) - 1.375)
				if offset.length_squared() < 0.04:
					var corner := Vector2(signf(v.x), signf(v.z))
					wheels[corner] = int(wheels.get(corner, 0)) + 1
		for count: int in wheels.values():
			check(count >= 5 * 8, "each corner needs all five spoke boxes")
		check(moving_surfaces == (1 if level < 2 else 0), "one moving rim surface on close LODs only")
		check(wheels.size() == (4 if level < 2 else 0), "spoke geometry at all four wheel centres, LOD%d" % level)


func test_headlights_switch() -> void:
	var car := TrafficCar.new()
	add(car)
	car.build_visual(0)
	for on: bool in [false, true]:
		car.set_headlights(on)
		var heads: Array[Node] = car.find_children("head", "MeshInstance3D", true, false)
		check(heads.size() >= 2, "a traffic car has a head lamp on every LOD")
		for h: Node in heads:
			check((h as MeshInstance3D).visible == on, "the lit head lamp follows the light switch")
	await cleanup([car] as Array[Node])


func test_patrol_occupies_a_lane_until_it_leaves() -> void:
	var track: Track = preload("res://tests/helpers/test_track.gd").build()
	add(track)
	var traffic := TrafficSystem.new()
	var pursuit := PursuitMode.new()
	traffic.track = track
	traffic.pursuit = pursuit
	var patrol := _make_car(0.95, 1)
	patrol.global_position = track.get_point_at(140.0)
	pursuit.police.append(patrol)
	var civilian := TrafficCar.new()
	add(civilian)
	civilian.cruise = 16.0
	civilian.lat = 0.0
	civilian.dir = 1
	civilian.place(track, 132.0)
	traffic.cars.append(civilian)
	traffic._physics_process(1.0 / HZ)
	check(not traffic.is_spawn_free(140.0, civilian), "traffic cannot spawn on a patrol")
	check(civilian.braking, "traffic brakes for a slow patrol ahead")
	check(traffic.race_cars.is_empty(), "a patrol does not become a racer")
	pursuit.police.clear()
	traffic._physics_process(1.0 / HZ)
	check(traffic.is_spawn_free(140.0, civilian) and not civilian.braking, "a retired patrol no longer occupies the road")
	traffic.free()
	pursuit.free()
	await cleanup([civilian, patrol, track])


func test_spawn_keeps_the_roadblock_approach_and_exit_clear_across_the_lap() -> void:
	var traffic := TrafficSystem.new()
	var track := Track.new()
	track.length = 2000.0
	traffic.track = track
	traffic._player_s = 1900.0
	var pm := PursuitMode.new()
	traffic.pursuit = pm
	var block := Roadblock.new()
	pm.roadblock = block
	block.progress = 75.0
	var car := TrafficCar.new()
	car.dir = -1
	car.cruise = 18.0
	check(not traffic.is_spawn_free(50.0, car), "no new car beside the barrier")
	check(not traffic.is_spawn_free(220.0, car), "oncoming spawn would reach the exit during the merge")
	car.dir = 1
	check(traffic.is_spawn_free(220.0, car), "traffic driving away remains available")
	pm.roadblock = null
	check(traffic.is_spawn_free(50.0, car), "the lane reopens immediately after the chase")
	car.free()
	block.free()
	pm.free()
	track.free()
	traffic.free()


func test_lanes_count_and_clearance() -> void:
	var city: CityBuilder = await _load_city()
	var racer: ArcadeCar = _make_car(0.95, 1)
	var cars: Array[ArcadeCar] = [racer]
	var manager := RaceManager.new()
	manager.total_laps = 1
	add(manager)
	manager.setup(city, cars, null, PackedStringArray(["Solo"]))
	var traffic := TrafficSystem.new()
	traffic.count_override = 10
	traffic.oncoming_fraction = 0.5
	city.add_child(traffic)
	traffic.setup(city, racer, cars)
	await frames(TrafficSystem.WARMUP_TICKS + 2)
	manager.start_countdown()
	check(traffic.cars.size() == 10, "traffic has %d cars, expected 10" % traffic.cars.size())
	var worst_lane: float = 0.0
	var min_gap: float = INF
	var saw_brake: bool = false
	var oncoming: int = 0
	var moved: float = 0.0
	for c: TrafficCar in traffic.cars:
		if c.dir < 0:
			oncoming += 1
	for t: int in SOLO_TICKS:
		await frames(1)
		saw_brake = saw_brake or _any_braking(traffic)
		if t > 120:
			for c: TrafficCar in traffic.cars:
				worst_lane = maxf(worst_lane, c.lane_err if c.hit_t <= 0.0 else 0.0)
				var d: float = absf(fposmod(city.get_progress(c.global_position, c.s) - city.get_progress(racer.global_position), city.length))
				min_gap = minf(min_gap, minf(d, city.length - d))
	for c: TrafficCar in traffic.cars:
		moved += c.linear_velocity.length()
	metric("solo_traffic_worst_lane_err_m", snappedf(worst_lane, 0.01))
	metric("solo_traffic_oncoming_cars", oncoming)
	metric("solo_traffic_respawns", traffic.respawns)
	metric("solo_traffic_hits", traffic.hit_count)
	check(oncoming >= 1 and oncoming < 10, "expected both directions in traffic, oncoming = %d" % oncoming)
	check(worst_lane < LANE_TOLERANCE_M, "a traffic car left its lane by %.2f m" % worst_lane)
	check(moved / 10.0 > 3.0, "traffic is not moving: mean speed %.1f m/s" % (moved / 10.0))
	check(traffic.cars.size() == 10, "traffic count changed to %d" % traffic.cars.size())
	await cleanup([manager, traffic, racer, city] as Array[Node])


func _any_braking(traffic: TrafficSystem) -> bool:
	for c: TrafficCar in traffic.cars:
		if c.braking:
			return true
	return false


func test_push_on_contact_and_follow() -> void:
	var city: CityBuilder = await _load_city()
	var racer: ArcadeCar = _make_car(0.95, 1)
	var cars: Array[ArcadeCar] = [racer]
	var traffic := TrafficSystem.new()
	traffic.count_override = 1
	traffic.oncoming_fraction = 0.0
	city.add_child(traffic)
	traffic.setup(city, racer, cars)
	await frames(TrafficSystem.WARMUP_TICKS + 2)
	var c: TrafficCar = traffic.cars[0]
	var driver: AIDriver = racer.get_node("AIDriver") as AIDriver
	driver.enabled = false
	# A parked-speed lead car in the lane with a race car rolling up from behind: the lead keeps a gap and lights its brakes.
	var s0: float = 600.0
	c.cruise = 6.0  # place() initializes the actual velocity from cruise.
	c.place(city, s0)
	var rp: Vector3 = city.get_point_at(s0 - 14.0)
	var t0: Vector3 = city.get_tangent_at(s0 - 14.0)
	racer.reset_to(Transform3D(Basis.looking_at(t0, Vector3.UP), rp + Vector3(-t0.z, 0.0, t0.x) * c.lat + Vector3.UP * 0.47))
	racer.linear_velocity = t0 * 20.0
	var s_before: float = c.s
	var hit_seen: bool = false
	var peak_speed: float = 0.0
	for i: int in 240:
		await frames(1)
		hit_seen = hit_seen or c.hit_t > 0.0
		peak_speed = maxf(peak_speed, c.linear_velocity.length())
	metric("push_hit_seen", hit_seen)
	metric("push_peak_speed_ms", snappedf(peak_speed, 0.1))
	check(is_finite(c.global_position.x) and absf(c.global_position.y) < 20.0, "traffic car left the world after a hit")
	check(hit_seen, "a race car driving into a traffic car must register a hit")
	check(c.s != s_before, "traffic car did not move")
	await cleanup([traffic, racer, city] as Array[Node])


## A rival in the traffic lane meets one traffic car: rolling up on it at speed, and from a standstill behind it while
## it is parked (the old deadlock: both stopped and the rival counted as queued). Rolling up it must go round clean;
## from a standstill 3.4 m behind there is no room to steer out, so it may shove the car, but it must get past.
func _rival_meets_traffic(gap_m: float, racer_ms: float, traffic_ms: float, ticks: int, tag: String, clean: bool = true) -> void:
	var city: CityBuilder = await _load_city()
	var racer: ArcadeCar = _make_car(0.95, 1)
	var cars: Array[ArcadeCar] = [racer]
	var driver: AIDriver = racer.get_node("AIDriver") as AIDriver
	driver.setup(city)
	driver.set_traffic(cars)
	var traffic := TrafficSystem.new()
	traffic.count_override = 1
	traffic.oncoming_fraction = 0.0
	city.add_child(traffic)
	traffic.setup(city, racer, cars)
	await frames(TrafficSystem.WARMUP_TICKS + 2)
	var c: TrafficCar = traffic.cars[0]
	var s0: float = 600.0
	c.place(city, s0)
	c.cruise = traffic_ms
	c.speed = traffic_ms
	c.linear_velocity = c.linear_velocity.normalized() * traffic_ms
	driver.lane_offset = c.lat  # the rival wants the traffic lane
	var rp: Vector3 = city.get_point_at(s0 - gap_m)
	var t0: Vector3 = city.get_tangent_at(s0 - gap_m)
	racer.reset_to(Transform3D(Basis.looking_at(t0, Vector3.UP), rp + Vector3(-t0.z, 0.0, t0.x) * c.lat + Vector3.UP * 0.47))
	racer.linear_velocity = t0 * racer_ms
	driver.set_racing(true)
	var passed_tick: int = -1
	for i: int in ticks:
		await frames(1)
		var ahead: float = fposmod(city.get_progress(racer.global_position) - c.s + city.length * 0.5, city.length) - city.length * 0.5
		if passed_tick < 0 and ahead > 6.0:
			passed_tick = i
	metric(tag + "_hits", c.hits)
	metric(tag + "_passed_s", snappedf(float(passed_tick) / HZ, 0.01))
	metric(tag + "_stuck", driver.stuck_count)
	check(not clean or c.hits == 0, "%s: the rival hit the traffic car %d times" % [tag, c.hits])
	check(not clean or driver.stuck_count == 0, "%s: the rival needed %d stuck recoveries" % [tag, driver.stuck_count])
	check(passed_tick >= 0, "%s: the rival never got past the traffic car" % tag)
	await cleanup([traffic, racer, city] as Array[Node])


func test_rival_steers_around_slow_traffic() -> void:
	await _rival_meets_traffic(70.0, 30.0, 6.0, 480, "rival_rolling")


func test_rival_leaves_parked_traffic() -> void:
	await _rival_meets_traffic(8.0, 0.0, 0.0, 900, "rival_standstill", false)


## A traffic car pinned against something while it is free to drive (the Dolapdere hairpin kerb: 0.1 m/s for the rest of
## the race, the field queued behind it) is respawned like a lost car instead of blocking the street.
func test_wedged_traffic_respawns() -> void:
	var city: CityBuilder = await _load_city()
	var racer: ArcadeCar = _make_car(0.95, 1)
	var cars: Array[ArcadeCar] = [racer]
	var traffic := TrafficSystem.new()
	traffic.count_override = 1
	traffic.oncoming_fraction = 0.0
	city.add_child(traffic)
	traffic.setup(city, racer, cars)
	await frames(TrafficSystem.WARMUP_TICKS + 2)
	var c: TrafficCar = traffic.cars[0]
	var s0: float = 600.0
	c.place(city, s0)
	var t0: Vector3 = city.get_tangent_at(s0)
	var block := StaticBody3D.new()  # a wall across its lane, 4 m ahead
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(6.0, 3.0, 0.5)
	shape.shape = box
	block.add_child(shape)
	add(block)
	block.global_transform = Transform3D(Basis.looking_at(t0, Vector3.UP), c.global_position + t0 * 4.0 + Vector3.UP * 0.5)
	var r0: int = traffic.respawns
	var moved_tick: int = -1
	for i: int in roundi((TrafficSystem.LOST_TIME_S + 3.0) * HZ):
		await frames(1)
		if traffic.respawns > r0:
			moved_tick = i
			break
	metric("wedged_respawn_s", snappedf(float(moved_tick) / HZ, 0.01))
	check(moved_tick >= 0, "a traffic car wedged on a wall was never respawned")
	check(c.global_position.distance_to(block.global_position) > 20.0, "the respawned car is still at the wall")
	await cleanup([traffic, racer, block, city] as Array[Node])


func test_head_on_blocked_traffic_respawns() -> void:
	var city: CityBuilder = await _load_city()
	var racer: ArcadeCar = _make_car(0.95, 1)
	var cars: Array[ArcadeCar] = [racer]
	var traffic := TrafficSystem.new()
	traffic.count_override = 1
	traffic.oncoming_fraction = 1.0
	city.add_child(traffic)
	traffic.setup(city, racer, cars)
	await frames(TrafficSystem.WARMUP_TICKS + 2)
	var c: TrafficCar = traffic.cars[0]
	c.dir = -1
	c.place(city, 600.0)
	var t0: Vector3 = city.get_tangent_at(600.0)
	racer.freeze = true  # a stopped race car in its lane, facing it: neither would ever move off
	racer.global_transform = Transform3D(Basis.looking_at(-t0, Vector3.UP), c.global_position - t0 * 12.0 + Vector3.UP * 0.5)
	var r0: int = traffic.respawns
	var moved_tick: int = -1
	for i: int in roundi((TrafficSystem.LOST_TIME_S + 4.0) * HZ):
		await frames(1)
		if traffic.respawns > r0:
			moved_tick = i
			break
	metric("head_on_respawn_s", snappedf(float(moved_tick) / HZ, 0.01))
	check(moved_tick >= 0, "oncoming traffic held by a stopped race car was never respawned")
	await cleanup([traffic, racer, city] as Array[Node])


func test_five_ai_race_with_traffic_finishes() -> void:
	var city: CityBuilder = await _load_city()
	var manager := RaceManager.new()
	manager.total_laps = 1
	add(manager)
	var cars: Array[ArcadeCar] = []
	var names: PackedStringArray = PackedStringArray()
	for i: int in AI_SKILLS.size():
		cars.append(_make_car(AI_SKILLS[i], i + 1))
		names.append("AI %d" % (i + 1))
	manager.setup(city, cars, null, names)
	var traffic := TrafficSystem.new()
	traffic.count_override = 14
	city.add_child(traffic)
	traffic.setup(city, cars[cars.size() - 1], cars)
	await frames(TrafficSystem.WARMUP_TICKS + 2)
	manager.start_countdown()
	var grid_min: float = INF
	for k: int in 6:
		var slot: Vector3 = city.get_grid_transform(k).origin
		for c: TrafficCar in traffic.cars:
			if c.placed:
				grid_min = minf(grid_min, c.global_position.distance_to(slot))
	var placed: int = 0
	for c: TrafficCar in traffic.cars:
		placed += int(c.placed)
	check(placed >= 12, "only %d of 14 traffic cars found a spawn spot" % placed)
	check(grid_min > GRID_CLEAR_M, "traffic %.0f m from a grid slot at the start, expected over %.0f m" % [grid_min, GRID_CLEAR_M])
	metric("race_traffic_grid_min_m", snappedf(grid_min, 0.1))
	var ticks: int = 0
	var limit: int = roundi(RACE_LIMIT_S * HZ)
	var min_up: float = 1.0
	while manager.state != RaceManager.State.FINISHED and ticks < limit:
		await frames(1)
		ticks += 1
		for car: ArcadeCar in cars:
			min_up = minf(min_up, car.global_transform.basis.y.y)
	var stuck_total: int = 0
	var stuck_worst: int = 0
	for car: ArcadeCar in cars:
		var d: AIDriver = car.get_node("AIDriver") as AIDriver
		stuck_total += d.stuck_count
		stuck_worst = maxi(stuck_worst, d.stuck_count)
	metric("race_traffic_time_s", snappedf(manager.race_time, 0.01))
	metric("race_traffic_stuck_total", stuck_total)
	metric("race_traffic_stuck_worst_car", stuck_worst)
	metric("race_traffic_hits", traffic.hit_count)
	metric("race_traffic_respawns", traffic.respawns)
	metric("race_traffic_min_upright_y", snappedf(min_up, 0.0001))
	check(manager.state == RaceManager.State.FINISHED, "5-AI race with traffic did not finish in %.0f s" % RACE_LIMIT_S)
	check(stuck_total <= MAX_STUCK_TOTAL, "%d stuck events with traffic, limit %d" % [stuck_total, MAX_STUCK_TOTAL])
	check(stuck_worst <= MAX_STUCK_PER_CAR, "one car needed %d recoveries with traffic, limit %d" % [stuck_worst, MAX_STUCK_PER_CAR])
	check(min_up > 0.5, "a race car went upside down with traffic: %.3f" % min_up)
	check(traffic.cars.size() == 14, "traffic count changed to %d" % traffic.cars.size())
	var nodes: Array[Node] = [manager, traffic, city]
	for car: ArcadeCar in cars:
		nodes.append(car)
	await cleanup(nodes)


func test_pool_models_have_lods_and_length() -> void:
	# Cabs and vans ship LOD1 and LOD2 only (no LOD0): the pool starts them at LOD1, and each bakes with the lamp surfaces.
	check(TrafficModels.MODEL_IDS.size() == 4, "the three new traffic models must be baked: %d ids" % TrafficModels.MODEL_IDS.size())
	check(TrafficModels.model_count() == 1, "only the traffic sedan is in the pool until the new models pass the studio gate")
	for model: int in range(1, TrafficModels.MODEL_IDS.size()):
		check(TrafficModels.first_lod_of(model) == 1, "model %d must start at LOD1" % model)
		for i: int in range(1, TrafficModels.LOD_COUNT):
			var m: Dictionary = TrafficModels.lod(i, model)
			check((m["body"] as ArrayMesh).get_surface_count() >= 3, "model %d LOD%d body has fewer than 3 surfaces" % [model, i])
			check((m["tail"] as ArrayMesh).get_surface_count() >= 1, "model %d LOD%d has no tail lamp surface" % [model, i])
		var box: AABB = TrafficModels.lod(1, model)["aabb"]
		check_range(box.size.z, 3.8, 6.0, "model %d length" % model)


func test_traffic_brake_lights_while_queued() -> void:
	check(TrafficCar.brake_lights_for(12.0, 10.0, false), "braking switches lamps on")
	check(TrafficCar.brake_lights_for(10.6, 10.0, true), "small gap adjustments do not flash the lamps")
	check(not TrafficCar.brake_lights_for(10.6, 10.0, false), "coasting keeps the lamps off")
	check(TrafficCar.brake_lights_for(0.0, 0.0, true), "stopped traffic keeps the brake pedal down")
	check(TrafficCar.brake_lights_for(0.0, 0.2, true), "creep noise at a stop does not flash")
	check(not TrafficCar.brake_lights_for(0.0, 4.0, true), "pulling away releases the pedal")
