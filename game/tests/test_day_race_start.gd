extends "res://tests/test_case.gd"
## Day race start: the default first race (Bogaz, night, 5 rivals, autopilot 0.97 player, mid-grid) for 20 s after GO.
## Writes a 0.1 s timeline (place, speed, forward speed, drive gear, shown gear, throttle, every car, player hits) to
## evidence/day/race_start_timeline.json and checks the start targets: top 3 at 10 s, gear 2 before 70 km/h, and the gear
## readout never shows gear 1 above its real top. The race runs on a temporary profile: nothing is written to the save.

const SCENE: String = "res://race/race_scene.tscn"
const SPEC_PATH: String = "res://vehicles/specs/noctra_sable.tres"
const TEMP_SAVE: String = "user://test_day_race_start_save.json"
const WATCH_S: float = 20.0
const SAMPLE_TICKS: int = 6  ## 0.1 s at 60 Hz
const SKILL: float = 0.97
const RANK_AT_10S_MAX: int = 3
const GEAR2_BEFORE_KMH: float = 70.0
const GEAR_TOP_TOL_KMH: float = 1.0  ## the readout may lag the physics by a frame: 1 km/h of slack


func _run_start() -> Dictionary:
	var old_path: String = GameState.save_path
	var old_profile: Dictionary = GameState.profile.duplicate(true)
	GameState.open_profile(TEMP_SAVE)
	GameState.reset_profile()
	var cfg := RaceConfig.new()
	cfg.use_garage_paint = false
	cfg.autopilot = true
	cfg.autopilot_skill = SKILL
	cfg.laps = 2
	cfg.opponent_count = 5
	cfg.track_scene = "res://world/istanbul_bogaz/istanbul_bogaz.tscn"
	cfg.car_scene = "res://vehicles/noctra_sable/noctra_sable.tscn"
	cfg.car_spec_path = SPEC_PATH
	cfg.time_of_day = "night"  ## the RaceConfig default, the first race the player sees (not a daytime race)
	cfg.rival_mix = true
	var scene: RaceScene = (load(SCENE) as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	add(scene)
	var n: int = 0
	while n < 3600 and (scene.race == null or scene.race.state != RaceManager.State.RACING):
		await frames(1)
		n += 1
	var rows: Array = []
	var hits: Array = []
	var car: ArcadeCar = scene.player
	car.hit.connect(func(impulse: float, _p: Vector3) -> void:
		hits.append({"t": snappedf(float(rows.size()) * SAMPLE_TICKS / 60.0, 0.1), "impulse": snappedf(impulse, 1.0)}))
	for tick: int in int(WATCH_S * 60.0):
		await frames(1)
		if tick % SAMPLE_TICKS != SAMPLE_TICKS - 1:
			continue
		rows.append({
			"t": snappedf(float(rows.size() + 1) * SAMPLE_TICKS / 60.0, 0.1),
			"place": scene.race.get_position(car),
			"kmh": snappedf(car.speed_kmh, 0.1),
			"fwd_kmh": snappedf(car.forward_speed * 3.6, 0.1),
			"gear": car.gear,
			"shown": RaceHUD.shown_gear(car.gear, car.forward_speed * 3.6, car.spec),
			"throttle": snappedf(car.input.throttle, 0.01),
			"field": _field(scene),
		})
	var started: bool = scene.race != null and scene.race.state == RaceManager.State.RACING
	await cleanup([scene])
	GameState.open_profile(old_path)
	GameState.profile = old_profile
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_SAVE))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_SAVE + ".bak"))
	return {"rows": rows, "hits": hits, "scene_ok": started}


## Every car in standings order: name, place, speed and drive gear (the timeline's field, for the evidence file).
func _field(scene: RaceScene) -> Array:
	var out: Array = []
	for st: Dictionary in scene.race.get_standings():
		var c: ArcadeCar = st["car"]
		out.append({"n": st["name"], "place": st["place"], "kmh": snappedf(c.speed_kmh, 0.1), "gear": c.gear, "throttle": snappedf(c.input.throttle, 0.01)})
	return out


func _row_at(rows: Array, t: float) -> Dictionary:
	var best: Dictionary = {}
	for r: Dictionary in rows:
		if float(r["t"]) <= t + 0.001:
			best = r
	return best


