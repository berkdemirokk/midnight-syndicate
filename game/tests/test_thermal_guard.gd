extends "res://tests/test_case.gd"
## Thermal step-down (core/thermal_guard.gd, lead-accepted 2026-12-08): the pure decision (window, median, targets 52
## and 27, dynamic-resolution floor, cooldown), the ladder (lower tiers first, the 30 FPS cap last), the mid-race
## exception at the 30 FPS cap, and the session-only hold in Settings (the file keeps the player's choice).

const SETTINGS: GDScript = preload("res://core/settings.gd")
const CFG: String = "user://test_thermal_guard.cfg"


func _secs(n: int, fps: float) -> PackedFloat32Array:
	var v := PackedFloat32Array()
	for i: int in n:
		v.append(fps)
	return v


func _wipe() -> void:
	if FileAccess.file_exists(CFG):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CFG))


func test_ladder_steps_tiers_first_then_the_cap() -> void:
	var high: Array[Dictionary] = ThermalGuard.ladder("high", 60)
	check(high.size() == 3, "Quality at 60 has three steps, got %s" % str(high))
	check(high[0] == {"preset": "medium", "fps": 60} and high[1] == {"preset": "low", "fps": 60} and high[2] == {"preset": "low", "fps": 30}, "Quality -> Balanced -> Performance -> 30 FPS, got %s" % str(high))
	check(ThermalGuard.ladder("low", 60) == [{"preset": "low", "fps": 30}], "Performance at 60: only the cap")
	check(ThermalGuard.ladder("medium", 30) == [{"preset": "low", "fps": 30}], "Balanced at 30: only Performance")
	check(ThermalGuard.ladder("low", 30).is_empty(), "Performance at 30: nothing left")


func test_step_needs_a_full_window_under_target() -> void:
	check(not ThermalGuard.step_due(_secs(19, 40.0), 60, true, 0, 0), "19 slow seconds are not enough")
	check(ThermalGuard.step_due(_secs(20, 50.0), 60, true, 0, 0), "20 s at 50 fps with the 60 cap steps")
	check(not ThermalGuard.step_due(_secs(20, 52.0), 60, true, 0, 0), "52 fps is on target")
	var spikes: PackedFloat32Array = _secs(20, 60.0)
	for i: int in 9:
		spikes[i] = 10.0
	check(not ThermalGuard.step_due(spikes, 60, true, 0, 0), "9 bad seconds in 20 do not move the median")
	check(ThermalGuard.step_due(_secs(20, 25.0), 30, true, 0, 0), "25 fps with the 30 cap steps")
	check(not ThermalGuard.step_due(_secs(20, 28.0), 30, true, 0, 0), "28 fps with the 30 cap holds")


func test_resolution_and_cooldown_come_first() -> void:
	check(not ThermalGuard.step_due(_secs(20, 30.0), 60, false, 0, 0), "dynamic resolution above its floor gives way first")
	check(not ThermalGuard.step_due(_secs(20, 30.0), 60, true, 1000, 61000), "no step inside the cooldown")
	check(ThermalGuard.step_due(_secs(20, 30.0), 60, true, 61000, 61000), "a step once the cooldown is over")


func test_only_the_30_cap_applies_mid_race() -> void:
	check(ThermalGuard.apply_now(30), "at the 30 FPS cap the step applies at once")
	check(not ThermalGuard.apply_now(60), "at 60 the step waits for a safe point")


func test_median() -> void:
	check(is_equal_approx(ThermalGuard.median(PackedFloat32Array([3.0, 1.0, 2.0])), 2.0), "odd count")
	check(is_equal_approx(ThermalGuard.median(PackedFloat32Array([4.0, 1.0, 2.0, 3.0])), 2.5), "even count")


func test_nothing_pending_means_no_step() -> void:
	ThermalGuard.reset_session()
	check(not ThermalGuard.safe_point(null) and ThermalGuard.step == 0, "a safe point with nothing pending does nothing")


func test_hold_is_session_only_and_the_player_choice_ends_it() -> void:
	_wipe()
	var max_fps: int = Engine.max_fps
	var s: Node = SETTINGS.new()
	s.config_path = CFG
	s.autosave = false
	s.set_preset("high")
	s.set_fps_cap(60)
	s.apply_thermal("medium", 60)
	check(s.get_preset_id() == "medium" and s.thermal_active(), "the step switches the live tier")
	check(s.chosen_preset_id() == "high" and s.chosen_fps_cap() == 60, "the player's choice is kept")
	s.apply_thermal("low", 30)
	check(s.get_fps_cap() == 30 and s.chosen_preset_id() == "high", "a second step keeps the first choice")
	check(s.save_settings(), "saves")
	var cfg := ConfigFile.new()
	check(cfg.load(CFG) == OK and str(cfg.get_value("graphics", "preset")) == "high" and int(cfg.get_value("graphics", "fps_cap")) == 60, "the file never gets the stepped-down state")
	s.set_thermal_guard(false)
	check(not s.thermal_active() and s.get_preset_id() == "high" and s.get_fps_cap() == 60, "switching the guard off restores the choice")
	s.apply_thermal("low", 60)
	s.set_preset("medium")
	check(not s.thermal_active() and s.get_preset_id() == "medium" and ThermalGuard.step == 0, "a player pick ends the hold and the session ladder")
	s.free()
	_wipe()
	Engine.max_fps = max_fps
	Settings._apply_renderer()  # the instance changed the global shadow atlas; put the live preset's back
	ThermalGuard.reset_session()


func test_guard_setting_round_trips() -> void:
	_wipe()
	var max_fps: int = Engine.max_fps
	var s: Node = SETTINGS.new()
	s.config_path = CFG
	s.autosave = false
	check(s.thermal_guard, "on by default")
	s.set_thermal_guard(false)
	s.save_settings()
	var t: Node = SETTINGS.new()
	t.config_path = CFG
	t.autosave = false
	t.load_settings()
	check(not t.thermal_guard, "off survives a reload")
	s.free()
	t.free()
	_wipe()
	Engine.max_fps = max_fps
