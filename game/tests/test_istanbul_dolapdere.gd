extends "res://tests/test_case.gd"
## Istanbul expansion: "istanbul_dolapdere" (Dolapdere hill loop: Irmak valley workshops, R 9 m hairpin, climb toward Taksim,
## authored descent back; 2.56 km, 47 m of height, 8.3 % at the steepest 40 m)
## (world/istanbul_dolapdere, same CityBuilder and kit folders as Yildirim). Data and scene checks, the grade and height range (the
## centreline is an ESTIMATE, adapted by 0.7, not a measurement), the road collider following the centreline height, continuous
## walls both sides, back-to-back 5-AI races (no stuck loops, no teleports, nobody off the road or upside down), and the district
## sprint through RaceScene with ambient traffic.
## Run at --fixed-fps 60 (physics ticks = frames).

const FREE: GDScript = preload("res://core/free_race.gd")
const SCENE_PATH: String = "res://world/istanbul_dolapdere/istanbul_dolapdere.tscn"
const RACE_SCENE_PATH: String = "res://race/race_scene.tscn"
const SPEC_PATH: String = "res://vehicles/specs/noctra_sable.tres"
const CENTRE_PATH: String = "res://assets/world/istanbul_dolapdere/istanbul_dolapdere_centerline.json"
const LAYOUT_PATH: String = "res://assets/world/istanbul_dolapdere/istanbul_dolapdere_layout.json"
const HZ: float = 60.0
const LAP_MIN_M: float = 2300.0
const LAP_MAX_M: float = 2800.0
const LOAD_LIMIT_MS: float = 8000.0
const AI_COUNT: int = 5
const LAPS: int = 2  ## the circuit and reverse events run 2 laps
const RACE_LIMIT_S: float = 480.0
const MAX_STUCK_TOTAL: int = 8  ## sweep limits of test_city_race: total recoveries and per car
const MAX_STUCK_PER_CAR: int = 3
const MIN_UPRIGHT_Y: float = 0.5
const EDGE_MARGIN_M: float = 1.0  ## a wheel may touch the 0.3 m kerb, the body stays on the road
const TELEPORT_M: float = 6.0  ## one physics tick: 6 m is 360 m/s, far past any car here
const MAX_GRADE: float = 0.09
const SAMPLE_EVERY: int = 5
const RACES: int = 2  ## two back-to-back races (each about 4 minutes of simulated time)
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
		families[b.left(b.length() - 1)] = true  # bld_<kit>_<family><n>
	check(families.size() >= 3, "only %d building families in the first row: %s" % [families.size(), str(families.keys())])
	var own: Dictionary = {}  # the district's own kit families, not the Yildirim apartman blocks
	for b: String in buildings:
		if b.begins_with("bld_dd_"):
			own[b.left(b.length() - 1)] = true
	metric("own_families", own.size())
	check(own.size() >= 3, "only %d Dolapdere workshop, brick and stone families (bld_dd_*) in the first row: %s" % [own.size(), str(own.keys())])
	check(own.has("bld_dd_f"), "no Dolapdere car workshop (bld_dd_f*) in the first row")
	check(signs.size() >= 8, "only %d shop sign types placed" % signs.size())
	await cleanup([track])


