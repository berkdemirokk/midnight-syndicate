extends "res://tests/test_case.gd"
## Settings features: difficulty multiplier and its save round trip, the haptic gate, the perf card switch saved to its
## own file, the first-run preset rule and the engine licence text on the About panel.

const SETTINGS: GDScript = preload("res://core/settings.gd")
const CFG: String = "user://test_settings_features.cfg"


func _new() -> Node:
	var s: Node = SETTINGS.new()
	s.config_path = CFG
	s.autosave = false
	return s


func _wipe() -> void:
	if FileAccess.file_exists(CFG):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CFG))


func test_difficulty_multiplier_per_level() -> void:
	var s: Node = _new()
	check(s.difficulty == "normal" and s.difficulty_mult() == 1.0, "default difficulty is normal at 1.0")
	check(s.set_difficulty("easy") and is_equal_approx(s.difficulty_mult(), 0.90), "easy is 0.90")
	check(s.set_difficulty("hard") and is_equal_approx(s.difficulty_mult(), 1.04), "hard is 1.04")
	check(not s.set_difficulty("nightmare") and s.difficulty == "hard", "unknown difficulty refused and kept")
	s.free()


func test_difficulty_round_trips_and_bad_value_falls_back() -> void:
	_wipe()
	var s: Node = _new()
	s.set_difficulty("easy")
	check(s.save_settings(), "settings with difficulty not written")
	var again: Node = _new()
	again.load_settings()
	check(again.difficulty == "easy", "difficulty did not reload")
	var cfg := ConfigFile.new()
	cfg.load(CFG)
	cfg.set_value("controls", "difficulty", "nightmare")
	cfg.save(CFG)
	var broken: Node = _new()
	broken.load_settings()
	check(broken.difficulty == "normal", "bad difficulty in file must fall back to normal")
	s.free()
	again.free()
	broken.free()
	_wipe()


func test_buzz_is_silent_with_haptics_off() -> void:
	var s: Node = _new()
	s.set_haptics(false)
	s.buzz(40)
	check(s.get("_last_buzz_ms") == -1000000, "buzz recorded a pulse with haptics off")
	s.set_haptics(true)
	s.buzz(40)  # desktop test host: the mobile feature is absent, so no pulse either
	if not OS.has_feature("mobile"):
		check(s.get("_last_buzz_ms") == -1000000, "buzz pulsed on a non-phone build")
	s.free()


func test_perf_card_switch_survives_reload() -> void:
	_wipe()
	var s: Node = _new()
	s.set_perf_card(true)
	check(s.save_settings(), "perf card setting not written")
	var again: Node = _new()
	again.load_settings()
	check(again.perf_card, "perf card switch did not reload")
	s.free()
	again.free()
	_wipe()


func test_first_run_preset_is_low_on_phone_medium_elsewhere() -> void:
	var s: Node = _new()
	var want: String = "low" if OS.has_feature("mobile") else "medium"
	check(s.get_preset_id() == want, "first-run preset is %s, want %s" % [s.get_preset_id(), want])
	s.free()


func test_engine_licence_text_is_on_the_about_panel() -> void:
	var text: String = CreditsPanel.engine_licence_text()
	check(text.contains("Godot Engine"), "engine licence text has no Godot Engine heading")
	check(text.length() > 500, "engine licence text is suspiciously short: %d" % text.length())
