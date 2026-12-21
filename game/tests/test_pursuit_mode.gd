extends "res://tests/test_case.gd"
## Police pursuit (race/pursuit/): opt-in gating, spawn caps per heat, spawn spot behind the player, despawn,
## roadblock layout and placement, bust and escape through PursuitState on a real race scene (dev circuit, player
## parked on the grid). Every test switches PursuitMode.ENABLED on and restores it.

const SCENE_PATH: String = "res://race/race_scene.tscn"
const MISSING_PATH: String = "res://does_not_exist/none.tscn"
const STEP_S: float = 1.0 / 60.0
const SPAWN_BEHIND_MIN_M: float = 35.0
const SPAWN_BEHIND_MAX_M: float = 60.0
const TEMP_SAVE: String = "user://test_pursuit_save.json"  ## the cash reward must not touch the real profile


func _cfg(pursuit: bool) -> RaceConfig:
	var c := RaceConfig.new()
	c.autopilot = false
	c.laps = 1
	c.opponent_count = 2
	c.pursuit = pursuit
	# The dev circuit and the dev car: no real asset needed, same as test_race_scene.
	c.track_scene = MISSING_PATH
	c.car_scene = MISSING_PATH
	return c


func _make_scene(cfg: RaceConfig) -> RaceScene:
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	var scene: RaceScene = packed.instantiate() as RaceScene
	scene.config = cfg
	add(scene)
	return scene


func _pursuit_of(scene: RaceScene) -> PursuitMode:
	return scene.find_child("PursuitMode", true, false) as PursuitMode


func _progress(scene: RaceScene, p: Vector3) -> float:
	return scene.track.get_progress(p)


func test_normal_race_has_no_police_node() -> void:
	var was: bool = PursuitMode.ENABLED
	PursuitMode.ENABLED = true
	var scene: RaceScene = _make_scene(_cfg(false))
	await frames(2)
	check(_pursuit_of(scene) == null, "pursuit false must not add a PursuitMode node")
	check(scene.cars.size() == 3, "normal race car count changed: %d" % scene.cars.size())
	check(not scene._car_files().has(PursuitMode.PATROL_SCENE), "no police prefetch in a normal race")
	await cleanup([scene])
	PursuitMode.ENABLED = was


func test_kill_switch_blocks_config_flag() -> void:
	var was: bool = PursuitMode.ENABLED
	PursuitMode.ENABLED = false
	var scene: RaceScene = _make_scene(_cfg(true))
	await frames(2)
	check(_pursuit_of(scene) == null, "ENABLED false must block a pursuit race")
	await cleanup([scene])
	PursuitMode.ENABLED = was


func test_pursuit_race_adds_one_node_with_player() -> void:
	var was: bool = PursuitMode.ENABLED
	PursuitMode.ENABLED = true
	var scene: RaceScene = _make_scene(_cfg(true))
	await frames(2)
	var pm: PursuitMode = _pursuit_of(scene)
	check(pm != null, "pursuit race must add a PursuitMode node")
	check(pm != null and pm.player == scene.player, "PursuitMode must follow the race player")
	check(scene.race.get_car_count() == scene.cars.size(), "police must not join the race car list")
	await cleanup([scene])
	PursuitMode.ENABLED = was


func test_max_police_per_heat() -> void:
	var expected: Array[int] = [1, 2, 2, 3, 3]
	for h: int in range(1, 6):
		check(PursuitMode.max_police_for_heat(h) == expected[h - 1], "heat %d cap %d" % [h, PursuitMode.max_police_for_heat(h)])
	check(PursuitMode.max_police_for_heat(0) == 0, "heat 0 must allow no police")


func test_spawn_counts_per_heat() -> void:
	var was: bool = PursuitMode.ENABLED
	PursuitMode.ENABLED = true
	var scene: RaceScene = _make_scene(_cfg(true))
	await frames(2)
	var pm: PursuitMode = _pursuit_of(scene)
	for h: int in range(1, 6):
		pm.state.heat = h
		pm.top_up()
		check(pm.police.size() == PursuitMode.max_police_for_heat(h), "heat %d: %d police, expected %d" % [h, pm.police.size(), PursuitMode.max_police_for_heat(h)])
	await cleanup([scene])
	PursuitMode.ENABLED = was


func test_first_patrol_enters_physics_only_at_spawn() -> void:
	var cfg := _cfg(true)
	cfg.pursuit_event = true
	var scene := _make_scene(cfg)
	await frames(2)
	var pm := _pursuit_of(scene)
	var files := scene._car_files()
	for asset: String in [Roadblock.KIT_BARRIER % 1, Roadblock.KIT_BARRIER % 2, PursuitMode.INTERCEPTOR_SCENE, PursuitMode.SUV_SCENE]:
		check(files.has(asset), "include pursuit asset " + asset)
	pm.prepare_patrols()
	var car := pm._prepared[PursuitMode.PATROL_SCENE]
	pm.prepare_patrols()
	await frames(2)
	check(car != null and car == pm._prepared[PursuitMode.PATROL_SCENE] and pm.police.is_empty(), "stage one patrol outside the chase")
	if car != null:
		check(not car.visible and not car.can_process() and not PhysicsServer3D.body_get_space(car.get_rid()).is_valid(), "no patrol physics on grid")
		check(car.get_node_or_null("Siren") == null, "no early siren")
		pm.start()
		check(pm.spawn_police(), "first chase spawn")
		check(pm.police.has(car) and not pm._prepared.has(PursuitMode.PATROL_SCENE), "reuse the prepared patrol once")
		check(car.visible and car.can_process() and PhysicsServer3D.body_get_space(car.get_rid()).is_valid(), "restore full patrol physics")
		check(car.global_position.distance_to(scene.player.global_position) >= PursuitMode.SPAWN_CLEAR_M, "respect clearance at activation")
	var interceptor := pm._prepared[PursuitMode.INTERCEPTOR_SCENE]
	var suv := pm._prepared[PursuitMode.SUV_SCENE]
	pm.state.heat = PursuitMode.INTERCEPTOR_HEAT
	check(pm.spawn_police() and pm.police.has(interceptor), "reuse the interceptor when heat rises")
	await cleanup([scene])
	check(not is_instance_valid(car) and not is_instance_valid(interceptor) and not is_instance_valid(suv), "active and unused cars expire with the race")


