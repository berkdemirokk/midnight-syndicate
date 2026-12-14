extends "res://devtools/capture_scenario.gd"
## The first minutes of a new player as one film, on a fresh scratch profile and through the game's own screens: first
## launch, loading, first career race to the flag, rewards, main menu, first upgrade in the garage, next race. HUD and
## touch pads on; the autopilot drives. The engine's movie writer makes the frames, so the film is frame-exact whatever
## the machine speed:
##   godot --path game --audio-driver Dummy --resolution 1600x738 --position 20000,0 --fixed-fps 60 --write-movie <dir>/reel.avi
##         res://devtools/capture_boot.tscn -- --capture=player_reel --camview=near --with-audio --lang=tr --timeout=600
## --with-audio only puts the sound into the film: the movie writer mixes on the dummy driver, the speakers stay silent.
## Prints "PLAYER_REEL <part> frame <n>" at every cut (n / fps is the second in the film). --stop=<s> ends the film that
## long after the first GO.

const SAVE: String = "user://player_reel.json"
const EVENTS: PackedStringArray = ["ortakoy_night", "wharf_sprint"]
const RACE_SCENE: String = "res://race/race_scene.tscn"
const SECOND_RACE_S: float = 26.0
const GUARD_S: float = 240.0  ## game seconds one race may take


func run() -> void:
	tree.auto_accept_quit = false
	Router._fade_enabled = true  # captures switch the fades off; the film shows what a player sees
	var stop: float = 0.0
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--stop="):
			stop = a.trim_prefix("--stop=").to_float()
	for ext: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE + ext):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + ext))
	GameState.open_profile(SAVE)
	MSTheme.set_phone(true)
	_mark("first launch")
	var first: OnboardingScreen = await _open("res://ui/menus/onboarding.tscn") as OnboardingScreen
	await cap.wait_seconds(2.0)
	first.set_step(OnboardingScreen.STEP_CONTROLS)
	await cap.wait_seconds(2.0)
	GameState.set_onboarded()
	await _race(EVENTS[0], stop)
	if stop > 0.0:
		await cap.shot("player_reel_end")
		return
	_mark("menu")
	await _open("res://ui/menus/main_menu.tscn")
	await cap.wait_seconds(4.5)
	_mark("garage")
	var garage: Node = await _open("res://ui/garage/garage.tscn")
	await cap.wait_seconds(3.0)
	garage.call("get_hud").call("go_screen", "upgrades")
	await cap.wait_seconds(1.5)
	garage.call("buy_upgrade", "engine")
	await cap.wait_seconds(2.5)
	await _race(EVENTS[1], SECOND_RACE_S)
	_mark("end")
	await cap.shot("player_reel_end")


## One career race with its own rules, paint and traffic, entered through the loading screen; stop_s > 0 cuts it that
## long after GO, else it runs to the flag, the reward sequence and the board.
func _race(event_id: String, stop_s: float) -> void:
	_mark("race " + event_id)
	var cfg: RaceConfig = EventCatalog.config_for(event_id)
	cfg.autopilot = true
	Router.goto(LoadingScreen.SCENE, LoadingScreen.params_for(RACE_SCENE, {RaceScene.CONFIG_PARAM: cfg}))
	while not tree.current_scene is RaceScene or not (tree.current_scene as Node).is_node_ready():
		await cap.wait_frames(1)
	var scene: RaceScene = tree.current_scene as RaceScene
	var touch: TouchControls = (load("res://vehicles/touch/touch_controls.tscn") as PackedScene).instantiate() as TouchControls
	touch.force_visible = true  # the autopilot race has no touch layer
	scene.hud.add_child(touch)
	var left: float = GUARD_S
	while left > 0.0 and (stop_s <= 0.0 or scene.race.race_time < stop_s) and not scene.race.player_finished():
		await cap.wait_frames(1)
		left -= tree.root.get_process_delta_time()
	if left <= 0.0:
		cap.fail("player_reel: %s never ended" % event_id)
	if stop_s <= 0.0:
		_mark("finish")
		await cap.wait_seconds(11.0)


func _open(path: String) -> Node:
	Router.goto(path)
	while tree.current_scene == null or tree.current_scene.scene_file_path != path:
		await cap.wait_frames(1)
	return tree.current_scene


func _mark(part: String) -> void:
	print("PLAYER_REEL %s frame %d" % [part, Engine.get_process_frames()])
