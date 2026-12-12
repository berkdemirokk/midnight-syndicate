extends "res://devtools/capture_scenario.gd"
## One uninterrupted benchmark recording of the whole player flow with the real scenes and the real game audio:
## main menu -> garage (the hero car noctra_sable, selected through the carousel) -> career screen (Ortakoy night, the
## Bosphorus coast road, 1 lap) -> loading card -> grid, engine on the grid, countdown, launch, gear changes, corners,
## one handbrake drift, one nitro burn, the finish line -> results screen.
## The driver is the autopilot (regression evidence, not human approval) on the player's own car, camera and HUD; the
## drift and the nitro are scripted by input only (handbrake + steer, RaceScene.force_player_nitro).
## The player crosses the line at "finish_line"; the race ends (results screen) when every car is in or RaceManager.finish_wait_s
## after that, and the autopilot keeps driving in between. Every step prints "BENCH_MARK <name> frame=<n> t=<s>" (n = the engine movie frame, t = n / fps) so the recording can
## be indexed: tools/bench_index.py. evidence/benchmark/README.md has the commands.
## Args (after --): --preset=high|low (harness), --phone (iPhone profile + phone HUD + touch pads; give the window a
## 19.5:9 size such as --resolution 2556x1179), --with-audio (real audio, else the capture is muted), --fps=30 (the
## --fixed-fps of the run; read from the engine when absent), --timeout=420 (harness: the default 120 s is too short),
## --stop=<mark> (end the run right after that mark, for a quick check), --results-hold=<s> (default 7),
## --event=<id> (career event, default ortakoy_night), --hints (keep the first-race tutorial cards, off by default).

const MENU: String = "res://ui/menus/main_menu.tscn"
const GARAGE: String = "res://ui/garage/garage.tscn"
const EVENT_SELECT: String = "res://ui/menus/event_select.tscn"
const RACE: String = "res://race/race_scene.tscn"
const TOUCH_SCENE: String = "res://vehicles/touch/touch_controls.tscn"
const PROFILE: String = "user://capture_full_race_benchmark.json"
const HERO_ID: String = "noctra_sable"
const DEFAULT_EVENT: String = "ortakoy_night"
const AUTOPILOT_SKILL: float = 0.97  ## as the career evidence scenarios
const SCENE_GUARD_S: float = 90.0  ## wait for a scene change (the loading card and the pre-race warm-up are in it)
const RACE_GUARD_S: float = 240.0  ## after GO, the race must reach the results screen within this
const MENU_HOLD_S: float = 4.5  ## the showroom intro takes 2.4 s
const GARAGE_SETTLE_S: float = 1.5
const GARAGE_VIEW_HOLD_S: float = 1.3
const GARAGE_STEP_HOLD_S: float = 1.2
const GARAGE_PICK_HOLD_S: float = 1.0
const GARAGE_END_HOLD_S: float = 1.8
const EVENT_HOLD_S: float = 1.8
const SHIFT_MARKS_MAX: int = 6  ## "shift" lines after first_shift
const DRIFT_MIN_AFTER_GO_S: float = 8.0
const DRIFT_MIN_KMH: float = 90.0
const DRIFT_SEARCH_MIN_M: float = 80.0  ## sharpest corner this far ahead...
const DRIFT_SEARCH_MAX_M: float = 600.0  ## ...to this far ahead
const DRIFT_MAX_LAP_SHARE: float = 0.62  ## the corner lies in the first part of the lap: the nitro needs road after it
const DRIFT_SEARCH_STEP_M: float = 5.0
const DRIFT_LEAD_M: float = 40.0  ## the handbrake goes down this far before the apex
const DRIFT_TURN_LOOK_M: float = 25.0
const DRIFT_APPROACH_M: float = 10.0
const DRIFT_PASSED_M: float = 300.0  ## ahead_m beyond this means the entry point was missed
const DRIFT_HANDBRAKE_S: float = 0.5
const DRIFT_HOLD_S: float = 1.8
const NITRO_AFTER_DRIFT_S: float = 2.0
const NITRO_RETRY_S: float = 5.0
const NITRO_GIVE_UP_S: float = 20.0

