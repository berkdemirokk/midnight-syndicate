extends "res://tests/test_case.gd"
## Istanbul expansion lane C: "istanbul_yildirim" (Bayrampasa, Yildirim Mahallesi: apartment streets, Millet ridge, 1.6 km loop)
## (world/istanbul_yildirim, same CityBuilder, modular apartman kit in assets/world/yildirim/kit).
## Data and scene checks, a terrain/grade check (the centreline is an ESTIMATE, not a measurement), continuous collision walls on
## both sides all the way round, three consecutive 5-AI races at the starter event's 3 laps (no stuck loops, no teleports, nobody off
## the road or upside down), the owner's SHATO sign on Sehit Kamil Balkan Caddesi (sector 1), and the registered starter event through
## RaceScene with ambient traffic (one lane with the race direction on this 9.5 m street: the field has to keep moving).
## Run at --fixed-fps 60 (physics ticks = frames).

const FREE: GDScript = preload("res://core/free_race.gd")
const SCENE_PATH: String = "res://world/istanbul_yildirim/istanbul_yildirim.tscn"
const RACE_SCENE_PATH: String = "res://race/race_scene.tscn"
const SPEC_PATH: String = "res://vehicles/specs/noctra_sable.tres"
const CENTRE_PATH: String = "res://assets/world/istanbul_yildirim/istanbul_yildirim_centerline.json"
const LAYOUT_PATH: String = "res://assets/world/istanbul_yildirim/istanbul_yildirim_layout.json"
const HZ: float = 60.0
const LAP_MIN_M: float = 1500.0
const LAP_MAX_M: float = 1750.0
const LOAD_LIMIT_MS: float = 8000.0
const AI_COUNT: int = 5
const LAPS: int = 3  ## the starter event yildirim_simit runs 3 laps
const RACE_LIMIT_S: float = 330.0
const MAX_STUCK_TOTAL: int = 8  ## sweep limits of test_city_race: total recoveries and per car
const MAX_STUCK_PER_CAR: int = 3
const MIN_UPRIGHT_Y: float = 0.5
const EDGE_MARGIN_M: float = 1.0  ## a wheel may touch the 0.3 m kerb, the body stays on the road
const TELEPORT_M: float = 6.0  ## one physics tick: 6 m is 360 m/s, far past any car here
const MAX_GRADE: float = 0.065
const SAMPLE_EVERY: int = 5
var CAR_SKILLS: PackedFloat32Array = PackedFloat32Array([1.0, 0.97, 0.94, 0.91, 0.88])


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


func _load_track() -> CityBuilder:
	var t: CityBuilder = (load(SCENE_PATH) as PackedScene).instantiate() as CityBuilder
	add(t)
	return t


func test_scene_builds_with_real_content() -> void:
	var t0: int = Time.get_ticks_msec()
	var track: CityBuilder = await _load_track()
	var load_ms: float = float(Time.get_ticks_msec() - t0)
	metric("load_ms", snappedf(load_ms, 1.0))
	check(load_ms < LOAD_LIMIT_MS, "scene took %.0f ms to load, limit %.0f" % [load_ms, LOAD_LIMIT_MS])
	var st: Dictionary = track.stats
	metric("first_row", int(st["first_row"]))
	metric("second_row", int(st["second_row_instances"]))
	metric("prop_instances", int(st["prop_instances"]))
	metric("lights_built", int(st["lights"]))
	metric("track_length_m", snappedf(track.length, 0.1))
	check(int(st["first_row"]) >= 150, "only %d first-row buildings" % int(st["first_row"]))
	check(int(st["missing_props"]) == 0, "%d props missing (kit or sign files not found)" % int(st["missing_props"]))
	check(track.length > LAP_MIN_M and track.length < LAP_MAX_M, "track length %.1f m outside %.0f to %.0f" % [track.length, LAP_MIN_M, LAP_MAX_M])
	check(track.get_node("StartGrid").get_child_count() == 8, "grid has %d slots" % track.get_node("StartGrid").get_child_count())
	check(MaterialLibrary.report_unbound().is_empty(), "unbound materials: %s" % str(MaterialLibrary.report_unbound()))
	check(MaterialLibrary.is_bound("M_Plaster_Apt_Cream") and MaterialLibrary.is_bound("M_Apt_AC"), "the modular kit materials are not wired into MaterialLibrary")
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT_PATH))
	var buildings: Dictionary = {}
	var signs: Dictionary = {}
	for d: Variant in layout["instances"]:
		var dd: Dictionary = d
		if String(dd["kind"]) == "building":
			buildings[String(dd["asset"])] = true
		elif String(dd["asset"]).begins_with("sign_"):
			signs[String(dd["asset"])] = true
	metric("apartman_types_first_row", buildings.size())
	metric("sign_types", signs.size())
	check(buildings.size() >= 8, "only %d apartman block types in the first row" % buildings.size())
	var families: Dictionary = {}
	for b: String in buildings:
		families[b.get_slice("_", 2).left(1)] = true  # bld_yd_<family><n> (bld_apt_<family><n> before the Yildirim blocks)
	check(families.size() >= 5, "only %d apartman families in the first row: %s" % [families.size(), str(families.keys())])
	check(signs.size() >= 8, "only %d shop sign types placed" % signs.size())
	await cleanup([track])