func test_police_spawn_behind_player() -> void:
	var was: bool = PursuitMode.ENABLED
	PursuitMode.ENABLED = true
	var scene: RaceScene = _make_scene(_cfg(true))
	await frames(2)
	var pm: PursuitMode = _pursuit_of(scene)
	pm.state.heat = 3
	pm.top_up()
	check(pm.police.size() == 2, "heat 3 should have 2 police, got %d" % pm.police.size())
	metric("last_spawn_hidden_from_camera", 1.0 if pm.last_spawn_hidden else 0.0)  # best effort, not a pass/fail check
	var s_player: float = _progress(scene, scene.player.global_position)
	for c: ArcadeCar in pm.police:
		var behind: float = -scene.track.get_progress(c.global_position) + s_player
		var d: float = fposmod(behind + scene.track.length * 0.5, scene.track.length) - scene.track.length * 0.5
		check(d >= SPAWN_BEHIND_MIN_M and d <= SPAWN_BEHIND_MAX_M, "police spawned %.1f m behind, expected %.0f..%.0f" % [d, SPAWN_BEHIND_MIN_M, SPAWN_BEHIND_MAX_M])
	await cleanup([scene])
	PursuitMode.ENABLED = was


func test_patrol_spawn_keeps_the_approaching_lane_clear() -> void:
	var pm := PursuitMode.new()
	add(pm)
	var racer := ArcadeCar.new()
	pm.add_child(racer)
	pm._cars.append(racer)
	racer.linear_velocity = Vector3.FORWARD * (149.0 / 3.6)
	var ahead := Vector3(0.3, 0.0, -7.8)
	check(not pm._spot_free(ahead), "an arriving racer would hit the new patrol before it could steer")
	check(pm._spot_free(ahead + Vector3.RIGHT * 3.0), "the next lane is available")
	check(pm._spot_free(-ahead), "a departing racer leaves the spawn free")
	var traffic := TrafficCar.new()
	pm.add_child(traffic)
	pm.ambient_traffic.append(traffic)
	traffic.global_position = -ahead
	check(pm._spot_free(-ahead), "ignore unplaced traffic")
	traffic.placed = true
	check(not pm._spot_free(-ahead), "keep patrols off occupied traffic lanes")
	await cleanup([pm])


func test_despawn_far_behind() -> void:
	var was: bool = PursuitMode.ENABLED
	PursuitMode.ENABLED = true
	var cfg := _cfg(true)
	cfg.autopilot = true
	var scene: RaceScene = _make_scene(cfg)
	await frames(2)
	var pm: PursuitMode = _pursuit_of(scene)
	pm.start()
	pm.state.heat = 5
	pm.top_up()
	check(pm.police.size() == 3, "heat 5 should spawn 3 police, got %d" % pm.police.size())
	var far: ArcadeCar = pm.police[0]
	var rival: ArcadeCar = scene.cars[0] if scene.cars[0] != scene.player else scene.cars[1]
	var driver := rival.get_node(RaceScene.AI_NAME) as AIDriver
	var other := pm.police[1].get_node(PursuitMode.DRIVER_NAME) as PoliceDriver
	check(driver._traffic.has(far) and other._traffic.has(far), "racers and patrols must see a slow police car ahead")
	check(scene.player_ai._traffic.has(far), "autopilot also sees the patrol before merging")
	check(not driver._spot_free(far.global_position), "a recovery may not land on a police car")
	check(scene.cars.size() == 3 and not scene.cars.has(far), "patrols never enter the race standings")
	var s_player: float = scene.track.get_progress(scene.player.global_position)
	var p: Vector3 = scene.track.get_point_at(s_player - PursuitMode.DESPAWN_M - 50.0)
	far.global_position = p + Vector3(0.0, PursuitMode.SPAWN_HEIGHT_M, 0.0)
	var before: int = pm.police.size()
	pm._spawn_t = INF  # no replacement spawn in this step
	pm.step(STEP_S)
	check(pm.police.size() == before - 1, "police 300 m back should be removed: %d -> %d" % [before, pm.police.size()])
	check(not pm.police.has(far), "the far police car is still listed")
	check(not driver._traffic.has(far) and not other._traffic.has(far), "forget removed patrols before the next steering tick")
	check(not scene.player_ai._traffic.has(far), "autopilot forgets the retired car")
	await cleanup([scene])
	PursuitMode.ENABLED = was


func test_parked_patrols_fit_their_barrier_row() -> void:
	for width: float in [7.0, 8.0, 9.0, 10.0, 12.0, 14.0, 16.0, 20.0]:
		for easy: bool in [false, true]:
			for mirror: bool in [false, true]:
				var row := Roadblock.layout(width, mirror, easy)
				if row.is_empty():
					check(easy and width < 9.0, "only skip streets too narrow for two boards and the gap")
					continue
				var spots := PackedVector3Array()
				for offset in row:
					spots.append(Vector3.RIGHT * offset)
				var cars := Roadblock._patrol_spots(spots, Vector3.FORWARD)
				var edge := absf(row[0]) + 1.0
				var gap_start := row[-1] * (-1.0 if mirror else 1.0) + 1.0
				check(width * 0.5 - gap_start >= (5.0 if easy else 3.0), "open lane width")
				check(cars.size() == (1 if row.size() == 2 else 2), "patrol count")
				var last := -edge
				for car in cars:
					var half := absf(car.basis.x.x) * 0.95 + absf(car.basis.z.x) * 2.4
					var center := car.origin.x * (-1.0 if mirror else 1.0)
					check(center - half >= last and center + half <= gap_start, "patrol crosses a car, kerb or open lane at %.1f m" % width)
					last = center + half


func test_roadblock_layout_leaves_a_lane_open() -> void:
	check(Roadblock.layout(5.0).is_empty(), "a 5 m road must not get a roadblock")
	for w: float in [14.0, 10.0, 8.0]:
		var offs: PackedFloat32Array = Roadblock.layout(w)
		check(offs.size() >= Roadblock.MIN_BARRIERS and offs.size() <= Roadblock.MAX_BARRIERS, "width %.0f: %d barriers" % [w, offs.size()])
		if offs.is_empty():
			continue
		var right_edge: float = offs[offs.size() - 1] + Roadblock.BARRIER_WIDTH_M * 0.5
		check(w * 0.5 - right_edge >= Roadblock.OPEN_LANE_M, "width %.0f: open lane %.2f m" % [w, w * 0.5 - right_edge])
		check(offs[0] - Roadblock.BARRIER_WIDTH_M * 0.5 >= -w * 0.5, "width %.0f: barrier past the left kerb" % w)
	metric("roadblock_layout_14m", Array(Roadblock.layout(14.0)))