var _fps: float = 30.0
var _phone: bool = false
var _stop_at: String = ""
var _stop: bool = false
var _results_hold_s: float = 7.0
var _event_id: String = DEFAULT_EVENT
var _go_frame: int = -1
var _marks: PackedStringArray = PackedStringArray()
var _drift_started_seen: bool = false
var _drift_ended_seen: bool = false
var _nitro_started_seen: bool = false
var _nitro_ended_seen: bool = false
var _finish_seen: bool = false
var _shot_taken: bool = false
var _nitro_requested: bool = false  ## the scripted nitro was asked for (force_player_nitro)


func run() -> void:
	_parse_args()
	var size: Vector2i = tree.root.size
	var visible: Vector2 = tree.root.get_visible_rect().size
	var win: Vector2i = DisplayServer.window_get_size()
	if _phone:
		GraphicsPreset.set_phone_profile_for_test(1)
		MSTheme.set_phone(true)
		Settings.set_preset(Settings.get_preset_id())  # the harness applied the preset before the profile switched
	Settings.set_language("en")
	var old_path: String = GameState.save_path
	var old_profile: Dictionary = GameState.profile.duplicate(true)
	GameState.open_profile(PROFILE)
	GameState.reset_profile()
	GameState.set_onboarded()
	if "--hints" not in OS.get_cmdline_user_args():
		GameState.mark_hints_done()  # the three first-race tutorial cards would cover the HUD; --hints keeps them
	GameState.own_car(HERO_ID)
	GameState.select_car(HERO_ID)
	var other: String = _next_car_after(HERO_ID)
	if other != "":
		GameState.own_car(other)  # the carousel steps to it and back: a car that is not owned would ask for a purchase
	print("BENCH_INFO fps=%.0f preset=%s phone=%s size=%dx%d visible=%dx%d window=%dx%d event=%s car=%s" % [_fps, Settings.get_preset_id(), str(_phone).to_lower(), size.x, size.y, visible.x, visible.y, win.x, win.y, _event_id, HERO_ID])

	await _flow_menu_and_garage(other)
	if not _stop:
		await _flow_career_and_loading()
	var scene: RaceScene = tree.current_scene as RaceScene
	if not _stop and scene != null:
		await _flow_race(scene)
	await _finish()

	GameState.save_path = old_path
	GameState.profile = old_profile
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(PROFILE + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(PROFILE + suffix))
	if _phone:
		GraphicsPreset.set_phone_profile_for_test(-1)
		MSTheme.set_phone(false)


## Main menu on the hero car, into the garage, the hero car shown on the turntable, stepped away and chosen again.
func _flow_menu_and_garage(other: String) -> void:
	await Router.goto(MENU)
	await _wait_scene(MENU)
	_mark("menu")
	await _hold(MENU_HOLD_S)
	var menu: Node = tree.current_scene
	if _stop or menu == null:
		return
	(menu.get("_garage_btn") as Button).pressed.emit()  # the GARAGE row of the main menu
	var g: Node = await _wait_scene(GARAGE)
	if g == null:
		return
	await _hold(GARAGE_SETTLE_S)
	_mark("garage")
	for view: String in ["overview", "front", "side", "rear34"]:
		g.go_view(view)
		await _hold(GARAGE_VIEW_HOLD_S)
	var hud: GarageHud = g.get_hud()
	if other != "":
		hud.car_step_pressed.emit(1)  # the carousel arrow
		await _hold(GARAGE_STEP_HOLD_S)
		hud.car_action_pressed.emit()  # SELECT: the other car
		await _hold(GARAGE_PICK_HOLD_S)
		hud.car_step_pressed.emit(-1)
		await _hold(GARAGE_STEP_HOLD_S)
	g.go_view("overview")
	hud.car_action_pressed.emit()  # SELECT: the hero car
	await _hold(0.1)
	if GameState.get_selected_car() != HERO_ID:
		cap.fail("the hero car %s was not selected in the garage (selected: %s)" % [HERO_ID, GameState.get_selected_car()])
	_mark("hero_selected")
	await _hold(GARAGE_END_HOLD_S)
	hud.race_pressed.emit()  # RACE: opens the career ladder


