extends "res://tests/test_case.gd"
## Synthetic thermal readings exercise the live policy and settings. No hardware measurements.
const ThermalState: GDScript = preload("res://core/thermal_state.gd")
const WarmupFixtures: GDScript = preload("res://tests/test_race_warmup.gd")


class TestProvider extends Object:
	var reading: int = 0

	func get_thermal_state() -> int:
		return reading


func _start_race() -> Dictionary:
	var before: Dictionary = {"preset": Settings.chosen_preset_id(), "fps": Settings.chosen_fps_cap(),
		"guard": Settings.thermal_guard, "autosave": Settings.autosave, "race": Settings.race_active(),
		"dyn": Settings.get_dynamic_resolution(), "engine": Engine.max_fps}
	Settings.autosave = false
	Settings.set_thermal_guard(true)
	Settings.set_preset("high")
	Settings.set_fps_cap(60)
	Settings.set_race_active(true)
	return before


func _restore(before: Dictionary) -> void:
	Settings.set_preset(before["preset"])
	Settings.set_fps_cap(before["fps"])
	Settings.set_dynamic_resolution(before["dyn"])
	Settings.set_thermal_guard(before["guard"])
	Settings.set_race_active(before["race"])
	Settings.autosave = before["autosave"]
	Engine.max_fps = before["engine"]


func test_ladder_steps_tiers_first_then_cap() -> void:
	var high: Array[Dictionary] = ThermalGuard.ladder("high", 60)
	check(high.size() == 3, "Quality at 60 has three steps, got %s" % str(high))
	check(high[0] == {"preset": "medium", "fps": 60} and high[1] == {"preset": "low", "fps": 60} and high[2] == {"preset": "low", "fps": 30}, "Quality -> Balanced -> Performance -> 30 FPS")
	check(ThermalGuard.ladder("low", 60) == [{"preset": "low", "fps": 30}], "Performance at 60: only the cap")
	check(ThermalGuard.ladder("medium", 30) == [{"preset": "low", "fps": 30}], "Balanced at 30: only Performance")
	check(ThermalGuard.ladder("low", 30).is_empty(), "Performance at 30: nothing left")

func test_step_needs_full_window_under_target() -> void:
	var secs := PackedFloat32Array()
	secs.resize(ThermalGuard.WINDOW_S)
	secs.fill(40.0)
	check(not ThermalGuard.step_due(secs, 60, false, 0, 0), "dynamic resolution above floor gives way first")
	check(not ThermalGuard.step_due(secs, 60, true, 1000, 61000), "no step inside cooldown")
	check(ThermalGuard.step_due(secs, 60, true, 61000, 61000), "a step once cooldown is over")
	check(not ThermalGuard.step_due(secs, 30, true, 0, 0), "40 FPS is above the 30 cap target")
	secs.fill(25.0)
	check(ThermalGuard.step_due(secs, 30, true, 0, 0), "under 30 target steps")

func test_only_30_cap_applies_mid_race() -> void:
	check(ThermalGuard.apply_now(30), "at the 30 FPS cap the step applies at once")
	check(not ThermalGuard.apply_now(60), "at 60 the step waits for a safe point")
	check(ThermalGuard.apply_now(60, ThermalState.SERIOUS), "SERIOUS bypasses the 60 FPS wait")
	check(ThermalGuard.apply_now(60, ThermalState.CRITICAL), "CRITICAL bypasses the 60 FPS wait")

func test_unknown_falls_back_to_fps_proxy() -> void:
	var before: Dictionary = _start_race()
	check(ThermalGuard._get_thermal_state() == ThermalState.UNKNOWN, "no provider on headless runners")
	check(not ThermalState.plugin_available and not ThermalGuard.thermal_plugin_available, "missing provider reported")
	var guard := ThermalGuard.new()
	guard._sample_frame(0)
	for i: int in range(1, 48 * ThermalGuard.WINDOW_S):
		guard._sample_frame(roundi(i * 1000000.0 / 48.0))
	check(not ThermalGuard.pending and is_equal_approx(ThermalGuard.median(guard._secs), 48.0), "48 real FPS measured before the last frame")
	guard._sample_frame(ThermalGuard.WINDOW_S * 1000000)
	check(ThermalGuard.pending and ThermalGuard.step == 0, "the full slow window queues a safe step")
	guard.free()
	_restore(before)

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
	var before: Dictionary = _start_race()
	ThermalGuard.pending = true
	var ladder: Array[Dictionary] = ThermalGuard.ladder("high", 60)
	check(ladder.size() > 0, "ladder not empty for high@60")
	var result: bool = ThermalGuard.safe_point(null)
	check(result, "safe_point applies pending step")
	check(ThermalGuard.step == 1, "step incremented after safe_point")
	check(not ThermalGuard.pending, "pending cleared after safe_point")
	_restore(before)