## City 01: the racing line is not the road centre, so barriers must follow the kerb lines of the centreline file.
func test_roadblock_on_city_road() -> void:
	var city: CityBuilder = (load("res://world/city_01/city_01.tscn") as PackedScene).instantiate() as CityBuilder
	city.parked_car_count = 0
	add(city)
	await frames(2)
	var placed: int = 0
	var worst: float = INF
	for k: int in 20:
		var s: float = city.length * float(k) / 20.0
		var rb: Roadblock = Roadblock.build(city, s, PackedVector3Array())
		if rb == null:
			continue
		placed += 1
		var hint: int = roundi(fposmod(s, city.length) / city._c_spacing)
		var t: Vector3 = city.get_tangent_at(s)
		var right: Vector3 = Vector3(-t.z, 0.0, t.x)
		var last: Vector3 = Vector3.ZERO
		for b: Node in rb.get_children():
			var bp: Vector3 = (b as Node3D).transform.origin
			last = bp
			# _corridor_margin is kerb line + CORRIDOR_MARGIN_M minus |lateral|: the barrier edge must be inside the kerb.
			worst = minf(worst, city._corridor_margin(Vector2(bp.x, bp.z), hint) - CityBuilder.CORRIDOR_MARGIN_M - Roadblock.BARRIER_WIDTH_M * 0.5)
		var lane: Vector3 = last + right * (Roadblock.BARRIER_WIDTH_M * 0.5 + Roadblock.OPEN_LANE_M)
		check(city._corridor_margin(Vector2(lane.x, lane.z), hint) - CityBuilder.CORRIDOR_MARGIN_M >= -0.05, "s %.0f: open lane right of the barriers leaves the road" % s)
		rb.free()
	check(placed >= 10, "roadblocks placed at only %d of 20 city spots" % placed)
	check(worst >= -0.05, "a barrier edge is %.2f m past the kerb" % -worst)
	metric("city_barrier_worst_kerb_margin_m", worst)
	await cleanup([city])


func test_rivals_line_up_for_the_gap_then_resume_their_own_line() -> void:
	var was: bool = PursuitMode.ENABLED
	PursuitMode.ENABLED = true
	var cfg: RaceConfig = _cfg(true)
	cfg.autopilot = true
	var scene: RaceScene = _make_scene(cfg)
	await frames(2)
	var pm: PursuitMode = _pursuit_of(scene)
	pm.start()
	pm._player_s = scene.track.length - 135.0
	check(pm.try_roadblock(), "place a roadblock past the lap seam")
	var block: Roadblock = pm.roadblock
	var rivals: Array[AIDriver] = []
	if block != null:
		for car: ArcadeCar in scene.cars:
			var ai: AIDriver = car.get_node_or_null(RaceScene.AI_NAME) as AIDriver
			if car == scene.player:
				check(ai != null and ai.roadblock == null, "do not change the player or its autopilot")
				continue
			check(ai != null and ai.roadblock == block, "rival missing the active roadblock")
			if ai == null or ai.roadblock == null:
				continue
			rivals.append(ai)
			var gap: float = block.gap_lateral
			var approach: float = fposmod(block.progress - 95.0, scene.track.length)
			check(is_equal_approx(ai._roadblock_lane(-gap, approach), gap), "aim through the gap across the lap seam")
			check(is_equal_approx(ai._roadblock_lane(-gap, block.progress + 4.0), gap), "stay clear of parked cars until the rear passes")
			check(is_equal_approx(ai._roadblock_lane(-gap, block.progress + 12.0), -gap), "a rival already past the obstacle must leave its lane choice free")
			check(is_equal_approx(ai._roadblock_lane(-gap, block.progress - 230.0), -gap), "keep normal line on a remote part of the track")
		check(rivals.size() == 2, "both rivals must see the open lane")
		pm._clear_roadblock()
		for ai: AIDriver in rivals:
			check(ai.roadblock == null, "discard the waypoint when the obstacle leaves the track")
	await cleanup([scene])
	PursuitMode.ENABLED = was


func test_patrols_follow_the_gap_instead_of_boxing_into_concrete() -> void:
	var cfg := _cfg(true)
	cfg.pursuit_event = true
	var scene := _make_scene(cfg)
	await frames(2)
	var pm := _pursuit_of(scene)
	pm.start()
	pm.state.heat = 4
	check(pm.spawn_police(), "patrol before placement")
	check(pm.try_roadblock(), "place roadblock")
	check(pm.spawn_police(), "patrol after placement")
	var block := pm.roadblock
	if block != null:
		for car: ArcadeCar in pm.police:
			var driver := car.get_node(PursuitMode.DRIVER_NAME) as PoliceDriver
			check(driver.roadblock == block, "both patrols must see their own barrier")
			var s := block.progress - 16.0
			driver.player_s = s + 5.0
			driver.box_side = 1
			driver._lat_me = -block.gap_lateral
			car.forward_speed = 44.0
			driver._drive(scene.track.get_point_at(s), s, car.forward_speed, block.gap_lateral)
			check(car.input.brake > 0.0 and is_zero_approx(car.input.throttle), "the box order cannot override braking at an obstructed gap")
		pm._clear_roadblock()
		for car: ArcadeCar in pm.police:
			check((car.get_node(PursuitMode.DRIVER_NAME) as PoliceDriver).roadblock == null, "resume pursuit once the boards leave")
	await cleanup([scene])


func test_boxing_preserves_emergency_braking_for_traffic() -> void:
	var cfg := _cfg(true)
	cfg.pursuit_event = true
	var scene := _make_scene(cfg)
	await frames(2)
	var pm := _pursuit_of(scene)
	pm.start()
	pm.state.heat = 4
	check(pm.spawn_police(), "spawn boxing patrol")
	var car := pm.police[0]
	var driver := car.get_node(PursuitMode.DRIVER_NAME) as PoliceDriver
	var s := scene.track.get_progress(car.global_position)
	driver.player_s = s + 30.0
	driver.box_side = 1
	driver._lat_me = 0.0
	car.forward_speed = 44.0
	driver._drive(car.global_position, s, 44.0, 0.0)
	check(car.input.throttle == 1.0, "keep closing on a clear road")
	var traffic := TrafficCar.new()
	scene.add_child(traffic)
	driver._note(traffic, true, 8.0, 0.0, 8.0, 44.0)
	driver._drive(car.global_position, s, 44.0, 0.0)
	check(car.input.brake > 0.0 and is_zero_approx(car.input.throttle), "do not accelerate through slower traffic to catch the player")
	await cleanup([scene])