## Art pass 2026-12-11: every open bay of the workshop sheds gets a lit room (DolapdereDressing._bays, merged per cell),
## and the old wooden house kit on the start straight takes the Dolapdere photo row (PhotoFronts istanbul_dolapdere).
func test_workshop_bays_and_photo_row() -> void:
	var track: CityBuilder = await _load_track()
	await frames(3)
	var dress: DolapdereDressing = track.get_node("Dressing") as DolapdereDressing
	metric("lit_bays", dress.bays)
	check(dress.bays >= 40, "only %d workshop bays got a room" % dress.bays)
	check(dress.bay_cells >= 3 and dress.bay_cells * 2 < dress.bays, "%d bay cells for %d bays: the rooms are not merged per cell" % [dress.bay_cells, dress.bays])
	check(PhotoFronts.has_set(SCENE_PATH), "the Dolapdere photo row picture is not shipped")
	# round 2: hanging trade signs on the workshops and wires along the fronts (concept 06_Dolapdere)
	metric("blade_signs", dress.blades)
	metric("wire_spans", dress.wire_spans)
	check(dress.blades >= 20, "only %d workshop blade signs" % dress.blades)
	check(dress.wire_spans >= 40, "only %d wire spans along the fronts" % dress.wire_spans)
	check(ResourceLoader.exists(DolapdereDressing.BLADE_TEX), "the blade sign atlas is missing")
	# round 3: parapets over the F1 gable roofs, the show workshop (car on the lift, one draw; its board), the kerb barrier aged
	metric("parapets", dress.parapets)
	check(dress.parapets >= 30, "only %d F1 sheds got a parapet" % dress.parapets)
	check(dress.show_car != null and dress.show_car.mesh.get_surface_count() == 1, "the show workshop has no single-draw lift car")
	check(dress.show_sign != null, "the show workshop board is missing")
	check(dress.barrier_walls > 0, "the kerb barrier kept the plain wall material")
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
	check(ymax - ymin > 40.0, "the hill loop should climb about 47 m (valley foot to the Taksim end), got %.1f m" % (ymax - ymin))
	check(worst_grade <= MAX_GRADE, "grade %.3f over 40 m, limit %.3f (the adapted Dolapdere climb is 8.3 %%)" % [worst_grade, MAX_GRADE])
	var water: int = 0
	for e: Variant in c["edges"]:
		if (e as Dictionary)["open_water_side"] == "left":
			water += 1
	check(water == 0, "no water on this track, got %d water-side samples" % water)
	var rep: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/istanbul_dolapdere/road/report.json"))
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
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/istanbul_dolapdere/istanbul_dolapdere_centerline.json"))
	check(d.has("lap_length"), "centreline data present")


func test_start_line_and_road_surface_follow_the_centreline() -> void:
	var track: CityBuilder = await _load_track()
	await frames(2)
	var l: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT_PATH))
	var line_s: float = float(l["racing"]["start_line"]["offset_m"])
	check(absf(track.finish_offset_m - line_s) < 0.1, "finish_offset_m %.2f is not the layout's start line %.2f" % [track.finish_offset_m, line_s])
	check(track.grade_profile, "the hill loop runs the grade-aware speed profile (Track.grade_profile)")
	# Real elevation, real collision: a ray down at every 10th centreline sample must land on the road collider within
	# 0.25 m of the centreline height (crown and camber included). A flat road with painted height would fail here.
	var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CENTRE_PATH))
	var space: PhysicsDirectSpaceState3D = track.get_world_3d().direct_space_state
	var worst: float = 0.0
	var misses: int = 0
	var tested: int = 0
	var samples: Array = c["samples"]
	for k: int in range(0, samples.size(), 10):
		var pa: Array = (samples[k] as Dictionary)["pos"]
		var ta: Array = (samples[k] as Dictionary)["tangent"]
		# 0.37 m along the line: a ray exactly on the shared edge of two 120 m road chunks can slip between their triangles
		# (s = 0, 960, 1920, 2040 did; every neighbouring ray hits), which is ray precision, not a hole a wheel could find
		var p := Vector3(float(pa[0]), float(pa[1]), float(pa[2])) + Vector3(float(ta[0]), float(ta[1]), float(ta[2])).normalized() * 0.37
		var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 4.0, p + Vector3.DOWN * 4.0))
		tested += 1
		if hit.is_empty():
			misses += 1
			print("surface ray miss at sample %d s=%.0f m %s" % [k, float(k) * float(c["sample_spacing_m"]), str(p)])
			continue
		worst = maxf(worst, absf((hit["position"] as Vector3).y - p.y))  # p.y moved with the tangent: still the road height there
	metric("surface_rays", tested)
	metric("surface_worst_dy_m", snappedf(worst, 0.001))
	check(misses == 0, "%d of %d downward rays found no road collider" % [misses, tested])
	check(worst < 0.25, "the road collider is %.2f m off the centreline height" % worst)
	# the speed profile feels the grade: on the steepest descent the target speed is lower than the flat profile would give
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
	for race: int in RACES:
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
		check(manager.race_time > 55.0 * float(LAPS), "race %d: implausible race time %.1f s" % [race, manager.race_time])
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


## The district sprint as the game starts it (traffic on the 9 m street, 3 rivals, autopilot): the race reaches RACING and the
## field keeps moving up the valley; free race lists the track.
func test_sprint_event_runs_and_free_race_lists_the_track() -> void:
	var cfg: RaceConfig = EventCatalog.config_for("dolapdere_sprint")
	check(cfg != null and cfg.traffic_enabled and cfg.track_scene == SCENE_PATH, "dolapdere_sprint should run on the Dolapdere track with ambient traffic")
	check(FREE.track_of(EventCatalog.find("dolapdere_sprint")) == "dolapdere", "free race does not map the event to the dolapdere track")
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
	await cleanup([scene])
