extends "res://devtools/capture_scenario.gd"
## Records what the game really mixes, for tools/audio_levels.py --mix (nobody can listen on the build machine).
## An AudioEffectRecord sits at the end of every bus, so each segment gives a Master WAV (after the limiter) and one
## stem per bus (Music after its ducking compressor and music_pre before it, SFX, Engine, UI), plus a CSV of the
## player car's state per frame. Stems are taken before the bus fader (Music runs at 0.8 by default).
## Segments: menu, garage (with UI one-shots), race (Ortakoy sunset, autopilot: launch, nitro, a forced handbrake
## slide, a touch, a hit and two crashes emitted, the finish), results, pursuit (city, siren).
## Run silent: the Dummy audio driver mixes without a device, and --with-audio keeps the harness from muting Master.
##   godot --path game --audio-driver Dummy --position 20000,0 res://devtools/capture_boot.tscn -- --capture=audio_mix --with-audio --timeout=600
## --car=<catalogue id> drives that car in the race segment instead of the default one.
## Output: <repo>/evidence/audio/mix/<segment>_<bus>.wav and <segment>.csv (not shipped). --only=<segment> runs one.

const RACE: String = "res://race/race_scene.tscn"
const BOGAZ: String = "res://world/istanbul_bogaz/istanbul_bogaz.tscn"
const CITY: String = "res://world/city_01/city_01.tscn"
const OUT_DIR: String = "res://../evidence/audio/mix/"
const MENU_S: float = 30.0
const GARAGE_S: float = 14.0
const RESULTS_S: float = 10.0
const PURSUIT_S: float = 30.0
const RACE_MAX_S: float = 150.0

var _rec: Dictionary = {}  ## bus name -> AudioEffectRecord
var _log: PackedStringArray = []
var _t0: int = 0
var _marks: PackedStringArray = []
## Audio clock (2026-12-14): the Dummy driver mixes in bursts and falls up to 3 s behind the game clock, not at a constant
## rate, so two sync clicks cannot map one onto the other. This silent stream's position is the time in the recording.
var _clock: AudioStreamPlayer
const CLOCK_HZ: int = 44100  ## the mixer reads a voice ahead by 128 of its own samples: at 1000 Hz that was 0.1 s


func run() -> void:
	var only: String = ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=")
	for key: String in Settings.AUDIO_BUSES:  # the owner's sliders must not colour the measurement
		var idx: int = AudioServer.get_bus_index(Settings.AUDIO_BUSES[key])
		if idx >= 0:
			AudioServer.set_bus_volume_db(idx, linear_to_db(float(Settings.DEFAULT_VOLUMES[key])))
	for i: int in AudioServer.bus_count:
		var fx := AudioEffectRecord.new()
		fx.format = AudioStreamWAV.FORMAT_16_BITS
		AudioServer.add_bus_effect(i, fx)
		_rec[AudioServer.get_bus_name(i)] = fx
	var pre := AudioEffectRecord.new()  # the music before its ducking compressor: the difference to the stem is the duck
	pre.format = AudioStreamWAV.FORMAT_16_BITS
	AudioServer.add_bus_effect(AudioServer.get_bus_index(AudioLib.BUS_MUSIC), pre, 0)
	_rec["music_pre"] = pre
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	GameState.open_profile("user://audio_mix_save.json")
	GameState.reset_profile()
	tree.auto_accept_quit = false
	for seg: String in ["menu", "garage", "race", "pursuit"]:
		if only == "" or only == seg:
			await call("_" + seg)


func _menu() -> void:
	var menu: Node = await cap.load_scene("res://ui/menus/main_menu.tscn")
	await _start()
	await _hold(MENU_S, null)
	await _stop("menu")
	menu.queue_free()


func _garage() -> void:
	var g: Node = await cap.load_scene("res://ui/garage/garage.tscn")
	await _start()
	await _hold(3.0, null)
	for id: StringName in [&"ui_click", &"ui_confirm", &"ui_back", &"cash_tick"]:
		_mark(str(id))
		UiSounds.play(id)
		await _hold(1.5, null)
	await _hold(GARAGE_S - 9.0, null)
	await _stop("garage")
	g.queue_free()


func _race() -> void:
	var cfg := RaceConfig.new()
	cfg.use_garage_paint = false
	cfg.autopilot = true
	cfg.laps = 1
	cfg.opponent_count = 3
	cfg.rival_mix = true
	cfg.track_scene = BOGAZ
	cfg.time_of_day = "sunset"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--car="):
			cfg.car_scene = CarCatalog.scene_path(a.trim_prefix("--car="))
			cfg.car_spec_path = CarCatalog.spec_path(a.trim_prefix("--car="))
	var race: RaceScene = (load(RACE) as PackedScene).instantiate() as RaceScene
	race.config = cfg
	tree.root.add_child(race)
	await cap.wait_frames(20)
	var car: ArcadeCar = race.player
	await _start()
	var t: float = 0.0
	while race.race.state != RaceManager.State.RACING and t < 40.0:
		await _hold(0.1, car)
		t += 0.1
	_mark("go")
	await _hold(12.0, car)
	_mark("nitro_on")
	race.force_player_nitro(true)
	await _hold(4.0, car)
	race.force_player_nitro(false)
	_mark("nitro_off")
	await _hold(4.0, car)
	# The real one-shots at race speed; emitted, not a physical crash: [impulse N*s, closing speed m/s, signal]. 900 is a
	# touch (paint rub), 1500 a hit, 9000 and 20000 crashes (2026-12-15: the contact sound has three strengths).
	for ev: Array in [[900.0, 1.0, "touch"], [1500.0, 2.5, "hit"], [9000.0, 9.0, "hit"], [20000.0, 13.0, "hit"]]:
		_mark("%s_%d" % [ev[2] if ev[2] == "touch" else "hit", int(ev[0])])
		car.last_hit_kind = &"wall"
		car.last_hit_speed_ms = ev[1]
		if ev[2] == "touch":
			car.touch.emit(&"wall", ev[1], car.global_position)
		else:
			car.hit.emit(ev[0], car.global_position)
		await _hold(2.0, car)
	# A handbrake slide by hand: the autopilot never drifts. Its driver is paused for the slide.
	if race.player_ai != null:
		race.player_ai.set_physics_process(false)
	_mark("slide_on")
	var slide: float = 0.0
	while slide < 1.6:
		car.input.throttle = 1.0
		car.input.steer = 0.7
		car.input.handbrake = true
		await _hold(1.0 / 60.0, car)
		slide += 1.0 / 60.0
	car.input.handbrake = false
	car.input.steer = 0.0
	_mark("slide_off")
	if race.player_ai != null:
		race.player_ai.set_physics_process(true)
	t = 0.0
	while race.race.state == RaceManager.State.RACING and t < RACE_MAX_S:
		await _hold(0.25, car)
		t += 0.25
	_mark("finish")
	await _hold(RESULTS_S, car)
	await _stop("race")
	race.queue_free()
	await cap.wait_frames(5)