func test_roadblock_guidance_tracks_the_open_lane_and_clears_at_the_line() -> void:
	var was: bool = PursuitMode.ENABLED
	PursuitMode.ENABLED = true
	var scene: RaceScene = _make_scene(_cfg(true))
	await frames(2)
	var pm: PursuitMode = _pursuit_of(scene)
	pm.start()
	pm.state.heat = 3
	var span: Vector2 = scene.track.get_road_span(10.0)
	for mirror: bool in [false, true]:
		var rb: Roadblock = Roadblock.build(scene.track, 10.0, PackedVector3Array(), mirror)
		check(rb != null, "dev circuit must allow a roadblock in either direction")
		if rb == null:
			continue
		pm.add_child(rb)
		pm.roadblock = rb
		var last: Node3D = rb.get_child(-1) as Node3D
		var lat: float = (last.position - scene.track.get_point_at(10.0)).dot(last.transform.basis.x)
		var edge: float = lat + (-0.5 if mirror else 0.5) * Roadblock.BARRIER_WIDTH_M
		var kerb: float = span.x if mirror else span.y
		check(rb.gap_on_left == mirror and is_equal_approx(rb.gap_lateral, (edge + kerb) * 0.5), "guide to the centre of the usable lane")
		var key: String = "pursuit.gap.left" if mirror else "pursuit.gap.right"
		pm._player_s = scene.track.length - 20.0
		pm._update_hud()
		check(pm._hud._hint.visible and pm._hud._hint.text == I18n.t(key) % 30, "show the open side across the lap seam")
		pm.state.bust_s = 0.1
		check(pm._hint_text() == "", "give the bust gauge priority")
		pm.state.bust_s = 0.0
		pm._player_s = 9.75
		check(pm._hint_text() == I18n.t(key) % 1, "do not say zero before reaching the barrier")
		pm._player_s = 10.0
		pm._update_hud()
		check(not pm._hud._hint.visible, "clear at the barrier even while it is still present")
		pm._player_s = 11.0
		check(pm._hint_text() == "", "a passed barrier is not a full lap ahead")
		pm._player_s = 0.0
		pm.state.phase = PursuitState.Phase.BUSTED
		pm._update_hud()
		check(not pm._hud._hint.visible, "no guidance over the bust banner")
		pm.state.phase = PursuitState.Phase.CHASE
		pm._clear_roadblock()
		check(pm._hint_text() == "", "no guidance after removal")
	await cleanup([scene])
	PursuitMode.ENABLED = was


func test_roadblock_checks_arriving_traffic_across_lap_seam() -> void:
	var pm := PursuitMode.new()
	var track := Track.new()
	track.length = 1000.0
	pm._track = track
	pm._player_s = 920.0
	pm.player = ArcadeCar.new()
	pm.player.forward_speed = 30.0
	var car := TrafficCar.new()
	car.dir = -1
	car.lat = -5.0
	car.speed = 18.0
	car.s = 160.0  # reaches 70 m in five seconds, just as the player reaches the gap
	pm.ambient_traffic.append(car)
	check(pm._gap_clear(150.0, true), "unplaced cars do not obstruct a gap")
	car.placed = true
	check(not pm._gap_clear(150.0, true), "oncoming car meets the player at the left opening")
	check(pm._gap_clear(150.0, false), "the right opening remains available")
	car.s = 50.0
	check(not pm._gap_clear(150.0, true), "a car crossing the approach before arrival still blocks the merge")
	car.s = 245.0
	check(not pm._gap_clear(150.0, true), "an oncoming car still threatens the exit when braking for a bend")
	car.dir = 1
	car.s = 980.0
	car.lat = 5.0
	check(not pm._gap_clear(150.0, false), "a slower car entering from behind reaches the right opening")
	car.s = 950.0
	car.speed = 10.0
	check(not pm._gap_clear(150.0, false), "do not force a pass and a merge in the approach")
	car.speed = 18.0
	car.s = 55.0
	check(not pm._gap_clear(150.0, false), "keep the merge clear even when the car should pass the exit before arrival")
	car.s = 85.0
	check(not pm._gap_clear(150.0, false), "traffic in the exit would steer approaching cars into the boards")
	car.s = 180.0
	check(pm._gap_clear(150.0, false), "traffic moving away leaves the opening clear")
	car.free()
	pm.player.free()
	track.free()
	pm.free()


func test_roadblock_waits_for_a_clear_side() -> void:
	var was: bool = PursuitMode.ENABLED
	PursuitMode.ENABLED = true
	var scene: RaceScene = _make_scene(_cfg(true))
	await frames(2)
	var pm: PursuitMode = _pursuit_of(scene)
	pm.start()
	pm.state.heat = 3
	pm._player_s = 0.0  # right gap preferred
	pm.player.forward_speed = 30.0
	for direction: int in [1, -1]:
		var car := TrafficCar.new()
		scene.add_child(car)
		car.placed = true
		car.lat = 5.0 * direction
		car.dir = direction
		car.speed = 18.0
		car.s = 75.0 if direction == 1 else 280.0
		car.global_position = scene.track.get_point_at(car.s)
		pm.ambient_traffic.append(car)
	check(not pm.try_roadblock(), "both lanes occupied at arrival should defer all three placements")
	pm.ambient_traffic[1].placed = false
	check(pm.try_roadblock() and pm.roadblock.gap_on_left, "prefer a free left exit over the occupied right lane")
	await cleanup([scene])
	PursuitMode.ENABLED = was


class FlaredRoad extends Track:
	func get_road_span(offset: float) -> Vector2:
		return Vector2(-7.0, 7.0) if offset >= 185.0 else Vector2(-5.0, 5.0)


func test_roadblock_prefers_a_lane_reachable_before_the_flare() -> void:
	var pm := PursuitMode.new()
	var track := FlaredRoad.new()
	pm._track = track
	pm._player_s = 0.0
	check(pm._approach_cost(150.0) < pm._approach_cost(200.0), "far gap starts outside the approach")
	pm._player_s = 100.0
	check(pm._approach_cost(200.0) < pm._approach_cost(150.0), "retain the longer run-up on a uniform road")
	pm.free()
	track.free()


func test_roadblock_allows_leading_rival_time_to_brake() -> void:
	var was := PursuitMode.ENABLED
	PursuitMode.ENABLED = true
	var scene := _make_scene(_cfg(true))
	await frames(2)
	var pm := _pursuit_of(scene)
	pm.start()
	var rival: ArcadeCar = scene.cars[0] if scene.cars[0] != scene.player else scene.cars[1]
	rival.global_position = scene.track.get_point_at(scene.track.length - 20.0)
	rival.forward_speed = 45.0
	pm._player_s = scene.track.length - 142.5
	check(not pm.try_roadblock(), "all three sites across the lap seam are within 78 m of a fast rival")
	rival.forward_speed = 5.0
	check(pm.try_roadblock(), "a slower rival has time to merge at the same sites")
	await cleanup([scene])
	PursuitMode.ENABLED = was


