extends "res://tests/test_case.gd"
## The first 15 s of a race on Bogaz: the field stays bunched (the early-race pack effect of AIDriver) so the player has
## cars to fight, and the camera gives GO a push. The race runs on a temporary profile: nothing is written to the save.

const SCENE: String = "res://race/race_scene.tscn"
const TEMP_SAVE: String = "user://test_race_start_save.json"
const WATCH_S: float = 15.0
const MAX_LEADER_AHEAD_M: float = 70.0  ## the leader may not run further than this from the player in the first 15 s (was 99 m)
const MAX_SPREAD_M: float = 75.0  ## nor the whole field be wider than this (was 100 m)
const MIN_PLACE_CHANGES: int = 2  ## the player moves through the field at least this often (was 0: 6th for 15 s)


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