func _pursuit() -> void:
	PursuitMode.ENABLED = true
	var cfg := RaceConfig.new()
	cfg.use_garage_paint = false
	cfg.autopilot = true
	cfg.laps = 2
	cfg.opponent_count = 3
	cfg.track_scene = CITY
	cfg.pursuit = true
	var race: RaceScene = (load(RACE) as PackedScene).instantiate() as RaceScene
	race.config = cfg
	tree.root.add_child(race)
	await cap.wait_frames(20)
	await _start()
	var t: float = 0.0
	while race.race.state != RaceManager.State.RACING and t < 40.0:
		await _hold(0.1, race.player)
		t += 0.1
	_mark("go")
	await _hold(PURSUIT_S, race.player)
	await _stop("pursuit")
	race.queue_free()
	await cap.wait_frames(5)


func _start() -> void:
	_log = PackedStringArray(["t,speed_kmh,rpm_norm,rpm_abs,gear,throttle,nitro,drifting,duck_db,slip,rpm_true,t_audio"])
	_marks = PackedStringArray()
	if _clock == null:
		var silence := AudioStreamWAV.new()
		silence.format = AudioStreamWAV.FORMAT_8_BITS
		silence.mix_rate = CLOCK_HZ
		var zeros := PackedByteArray()
		zeros.resize(CLOCK_HZ * 300)
		silence.data = zeros
		_clock = AudioStreamPlayer.new()
		_clock.process_mode = Node.PROCESS_MODE_ALWAYS
		_clock.stream = silence
		tree.root.add_child(_clock)
	_clock.play()
	for fx: AudioEffectRecord in _rec.values():
		fx.set_recording_active(true)
	_t0 = Time.get_ticks_usec()
	# The Dummy driver mixes a few percent slower than real time, so file time drifts from game time. A click on the UI
	# bus at both ends lets the analysis map one onto the other (sync_a, sync_b).
	await cap.wait_seconds(0.3)
	_mark("sync_a")
	UiSounds.play(&"ui_click")
	await cap.wait_seconds(0.7)


func _now() -> float:
	return float(Time.get_ticks_usec() - _t0) / 1e6


func _mark(what: String) -> void:
	_marks.append("%.3f,%s" % [_now(), what])


## Waits `seconds`, logging the car every frame (car may be null: menus).
func _hold(seconds: float, car: ArcadeCar) -> void:
	var until: float = _now() + seconds
	while _now() < until:
		await cap.wait_frames(1)
		if car != null and is_instance_valid(car):
			var ca: CarAudio = car.get_node_or_null("CarAudio") as CarAudio
			var slip: float = 0.0
			for s: float in car.wheel_slip:
				slip = maxf(slip, s)
			# rpm_true: the car's own rpm from rpm_norm, before the audio smoothing and the upshift dip (what the pitch should follow)
			var rpm_true: float = car.spec.idle_rpm + car.rpm_norm * (car.spec.redline_rpm - car.spec.idle_rpm) if car.spec != null else 0.0
			_log.append("%.3f,%.1f,%.3f,%.0f,%d,%.2f,%d,%d,%.1f,%.2f,%.0f,%.3f" % [_now(), car.speed_kmh, car.rpm_norm, ca.rpm_abs() if ca != null else 0.0,
				car.gear, car.input.throttle, int(car.nitro_active), int(car.is_drifting), MusicPlayer.get_instance().duck_db(), slip, rpm_true, _clock.get_playback_position()])


func _stop(seg: String) -> void:
	await cap.wait_seconds(1.0)
	_mark("sync_b")
	UiSounds.play(&"ui_click")
	await cap.wait_seconds(0.6)
	var dir: String = ProjectSettings.globalize_path(OUT_DIR)
	for bus: String in _rec:
		var fx: AudioEffectRecord = _rec[bus]
		var wav: AudioStreamWAV = fx.get_recording()
		fx.set_recording_active(false)
		if wav != null:
			wav.save_to_wav(dir + "%s_%s.wav" % [seg, bus.to_lower()])
	var f := FileAccess.open(dir + seg + ".csv", FileAccess.WRITE)
	f.store_string("\n".join(_log) + "\n")
	f = FileAccess.open(dir + seg + "_marks.csv", FileAccess.WRITE)
	f.store_string("t,event\n" + "\n".join(_marks) + "\n")
	print("AUDIO_MIX %s %.1f s, %d log rows" % [seg, _now(), _log.size() - 1])