func test_roadblock_placement_is_safe() -> void:
	var was: bool = PursuitMode.ENABLED
	PursuitMode.ENABLED = true
	var scene: RaceScene = _make_scene(_cfg(true))
	await frames(2)
	var pm: PursuitMode = _pursuit_of(scene)
	pm.start()
	pm.state.heat = 3
	# Set the player's progress directly: step() would also place a roadblock by itself at heat 3.
	pm._player_s = scene.track.get_progress(scene.player.global_position)
	check(pm.try_roadblock(), "heat 3 roadblock should place on the dev circuit")
	check(pm.roadblock != null, "roadblock not stored")
	if pm.roadblock != null:
		var ahead: float = fposmod(pm.roadblock.progress - pm._player_s + scene.track.length * 0.5, scene.track.length) - scene.track.length * 0.5
		check(ahead >= 150.0 - 1.0 and ahead <= 200.0 + 1.0, "roadblock %.1f m ahead, expected 150..200" % ahead)
		check(not pm.try_roadblock(), "a second roadblock must not stack on the first")
		var min_car: float = INF
		for b: Node in pm.roadblock.get_children():
			var body: Node3D = b as Node3D
			for c: ArcadeCar in scene.cars:
				min_car = minf(min_car, body.global_position.distance_to(c.global_position))
		check(min_car >= Roadblock.CLEAR_M, "barrier %.1f m from a car" % min_car)
		metric("roadblock_min_car_m", min_car)
	# A car on the barrier line means no barrier at all.
	var centre: Vector3 = scene.track.get_point_at(pm._player_s + 160.0)
	check(Roadblock.build(scene.track, pm._player_s + 160.0, PackedVector3Array([centre])) == null, "barrier built on top of a car")
	await cleanup([scene])
	PursuitMode.ENABLED = was


func test_bust_when_parked_next_to_police() -> void:
	var was: bool = PursuitMode.ENABLED
	PursuitMode.ENABLED = true
	var scene: RaceScene = _make_scene(_cfg(true))
	await frames(2)
	var pm: PursuitMode = _pursuit_of(scene)
	pm.start()
	pm.top_up()
	check(pm.police.size() == 1, "heat 1 should spawn one police car")
	# No physics frames run between these steps, so the parked player and the placed police stay put.
	var car: ArcadeCar = pm.police[0]
	car.global_position = scene.player.global_position + Vector3(0.0, 0.0, 2.0)
	for i: int in 300:
		pm.step(STEP_S)
		if pm.state.phase == PursuitState.Phase.BUSTED:
			break
	check(pm.state.phase == PursuitState.Phase.BUSTED, "parked player beside police should be busted, phase %d" % pm.state.phase)
	check((pm._hud as PursuitHud)._banner.text == I18n.t("pursuit.busted"), "BUSTED banner missing")
	var drv: AIDriver = car.get_node_or_null(PursuitMode.DRIVER_NAME) as AIDriver
	check(drv != null and not drv.enabled, "police driver must stop after the bust")
	await cleanup([scene])
	PursuitMode.ENABLED = was


func _open_temp_profile() -> Dictionary:
	var old: Dictionary = {"path": GameState.save_path, "profile": GameState.profile.duplicate(true)}
	GameState.open_profile(TEMP_SAVE)
	GameState.reset_profile()
	return old


func _restore_profile(old: Dictionary) -> void:
	GameState.save_path = str(old["path"])
	GameState.profile = old["profile"]
	var abs_path: String = ProjectSettings.globalize_path(TEMP_SAVE)
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(TEMP_SAVE + suffix):
			DirAccess.remove_absolute(abs_path + suffix)


## Moves one police car to a track distance behind the player and places it on the lane, with its physics frozen.
func _place_police(scene: RaceScene, car: ArcadeCar, behind_m: float) -> void:
	var s: float = scene.track.get_progress(scene.player.global_position) - behind_m
	car.global_transform = Transform3D(Basis.looking_at(scene.track.get_tangent_at(s), Vector3.UP), scene.track.get_point_at(s) + Vector3(0.0, PursuitMode.SPAWN_HEIGHT_M, 0.0))


## The dev circuit bends behind the grid. Escape uses straight-line distance, while
## culling uses track progress. Keep the pursuer on the road and inside the cull limit.
func _place_for_escape(scene: RaceScene, car: ArcadeCar) -> void:
	_place_police(scene, car, 247.0)
	var gap: float = car.global_position.distance_to(scene.player.global_position)
	metric("escape_gap_m", gap)
	check(gap >= PursuitState.ESCAPE_DISTANCE_M, "escape setup too close: %.2f m" % gap)


func test_no_false_escape_on_go() -> void:
	var was: bool = PursuitMode.ENABLED
	PursuitMode.ENABLED = true
	var scene: RaceScene = _make_scene(_cfg(true))
	await frames(2)
	var pm: PursuitMode = _pursuit_of(scene)
	pm.start()
	pm.step(STEP_S)
	check(pm.police.size() == 1, "the first police car should spawn on the first step, got %d" % pm.police.size())
	check(pm.state.phase == PursuitState.Phase.CHASE, "GO with police behind must stay CHASE, phase %d" % pm.state.phase)
	await cleanup([scene])
	PursuitMode.ENABLED = was


func test_chase_holds_and_heat_rises() -> void:
	var was: bool = PursuitMode.ENABLED
	PursuitMode.ENABLED = true
	var scene: RaceScene = _make_scene(_cfg(true))
	await frames(2)
	var pm: PursuitMode = _pursuit_of(scene)
	pm.start()
	pm.step(STEP_S)  # the first police car spawns here
	pm._spawn_t = INF  # no replacement spawns in this test
	scene.player.speed_kmh = 60.0  # normal driving speed: above the bust limit, so no bust
	var car: ArcadeCar = pm.police[0]
	# Physics is off between steps, so the police car stays where the spawn put it (75..88 m behind).
	for i: int in 26 * 60:  # 26 s: heat goes 1 -> 2 at 25 s
		pm.step(STEP_S)
	check(pm.state.phase == PursuitState.Phase.CHASE, "police 40..56 m behind must keep the chase, phase %d" % pm.state.phase)
	check(pm.state.heat == 2, "heat should be 2 after 25 s of chase, got %d" % pm.state.heat)
	check(car.global_position.distance_to(scene.player.global_position) < PursuitState.ESCAPE_DISTANCE_M, "the police car should still be in sensing range")
	await cleanup([scene])
	PursuitMode.ENABLED = was


