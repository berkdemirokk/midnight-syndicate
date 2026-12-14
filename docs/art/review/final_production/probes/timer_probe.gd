extends SceneTree
## Timer probe (empty Mobile project, no game code): how long does a 1 ms sleep really take in this window state, and
## how does the engine's 60 fps limiter pace frames? Frame deltas are wall clock, Time.get_ticks_usec() (QueryPerformanceCounter).
var _n: int = 0
var _last: int = 0
var _frames := PackedFloat64Array()


func _initialize() -> void:
	Engine.max_fps = 60
	if OS.get_cmdline_user_args().has("--hide"):  # the capture harness's hidden window: no focus, right of every monitor
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
		var right: int = 0
		for i: int in DisplayServer.get_screen_count():
			var r: Rect2i = DisplayServer.screen_get_usable_rect(i)
			right = maxi(right, r.position.x + r.size.x)
		DisplayServer.window_set_position(Vector2i(right + 64, 0))


func _pct(sorted: PackedFloat64Array, p: float) -> float:
	return sorted[mini(sorted.size() - 1, int(floor(p * float(sorted.size()))))]


func _process(_delta: float) -> bool:
	_n += 1
	var now: int = Time.get_ticks_usec()
	if _n > 40 and _n <= 340:
		_frames.append(float(now - _last) / 1000.0)
	_last = now
	if _n < 341:
		return false
	var s: PackedFloat64Array = _frames.duplicate()
	s.sort()
	var sum: float = 0.0
	var over20: int = 0
	for v: float in s:
		sum += v
		if v > 20.0:
			over20 += 1
	print("timerprobe: frames %d mean_ms %.3f p50_ms %.3f p95_ms %.3f p99_ms %.3f max_ms %.3f over_20ms %d" % [s.size(), sum / float(s.size()), _pct(s, 0.5), _pct(s, 0.95), _pct(s, 0.99), s[s.size() - 1], over20])
	var sl := PackedFloat64Array()
	for i: int in 100:
		var t0: int = Time.get_ticks_usec()
		OS.delay_msec(1)
		sl.append(float(Time.get_ticks_usec() - t0) / 1000.0)
	sl.sort()
	var ssum: float = 0.0
	for v: float in sl:
		ssum += v
	print("timerprobe: sleep_1ms x100 mean_ms %.3f p50_ms %.3f max_ms %.3f" % [ssum / 100.0, _pct(sl, 0.5), sl[99]])
	print("timerprobe: window pos %s size %s focused %s flags always_on_top %s screen_refresh %.1f vsync %d" % [DisplayServer.window_get_position(), DisplayServer.window_get_size(), DisplayServer.window_is_focused(), DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP), DisplayServer.screen_get_refresh_rate(), DisplayServer.window_get_vsync_mode()])
	return true
