extends "res://devtools/capture_scenario.gd"
## Menu timing: every screen reached through Router.goto (fade and threaded load on, as in the game), twice, from the
## main menu and back. Per visit: ms from the call to the end of the new scene's _ready, to the first drawn frame, to the
## end of the fade-in, and the longest frame in the second after _ready. Lines start with "[CAPTURE] menu_timing".
## Ends with one picture of the main menu and one of the garage.

const PROFILE: String = "user://capture_menu_timing.json"
const MENU: String = "res://ui/menus/main_menu.tscn"
const SCREENS: Array = [
	["career", "res://ui/menus/event_select.tscn"],
	["cities", "res://ui/menus/city_select.tscn"],
	["garage", "res://ui/garage/garage.tscn"],
	["records", "res://ui/menus/records_screen.tscn"],
]
const SECOND_S: float = 1.0
const SETTLE_S: float = 3.2

var _t0: int = 0
var _t_ready: int = -1
var _t_frame: int = -1
var _ticks: PackedInt64Array = PackedInt64Array()


func run() -> void:
	GameState.open_profile(PROFILE)
	GameState.reset_profile()
	GameState.set_onboarded()
	GameState.own_car("noctra_sable")
	GameState.select_car("noctra_sable")
	Router._fade_enabled = DisplayServer.get_name() != "headless"  # captures skip the fade by default; the game does not
	Router.scene_changed.connect(_on_changed)
	tree.process_frame.connect(_on_frame)
	for visit: int in [1, 2]:
		await _visit("menu", MENU, visit)
		for s: Array in SCREENS:
			await _visit(str(s[0]), str(s[1]), visit)
			await _visit("menu_back_from_" + str(s[0]), MENU, visit)
	await _visit("menu", MENU, 3)
	await cap.wait_seconds(SETTLE_S)
	await cap.shot("main_menu")
	await _visit("garage", "res://ui/garage/garage.tscn", 3)
	await cap.wait_seconds(SETTLE_S)
	await cap.shot("garage")
	tree.process_frame.disconnect(_on_frame)
	Router.scene_changed.disconnect(_on_changed)
	for p: String in [PROFILE, PROFILE + ".bak", PROFILE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _on_changed(_path: String) -> void:
	_t_ready = Time.get_ticks_usec()
	await RenderingServer.frame_post_draw
	_t_frame = Time.get_ticks_usec()


func _on_frame() -> void:
	_ticks.append(Time.get_ticks_usec())


func _visit(label: String, path: String, visit: int) -> void:
	_t_ready = -1
	_t_frame = -1
	_ticks.clear()
	_t0 = Time.get_ticks_usec()
	await Router.goto(path)
	var t_done: int = Time.get_ticks_usec()
	await cap.wait_seconds(SECOND_S)
	var worst_us: int = 0
	for i: int in range(1, _ticks.size()):
		if _ticks[i] > _t_ready and _ticks[i] <= _t_ready + int(SECOND_S * 1000000.0):
			worst_us = maxi(worst_us, _ticks[i] - _ticks[i - 1])
	print("[CAPTURE] menu_timing visit=%d screen=%s ready_ms=%.0f frame_ms=%.0f done_ms=%.0f worst_frame_ms=%.0f" % [
		visit, label, (_t_ready - _t0) / 1000.0, (_t_frame - _t0) / 1000.0, (t_done - _t0) / 1000.0, worst_us / 1000.0])
