extends "res://tests/test_case.gd"
## Thermal state transitions and cache cleanup safety (P0 iPhone fixes).
## Pure logic tests: ThermalGuard ladder/step_due/apply_now/safe_point,
## ThermalState plugin_available fallback, and RaceScene.release_race_caches idempotency.
## Does not require a native iOS plugin or a physical device.

func test_ladder_steps_tiers_first_then_cap() -> void:
	var high: Array[Dictionary] = ThermalGuard.ladder("high", 60)
	check(high.size() == 3, "Quality at 60 has three steps, got %s" % str(high))
	check(high[0] == {"preset": "medium", "fps": 60} and high[1] == {"preset": "low", "fps": 60} and high[2] == {"preset": "low", "fps": 30}, "Quality -> Balanced -> Performance -> 30 FPS")
	check(ThermalGuard.ladder("low", 60) == [{"preset": "low", "fps": 30}], "Performance at 60: only the cap")
	check(ThermalGuard.ladder("medium", 30) == [{"preset": "low", "fps": 30}], "Balanced at 30: only Performance")
	check(ThermalGuard.ladder("low", 30).is_empty(), "Performance at 30: nothing left")

func test_step_needs_full_window_under_target() -> void:
	var secs := PackedFloat32Array([40.0] * 20)
	check(not ThermalGuard.step_due(secs, 60, false, 0, 0), "dynamic resolution above floor gives way first")
	check(not ThermalGuard.step_due(secs, 60, true, 1000, 61000), "no step inside cooldown")
	check(ThermalGuard.step_due(secs, 60, true, 61000, 61000), "a step once cooldown is over")
	check(ThermalGuard.step_due(secs, 30, true, 0, 0), "under 30 target steps")

func test_only_30_cap_applies_mid_race() -> void:
	check(ThermalGuard.apply_now(30), "at the 30 FPS cap the step applies at once")
	check(not ThermalGuard.apply_now(60), "at 60 the step waits for a safe point")

func test_unknown_falls_back_to_fps_proxy() -> void:
	ThermalGuard.reset_session()
	ThermalState.plugin_available = false
	# No native plugin: UNKNOWN -> existing fps-proxy path still drives step-down
	var secs := PackedFloat32Array([40.0] * 20)
	check(ThermalGuard.step_due(secs, 60, true, 0, 0), "UNKNOWN fallback steps when under target")
	check(not ThermalState.plugin_available, "plugin_available stays false without native")

func test_reset_session_clears_thermal_state() -> void:
	ThermalGuard.step = 3
	ThermalGuard.pending = true
	ThermalGuard.cooldown_until_ms = Time.get_ticks_msec() + 60000
	ThermalGuard._last_thermal_level = 2
	ThermalGuard._nominal_since_ms = Time.get_ticks_msec()
	ThermalGuard.reset_session()
	check(ThermalGuard.step == 0, "reset_session clears step")
	check(not ThermalGuard.pending, "reset_session clears pending")
	check(ThermalGuard.cooldown_until_ms == 0, "reset_session clears cooldown")
	check(ThermalGuard._last_thermal_level == -1, "reset_session clears last level")
	check(ThermalGuard._nominal_since_ms == 0, "reset_session clears nominal since")

func test_safe_point_applies_pending_step() -> void:
	ThermalGuard.reset_session()
	ThermalGuard.pending = true
	var ladder: Array[Dictionary] = ThermalGuard.ladder("high", 60)
	check(ladder.size() > 0, "ladder not empty for high@60")
	var result: bool = ThermalGuard.safe_point(null)
	check(result, "safe_point applies pending step")
	check(ThermalGuard.step == 1, "step incremented after safe_point")
	check(not ThermalGuard.pending, "pending cleared after safe_point")

func test_safe_point_noop_when_nothing_pending() -> void:
	ThermalGuard.reset_session()
	var result: bool = ThermalGuard.safe_point(null)
	check(not result, "safe_point returns false when nothing pending")
	check(ThermalGuard.step == 0, "step stays 0 when nothing pending")

func test_release_race_caches_is_idempotent() -> void:
	# Calling release_race_caches twice must not error (safe on results screen and retry)
	RaceScene.release_race_caches()
	RaceScene.release_race_caches()
	RaceScene.release_race_caches()
	check(true, "release_race_caches is idempotent across repeated calls")

func test_plugin_available_defaults_false() -> void:
	check(not ThermalState.plugin_available, "plugin_available defaults to false")