func test_safe_point_noop_when_nothing_pending() -> void:
	ThermalGuard.reset_session()
	var result: bool = ThermalGuard.safe_point(null)
	check(not result, "safe_point returns false when nothing pending")
	check(ThermalGuard.step == 0, "step stays 0 when nothing pending")

func test_release_race_caches_is_idempotent() -> void:
	var msaa: Viewport.MSAA = tree.root.msaa_3d
	RaceScene.release_race_caches()
	RaceScene.release_race_caches()
	RaceScene.release_race_caches()
	check(tree.root.msaa_3d == msaa, "repeated cleanup after teardown never touches the viewport")

func test_plugin_available_defaults_false() -> void:
	check(not ThermalState.plugin_available, "plugin_available defaults to false")


func test_fair_must_be_continuous_and_nominal_must_hold() -> void:
	var before: Dictionary = _start_race()
	ThermalGuard.observe_native(ThermalState.FAIR, 1000)
	ThermalGuard.observe_native(ThermalState.NOMINAL, 19000)
	ThermalGuard.observe_native(ThermalState.FAIR, 21000)
	ThermalGuard.observe_native(ThermalState.FAIR, 40999)
	check(not Settings.thermal_load_reduced, "a brief FAIR spike does not cut load")
	ThermalGuard.observe_native(ThermalState.FAIR, 41000)
	check(Settings.thermal_load_reduced and Engine.max_fps == 60, "sustained FAIR trims GPU work first")
	ThermalGuard.observe_native(ThermalState.NOMINAL, 42000)
	ThermalGuard.observe_native(ThermalState.UNKNOWN, 100000)
	ThermalGuard.observe_native(ThermalState.NOMINAL, 101000)
	ThermalGuard.observe_native(ThermalState.NOMINAL, 160999)
	check(Settings.thermal_load_reduced, "UNKNOWN interrupts recovery")
	ThermalGuard.observe_native(ThermalState.NOMINAL, 161000)
	check(not Settings.thermal_active(), "sustained NOMINAL restores the live passes")
	_restore(before)


func test_serious_and_critical_preempt_pending_and_cooldown() -> void:
	var before: Dictionary = _start_race()
	var changed: Array[String] = []
	var record := func(section: String) -> void: changed.append(section)
	Settings.changed.connect(record)
	ThermalGuard.pending = true
	ThermalGuard.cooldown_until_ms = 61000
	ThermalGuard.observe_native(ThermalState.SERIOUS, 1000)
	check(Engine.max_fps == 30 and Settings.thermal_load_reduced, "SERIOUS clamps immediately during cooldown")
	ThermalGuard.observe_native(ThermalState.CRITICAL, 2000)
	check(Settings.thermal_pressure == ThermalState.CRITICAL and Settings.get_fps_cap() == 30, "CRITICAL observed with a pending step")
	check(Settings.get_preset_id() == "high" and changed.is_empty(), "no live renderer changes during escalation")
	Settings.changed.disconnect(record)
	Settings.set_race_active(false)
	Settings.set_race_active(true)
	check(Engine.max_fps == 30 and Settings.chosen_fps_cap() == 60, "retry retains the temporary cap")
	check(ThermalGuard.safe_point(null) and ThermalGuard.step == 3, "critical pressure reaches the lowest tier on load")
	check(Settings.get_preset_id() == "low" and Settings.chosen_preset_id() == "high", "player tier preserved")
	var cool: int = ThermalGuard.cooldown_until_ms
	ThermalGuard.observe_native(ThermalState.NOMINAL, cool)
	ThermalGuard.observe_native(ThermalState.NOMINAL, cool + 60000)
	check(Settings.get_fps_cap() == 30 and not ThermalGuard.pending, "first recovery keeps the low cap")
	ThermalGuard.observe_native(ThermalState.NOMINAL, cool + 120000)
	check(ThermalGuard.pending, "next cool interval schedules one recovery step")
	ThermalGuard.observe_native(ThermalState.SERIOUS, cool + 121000)
	check(not ThermalGuard.safe_point(null) and ThermalGuard.step == 3, "reheating cancels that recovery")
	Settings.set_thermal_guard(false)
	check(not Settings.thermal_active() and Engine.max_fps == 60 and Settings.get_preset_id() == "high", "opting out restores the original choices")
	ThermalGuard.observe_native(ThermalState.CRITICAL, cool + 122000)
	check(not Settings.thermal_active(), "disabled guard remains off")
	_restore(before)


