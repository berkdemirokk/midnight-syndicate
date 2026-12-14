extends "res://tests/test_case.gd"
## Race start on a track whose painted start/finish line is not at progress 0 (Dolapdere: finish_offset_m > 0).
## 2026-12-07: AIDriver tested "behind the line" against progress 0, so on Dolapdere, Taksim and Nisantasi no car held its grid
## lane, all six steered for the racing line at GO, the two grid columns merged and the autopilot braked from 44 to 25 km/h
## two seconds in (evidence/race_start/gameplay_before vs gameplay_after). Also: the autopilot stand-in makes a perfect start
## and no rival does (ArcadeCar.LAUNCH_*), and the HUD reads it.

const SCENE: String = "res://race/race_scene.tscn"
const TEMP_SAVE: String = "user://test_grid_hold_save.json"
const HOLD_WATCH_S: float = 1.5  ## every car is still inside its grid lane after this long (the autopilot holds 30 m, rivals 150 m)
const MAX_LANE_DRIFT_M: float = 0.6  ## lateral move allowed in that time (the grid columns are 3.2-3.8 m apart)


func test_dolapdere_grid_holds_lanes_and_the_stand_in_launches_perfect() -> void:
	var old_path: String = GameState.save_path
	var old_profile: Dictionary = GameState.profile.duplicate(true)
	GameState.open_profile(TEMP_SAVE)
	GameState.reset_profile()
	var cfg := RaceConfig.new()
	cfg.use_garage_paint = false
	cfg.autopilot = true
	cfg.laps = 2
	cfg.opponent_count = 5
	cfg.track_scene = "res://world/istanbul_dolapdere/istanbul_dolapdere.tscn"
	cfg.car_scene = "res://vehicles/noctra_sable/noctra_sable.tscn"
	cfg.car_spec_path = "res://vehicles/specs/noctra_sable.tres"
	cfg.time_of_day = "night"
	cfg.rival_mix = true
	var scene: RaceScene = (load(SCENE) as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	add(scene)
	var n: int = 0
	while n < 3600 and (scene.race == null or scene.race.state != RaceManager.State.RACING):
		await frames(1)
		n += 1
	check(scene.race != null and scene.race.state == RaceManager.State.RACING, "the race never started")
	if scene.race != null and scene.race.state == RaceManager.State.RACING:
		check(scene.track.get_finish_s() > 10.0, "Dolapdere's line is off progress 0 (finish_s %.1f): the case this test pins" % scene.track.get_finish_s())
		var grid_lat: Dictionary = {}
		for car: ArcadeCar in scene.cars:
			var d: AIDriver = _driver(scene, car)
			check(d != null and d._grid_hold, "%s holds its grid lane at GO" % car.name)
			grid_lat[car] = scene.track.get_lateral_offset(car.global_position)
			check(car.launch_perfect == (car == scene.player), "%s launch_perfect %s (only the autopilot stand-in presses on the red lamp)" % [car.name, car.launch_perfect])
		check(scene.hud.get_readout().get("perfect_start", false), "the HUD shows the perfect start")
		await frames(roundi(HOLD_WATCH_S * 60.0))
		var worst: float = 0.0
		for car: ArcadeCar in scene.cars:
			worst = maxf(worst, absf(scene.track.get_lateral_offset(car.global_position) - float(grid_lat[car])))
		metric("grid_hold_worst_lane_drift_m", snappedf(worst, 0.01))
		var dot: float = (scene.hud.get("_minimap").get("_dot_t") as PackedFloat32Array)[0]
		var here: float = scene.track.get_progress(scene.player.global_position) / scene.track.length
		check(absf(wrapf(dot - here, -0.5, 0.5)) < 0.01, "the minimap arrow stands at %.3f of the loop, the car at %.3f" % [dot, here])
		check(worst <= MAX_LANE_DRIFT_M, "a car left its grid lane by %.2f m in the first %.1f s (limit %.1f)" % [worst, HOLD_WATCH_S, MAX_LANE_DRIFT_M])
	await cleanup([scene])
	GameState.open_profile(old_path)
	GameState.profile = old_profile
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_SAVE))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_SAVE + ".bak"))


func _driver(scene: RaceScene, car: ArcadeCar) -> AIDriver:
	if car == scene.player:
		return scene.player_ai
	return car.get_node_or_null("AIDriver") as AIDriver
