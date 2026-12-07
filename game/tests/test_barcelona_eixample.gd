extends "res://tests/test_case.gd"
## Barcelona, track 1: "barcelona_eixample" (boulevard, chamfered grid junctions, diagonal avenue). Same CityBuilder and
## RaceManager as Istanbul; registered through the city contract (cities/barcelona/city.json).
## Scene and data checks, a 1-lap race with 5 AI cars through RaceManager (checkpoints, timing, no stuck loop, nobody
## upside down), the first city event through RaceScene (grid, AI rivals, results, retry) and the sprint with traffic.
## Run at --fixed-fps 60 (physics ticks = frames).

const SCENE_PATH: String = "res://world/barcelona_eixample/barcelona_eixample.tscn"
const RACE_SCENE_PATH: String = "res://race/race_scene.tscn"
const SPEC_PATH: String = "res://vehicles/specs/noctra_sable.tres"
const CENTRE_PATH: String = "res://assets/world/barcelona_eixample/barcelona_eixample_centerline.json"
const LAYOUT_PATH: String = "res://assets/world/barcelona_eixample/barcelona_eixample_layout.json"
const SAVE_PATH: String = "user://test_barcelona_eixample_save.json"
const HZ: float = 60.0
const LAP_MIN_M: float = 1300.0  ## config lap_range
const LAP_MAX_M: float = 1700.0
const LOAD_LIMIT_MS: float = 10000.0
const AI_COUNT: int = 5
const RACE_LIMIT_S: float = 180.0
const WALL_LIMIT_S: float = 200.0
const MAX_STUCK_TOTAL: int = 8  ## sweep limits of test_city_race
const MAX_STUCK_PER_CAR: int = 3
const MIN_UPRIGHT_Y: float = 0.5
const RACE_MAX_FRAMES: int = 60 * 240
var CAR_SKILLS: PackedFloat32Array = PackedFloat32Array([1.0, 0.97, 0.94, 0.91, 0.88])

var _results: Array[Dictionary] = []
var _finished_events: int = 0
var _laps: Array[Dictionary] = []


func _on_finished(results: Array[Dictionary]) -> void:
	_finished_events += 1
	_results = results


func _on_lap(car: ArcadeCar, lap: int, lap_time: float) -> void:
	_laps.append({"car": car, "lap": lap, "time": lap_time})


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


func test_track_is_registered_in_the_city_contract() -> void:
	CityCatalog.reload()
	var t: Dictionary = CityCatalog.track("barcelona", "bcn_eixample")
	check(not t.is_empty(), "bcn_eixample is in the Barcelona manifest")
	check(str(t.get("scene", "")) == SCENE_PATH, "manifest scene path")
	check(str(t.get("state", "")) == CityCatalog.TRACK_PLAYABLE, "bcn_eixample is playable")
	check(ResourceLoader.exists(SCENE_PATH), "scene exists")
	var eix: Array[String] = []
	for eid: String in CityCatalog.raceable_event_ids("barcelona"):
		if str(EventCatalog.find(eid)["track_id"]) == "bcn_eixample":
			eix.append(eid)
			check(str(EventCatalog.find(eid)["track"]) == SCENE_PATH, "%s runs on Eixample" % eid)
	metric("raceable_eixample_events", eix.size())
	check(eix.size() == 4, "the four Eixample events are raceable (%d)" % eix.size())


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
	check(int(st["first_row"]) >= 100, "only %d first-row buildings" % int(st["first_row"]))
	check(int(st["missing_props"]) == 0, "%d props missing" % int(st["missing_props"]))
	check(track.length > LAP_MIN_M and track.length < LAP_MAX_M, "track length %.1f m outside %.0f to %.0f" % [track.length, LAP_MIN_M, LAP_MAX_M])
	check(track.get_node("StartGrid").get_child_count() == 8, "grid has %d slots" % track.get_node("StartGrid").get_child_count())
	check(track.get_node("Checkpoints").get_child_count() >= 4, "only %d checkpoints" % track.get_node("Checkpoints").get_child_count())
	check(MaterialLibrary.report_unbound().is_empty(), "unbound materials: %s" % str(MaterialLibrary.report_unbound()))
	await cleanup([track])