func test_race_start_timeline_and_targets() -> void:
	var res: Dictionary = await _run_start()
	var rows: Array = res["rows"]
	check(res["scene_ok"] and rows.size() > 100, "the race never started")
	if rows.is_empty():
		return
	var spec: CarSpec = load(SPEC_PATH) as CarSpec
	# Gear 1's top is its upshift speed (the gearbox shifts there), not the redline speed.
	var gear1_top_kmh: float = spec.upshift_rpm_norm * spec.redline_rpm * TAU / 60.0 * spec.wheel_radius_rear / (spec.gear_ratios[0] * spec.final_drive) * 3.6
	var r10: Dictionary = _row_at(rows, 10.0)
	var gear2_kmh: float = -1.0
	var gear1_over_top: float = 0.0  ## most forward km/h a gear-1 drive row has above gear 1's upshift speed
	var readout_below_drive: int = 0  ## rows where the readout shows a lower gear than the drive gear (must stay 0)
	var best_place: int = 99
	for r: Dictionary in rows:
		best_place = mini(best_place, int(r["place"]))
		if gear2_kmh < 0.0 and int(r["shown"]) >= 2:
			gear2_kmh = float(r["kmh"])
		if int(r["shown"]) < int(r["gear"]):
			readout_below_drive += 1
		if int(r["gear"]) == 1:
			gear1_over_top = maxf(gear1_over_top, float(r["fwd_kmh"]) - gear1_top_kmh)
	metric("day_rank_at_10s", r10.get("place", 0))
	metric("day_kmh_at_10s", r10.get("kmh", 0.0))
	metric("day_gear_at_10s", r10.get("shown", 0))
	metric("day_first_gear2_kmh", gear2_kmh)
	metric("day_gear1_top_kmh", snappedf(gear1_top_kmh, 0.1))
	metric("day_gear1_over_top_kmh", snappedf(gear1_over_top, 0.1))
	metric("day_best_place_20s", best_place)
	metric("day_hits", res["hits"].size())
	var out_dir: String = ProjectSettings.globalize_path("res://").path_join("../evidence/day").simplify_path()
	DirAccess.make_dir_recursive_absolute(out_dir)
	var f := FileAccess.open(out_dir.path_join("race_start_timeline.json"), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"rows": rows, "hits": res["hits"]}, "\t"))
		f.close()
	check(int(r10.get("place", 99)) <= RANK_AT_10S_MAX, "player place at 10 s is %s, want top %d" % [str(r10.get("place", 0)), RANK_AT_10S_MAX])
	check(gear2_kmh >= 0.0 and gear2_kmh < GEAR2_BEFORE_KMH, "first gear 2 at %.1f km/h, want below %.0f" % [gear2_kmh, GEAR2_BEFORE_KMH])
	check(readout_below_drive == 0, "the readout showed a lower gear than the drive gear in %d rows" % readout_below_drive)
	check(gear1_over_top <= GEAR_TOP_TOL_KMH, "gear 1 driven at %.1f km/h forward, above its upshift speed %.1f" % [gear1_over_top + gear1_top_kmh, gear1_top_kmh])


func test_gear_readout_never_shows_gear_one_above_its_top() -> void:
	var spec: CarSpec = load(SPEC_PATH) as CarSpec
	var top1: float = spec.upshift_rpm_norm * spec.redline_rpm * TAU / 60.0 * spec.wheel_radius_rear / (spec.gear_ratios[0] * spec.final_drive) * 3.6
	check(RaceHUD.shown_gear(1, top1 - 1.0, spec) == 1, "gear 1 just under its upshift speed reads 1")
	check(RaceHUD.shown_gear(1, top1 + 1.0, spec) == 2, "gear 1 above its upshift speed reads 2")
	check(RaceHUD.shown_gear(1, 200.0, spec) >= 3, "a fast slide in gear 1 climbs the readout, it does not stop at 2")
	check(RaceHUD.shown_gear(spec.gear_ratios.size(), 400.0, spec) == spec.gear_ratios.size(), "the readout stops at the top gear")
	check(RaceHUD.shown_gear(0, 50.0, spec) == 0, "reverse or neutral is not raised")
	check(RaceHUD.shown_gear(2, 0.0, null) == 2, "no spec: the drive gear as is")