func test_direct_critical_at_60_and_staged_recovery() -> void:
	var before: Dictionary = _start_race()
	ThermalGuard.observe_native(ThermalState.CRITICAL, 1000)
	check(Engine.max_fps == 30 and Settings.thermal_load_reduced, "first CRITICAL at 60 limits heat on the same tick")
	ThermalGuard.observe_native(ThermalState.NOMINAL, 2000)
	ThermalGuard.observe_native(ThermalState.NOMINAL, 61999)
	check(Engine.max_fps == 30, "no cap oscillation")
	ThermalGuard.observe_native(ThermalState.NOMINAL, 62000)
	check(Engine.max_fps == 60 and Settings.thermal_load_reduced and not ThermalGuard.pending, "stale tier cancelled, passes stay reduced")
	ThermalGuard.observe_native(ThermalState.NOMINAL, 122000)
	check(not Settings.thermal_active() and not ThermalGuard.safe_point(null), "second cool interval restores the remaining work")
	_restore(before)


func test_menu_pause_background_and_race_pacing() -> void:
	var before: Dictionary = _start_race()
	check(Settings.engine_max_fps(30, true, true, 30.0) == 30, "30 Hz at the time of sampling must not remove the cap")
	Settings.set_race_active(false)
	Settings.set_fps_cap(60)
	check(Engine.max_fps == 30 and Settings.chosen_fps_cap() == 60, "menu and results stay at 30")
	Settings._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(Engine.max_fps == 15, "background cap")
	Settings._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	check(Engine.max_fps == 30, "resume keeps pause pacing")
	Settings.set_race_active(true)
	check(Engine.max_fps == 60, "race restores the selected cap")
	Settings.set_fps_cap(30)
	Settings.set_race_active(false)
	Settings.set_race_active(true)
	check(Engine.max_fps == 30, "a selected 30 cap survives resume")
	_restore(before)


func test_provider_and_recovery_recheck_at_load() -> void:
	if Engine.has_singleton("ThermalStateProvider"):
		return  # never replace an actual device provider
	var before: Dictionary = _start_race()
	var provider := TestProvider.new()
	Engine.register_singleton("ThermalStateProvider", provider)
	provider.reading = 99
	check(ThermalGuard._get_thermal_state() == ThermalState.UNKNOWN and ThermalGuard.thermal_plugin_available, "provider present, reading invalid")
	provider.reading = ThermalState.SERIOUS
	var monitor: Node = preload("res://core/settings.gd").new()
	monitor._process(0.0)
	monitor.free()
	check(ThermalGuard.safe_point(null) and Settings.get_preset_id() == "medium", "SERIOUS requests one tier at load")
	var cool: int = ThermalGuard.cooldown_until_ms
	ThermalGuard.observe_native(ThermalState.NOMINAL, cool)
	ThermalGuard.observe_native(ThermalState.NOMINAL, cool + 60000)
	ThermalGuard.observe_native(ThermalState.NOMINAL, cool + 120000)
	check(ThermalGuard.pending, "recovery waiting for the next load")
	provider.reading = ThermalState.CRITICAL
	check(ThermalGuard.safe_point(null) and ThermalGuard.step == 3 and Engine.max_fps == 30, "new CRITICAL beats the stale recovery")
	Engine.unregister_singleton("ThermalStateProvider")
	provider.free()
	check(ThermalGuard._get_thermal_state() == ThermalState.UNKNOWN and not ThermalGuard.thermal_plugin_available, "provider unavailable again")
	_restore(before)