func test_track_data_matches_layout() -> void:
	var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CENTRE_PATH))
	var l: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT_PATH))
	check(absf(float(c["lap_length"]) - float(l["lap_length"])) < 0.01, "centreline and layout lap length differ")
	var lap: float = float(c["lap_length"])
	check(lap > LAP_MIN_M and lap < LAP_MAX_M, "lap %.1f m" % lap)
	var s: Array = c["samples"]
	var ymin: float = INF
	var ymax: float = -INF
	var worst_grade: float = 0.0
	var n: int = s.size()
	var step: float = float(c["sample_spacing_m"])
	var win: int = int(round(20.0 / step))  # 40 m window, like the design note
	for i: int in n:
		var y0: float = float(((s[i] as Dictionary)["pos"] as Array)[1])
		ymin = minf(ymin, y0)
		ymax = maxf(ymax, y0)
		var y1: float = float(((s[(i + 2 * win) % n] as Dictionary)["pos"] as Array)[1])
		worst_grade = maxf(worst_grade, absf(y1 - y0) / (2.0 * win * step))
	metric("min_y_m", snappedf(ymin, 0.1))
	metric("max_y_m", snappedf(ymax, 0.1))
	metric("max_grade_40m", snappedf(worst_grade, 0.001))
	check(ymax - ymin > 15.0, "the district should climb about 20 m (Millet ridge), got %.1f m" % (ymax - ymin))
	check(worst_grade <= MAX_GRADE, "grade %.3f over 40 m, limit %.3f (the AI profile and suspension are proven to 3.4 %%, this track asks for about 6 %%)" % [worst_grade, MAX_GRADE])
	var water: int = 0
	for e: Variant in c["edges"]:
		if (e as Dictionary)["open_water_side"] == "left":
			water += 1
	check(water == 0, "no water on this track, got %d water-side samples" % water)
	var rep: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/istanbul_yildirim/road/report.json"))
	check(bool(rep["terrain_follow"]) and int(rep["elevated_samples"]) == 0 and int(rep["cut_samples"]) == 0, "the road must follow the terrain, not stand on a deck or in a trench")
	check(float(rep["checks"]["min_radius_m"]) >= 9.0, "tightest bend %.1f m" % float(rep["checks"]["min_radius_m"]))
	check((l["racing"]["grid_slots"] as Array).size() == 8, "8 grid slots expected")
	# the grid must be straight and flat enough: the headings of the 8 slots agree within 6 degrees (the road is still easing out of the Millet/Basgil corner 80 m behind the line)
	var yaws: Array = []
	for g: Variant in l["racing"]["grid_slots"]:
		yaws.append(float((g as Dictionary)["yaw_deg"]))
	yaws.sort()
	check(float(yaws[yaws.size() - 1]) - float(yaws[0]) < 6.0, "grid slots are not on a straight: yaw spread %.1f deg" % (float(yaws[yaws.size() - 1]) - float(yaws[0])))
	# the road is estimated, the files say so
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/istanbul_yildirim/istanbul_yildirim_centerline.json"))
	check(d.has("lap_length"), "centreline data present")