## Career screen on the event, START through the loading card, until the race scene is the running scene.
func _flow_career_and_loading() -> void:
	var screen: EventSelect = await _wait_scene(EVENT_SELECT) as EventSelect
	if screen == null:
		return
	await _hold(0.5)
	screen.select(EventCatalog.index_of(_event_id))
	await _hold(EVENT_HOLD_S)
	_mark("event_select")
	if screen.get_selected_id() != _event_id:  # something moved the list focus during the hold (a pad's stick drift on the owner's desk)
		print("[BENCH] selection moved to %s (rows %d, want index %d); selecting %s again" % [screen.get_selected_id(), screen.get_row_count(), EventCatalog.index_of(_event_id), _event_id])
		screen.select(EventCatalog.index_of(_event_id))
	var params: Dictionary = screen.build_start_params()
	if params.is_empty():
		cap.fail("event %s is locked or unknown" % _event_id)
		return
	var cfg: RaceConfig = params[RaceScene.CONFIG_PARAM] as RaceConfig
	cfg.autopilot = true
	cfg.autopilot_skill = AUTOPILOT_SKILL
	_mark("loading")
	Router.goto(LoadingScreen.SCENE, LoadingScreen.params_for(RACE, params))  # what EventSelect.start_race() does
	await _wait_scene(RACE)


## Grid, countdown, GO and the lap with its scripted drift and nitro, the finish, the results screen.
func _flow_race(scene: RaceScene) -> void:
	var cfg: RaceConfig = scene.config_used
	var event_tod: String = str(EventCatalog.find(cfg.event_id).get("tod", "night"))
	if cfg.track_scene.find("istanbul_bogaz") < 0 or cfg.time_of_day != event_tod:
		cap.fail("the event is not the Bosphorus coast road at its own hour (%s, %s, event says %s)" % [cfg.track_scene, cfg.time_of_day, event_tod])
	_mark("race_loaded", "laps=%d rivals=%d" % [cfg.laps, cfg.opponent_count])
	var player: ArcadeCar = scene.player
	scene.race.countdown_tick.connect(func(left: int) -> void:
		if left == scene.race.countdown_seconds:
			_mark("countdown", "tick=%d" % left))
	scene.race.race_started.connect(func() -> void:
		_go_frame = _frame()
		_mark("go"))
	scene.race.lap_completed.connect(func(car: ArcadeCar, lap: int, lap_time: float) -> void:
		if car == player and lap >= cfg.laps:
			_mark("finish_line", "lap_time=%.1f" % lap_time))
	scene.race.race_finished.connect(_on_finished)
	player.drift_started.connect(func() -> void:
		if not _drift_started_seen:
			_drift_started_seen = true
			_mark("drift_start", "kmh=%.0f" % player.speed_kmh))
	player.drift_ended.connect(func(score: float) -> void:
		if _drift_started_seen and not _drift_ended_seen:
			_drift_ended_seen = true
			_mark("drift_end", "score=%.0f" % score))
	player.nitro_started.connect(func() -> void:  # before the scripted request the autopilot's own nitro (launch) is "nitro_auto_*"
		if not _nitro_requested:
			_mark("nitro_auto_start", "kmh=%.0f" % player.speed_kmh)
		elif not _nitro_started_seen:
			_nitro_started_seen = true
			_mark("nitro_start", "kmh=%.0f" % player.speed_kmh))
	player.nitro_ended.connect(func() -> void:
		if not _nitro_requested:
			_mark("nitro_auto_end")
		elif _nitro_started_seen and not _nitro_ended_seen:
			_nitro_ended_seen = true
			scene.force_player_nitro(false)
			_mark("nitro_end"))
	if _phone and scene.find_children("*", "TouchControls", true, false).is_empty():
		# the autopilot race has no touch layer: add an unbound one so the phone frames show the pads over the road
		var touch: TouchControls = (load(TOUCH_SCENE) as PackedScene).instantiate() as TouchControls
		touch.force_visible = true
		scene.hud.add_child(touch)
	await cap.wait_frames(20)
	var guard: int = int(SCENE_GUARD_S * _fps)
	while scene.get_node_or_null("RaceWarmup") != null and guard > 0:  # the pre-race warm-up draws behind a black card
		await cap.wait_frames(1)
		guard -= 1
	_mark("grid")
	if _stop:
		return
	await _race_loop(scene)


