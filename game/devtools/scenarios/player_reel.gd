extends "res://devtools/capture_scenario.gd"
## The first minutes of a new player as one film, from the real scenes on a fresh scratch profile, HUD and touch pads on:
## main menu, first career race to the flag, rewards, first upgrade in the garage, start of the next race. The autopilot
## drives. The engine's movie writer makes the frames, so the film is frame-exact whatever the machine speed:
##   godot --path game --audio-driver Dummy --resolution 1920x886 --position 20000,0 --fixed-fps 60 --write-movie <dir>/reel.avi
##         res://devtools/capture_boot.tscn -- --capture=player_reel --with-audio --lang=tr --timeout=600
## --with-audio only puts the sound into the film: the movie writer mixes on the dummy driver, the speakers stay silent.
## Prints "PLAYER_REEL <part> <movie second>" at every cut.

const SAVE: String = "user://player_reel.json"
const EVENTS: PackedStringArray = ["ortakoy_night", "wharf_sprint"]
const SECOND_RACE_S: float = 26.0
const GUARD_S: float = 240.0  ## game seconds one race may take

var _shown: Node = null


func run() -> void:
	for ext: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE + ext):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + ext))
	GameState.open_profile(SAVE)
	MSTheme.set_phone(true)
	_mark("menu")
	await _swap((load("res://ui/menus/main_menu.tscn") as PackedScene).instantiate())
	await cap.wait_seconds(5.0)
	await _race(EVENTS[0], 0.0)
	_mark("garage")
	var garage: Node = (load("res://ui/garage/garage.tscn") as PackedScene).instantiate()
	await _swap(garage)
	await cap.wait_seconds(3.5)
	garage.call("get_hud").call("go_screen", "upgrades")
	await cap.wait_seconds(2.0)
	garage.call("buy_upgrade", "engine")
	await cap.wait_seconds(3.0)
	await _race(EVENTS[1], SECOND_RACE_S)
	_mark("end")
	await cap.shot("player_reel_end")


## One career race with its own rules, paint and traffic; stop_s > 0 cuts it that long after GO, else it runs to the flag,
## the reward sequence and the board.
func _race(event_id: String, stop_s: float) -> void:
	_mark("race " + event_id)
	var cfg: RaceConfig = EventCatalog.config_for(event_id)
	cfg.autopilot = true
	var scene: RaceScene = (load("res://race/race_scene.tscn") as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	await _swap(scene)
	var left: float = GUARD_S
	var touch: TouchControls = null
	while left > 0.0 and (stop_s <= 0.0 or scene.race == null or scene.race.race_time < stop_s) and not (scene.race != null and scene.race.player_finished()):
		await cap.wait_frames(1)
		left -= tree.root.get_process_delta_time()
		if touch == null and scene.hud != null and scene.player != null:
			touch = (load("res://vehicles/touch/touch_controls.tscn") as PackedScene).instantiate() as TouchControls
			touch.force_visible = true  # the autopilot race has no touch layer
			scene.hud.add_child(touch)
	if left <= 0.0:
		cap.fail("player_reel: %s never ended" % event_id)
	if stop_s <= 0.0:
		_mark("finish")
		await cap.wait_seconds(12.0)


func _swap(next: Node) -> void:
	if is_instance_valid(_shown):
		_shown.queue_free()
		await cap.wait_frames(2)
	_shown = next
	tree.root.add_child(next)
	await cap.wait_frames(1)


func _mark(part: String) -> void:
	print("PLAYER_REEL %s %.2f" % [part, float(Engine.get_process_frames()) / 60.0])