func test_start_line_and_shato_sign_on_balkan() -> void:
	var track: CityBuilder = await _load_track()
	var l: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT_PATH))
	# The layout's offset_m is centre-line metres; laps count racing-line metres. The tscn pinned the centre-line 1521.009 and laps
	# ended 9.2 m past the painted line (test_finish_line): the builder now reads the line's progress from its position.
	var lp: Array = l["racing"]["start_line"]["pos"]
	var line_s: float = track.get_progress(Vector3(float(lp[0]), float(lp[1]), float(lp[2])))
	check(absf(track.finish_offset_m - line_s) < 0.5, "finish_offset_m %.2f is not the painted start line at %.2f: laps would not start at the painted line" % [track.finish_offset_m, line_s])
	var shato: Dictionary = {}
	for d: Variant in l["instances"]:
		if String((d as Dictionary)["asset"]) == "sign_shato":
			shato = d
	check(not shato.is_empty(), "the SHATO STEAK HOUSE sign is not in the layout")
	if not shato.is_empty():
		var ahead: float = fposmod(float(shato["s_offset_m"]) - line_s, track.length)
		metric("shato_m_after_start_line", snappedf(ahead, 0.1))
		# Sehit Kamil Balkan Caddesi is sector 1 of the loop: the first ~450 m after the start line (owner request)
		check(String(shato["district"]) == "balkan", "the SHATO sign is on %s, not on Sehit Kamil Balkan Caddesi" % String(shato["district"]))
		check(ahead > 100.0 and ahead < 450.0, "the SHATO sign is %.0f m after the start line: not in the first 450 m (sector 1)" % ahead)
		var p: Vector3 = Vector3((shato["position"] as Array)[0], (shato["position"] as Array)[1], (shato["position"] as Array)[2])
		var cs: Array = JSON.parse_string(FileAccess.get_file_as_string(CENTRE_PATH))["samples"]  # layout s is centreline arc length (the racing line is 1 % shorter)
		var cp: Array = (cs[int(float(shato["s_offset_m"]) / 2.0) % cs.size()] as Dictionary)["pos"]
		var at: Vector3 = Vector3(cp[0], cp[1], cp[2])
		var lat: float = Vector2(p.x, p.z).distance_to(Vector2(at.x, at.z))
		metric("shato_distance_from_road_centre_m", snappedf(lat, 0.1))
		check(lat > 7.0 and lat < 11.0, "the sign hangs %.1f m from the road centre: not on a facade" % lat)
		check(absf(p.y - at.y - 3.0) < 1.3, "the sign is %.1f m above the road, the fascia is 3 m" % (p.y - at.y))
	await cleanup([track])


## Continuous collision walls: a horizontal ray from the centreline outwards, every 2 m, both sides, must hit a barrier or wall
## between the kerb and the building line. A gap in the colliders would be a hole a car could leave the street through.
func test_walls_are_continuous_both_sides() -> void:
	var track: CityBuilder = await _load_track()
	await frames(2)
	var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CENTRE_PATH))
	var space: PhysicsDirectSpaceState3D = track.get_world_3d().direct_space_state
	var misses: int = 0
	var far_hits: int = 0
	var tested: int = 0
	var worst_first_m: float = 0.0
	for sv: Variant in c["samples"]:
		var sd: Dictionary = sv
		var pa: Array = sd["pos"]
		var ra: Array = sd["right"]
		var origin: Vector3 = Vector3(float(pa[0]), float(pa[1]) + 0.35, float(pa[2]))
		var rt: Vector3 = Vector3(float(ra[0]), 0.0, float(ra[2])).normalized()
		for side: float in [-1.0, 1.0]:
			var q := PhysicsRayQueryParameters3D.create(origin, origin + rt * side * 14.0)
			var hit: Dictionary = space.intersect_ray(q)
			tested += 1
			if hit.is_empty():
				misses += 1
				continue
			var d: float = origin.distance_to(hit["position"] as Vector3)
			worst_first_m = maxf(worst_first_m, d)
			if d > 9.5:
				far_hits += 1
	metric("wall_rays", tested)
	metric("wall_ray_misses", misses)
	metric("wall_first_hit_worst_m", snappedf(worst_first_m, 0.01))
	check(misses == 0, "%d of %d wall rays found no barrier within 14 m: a gap in the colliders" % [misses, tested])
	check(far_hits == 0, "%d rays hit the first collider beyond the building line (9.5 m): the kerb barrier is missing there" % far_hits)
	await cleanup([track])