func _race_loop(scene: RaceScene) -> void:
	var player: ArcadeCar = scene.player
	var inp: VehicleInput = player.input
	var dt: float = 1.0 / _fps
	var last_gear: int = player.gear
	var shifts: int = 0
	var drift_phase: int = 0  ## 0 waiting, 1 approaching the corner, 2 sliding, 3 done
	var drift_lead_s: float = 0.0
	var drift_corner_s: float = 0.0
	var drift_steer: float = 0.0
	var drift_t: float = 0.0
	var drift_end_frame: int = -1
	var nitro_forced_frame: int = -1
	var lap_len: float = scene.track.length
	var give_up: int = int(RACE_GUARD_S * _fps)
	var waited_for_go: int = int(SCENE_GUARD_S * _fps)
	while not _stop:
		await cap.wait_frames(1)
		if scene.results_screen.visible:
			break
		if _go_frame < 0:
			waited_for_go -= 1
			if waited_for_go <= 0:
				cap.fail("the countdown never reached GO")
				return
			last_gear = player.gear
			continue
		var since_go: float = float(_frame() - _go_frame) / _fps
		if since_go * _fps > give_up:
			cap.fail("the race did not reach the results screen in %.0f s after GO" % RACE_GUARD_S)
			return
		if player.gear != last_gear:
			shifts += 1
			if shifts == 1:
				_mark("first_shift", "gear=%d>%d kmh=%.0f" % [last_gear, player.gear, player.speed_kmh])
			elif shifts <= SHIFT_MARKS_MAX + 1:
				_mark("shift", "gear=%d>%d kmh=%.0f" % [last_gear, player.gear, player.speed_kmh])
			last_gear = player.gear
		var here: float = scene.track.get_progress(player.global_position)
		if drift_phase == 0 and shifts > 0 and since_go >= DRIFT_MIN_AFTER_GO_S and player.speed_kmh >= DRIFT_MIN_KMH and not _finish_seen:
			var best_s: float = _sharpest_corner(scene.track, here, lap_len)
			if best_s >= 0.0:
				drift_corner_s = best_s
				drift_lead_s = best_s - DRIFT_LEAD_M
				var t_in: Vector3 = scene.track.get_tangent_at(best_s)
				var t_out: Vector3 = scene.track.get_tangent_at(best_s + DRIFT_TURN_LOOK_M)
				drift_steer = signf(-t_in.cross(t_out).y)  ## a right turn gives cross.y < 0 with forward -Z; steer +1 = right
				drift_phase = 1
				_mark("drift_corner", "s=%.0f curvature=%.4f steer=%.0f" % [best_s, absf(scene.track.get_curvature(best_s)), drift_steer])
		elif drift_phase == 1:
			var ahead: float = fposmod(drift_lead_s - here, lap_len)
			if ahead > DRIFT_PASSED_M:
				cap.fail("the drift entry point was passed (s=%.0f, entry %.0f)" % [here, drift_lead_s])
				drift_phase = 3
			elif ahead <= DRIFT_APPROACH_M:
				scene.player_ai.set_physics_process(false)  # input only: the car's position and velocity are never touched
				drift_phase = 2
				drift_t = 0.0
		elif drift_phase == 2:
			drift_t += dt
			inp.handbrake = drift_t < DRIFT_HANDBRAKE_S
			inp.throttle = 0.0 if inp.handbrake else 1.0
			inp.brake = 0.0
			inp.steer = drift_steer
			inp.nitro = false
			if drift_t >= DRIFT_HOLD_S:
				inp.clear()
				scene.player_ai.set_physics_process(true)
				drift_phase = 3
				drift_end_frame = _frame()
				if not _drift_started_seen:
					cap.fail("the scripted handbrake turn never became a drift")
		if drift_phase == 3 and nitro_forced_frame < 0 and drift_end_frame >= 0 and float(_frame() - drift_end_frame) / _fps >= NITRO_AFTER_DRIFT_S and not _finish_seen:
			_nitro_requested = true
			scene.force_player_nitro(true)
			nitro_forced_frame = _frame()
		elif nitro_forced_frame >= 0 and not _nitro_started_seen:
			var waited: float = float(_frame() - nitro_forced_frame) / _fps
			if waited >= NITRO_RETRY_S and int(waited * _fps) % int(NITRO_RETRY_S * _fps) == 0:
				scene.force_player_nitro(true)  # the gate wants a straight road and no slower car ahead: ask again
			if waited >= NITRO_GIVE_UP_S:
				cap.fail("nitro never started within %.0f s of the request" % NITRO_GIVE_UP_S)
				nitro_forced_frame = _frame() + 1000000
	if _stop:
		return
	if not _drift_started_seen:
		cap.fail("no drift in the recording")
	if not _nitro_started_seen:
		cap.fail("no nitro in the recording")
	if not scene.results_screen.visible:
		return
	_mark("results", "pos=%s" % _player_position(scene))
	await _hold(_results_hold_s * 0.5)
	await cap.shot("results")
	_shot_taken = true
	await _hold(_results_hold_s * 0.5)


