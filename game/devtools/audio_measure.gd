extends SceneTree
## Audio load measurement: a scripted drive of one player CarAudio (V6, so the turbo whistle counts) plus rivals around it,
## paced at 60 fps with the Dummy driver (which mixes in real time). Writes the number of audio players playing per frame
## and the voices by group; the CPU of the process is read from outside by tools/audio_synth/wave4_measure.py.
## Run: godot --headless --path game -s res://devtools/audio_measure.gd -- --seconds=20 --audio=1 --env=street --rivals=7 --out=<json>

const SPEC := "res://vehicles/specs/noctra_vela.tres"

var _seconds: float = 20.0
var _audio: bool = true
var _env: String = "street"
var _rivals: int = 7
var _out: String = ""
var _t: float = 0.0
var _car
var _audios: Array = []
var _cars: Array = []
var _max_playing: int = 0
var _sum_playing: int = 0
var _frames: int = 0
var _max_player_playing: int = 0
var _max_engine_voices: int = 0
var _frame_us_sum: int = 0
var _frame_us_max: int = 0
var _last_us: int = 0


func _initialize() -> void:
	_setup.call_deferred()


func _setup() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--seconds="):
			_seconds = float(a.get_slice("=", 1))
		elif a.begins_with("--audio="):
			_audio = a.get_slice("=", 1) == "1"
		elif a.begins_with("--env="):
			_env = a.get_slice("=", 1)
		elif a.begins_with("--rivals="):
			_rivals = int(a.get_slice("=", 1))
		elif a.begins_with("--out="):
			_out = a.get_slice("=", 1)
	Engine.max_fps = 60
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.current = true
	if _audio:
		var lib = load("res://audio/audio_lib.gd")
		lib.ensure_buses()
		lib.set_environment(StringName(_env))
	for i: int in _rivals + 1:
		var car = load("res://vehicles/arcade_car.gd").new()
		car.freeze = true
		root.add_child(car)
		car.spec = load(SPEC)
		car.is_grounded = true
		car.position = Vector3(0, 0, 0) if i == 0 else Vector3(-12.0 + 6.0 * (i % 5), 0, -8.0 * float(i))
		_cars.append(car)
		if _audio:
			var ca = load("res://audio/car_audio.gd").new()
			ca.is_player = i == 0
			car.add_child(ca)
			_audios.append(ca)
	_car = _cars[0]
	_last_us = Time.get_ticks_usec()


func _process(delta: float) -> bool:
	_t += delta
	var phase: float = fmod(_t, 8.0)
	for i: int in _cars.size():
		var car = _cars[i]
		var ph: float = fmod(_t + float(i) * 1.7, 8.0)
		var gear_t: float = fmod(ph, 2.0) / 2.0
		car.rpm_norm = 0.25 + 0.72 * gear_t if ph < 6.0 else lerpf(0.9, 0.3, (ph - 6.0) / 2.0)
		car.input.throttle = 1.0 if ph < 6.0 else 0.0
		car.gear = 1 + int(ph / 2.0) if ph < 6.0 else 3
		car.speed_kmh = 40.0 + 40.0 * minf(ph, 6.0)
		var drift: bool = ph > 3.0 and ph < 5.0
		for w: int in 4:
			car.wheel_slip[w] = 0.95 if drift and i == 0 else 0.0
	var playing: int = 0
	var player_playing: int = 0
	for k: int in _audios.size():
		var n: int = 0
		for p: AudioStreamPlayer3D in _audios[k]._all_players():
			if p.playing:
				n += 1
		playing += n
		if k == 0:
			player_playing = n
			_max_engine_voices = maxi(_max_engine_voices, _audios[k].engine_voices_playing())
	_max_playing = maxi(_max_playing, playing)
	_max_player_playing = maxi(_max_player_playing, player_playing)
	_sum_playing += playing
	_frames += 1
	var now: int = Time.get_ticks_usec()
	var dt_us: int = now - _last_us
	_last_us = now
	_frame_us_sum += dt_us
	_frame_us_max = maxi(_frame_us_max, dt_us)
	if _t >= _seconds:
		var res: Dictionary = {
			"audio": _audio, "env": _env, "rivals": _rivals, "seconds": snappedf(_t, 0.01), "frames": _frames,
			"max_players_playing": _max_playing, "mean_players_playing": snappedf(float(_sum_playing) / maxf(_frames, 1), 0.1),
			"max_player_car_players": _max_player_playing, "max_player_engine_voices": _max_engine_voices,
			"mean_frame_ms": snappedf(float(_frame_us_sum) / maxf(_frames, 1) / 1000.0, 0.01),
			"max_frame_ms": snappedf(float(_frame_us_max) / 1000.0, 0.01),
			"phase": phase,
		}
		if _out != "":
			var f := FileAccess.open(_out, FileAccess.WRITE)
			f.store_string(JSON.stringify(res, "  "))
			f.close()
		print(JSON.stringify(res))
		quit()
	return false