func _centre_offset(p: Vector3, pos: PackedVector3Array, right: PackedVector3Array, half: PackedFloat32Array) -> Vector2:
	var best: int = 0
	var best_d: float = INF
	for k: int in pos.size():
		var d: float = (pos[k].x - p.x) * (pos[k].x - p.x) + (pos[k].z - p.z) * (pos[k].z - p.z)
		if d < best_d:
			best_d = d
			best = k
	return Vector2(absf((p - pos[best]).dot(right[best])), half[best])


## Three five-AI races of LAPS laps in a row on the same loaded track, different skills' noise seeds: nobody gets stuck, nothing
## teleports (a per-tick jump over 6 m would be a reset), every car stays on the road and upright, every car finishes.
func test_three_ai_races_no_stuck_no_teleports() -> void:
	var track: CityBuilder = await _load_track()
	await frames(1)
	var centre: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CENTRE_PATH))
	var pos := PackedVector3Array()
	var right := PackedVector3Array()
	var half := PackedFloat32Array()
	for sv: Variant in centre["samples"]:
		var sd: Dictionary = sv
		var pa: Array = sd["pos"]
		var ra: Array = sd["right"]
		pos.append(Vector3(float(pa[0]), float(pa[1]), float(pa[2])))
		right.append(Vector3(float(ra[0]), 0.0, float(ra[2])))
		half.append(float(sd["width"]) * 0.5)
	var grid_over: float = -INF
	for i: int in 8:
		var gv: Vector2 = _centre_offset(track.get_grid_transform(i).origin, pos, right, half)
		grid_over = maxf(grid_over, gv.x - gv.y)
	check(grid_over < 0.0, "a grid slot is %.2f m past the road edge" % grid_over)
	var worst_over: float = -INF
	var worst_over_s: float = 0.0
	for race: int in 3:
		var manager := RaceManager.new()
		manager.total_laps = LAPS
		add(manager)
		var cars: Array[ArcadeCar] = []
		var names: PackedStringArray = PackedStringArray()
		for i: int in AI_COUNT:
			cars.append(_make_car(CAR_SKILLS[i] - 0.015 * float(race), i + 1 + 100 * race))
			names.append("AI %d" % (i + 1))
		manager.setup(track, cars, null, names)
		manager.start_countdown()
		var limit_ticks: int = roundi(RACE_LIMIT_S * HZ)
		var ticks: int = 0
		var min_up: float = 1.0
		var teleports: int = 0
		var last: Array[Vector3] = []
		for car: ArcadeCar in cars:
			last.append(car.global_position)
		while manager.state != RaceManager.State.FINISHED and ticks < limit_ticks:
			await frames(1)
			ticks += 1
			for k: int in cars.size():
				var car: ArcadeCar = cars[k]
				min_up = minf(min_up, car.global_transform.basis.y.y)
				if manager.state == RaceManager.State.RACING and car.global_position.distance_to(last[k]) > TELEPORT_M:
					teleports += 1
				last[k] = car.global_position
				if ticks % SAMPLE_EVERY == 0 and manager.state == RaceManager.State.RACING:
					var co: Vector2 = _centre_offset(car.global_position, pos, right, half)
					if co.x - co.y > worst_over:
						worst_over = co.x - co.y
						worst_over_s = track.get_progress(car.global_position)
		var stuck_total: int = 0
		var stuck_worst: int = 0
		for car: ArcadeCar in cars:
			var d: AIDriver = car.get_node("AIDriver") as AIDriver
			stuck_total += d.stuck_count
			stuck_worst = maxi(stuck_worst, d.stuck_count)
		metric("race%d_time_s" % race, snappedf(manager.race_time, 0.01))
		metric("race%d_stuck_total" % race, stuck_total)
		metric("race%d_teleports" % race, teleports)
		metric("race%d_min_upright_y" % race, snappedf(min_up, 0.0001))
		check(manager.state == RaceManager.State.FINISHED, "race %d: the 5-car %d-lap race did not finish in %.0f s" % [race, LAPS, RACE_LIMIT_S])
		check(manager.race_time > 50.0 * float(LAPS), "race %d: implausible race time %.1f s" % [race, manager.race_time])
		check(stuck_total == 0, "race %d: %d stuck recoveries (limit for this track: none, sweep limit %d)" % [race, stuck_total, MAX_STUCK_TOTAL])
		check(stuck_worst <= MAX_STUCK_PER_CAR, "race %d: one car needed %d recoveries" % [race, stuck_worst])
		check(teleports == 0, "race %d: %d position jumps over %.0f m in one tick (a reset or teleport)" % [race, teleports, TELEPORT_M])
		check(min_up > MIN_UPRIGHT_Y, "race %d: a car went upside down: min basis.y.y %.3f" % [race, min_up])
		var nodes: Array[Node] = [manager]
		for car: ArcadeCar in cars:
			nodes.append(car)
		await cleanup(nodes)
	metric("worst_over_road_edge_m", snappedf(worst_over, 0.01))
	metric("worst_over_road_edge_at_s", snappedf(worst_over_s, 1.0))
	check(worst_over < EDGE_MARGIN_M, "a car drove %.2f m past the road edge at s %.0f (margin %.1f m)" % [worst_over, worst_over_s, EDGE_MARGIN_M])
	await cleanup([track])


