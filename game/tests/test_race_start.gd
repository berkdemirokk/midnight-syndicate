extends "res://tests/test_case.gd"
## The first 15 s of a race on Bogaz: the player starts mid-grid, rivals launch with their own reaction and wheelspin, only a small
## early-race pack effect (AIDriver) trims a runaway leader, so the player has cars to fight; the camera gives GO a push. The race runs on a temporary profile: nothing is written to the save.

const SCENE: String = "res://race/race_scene.tscn"
const TEMP_SAVE: String = "user://test_race_start_save.json"
const WATCH_S: float = 15.0
const MAX_LEADER_AHEAD_M: float = 95.0  ## the leader may not run further than this from the player in the first 15 s (was 99 m, then 70; 95 since the starter's softer pace of 2026-12-15, directive #055: 0-100 in 4.8 s instead of 3.1 s, measured 88 m against a mixed-class field, was 45 m)
const MAX_SPREAD_M: float = 125.0  ## nor the whole field be wider than this (was 100 m with the player last; without the old pack effect it is 78 m). 90 until the feel pass 2026-12-08: the field now runs ~200 km/h at 8 s, 115-119 m measured = ~2 s nose to tail
const MIN_PLACE_CHANGES: int = 1  ## the player moves through the field at least this often (was 0: 6th for 15 s, then 2; 1 since the starter's softer pace of 2026-12-15: the stand-in is slower off the line, measured 1)
const PACK_BOUNDS_PCT: float = 0.03  ## the pack effect never trims more than this share of target speed nor gives more than 0.02


func test_pack_effect_holds_a_leader_back_then_fades() -> void:
	var d := AIDriver.new()
	check(is_equal_approx(d.get_pack_factor(), 1.0) and is_equal_approx(d.get_pack_throttle(), 1.0), "without a reference car there is no pack effect")
	d.set_reference_gap(-d.pack_free_m - d.pack_span_m)  # a rival far ahead of the player
	check_range(d.get_pack_factor(), 1.0 - d.pack_lead_slow - 0.0001, 1.0 - d.pack_lead_slow + 0.0001, "target speed factor of a far leader")
	check_range(d.get_pack_throttle(), 1.0 - d.pack_lead_throttle - 0.0001, 1.0 - d.pack_lead_throttle + 0.0001, "throttle factor of a far leader")
	d.set_reference_gap(-d.pack_free_m * 0.5)  # inside the free gap
	check(is_equal_approx(d.get_pack_factor(), 1.0) and is_equal_approx(d.get_pack_throttle(), 1.0), "a rival close to the player is not held back")
	d.set_reference_gap(d.pack_free_m + d.pack_span_m)  # a rival far behind the player
	check_range(d.get_pack_factor(), 1.0 + d.pack_chase_boost - 0.0001, 1.0 + d.pack_chase_boost + 0.0001, "target speed factor of a rival far behind")
	check(is_equal_approx(d.get_pack_throttle(), 1.0), "a rival behind keeps full throttle")
	d.set_reference_gap(-d.pack_free_m - d.pack_span_m)
	d._race_t = (d.pack_full_s + d.pack_end_s) * 0.5
	check_range(d.get_pack_factor(), 1.0 - d.pack_lead_slow * 0.5 - 0.0001, 1.0 - d.pack_lead_slow * 0.5 + 0.0001, "half way through the fade")
	d._race_t = d.pack_end_s
	check(is_equal_approx(d.get_pack_factor(), 1.0) and is_equal_approx(d.get_pack_throttle(), 1.0), "the pack effect is gone after pack_end_s")
	d.free()


func test_pack_effect_is_small_bounded_and_ends_early() -> void:
	var d := AIDriver.new()
	check(d.pack_lead_slow <= PACK_BOUNDS_PCT + 0.0001 and d.pack_chase_boost <= 0.02 + 0.0001, "the pack effect stays within 3 % / 2 % of target speed")
	check(is_zero_approx(d.pack_lead_throttle), "the launch throttle of a leader is not cut")
	check(d.pack_end_s <= 15.0, "the pack effect is over after 15 s")
	d.free()


func test_launch_reaction_and_wheelspin_vary_per_driver() -> void:
	var d := AIDriver.new()
	d._launch_react = 0.2
	d._launch_cap = 0.9
	d._race_t = 0.1
	check(is_zero_approx(d.launch_throttle()), "no throttle while the driver reacts to GO")
	d._race_t = 0.5
	check_range(d.launch_throttle(), 0.899, 0.901, "wheelspin cap after the reaction")
	d._race_t = 0.2 + d.launch_grip_s + 0.1
	check(is_equal_approx(d.launch_throttle(), 1.0), "full throttle after the launch")
	var react: Array[float] = []
	for seed_i: int in range(1, 7):
		var x := AIDriver.new()
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_i
		rng.randf()
		rng.randf()
		react.append(rng.randf() * x.launch_react_max_s)
		x.free()
	var lo: float = react.min()
	var hi: float = react.max()
	check(hi - lo > 0.05 and hi <= 0.3001, "six grid seeds react at different times within launch_react_max_s (%.2f..%.2f)" % [lo, hi])
	d.free()