## Where the drift starts: the sharpest corner DRIFT_SEARCH_MIN_M..DRIFT_SEARCH_MAX_M ahead, early enough in the lap.
func _sharpest_corner(track: Track, here: float, lap_len: float) -> float:
	var best_s: float = -1.0
	var best_k: float = 0.0
	var limit: float = minf(here + DRIFT_SEARCH_MAX_M, lap_len * DRIFT_MAX_LAP_SHARE)
	var s: float = here + DRIFT_SEARCH_MIN_M
	while s < limit:
		var k: float = absf(track.get_curvature(s))
		if k > best_k:
			best_k = k
			best_s = s
		s += DRIFT_SEARCH_STEP_M
	return best_s


func _on_finished(results: Array[Dictionary]) -> void:
	_finish_seen = true
	var info: String = ""
	for r: Dictionary in results:
		if bool(r.get("is_player", false)):
			info = "pos=%d time=%.1f" % [int(r.get("position", 0)), float(r.get("total_time", 0.0))]
	_mark("finish", info)


## The car after id in the garage carousel (the one the arrow steps to), or "".
func _next_car_after(id: String) -> String:
	var ids: Array[String] = CarCatalog.garage_ids()
	if ids.size() < 2 or not ids.has(id):
		return ""
	return ids[posmod(ids.find(id) + 1, ids.size())]


func _player_position(scene: RaceScene) -> String:
	for r: Dictionary in scene.last_results:
		if bool(r.get("is_player", false)):
			return str(int(r.get("position", 0)))
	return "?"


func _finish() -> void:
	if not _shot_taken:
		await cap.shot("benchmark_end")  # a stopped run still needs one frame for the harness exit code
	_mark("end", "marks=%d" % _marks.size())


## Waits for path to be the running scene (the Router swaps it at the end of a frame). Null and a failure after the guard.
func _wait_scene(path: String) -> Node:
	for i: int in int(SCENE_GUARD_S * _fps):
		var cur: Node = tree.current_scene
		if cur != null and cur.scene_file_path == path:
			return cur
		await cap.wait_frames(1)
	cap.fail("scene %s never became the running scene" % path)
	_stop = true
	return null


## The movie frame number (frames drawn); a headless run draws none, so the logic test falls back to the process frames.
func _frame() -> int:
	var drawn: int = Engine.get_frames_drawn()
	return drawn if drawn > 0 else Engine.get_process_frames()


func _hold(seconds: float) -> void:
	await cap.wait_frames(maxi(1, roundi(seconds * _fps)))


func _mark(mark_name: String, extra: String = "") -> void:
	var f: int = _frame()
	_marks.append(mark_name)
	print("BENCH_MARK %s frame=%d t=%.2f%s" % [mark_name, f, float(f) / _fps, (" " + extra) if extra != "" else ""])
	if mark_name == _stop_at:
		_stop = true


func _parse_args() -> void:
	var fps_given: bool = false
	for a: String in OS.get_cmdline_user_args():
		if a == "--phone":
			_phone = true
		elif a.begins_with("--fps="):
			_fps = maxf(1.0, a.trim_prefix("--fps=").to_float())
			fps_given = true
		elif a.begins_with("--stop="):
			_stop_at = a.trim_prefix("--stop=")
		elif a.begins_with("--results-hold="):
			_results_hold_s = a.trim_prefix("--results-hold=").to_float()
		elif a.begins_with("--event="):
			_event_id = a.trim_prefix("--event=")
	if not fps_given:
		var delta: float = cap.get_process_delta_time()  # --fixed-fps makes every frame the same length
		if delta > 0.0:
			_fps = 1.0 / delta