## Heat 1 and 2 place no roadblock; the step into heat 3 places exactly one, in the same step (no cooldown yet).
func test_roadblock_spawns_on_heat_change_to_3() -> void:
	var was: bool = PursuitMode.ENABLED
	PursuitMode.ENABLED = true
	var scene: RaceScene = _make_scene(_cfg(true))
	await frames(2)
	var pm: PursuitMode = _pursuit_of(scene)
	pm.start()
	pm.step(STEP_S)  # first police car spawns here
	pm._spawn_t = INF  # no replacement spawns
	scene.player.speed_kmh = 60.0  # above the bust limit: no bust
	var seen_heat: int = pm.state.heat
	var spawned_at_3: int = -1
	var placed_below_3: bool = false
	for i: int in 60 * 60:  # 60 s of chase: heat 1 -> 2 at 25 s, 2 -> 3 at 50 s
		pm.step(STEP_S)
		if pm.state.phase != PursuitState.Phase.CHASE:
			break
		if pm.state.heat < 3 and pm.roadblock != null:
			placed_below_3 = true
		if pm.state.heat == 3 and spawned_at_3 < 0 and seen_heat == 2:
			spawned_at_3 = 1 if pm.roadblock != null else 0
		seen_heat = pm.state.heat
	check(not placed_below_3, "no roadblock at heat 1 or 2")
	check(spawned_at_3 == 1, "a roadblock is placed on the step into heat 3 (got %d)" % spawned_at_3)
	var count: int = 0
	for n: Node in pm.get_children():
		if n is Roadblock:
			count += 1
	check(count == 1, "exactly one roadblock stands at heat 3, got %d" % count)
	await cleanup([scene])
	PursuitMode.ENABLED = was


func test_no_escape_without_police() -> void:
	var was: bool = PursuitMode.ENABLED
	PursuitMode.ENABLED = true
	var old: Dictionary = _open_temp_profile()
	var scene: RaceScene = _make_scene(_cfg(true))
	await frames(2)
	var pm: PursuitMode = _pursuit_of(scene)
	pm.start()
	pm._spawn_t = INF  # every spawn is held back, as when all spawn spots are blocked
	var cash_before: int = GameState.get_cash()
	for i: int in 900:  # 15 s, past the 12 s escape time
		pm.step(STEP_S)
	check(pm.police.is_empty(), "no police should exist, got %d" % pm.police.size())
	check(pm.state.phase == PursuitState.Phase.CHASE, "no police ever: must not cool down or escape, phase %d" % pm.state.phase)
	check(GameState.get_cash() == cash_before and pm.escape_reward == 0, "no reward without a chase")
	await cleanup([scene])
	_restore_profile(old)
	PursuitMode.ENABLED = was


func test_escape_pays_cash() -> void:
	var was: bool = PursuitMode.ENABLED
	PursuitMode.ENABLED = true
	var old: Dictionary = _open_temp_profile()
	var scene: RaceScene = _make_scene(_cfg(true))
	await frames(2)
	var pm: PursuitMode = _pursuit_of(scene)
	pm.start()
	pm._spawn_t = INF  # no new police; the one car is pulled out of range below
	pm.top_up()
	check(pm.police.size() == 1, "one police car for the chase, got %d" % pm.police.size())
	# A real chase first: the police car is 75 m back and the chase runs for a second.
	for i: int in 60:
		pm.step(STEP_S)
	check(pm.state.phase == PursuitState.Phase.CHASE, "chase should run before the escape, phase %d" % pm.state.phase)
	# Then the police fall back out of range: cooldown, and 12 s later the escape.
	_place_for_escape(scene, pm.police[0])
	var cash_before: int = GameState.get_cash()
	for i: int in 900:  # the 12 s escape time (8 s until 2026-12-15) plus margin
		pm.step(STEP_S)
		if pm.state.phase == PursuitState.Phase.ESCAPED:
			break
	check(pm.state.phase == PursuitState.Phase.ESCAPED, "police out of range for 12 s should escape, phase %d" % pm.state.phase)
	check(pm.escape_reward == PursuitMode.ESCAPE_REWARD_PER_HEAT, "escape reward %d" % pm.escape_reward)
	check(GameState.get_cash() == cash_before + PursuitMode.ESCAPE_REWARD_PER_HEAT, "escape cash not added")
	check((pm._hud as PursuitHud)._banner.text == I18n.t("pursuit.escaped") % PursuitMode.ESCAPE_REWARD_PER_HEAT, "ESCAPED banner missing")
	await cleanup([scene])
	_restore_profile(old)
	PursuitMode.ENABLED = was


## The banner shows for BANNER_S, then nothing of the chase stays on the screen: the race runs on for laps. Until
## 2026-12-14 "ESCAPED +350 cash" covered the road ahead from 8 s after GO to the finish, with the gauges and the radar.
func test_chase_hud_leaves_the_screen_after_the_escape() -> void:
	var was: bool = PursuitMode.ENABLED
	PursuitMode.ENABLED = true
	var old: Dictionary = _open_temp_profile()
	var scene: RaceScene = _make_scene(_cfg(true))
	await frames(2)
	var pm: PursuitMode = _pursuit_of(scene)
	var hud: PursuitHud = pm._hud as PursuitHud
	pm.start()
	pm._spawn_t = INF
	pm.top_up()
	for i: int in 60:
		pm.step(STEP_S)
	check(hud.is_on(), "the chase HUD is up during the chase")
	_place_for_escape(scene, pm.police[0])
	for i: int in 900:  # the 12 s escape time (8 s until 2026-12-15) plus margin
		pm.step(STEP_S)
		if pm.state.phase == PursuitState.Phase.ESCAPED:
			break
	check(hud._banner.text != "" and hud.is_on(), "the banner shows when the chase ends")
	await frames(roundi(PursuitMode.BANNER_S * 60.0) + 10)
	check(hud._banner.text == "", "the banner must leave the screen, still '%s'" % hud._banner.text)
	check(not hud.is_on() and not hud._panel.visible and not hud._goal.visible and not hud._hint.visible and hud._heat.text == "",
		"heat, gauges, radar, goal and hint must leave the screen with the banner")
	pm.start()
	check(hud.is_on(), "a new chase shows the HUD again")
	pm._stop_chase()
	check(not hud.is_on(), "the player crossed the line during a chase: the chase HUD goes at once")
	await cleanup([scene])
	_restore_profile(old)
	PursuitMode.ENABLED = was


