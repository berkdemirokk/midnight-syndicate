extends "res://devtools/capture_scenario.gd"
## The real race HUD over the real City 01 race at the phone scale (touch pads on): autopilot player, five rivals.
## Frames: hud_race_<w>x<h>_<seconds since GO>. 2556x1179 at 10 s and 24 s after GO, then 1334x750. --lang=tr|en.

const SCENE: String = "res://race/race_scene.tscn"
const CITY_SCENE: String = "res://world/city_01/city_01.tscn"
const CAR_SCENE: String = "res://vehicles/noctra_sable/noctra_sable.tscn"
const CAR_SPEC: String = "res://vehicles/specs/noctra_sable.tres"
const WAIT_MAX_S: float = 60.0
const SHOT_AT_S: Array[float] = [10.0, 24.0]

var _go_seen: bool = false


func run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--lang="):
			Settings.set_language(a.trim_prefix("--lang="))
	RaceScene.warmup_enabled = false
	MSTheme.set_phone(true)
	cap.set_size(2556, 1179)
	var cfg := RaceConfig.new()
	cfg.use_garage_paint = false
	cfg.autopilot = true
	cfg.laps = 2
	cfg.opponent_count = 5
	cfg.track_scene = CITY_SCENE
	cfg.car_scene = CAR_SCENE
	cfg.car_spec_path = CAR_SPEC
	var scene: RaceScene = (load(SCENE) as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	tree.root.add_child(scene)
	await cap.wait_frames(20)
	# Autopilot skips PlayerDriver and its controls. Show the real pads without a second driver.
	var touch := (load(RaceScene.TOUCH_SCENE) as PackedScene).instantiate() as TouchControls
	touch.force_visible = true
	scene.hud.add_child(touch)
	var car := scene.player
	var sync_nitro := func() -> void:
		touch.set_nitro(car.nitro_amount, car.nitro_active, car.spec.nitro_min_to_start)
	tree.process_frame.connect(sync_nitro)
	scene.race.race_started.connect(func() -> void: _go_seen = true)
	var waited: float = 0.0
	while not _go_seen and waited < WAIT_MAX_S:
		await cap.wait_frames(1)
		waited += 1.0 / 60.0
	if not _go_seen:
		cap.fail("race never started")
		return
	var t0: float = Time.get_ticks_msec() / 1000.0
	for at: float in SHOT_AT_S:
		var left: float = at - (Time.get_ticks_msec() / 1000.0 - t0)
		if left > 0.0:
			await cap.wait_seconds(left)
		await cap.shot("hud_race_2556x1179_%ds" % int(at))
	cap.set_size(1334, 750)
	await cap.wait_seconds(0.5)
	await cap.shot("hud_race_1334x750")
	tree.process_frame.disconnect(sync_nitro)
	MSTheme.set_phone(false)