func test_grid_slots_put_the_player_mid_grid() -> void:
	check(str(RaceManager.grid_slots(6, 5, -1)) == "[0, 1, 2, 3, 4, 5]", "player last: the old grid")
	check(str(RaceManager.grid_slots(6, 5, 3)) == "[0, 1, 2, 4, 5, 3]", "player 4th: the rivals keep their order around the player")
	check(str(RaceManager.grid_slots(6, 5, 0)) == "[1, 2, 3, 4, 5, 0]", "player on pole")
	check(str(RaceManager.grid_slots(6, 5, 9)) == "[0, 1, 2, 3, 4, 5]", "a slot outside the grid keeps the player last")
	check(str(RaceManager.grid_slots(4, -1, 2)) == "[0, 1, 2, 3]", "no player car: plain order")
	var cfg := RaceConfig.new()
	check(cfg.resolved_player_slot(5) == 3, "a five-rival race starts the player 4th")
	check(cfg.resolved_player_slot(1) == 1 and cfg.resolved_player_slot(0) == 0, "tiny grids")
	cfg.player_grid_slot = -1
	check(cfg.resolved_player_slot(5) == -1, "-1 keeps the last slot")
	cfg.player_grid_slot = -2
	cfg.mode = RaceConfig.MODE_DRIFT
	check(cfg.resolved_player_slot(5) == -1, "drift keeps the last slot")
	cfg.mode = RaceConfig.MODE_RACE
	cfg.net_hold_grid = true
	check(cfg.resolved_player_slot(5) == -1, "online keeps the last slot")

func test_launch_envelope_peaks_early_and_settles() -> void:
	var cam := ChaseCamera.new()
	check(is_zero_approx(cam.launch_envelope()), "no launch push before GO")
	cam._launch_clock = 0.0
	check(is_zero_approx(cam.launch_envelope()), "the push builds up, it does not start with a step")
	var peak: float = 0.0
	var peak_t: float = 0.0
	for i: int in 300:
		cam._launch_clock = float(i) * 0.01
		var e: float = cam.launch_envelope()
		if e > peak:
			peak = e
			peak_t = cam._launch_clock
	check_range(peak, 0.99, 1.01, "launch envelope peak")
	check_range(peak_t, 0.08, 0.3, "launch envelope peak time (s)")
	cam._launch_clock = 2.5
	check(cam.launch_envelope() < 0.05, "the push has settled after 2.5 s")
	cam.free()


func test_bogaz_field_stays_bunched_for_the_first_15_seconds() -> void:
	var old_path: String = GameState.save_path
	var old_profile: Dictionary = GameState.profile.duplicate(true)
	GameState.open_profile(TEMP_SAVE)
	GameState.reset_profile()
	var cfg := RaceConfig.new()
	cfg.use_garage_paint = false
	cfg.autopilot = true
	cfg.laps = 2
	cfg.opponent_count = 5
	cfg.track_scene = "res://world/istanbul_bogaz/istanbul_bogaz.tscn"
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
	var changes: Array[int] = []
	if scene.race != null:
		check(scene.race.get_position(scene.player) == 4, "the player starts 4th on a six-car grid, got %d" % scene.race.get_position(scene.player))
		scene.race.position_changed.connect(func(car: ArcadeCar, place: int) -> void:
			if car == scene.player:
				changes.append(place))
		var worst_leader: float = 0.0
		var worst_spread: float = 0.0
		for i: int in int(WATCH_S * 60.0):
			await frames(1)
			var hi: float = -INF
			var lo: float = INF
			var mine: float = 0.0
			for st: Dictionary in scene.race.get_standings():
				hi = maxf(hi, float(st["distance"]))
				lo = minf(lo, float(st["distance"]))
				if st["car"] == scene.player:
					mine = float(st["distance"])
			worst_leader = maxf(worst_leader, hi - mine)
			worst_spread = maxf(worst_spread, hi - lo)
		metric("race_start_worst_leader_ahead_m", snappedf(worst_leader, 0.1))
		metric("race_start_worst_spread_m", snappedf(worst_spread, 0.1))
		metric("race_start_player_place_changes", changes.size())
		check(worst_leader <= MAX_LEADER_AHEAD_M, "the leader got %.0f m clear of the player in the first %.0f s (limit %.0f)" % [worst_leader, WATCH_S, MAX_LEADER_AHEAD_M])
		check(worst_spread <= MAX_SPREAD_M, "the field spread to %.0f m in the first %.0f s (limit %.0f)" % [worst_spread, WATCH_S, MAX_SPREAD_M])
		check(changes.size() >= MIN_PLACE_CHANGES, "the player changed place %d times in the first %.0f s (need %d)" % [changes.size(), WATCH_S, MIN_PLACE_CHANGES])
	await cleanup([scene])
	GameState.open_profile(old_path)
	GameState.profile = old_profile
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_SAVE))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_SAVE + ".bak"))
