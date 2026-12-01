extends "res://tests/test_case.gd"
## Barcelona tracks 2-4 (Montjuic, Garraf, Sitges) on the shared CityBuilder, registered in cities/barcelona/city.json.
## Per track: the scene builds with real content (first row, grid, checkpoints, no missing props, lap in range), the
## coast tracks have their sea side, and 5 AI cars finish one lap through RaceManager (classification, finite times,
## no stuck loop, nobody upside down). One city event per track runs through RaceScene to the results screen.
## Run at --fixed-fps 60.

const SPEC_PATH: String = "res://vehicles/specs/noctra_sable.tres"
const RACE_SCENE_PATH: String = "res://race/race_scene.tscn"
const HZ: float = 60.0
const AI_COUNT: int = 5
const RACE_LIMIT_S: float = 200.0
const MAX_STUCK_TOTAL: int = 8
const MAX_STUCK_PER_CAR: int = 3
const MIN_UPRIGHT_Y: float = 0.5
const RACE_MAX_FRAMES: int = 60 * 260
const SAVE_PATH: String = "user://test_barcelona_tracks_save.json"
## track id -> [scene, centreline, lap min, lap max, min sea samples, first 1-lap event]
const TRACKS: Dictionary = {
	"bcn_montjuic": ["res://world/barcelona_montjuic/barcelona_montjuic.tscn", "res://assets/world/barcelona_montjuic/barcelona_montjuic_centerline.json", 1300.0, 1800.0, 0, "bcn_montjuic_climb"],
	"bcn_garraf": ["res://world/barcelona_garraf/barcelona_garraf.tscn", "res://assets/world/barcelona_garraf/barcelona_garraf_centerline.json", 1500.0, 2100.0, 200, "bcn_garraf_run"],
	"bcn_sitges": ["res://world/barcelona_sitges/barcelona_sitges.tscn", "res://assets/world/barcelona_sitges/barcelona_sitges_centerline.json", 1400.0, 1900.0, 150, "bcn_sitges_boulevard"],
}
var CAR_SKILLS: PackedFloat32Array = PackedFloat32Array([1.0, 0.97, 0.94, 0.91, 0.88])
var _results: Array[Dictionary] = []
var _finished_events: int = 0


func _on_finished(results: Array[Dictionary]) -> void:
	_finished_events += 1
	_results = results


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


func test_tracks_registered_and_built() -> void:
	CityCatalog.reload()
	for tid: String in TRACKS:
		var info: Array = TRACKS[tid]
		var t: Dictionary = CityCatalog.track("barcelona", tid)
		check(str(t.get("scene", "")) == info[0], "%s scene in the manifest" % tid)
		check(str(t.get("state", "")) == CityCatalog.TRACK_PLAYABLE, "%s is playable" % tid)
		var track: CityBuilder = (load(str(info[0])) as PackedScene).instantiate() as CityBuilder
		add(track)
		await frames(1)
		var st: Dictionary = track.stats
		metric(tid + "_first_row", int(st["first_row"]))
		metric(tid + "_length_m", snappedf(track.length, 0.1))
		check(int(st["first_row"]) >= 60, "%s: only %d first-row buildings" % [tid, int(st["first_row"])])
		check(int(st["missing_props"]) == 0, "%s: %d props missing" % [tid, int(st["missing_props"])])
		check(track.length > float(info[2]) and track.length < float(info[3]), "%s length %.1f outside range" % [tid, track.length])
		check(track.get_node("StartGrid").get_child_count() == 8, "%s grid slots" % tid)
		check(track.get_node("Checkpoints").get_child_count() >= 4, "%s checkpoints" % tid)
		var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(str(info[1])))
		var water: int = 0
		for e: Variant in c["edges"]:
			if (e as Dictionary)["open_water_side"] == "left":
				water += 1
		metric(tid + "_sea_samples", water)
		check(water >= int(info[4]), "%s: %d sea-side samples, want >= %d" % [tid, water, int(info[4])])
		await cleanup([track])


func _race(tid: String) -> void:
	var info: Array = TRACKS[tid]
	var track: CityBuilder = (load(str(info[0])) as PackedScene).instantiate() as CityBuilder
	add(track)
	var manager := RaceManager.new()
	manager.total_laps = 1
	add(manager)
	var cars: Array[ArcadeCar] = []
	var names: PackedStringArray = PackedStringArray()
	for i: int in AI_COUNT:
		cars.append(_make_car(CAR_SKILLS[i], i + 11))
		names.append("AI %d" % (i + 1))
	_finished_events = 0
	_results.clear()
	manager.race_finished.connect(_on_finished)
	manager.setup(track, cars, null, names)
	manager.start_countdown()
	var ticks: int = 0
	var min_up: float = 1.0
	while manager.state != RaceManager.State.FINISHED and ticks < roundi(RACE_LIMIT_S * HZ):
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
	metric(tid + "_race_time_s", snappedf(manager.race_time, 0.01))
	metric(tid + "_stuck_total", stuck_total)
	metric(tid + "_min_upright_y", snappedf(min_up, 0.0001))
	check(manager.state == RaceManager.State.FINISHED, "%s: race did not finish in %.0f s" % [tid, RACE_LIMIT_S])
	check(_finished_events == 1, "%s: race_finished fired %d times" % [tid, _finished_events])
	check(_results.size() == AI_COUNT, "%s: %d classified" % [tid, _results.size()])
	for r: Dictionary in _results:
		check(is_finite(float(r["total_time"])) and float(r["total_time"]) > 30.0, "%s: implausible time %s" % [tid, str(r["total_time"])])
	check(stuck_total <= MAX_STUCK_TOTAL and stuck_worst <= MAX_STUCK_PER_CAR, "%s: stuck %d (worst car %d)" % [tid, stuck_total, stuck_worst])
	check(min_up > MIN_UPRIGHT_Y, "%s: a car went upside down (%.3f)" % [tid, min_up])
	var nodes: Array[Node] = [manager, track]
	for car: ArcadeCar in cars:
		nodes.append(car)
	await cleanup(nodes)


func test_montjuic_five_ai_lap() -> void:
	await _race("bcn_montjuic")


func test_garraf_five_ai_lap() -> void:
	await _race("bcn_garraf")


func test_sitges_five_ai_lap() -> void:
	await _race("bcn_sitges")


## One city event per track as the game starts it: results screen and a recorded result.
func test_events_reach_results() -> void:
	var prev: String = GameState.save_path
	GameState.open_profile(SAVE_PATH)
	GameState.reset_profile()
	CityCatalog.dev_override = true
	for tid: String in TRACKS:
		var eid: String = str(TRACKS[tid][5])
		var cfg: RaceConfig = EventCatalog.config_for(eid)
		check(cfg != null and cfg.track_scene == str(TRACKS[tid][0]), "%s config on its track" % eid)
		if cfg == null:
			continue
		cfg.autopilot = true
		cfg.laps = 1
		cfg.traffic_enabled = false
		var scene: RaceScene = (load(RACE_SCENE_PATH) as PackedScene).instantiate() as RaceScene
		scene.config = cfg
		add(scene)
		var shown: bool = false
		for i: int in RACE_MAX_FRAMES:
			await frames(1)
			if scene.results_screen.visible:
				shown = true
				break
		check(shown, "%s: results screen never appeared" % eid)
		check(scene.last_results.size() == cfg.opponent_count + 1, "%s: %d result rows" % [eid, scene.last_results.size()])
		check(GameState.event_stars(eid) >= 1, "%s: result recorded" % eid)
		await cleanup([scene])
	CityCatalog.dev_override = false
	GameState.open_profile(prev)