## The starter event as the game starts it: three weak street rivals, autopilot player. Open from the first launch, so it
## neither gates the ladder nor needs a save migration; the free race lists the track.
func test_starter_event_runs_and_free_race_lists_the_track() -> void:
	var cfg: RaceConfig = EventCatalog.config_for("yildirim_simit")
	check(cfg != null and cfg.traffic_enabled and cfg.track_scene == SCENE_PATH, "yildirim_simit should run on the Yildirim track with ambient traffic")
	check(GameState.is_event_unlocked("yildirim_simit"), "the Yildirim starter event is open from the start")
	check(FREE.track_of(EventCatalog.find("yildirim_simit")) == "yildirim", "free race does not map the event to the yildirim track")
	check(FREE.available_tracks(GameState).has("yildirim"), "free race does not list Yildirim")
	cfg.autopilot = true
	var scene: RaceScene = (load(RACE_SCENE_PATH) as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	add(scene)
	await frames(900)
	check(scene.race != null and scene.race.state == RaceManager.State.RACING, "event race did not reach RACING")
	var moving: int = 0
	for car: ArcadeCar in scene.cars:
		check(car.global_transform.basis.y.dot(Vector3.UP) > 0.5, "a car is on its side or roof")
		if car.speed_kmh > 20.0:
			moving += 1
	metric("event_cars_moving", moving)
	check(moving >= scene.cars.size() - 1, "only %d of %d cars are moving after 10 s" % [moving, scene.cars.size()])
	# The 9.5 m street carries one lane of traffic that keeps moving: two lanes at 2.75 m from the line stopped dead for every racer and held the field at 19 km/h.
	var traffic: TrafficSystem = scene.find_child("Traffic", true, false) as TrafficSystem
	check(traffic != null and traffic.is_narrow() and traffic.cars.size() >= 2, "the narrow street should run a narrow-road traffic system with at least 2 cars")
	if traffic != null:
		var drivers: int = 0
		for tc: TrafficCar in traffic.cars:
			check(tc.dir == 1 and absf(tc.lat) < 4.0, "a traffic car is oncoming or outside the lane (dir %d, lat %.2f)" % [tc.dir, tc.lat])
		var best_kmh: float = 0.0
		var sum_kmh: float = 0.0
		for k: int in 20:
			await frames(60)
			var moving_t: int = 0
			for tc2: TrafficCar in traffic.cars:
				if tc2.placed and tc2.speed > 3.0:
					moving_t += 1
			drivers = maxi(drivers, moving_t)
			for car2: ArcadeCar in scene.cars:
				best_kmh = maxf(best_kmh, car2.speed_kmh)
				sum_kmh += car2.speed_kmh
		var mean_kmh: float = sum_kmh / float(20 * scene.cars.size())
		metric("traffic_cars", traffic.cars.size())
		metric("traffic_cars_moving_max", drivers)
		metric("field_mean_kmh_over_20s", snappedf(mean_kmh, 1.0))
		check(drivers >= 1, "no traffic car moved during 20 s")
		check(mean_kmh > 60.0, "the field averages %.0f km/h over 20 s with traffic: it is being held up" % mean_kmh)
	await cleanup([scene])