func test_track_data_matches_layout() -> void:
	var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CENTRE_PATH))
	var l: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT_PATH))
	check(absf(float(c["lap_length"]) - float(l["lap_length"])) < 0.01, "centreline and layout lap length differ")
	var names: Dictionary = {}
	for s: Variant in c["samples"]:
		names[String((s as Dictionary)["district_name"])] = true
	for want: String in ["Gran Via", "Eixample Dreta", "Diagonal", "Eixample Esquerra"]:
		check(names.has(want), "district %s missing from the centreline" % want)
	check((l["racing"]["grid_slots"] as Array).size() == 8, "8 grid slots expected")
	# Barcelona's own architecture kit only: no Istanbul or generic city models in the first row.
	var kinds: Dictionary = {}
	for d: Variant in l["instances"]:
		if String((d as Dictionary)["kind"]) == "building":
			kinds[String((d as Dictionary)["asset"])] = true
	metric("building_types", kinds.size())
	check(kinds.size() >= 4, "only %d building types" % kinds.size())
	for a: String in kinds:
		check(a.begins_with("bld_bcn_"), "non-Barcelona building %s on Eixample" % a)


func test_five_ai_cars_finish_one_lap() -> void:
	var track: CityBuilder = await _load_track()
	var manager := RaceManager.new()
	manager.total_laps = 1
	add(manager)
	var cars: Array[ArcadeCar] = []
	var names: PackedStringArray = PackedStringArray()
	for i: int in AI_COUNT:
		cars.append(_make_car(CAR_SKILLS[i], i + 1))
		names.append("AI %d" % (i + 1))
	_finished_events = 0
	_results.clear()
	_laps.clear()
	manager.race_finished.connect(_on_finished)
	manager.lap_completed.connect(_on_lap)
	manager.setup(track, cars, null, names)
	manager.start_countdown()
	var limit_ticks: int = roundi(RACE_LIMIT_S * HZ)
	var ticks: int = 0
	var min_up: float = 1.0
	var t0: int = Time.get_ticks_msec()
	while manager.state != RaceManager.State.FINISHED and ticks < limit_ticks:
		await frames(1)
		ticks += 1
		for car: ArcadeCar in cars:
			min_up = minf(min_up, car.global_transform.basis.y.y)
	var wall_s: float = float(Time.get_ticks_msec() - t0) / 1000.0
	var stuck_total: int = 0
	var stuck_worst: int = 0
	for car: ArcadeCar in cars:
		var d: AIDriver = car.get_node("AIDriver") as AIDriver
		stuck_total += d.stuck_count
		stuck_worst = maxi(stuck_worst, d.stuck_count)
	metric("race_time_s", snappedf(manager.race_time, 0.01))
	metric("wall_s", snappedf(wall_s, 0.1))
	metric("stuck_total", stuck_total)
	metric("stuck_worst_car", stuck_worst)
	metric("min_upright_y", snappedf(min_up, 0.0001))
	check(manager.state == RaceManager.State.FINISHED, "5-car race did not finish in %.0f s" % RACE_LIMIT_S)
	check(_finished_events == 1, "race_finished fired %d times" % _finished_events)
	check(_results.size() == AI_COUNT, "%d cars classified, expected %d" % [_results.size(), AI_COUNT])
	var best: float = INF
	var seen: Dictionary = {}
	for r: Dictionary in _results:
		var tt: float = float(r["total_time"])
		check(is_finite(tt) and tt > 30.0, "implausible finish time %s" % str(r["total_time"]))
		best = minf(best, tt)
		check(not seen.has(int(r["position"])), "repeated position %d" % int(r["position"]))
		seen[int(r["position"])] = true
	metric("winner_time_s", snappedf(best, 0.01))
	# Finish timing: the lap signal of each car agrees with its classified total (1 lap race, countdown excluded).
	check(_laps.size() >= AI_COUNT, "only %d lap_completed signals" % _laps.size())
	for r: Dictionary in _results:
		for lp: Dictionary in _laps:
			if lp["car"] == r.get("car"):
				check(absf(float(lp["time"]) - float(r["total_time"])) < 0.2, "lap time %.2f vs total %.2f" % [float(lp["time"]), float(r["total_time"])])
	check(stuck_total <= MAX_STUCK_TOTAL, "%d stuck events, limit %d" % [stuck_total, MAX_STUCK_TOTAL])
	check(stuck_worst <= MAX_STUCK_PER_CAR, "one car needed %d recoveries (limit %d): stuck loop" % [stuck_worst, MAX_STUCK_PER_CAR])
	check(min_up > MIN_UPRIGHT_Y, "a car went upside down: min basis.y.y %.3f" % min_up)
	check(wall_s < WALL_LIMIT_S, "race took %.1f s wall-clock, limit %.0f" % [wall_s, WALL_LIMIT_S])
	var nodes: Array[Node] = [manager, track]
	for car: ArcadeCar in cars:
		nodes.append(car)
	await cleanup(nodes)


