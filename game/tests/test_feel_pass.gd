extends "res://tests/test_case.gd"
## Feel pass: steering reversal time (PlayerDriver.steer_step) and retry grid timing (RaceScene).
## Steady-state steer is untouched; only the transition time changes.

const DT: float = 1.0 / 60.0
const TURN_RATE_150KMH: float = 3.1  ## lerp(6.0, 2.2, 150 / 286)
const CENTRE_MULT: float = 2.5


## Ticks until current reaches target using the pre-change rule (centre rate only when the target is 0).
func _ticks_old(start: float, target: float, rate: float) -> int:
	var s: float = start
	var n: int = 0
	var r: float = rate * (CENTRE_MULT if target == 0.0 else 1.0)
	while not is_equal_approx(s, target) and n < 600:
		s = move_toward(s, target, r * DT)
		n += 1
	return n


func _ticks_new(start: float, target: float, rate: float) -> int:
	var s: float = start
	var n: int = 0
	while not is_equal_approx(s, target) and n < 600:
		s = PlayerDriver.steer_step(s, target, rate, CENTRE_MULT, DT)
		n += 1
	return n


func test_reversal_is_faster_than_before() -> void:
	var old_n: int = _ticks_old(1.0, -1.0, TURN_RATE_150KMH)
	var new_n: int = _ticks_new(1.0, -1.0, TURN_RATE_150KMH)
	metric("reversal_ticks_old_150kmh", old_n)
	metric("reversal_ticks_new_150kmh", new_n)
	check(new_n < old_n, "reversal not faster: %d vs %d ticks" % [new_n, old_n])
	check_range(float(new_n) * DT, 0.40, 0.50, "reversal time s at 150 km/h")
	check_range(float(old_n) * DT, 0.60, 0.70, "old reversal time s at 150 km/h")


func test_steady_state_and_other_transitions_unchanged() -> void:
	# Steady state: a held target is reached exactly, never overshot.
	var s: float = 0.0
	for i: int in 200:
		s = PlayerDriver.steer_step(s, 1.0, 4.0, CENTRE_MULT, DT)
		check(s <= 1.0, "overshoot %.3f" % s)
	check(is_equal_approx(s, 1.0), "held steer does not reach lock: %.3f" % s)
	# Turn-in from centre and release to centre keep their old tick counts.
	check(_ticks_new(0.0, 1.0, 4.0) == _ticks_old(0.0, 1.0, 4.0), "turn-in time changed")
	check(_ticks_new(1.0, 0.0, 4.0) == _ticks_old(1.0, 0.0, 4.0), "centring time changed")
	# Same side, smaller target: still the build rate (unchanged).
	check(_ticks_new(1.0, 0.5, 4.0) == _ticks_old(1.0, 0.5, 4.0), "partial release changed")
	# Monotone toward the target across a reversal, one-tick step never exceeds the centre rate.
	var c: float = 1.0
	var prev: float = c
	for i: int in 100:
		c = PlayerDriver.steer_step(c, -1.0, 3.0, CENTRE_MULT, DT)
		check(c <= prev + 0.000001, "reversal not monotone")
		check(absf(c - prev) <= 3.0 * CENTRE_MULT * DT + 0.000001, "step above centre rate")
		prev = c
	check(is_equal_approx(c, -1.0), "reversal does not end at the new lock")


func test_retry_skips_warmup_and_shortens_grid_beat() -> void:
	var a := RaceConfig.new()
	var b := RaceConfig.new()
	var key_a: String = RaceScene.warm_key(a)
	check(key_a == RaceScene.warm_key(b), "same config gives different warm key")
	check(not RaceScene.warm_needed(key_a, key_a), "warmed config still wants a warm-up")
	check(RaceScene.warm_needed(key_a, ""), "cold scene must warm up")
	b.time_of_day = "day"
	check(RaceScene.warm_needed(RaceScene.warm_key(b), key_a), "other hour must warm up again")
	b = RaceConfig.new()
	b.reverse_route = true
	check(RaceScene.warm_needed(RaceScene.warm_key(b), key_a), "reversed route must warm up again")
	var left: float = RaceScene.GRID_BEAT_S - RaceScene.retry_grid_t()
	metric("retry_grid_beat_s", left)
	metric("normal_grid_beat_s", RaceScene.GRID_BEAT_S)
	check_range(left, 0.4, 0.6, "retry grid beat left")


func _frames_on_grid(scene: RaceScene) -> int:
	var n: int = 0
	while scene.race.state == RaceManager.State.GRID and n < 300:
		await frames(1)
		n += 1
	return n


func test_retry_scene_starts_countdown_sooner() -> void:
	var cfg := RaceConfig.new()
	cfg.laps = 1
	cfg.opponent_count = 1
	var scene: RaceScene = (load("res://race/race_scene.tscn") as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	add(scene)
	await frames(1)
	var first: int = await _frames_on_grid(scene)
	scene.retry()
	await frames(3)  # retry() builds the new race one frame after the old world is freed (gap audit row 2)
	check(scene.race.state == RaceManager.State.GRID, "retry not on the grid")
	var again: int = await _frames_on_grid(scene)
	metric("first_race_grid_frames", first)
	metric("retry_grid_frames", again)
	check(first >= 80, "first race grid beat is %d frames, expected about 90" % first)
	check(again <= 40, "retry waited %d frames on the grid, expected about 30" % again)
	await cleanup([scene])