## After an escape the police leave the road. Until 2026-12-14 the driverless cars coasted to a stop and lay there for
## the rest of the race (pursuit ROOT_CAUSE.md 4.6). A car the camera does not see goes on the next physics tick.
func test_police_leave_after_an_escape() -> void:
	var was: bool = PursuitMode.ENABLED
	PursuitMode.ENABLED = true
	var old: Dictionary = _open_temp_profile()
	var scene: RaceScene = _make_scene(_cfg(true))
	await frames(2)
	var pm: PursuitMode = _pursuit_of(scene)
	pm.start()
	pm._spawn_t = INF
	pm.top_up()
	check(pm.police.size() == 1, "one police car for the chase, got %d" % pm.police.size())
	var car: ArcadeCar = pm.police[0]
	for i: int in 60:
		pm.step(STEP_S)
	_place_for_escape(scene, car)
	for i: int in 900:  # the 12 s escape time (8 s until 2026-12-15) plus margin
		pm.step(STEP_S)
		if pm.state.phase == PursuitState.Phase.ESCAPED:
			break
	check(pm.state.phase == PursuitState.Phase.ESCAPED, "police out of range for 12 s should escape, phase %d" % pm.state.phase)
	check(pm.police.size() == 1, "the escape itself removes nothing, got %d" % pm.police.size())
	pm._physics_process(STEP_S)
	check(pm.police.is_empty(), "a police car 247 m behind the player must leave after the escape, %d left" % pm.police.size())
	check(car.is_queued_for_deletion(), "the police car that left must be freed, not left on the road")
	await cleanup([scene])
	_restore_profile(old)
	PursuitMode.ENABLED = was


## A police car the camera still shows is not taken away in front of the player: it goes once it is out of view.
func test_police_in_view_stay_until_unseen() -> void:
	var was: bool = PursuitMode.ENABLED
	PursuitMode.ENABLED = true
	var scene: RaceScene = _make_scene(_cfg(true))
	await frames(2)
	var pm: PursuitMode = _pursuit_of(scene)
	pm.start()
	pm.top_up()
	check(pm.police.size() == 1, "one police car for the chase, got %d" % pm.police.size())
	var car: ArcadeCar = pm.police[0]
	var empty: Array[Dictionary] = []
	pm._on_race_finished(empty)
	var cam := Camera3D.new()
	pm.add_child(cam)
	cam.global_transform = Transform3D(Basis.IDENTITY, scene.player.global_position + Vector3(0.0, 2.0, 0.0))
	cam.make_current()
	car.global_position = cam.global_position + Vector3(0.0, 0.0, -30.0)  # a camera looks along -Z: 30 m ahead, in view
	check(pm.clear_unseen() == 0 and pm.police.size() == 1, "a police car in view must stay, %d left" % pm.police.size())
	car.global_position = cam.global_position + Vector3(0.0, 0.0, 30.0)  # behind the camera
	check(pm.clear_unseen() == 1 and pm.police.is_empty(), "a police car out of view must leave, %d left" % pm.police.size())
	await cleanup([scene])
	PursuitMode.ENABLED = was


## A bust ends the race with the police around the player's car: they stay for that picture.
func test_police_stay_after_a_bust() -> void:
	var was: bool = PursuitMode.ENABLED
	PursuitMode.ENABLED = true
	var scene: RaceScene = _make_scene(_cfg(true))
	await frames(2)
	var pm: PursuitMode = _pursuit_of(scene)
	pm.start()
	pm.top_up()
	_place_police(scene, pm.police[0], 200.0)
	pm.state.heat = 3
	check(pm.try_roadblock(), "place a barrier before a bust")
	var barrier := pm.roadblock
	var parked := pm._block_cars.duplicate()
	pm.state.phase = PursuitState.Phase.BUSTED
	pm._stop_chase()
	pm._physics_process(STEP_S)
	check(pm.police.size() == 1, "busted: the police stay, %d left" % pm.police.size())
	await frames(2)
	check(pm.roadblock == null and not is_instance_valid(barrier), "remove barrier after bust")
	for patrol in parked:
		check(not is_instance_valid(patrol), "remove parked patrol after bust")
	await cleanup([scene])
	PursuitMode.ENABLED = was


## A survive event that ends because the police were lost is an escape and reads ESCAPED. Until 2026-12-14 it read
## SURVIVED, 8 s after GO in a normal run, with 2 minutes still on the goal.
func test_survive_event_reads_escaped_when_the_police_are_lost() -> void:
	var was: bool = PursuitMode.ENABLED
	PursuitMode.ENABLED = true
	var old: Dictionary = _open_temp_profile()
	var scene: RaceScene = _make_scene(_cfg(true))
	await frames(2)
	var pm: PursuitMode = _pursuit_of(scene)
	pm._survive_s = 120.0
	pm.start()
	pm._spawn_t = INF
	pm.top_up()
	for i: int in 60:
		pm.step(STEP_S)
	_place_for_escape(scene, pm.police[0])
	for i: int in 900:  # the 12 s escape time (8 s until 2026-12-15) plus margin
		pm.step(STEP_S)
		if pm.state.phase == PursuitState.Phase.ESCAPED:
			break
	check(pm.state.phase == PursuitState.Phase.ESCAPED, "police out of range for 12 s ends the event, phase %d" % pm.state.phase)
	check(pm.state.total_s < 120.0, "the survive time has not passed: %.1f s of chase" % pm.state.total_s)
	check(not pm.survived(), "losing the police is not surviving the goal time")
	var banner: String = (pm._hud as PursuitHud)._banner.text
	check(banner == I18n.t("pursuit.escaped") % pm.escape_reward, "banner must read ESCAPED, got '%s'" % banner)
	check(banner != I18n.t("pursuit.survived") % pm.escape_reward, "banner must not read SURVIVED before the time is up")
	check((pm._hud as PursuitHud)._goal.text == "", "the goal line is cleared once the chase is over, got '%s'" % (pm._hud as PursuitHud)._goal.text)
	await cleanup([scene])
	_restore_profile(old)
	PursuitMode.ENABLED = was