## The first Barcelona career event as the game starts it (EventCatalog.config_for through the city fallback):
## grid, AI rivals, results screen, the result recorded, then RETRY rebuilds the grid and races again.
func test_city_event_full_flow_with_results_and_retry() -> void:
	var prev_profile_path: String = GameState.save_path
	GameState.open_profile(SAVE_PATH)
	GameState.reset_profile()
	CityCatalog.dev_override = true
	var eid: String = CityCatalog.raceable_event_ids("barcelona")[1]  # the 2-lap circuit is too long: use a 1-lap event
	for e: String in CityCatalog.raceable_event_ids("barcelona"):
		if int(EventCatalog.find(e)["laps"]) == 1 and not (EventCatalog.find(e)["skills"] as Array).is_empty():
			eid = e
			break
	check(GameState.is_event_unlocked(eid) or GameState.select_city("barcelona"), "the event or the city opens in a debug build")
	var cfg: RaceConfig = EventCatalog.config_for(eid)
	check(cfg != null and cfg.track_scene == SCENE_PATH, "config for %s uses Eixample" % eid)
	cfg.autopilot = true
	cfg.traffic_enabled = false
	var scene: RaceScene = (load(RACE_SCENE_PATH) as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	add(scene)
	var shown: bool = false
	var min_up: float = 1.0
	for i: int in RACE_MAX_FRAMES:
		await frames(1)
		if scene.results_screen.visible:
			shown = true
			break
		if i % 30 == 0:
			for car: Node in scene.find_children("*", "ArcadeCar", true, false):
				min_up = minf(min_up, (car as ArcadeCar).global_transform.basis.y.y)
	check(shown, "results screen never appeared on Eixample")
	check(scene.track is CityBuilder and (scene.track as CityBuilder).layout_path.contains("barcelona_eixample"), "race scene did not load Eixample")
	check(scene.last_results.size() == cfg.opponent_count + 1, "results had %d rows, expected %d" % [scene.last_results.size(), cfg.opponent_count + 1])
	check(GameState.event_stars(eid) >= 1, "the city event result was recorded (stars %d)" % GameState.event_stars(eid))
	metric("event", eid)
	metric("scene_min_upright_y", snappedf(min_up, 0.0001))
	check(min_up > MIN_UPRIGHT_Y, "a car went upside down in the race scene")
	# Restart: back to the grid, racing again.
	scene.retry()
	await frames(600)
	check(not scene.results_screen.visible, "results still up after retry")
	check(scene.race != null and scene.race.state == RaceManager.State.RACING, "retry did not reach RACING")
	var moving: int = 0
	for car: ArcadeCar in scene.cars:
		if car.speed_kmh > 20.0:
			moving += 1
	metric("retry_cars_moving", moving)
	check(moving >= scene.cars.size() - 1, "only %d of %d cars moving after retry" % [moving, scene.cars.size()])
	CityCatalog.dev_override = false
	GameState.open_profile(prev_profile_path)
	await cleanup([scene])


## The sprint with ambient traffic: it must reach RACING with every car upright and the field moving after 15 s.
func test_sprint_with_traffic() -> void:
	var cfg: RaceConfig = EventCatalog.config_for("bcn_eixample_sprint")
	check(cfg != null and cfg.traffic_enabled and cfg.track_scene == SCENE_PATH, "bcn_eixample_sprint runs traffic on Eixample")
	cfg.autopilot = true
	var scene: RaceScene = (load(RACE_SCENE_PATH) as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	add(scene)
	await frames(720)  # 12 s: the window is 12-15 s; a car moving in a corner at one instant is not a stuck car
	var start: Dictionary = {}  ## car -> position at 12 s
	for car: ArcadeCar in scene.cars:
		start[car] = car.global_position
	var peak: Dictionary = {}  ## car -> max speed over the window, km/h
	for i: int in 180:
		await frames(1)
		for car: ArcadeCar in scene.cars:
			peak[car] = maxf(float(peak.get(car, 0.0)), car.speed_kmh)
	check(scene.race != null and scene.race.state == RaceManager.State.RACING, "sprint did not reach RACING")
	var traffic: TrafficSystem = scene.find_child("Traffic", true, false) as TrafficSystem
	check(traffic != null and traffic.cars.size() > 0, "no ambient traffic on the Eixample sprint")
	var moving: int = 0
	for car: ArcadeCar in scene.cars:
		check(car.global_transform.basis.y.dot(Vector3.UP) > 0.5, "a car is on its side or roof")
		var moved: float = car.global_position.distance_to(start[car])
		if float(peak.get(car, 0.0)) > 20.0 and moved >= 5.0:  # fast at some point AND really went somewhere: not wedged
			moving += 1
	metric("sprint_cars_moving", moving)
	metric("sprint_traffic_cars", traffic.cars.size() if traffic != null else 0)
	check(moving >= scene.cars.size() - 1, "only %d of %d cars went above 20 km/h and 5 m in 12-15 s" % [moving, scene.cars.size()])
	await cleanup([scene])