func test_recovery_restores_one_tier_at_each_safe_load() -> void:
	var before: Dictionary = _start_race()
	ThermalGuard.observe_native(ThermalState.CRITICAL, 1000)
	ThermalGuard.safe_point(null)
	var cool: int = ThermalGuard.cooldown_until_ms
	ThermalGuard.observe_native(ThermalState.NOMINAL, cool)
	ThermalGuard.observe_native(ThermalState.NOMINAL, cool + 60000)
	for expected: int in [2, 1, 0]:
		cool += 120000
		ThermalGuard.observe_native(ThermalState.NOMINAL, cool)
		check(ThermalGuard.safe_point(null) and ThermalGuard.step == expected, "one recovery step toward the original tier")
	check(not Settings.thermal_active() and Settings.get_preset_id() == "high" and Engine.max_fps == 60, "full recovery leaves no hold")
	_restore(before)


func test_frame_sampling_excludes_pause_bust_and_finish_grace() -> void:
	var before: Dictionary = _start_race()
	var guard := ThermalGuard.new()
	var race := RaceManager.new()
	guard.watch(race)
	race.state = RaceManager.State.RACING
	race.set_physics_process(true)
	guard._process(0.8)
	check(guard._sample_start_us >= 0, "real clock started")
	guard._notification(Node.NOTIFICATION_PAUSED)
	check(guard._sample_start_us == -1, "pause drops the partial sample")
	race.set_physics_process(false)
	guard._process(0.8)
	check(guard._sample_start_us == -1, "busted banner has no FPS sample")
	race.set_physics_process(true)
	race._finish_deadline = 1.5
	guard._process(0.8)
	check(guard._sample_start_us == -1, "player over the line with rivals still running")
	race.free()
	guard.free()
	_restore(before)


func test_inactive_camera_does_not_move_resolution() -> void:
	var before: Dictionary = _start_race()
	GraphicsPreset.set_phone_profile_for_test(1)
	var s: Node = preload("res://core/settings.gd").new()
	s.autosave = false
	s.set_preset("medium")
	GraphicsPreset.set_phone_profile_for_test(-1)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(64, 64)
	add(viewport)
	var camera := Camera3D.new()
	viewport.add_child(camera)
	camera.make_current()
	s.attach_viewport(viewport)
	s.set_race_active(false)
	check(s.get_dynamic_resolution() and viewport.get_camera_3d() == camera, "active camera and phone scaling")
	var scale: float = s.get_render_scale()
	for i: int in 60:
		s._last_dynamic_us = Time.get_ticks_usec() - 33333
		s._process(1.0 / 30.0)
	check(s.get_render_scale() == scale and s._since_step == 0.0, "results frames never drive dynamic resolution")
	viewport.free()
	s.free()
	_restore(before)


func test_warmup_cannot_undo_a_pacing_change() -> void:
	var before: Dictionary = _start_race()
	var host: Node = add(Node.new())
	var track := WarmupFixtures.StubTrack.new()
	host.add_child(track)
	var warm := RaceWarmup.start(host, track)
	check(Engine.max_fps == 0 and Settings.hold_dynamic, "normal warm-up remains uncapped")
	Settings.set_race_active(false)
	warm.free()
	check(Engine.max_fps == 30 and not Settings.hold_dynamic, "pause during warm-up wins")
	Settings.set_race_active(true)
	warm = RaceWarmup.start(host, track)
	Settings._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	warm.free()
	check(Engine.max_fps == 15 and not Settings.race_active(), "background during warm-up wins")
	Settings._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	warm = RaceWarmup.start(host, track)
	ThermalGuard.observe_native(ThermalState.CRITICAL, 1000)
	warm.free()
	check(Engine.max_fps == 30 and Settings.race_active(), "heat during warm-up wins")
	warm = RaceWarmup.start(host, track)
	check(Engine.max_fps == 30 and Settings.hold_dynamic, "a hot restart keeps its cap")
	warm.free()
	host.free()
	_restore(before)