## The survive time of chase passed without a bust: this, and only this, reads SURVIVED.
func test_survive_event_reads_survived_when_the_time_is_up() -> void:
	var was: bool = PursuitMode.ENABLED
	PursuitMode.ENABLED = true
	var old: Dictionary = _open_temp_profile()
	var scene: RaceScene = _make_scene(_cfg(true))
	await frames(2)
	var pm: PursuitMode = _pursuit_of(scene)
	pm._survive_s = 2.0
	pm.start()
	pm._spawn_t = INF
	pm.top_up()
	# A surviving player keeps racing to the line. The old barrier must go with the chase.
	pm._player_s = scene.track.get_progress(scene.player.global_position)
	check(pm.try_roadblock(), "place an active roadblock before the survival timer expires")
	var old_block: Roadblock = pm.roadblock
	var old_patrols: Array = pm._block_cars.duplicate()
	var drv: AIDriver = pm.police[0].get_node_or_null(PursuitMode.DRIVER_NAME) as AIDriver
	drv.enabled = false  # the car stays 75 m back: in range for a chase, too far for a bust
	for i: int in 300:
		pm.step(STEP_S)
		if pm.state.phase == PursuitState.Phase.ESCAPED:
			break
	check(pm.state.phase == PursuitState.Phase.ESCAPED, "2 s of chase must end a 2 s survive goal, phase %d" % pm.state.phase)
	check(pm.state.total_s >= 2.0 and pm.survived(), "the survive time passed: %.2f s" % pm.state.total_s)
	var banner: String = (pm._hud as PursuitHud)._banner.text
	check(banner == I18n.t("pursuit.survived") % pm.escape_reward, "banner must read SURVIVED, got '%s'" % banner)
	check(pm.roadblock == null and pm._block_cars.is_empty(), "a completed pursuit still obstructs the race")
	await frames(2)
	check(not is_instance_valid(old_block), "a finished chase left its barrier bodies on the track")
	for parked: Variant in old_patrols:
		check(not is_instance_valid(parked), "a stationary patrol stayed in the race")
	await cleanup([scene])
	_restore_profile(old)
	PursuitMode.ENABLED = was


## The player crossed the line: the chase stops, so a parked police car next to the finished car cannot bust it.
func test_finished_player_cannot_be_busted() -> void:
	var was: bool = PursuitMode.ENABLED
	PursuitMode.ENABLED = true
	var scene: RaceScene = _make_scene(_cfg(true))
	await frames(2)
	var pm: PursuitMode = _pursuit_of(scene)
	pm.start()
	pm.top_up()
	check(pm.police.size() == 1, "one police car for the chase, got %d" % pm.police.size())
	var hits: Array = []
	pm.busted.connect(func() -> void: hits.append(true))
	var car: ArcadeCar = pm.police[0]
	scene.race._finish(scene.race._racer_of(scene.player))
	check(scene.race.player_finished(), "the race reports the player finished")
	car.global_position = scene.player.global_position + Vector3(0.0, 0.0, 2.0)
	for i: int in 300:
		pm.step(STEP_S)
	check(hits.is_empty(), "a finished player must not be busted")
	check(pm.state.phase != PursuitState.Phase.BUSTED, "finished player: phase must not be BUSTED, got %d" % pm.state.phase)
	check(pm.escape_reward == 0, "finishing pays no escape reward, got %d" % pm.escape_reward)
	check(not pm._active, "the chase stops at the finish")
	var drv: AIDriver = car.get_node_or_null(PursuitMode.DRIVER_NAME) as AIDriver
	check(drv != null and not drv.enabled, "police driver stops at the finish")
	await cleanup([scene])
	PursuitMode.ENABLED = was


## race_finished stops the chase and the police drivers, and pays nothing and busts nobody.
func test_race_finished_stops_the_chase() -> void:
	var was: bool = PursuitMode.ENABLED
	PursuitMode.ENABLED = true
	var scene: RaceScene = _make_scene(_cfg(true))
	await frames(2)
	var pm: PursuitMode = _pursuit_of(scene)
	pm.start()
	pm.top_up()
	var hits: Array = []
	pm.busted.connect(func() -> void: hits.append(true))
	var empty: Array[Dictionary] = []
	pm._on_race_finished(empty)
	check(not pm._active, "race_finished ends the chase")
	var drv: AIDriver = pm.police[0].get_node_or_null(PursuitMode.DRIVER_NAME) as AIDriver
	check(drv != null and not drv.enabled, "race_finished disables the police drivers")
	check(hits.is_empty() and pm.escape_reward == 0, "race_finished neither busts nor pays")
	await cleanup([scene])
	PursuitMode.ENABLED = was


func test_police_models_by_heat() -> void:
	var was: bool = PursuitMode.ENABLED
	PursuitMode.ENABLED = true
	var scene: RaceScene = _make_scene(_cfg(true))
	await frames(2)
	var pm: PursuitMode = _pursuit_of(scene)
	pm.state.heat = 1
	check(str(pm._police_model(0)["scene"]) == PursuitMode.PATROL_SCENE, "heat 1 chaser must be the patrol car")
	pm.state.heat = 3
	check(str(pm._police_model(2)["scene"]) == PursuitMode.INTERCEPTOR_SCENE, "heat 3 chaser must be the interceptor")
	pm.state.heat = 4
	check(str(pm._police_model(0)["scene"]) == PursuitMode.SUV_SCENE, "heat 4 boxer slot must be the SUV")
	check(str(pm._police_model(2)["scene"]) == PursuitMode.INTERCEPTOR_SCENE, "heat 4 chaser must be the interceptor")
	pm.state.heat = 1
	pm.top_up()
	check(not pm.police.is_empty(), "heat 1 spawned no police car")
	if not pm.police.is_empty():
		var bar := pm.police[0].find_child("LightBar", true, false) as Node3D
		check(bar != null and bar.get_child_count() == 2, "police car needs both flashing lenses")
	await cleanup([scene])
	PursuitMode.ENABLED = was

func test_police_flashers_follow_the_roof_rack() -> void:
	var pm := PursuitMode.new()
	add(pm)
	pm._red = pm._lamp_material(PursuitMode.LIGHT_RED)
	pm._blue = pm._lamp_material(PursuitMode.LIGHT_BLUE)
	for heat: int in [1, PursuitMode.INTERCEPTOR_HEAT, PursuitMode.BOXERS_HEAT]:
		var model := pm._police_model(0, heat)
		var car := CarFactory.create(model.scene, model.spec, PursuitMode.POLICE_PAINT)
		pm.add_child(car)
		pm._add_lights(car)
		var visual := car.get_node("Visual") as Node3D
		var bar := car.find_child("LightBar", true, false) as Node3D
		check(visual.is_ancestor_of(bar) and bar.get_child_count() == 2, "flashing lenses must tilt with each police body")
		var lens := visual.find_child("lights_front", true, false) as MeshInstance3D
		var roof := (visual.global_transform.affine_inverse() * lens.global_transform * lens.get_aabb()).end.y
		var y := visual.to_local(bar.global_position).y
		check(absf(y - roof) < 0.03, "heat %d flashers sit on the model lens, not the antenna" % heat)
	await cleanup([pm])
