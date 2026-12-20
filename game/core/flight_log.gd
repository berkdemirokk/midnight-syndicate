extends Node
## Flight log (autoload FlightLog): the phone tells us what happened. No Mac and no crash log, so the game keeps one small
## JSON in user:// (the running session, the last screen changes, the last races, the last abnormal ends) and the owner
## copies report() to the clipboard from Settings > Graphics and pastes it into the chat. Nothing is sent anywhere.
## An abnormal end = the last written state was still "foreground" at the next start (crash, kill by the system, force
## quit). Off headless and in capture runs; the static functions below are pure so tests drive them without a display.

const PATH: String = "user://flight_log.json"
const KEEP_ABNORMAL: int = 5
const KEEP_RACES: int = 8
const KEEP_SCREENS: int = 12
const SAMPLE_RACE_MS: int = 5000
const SAMPLE_MENU_MS: int = 30000
const FINISH_WINDOW_MS: int = 5000
const SLOW_MS: float = 20.0
const HITCH_MS: float = 50.0
const MB: float = 1048576.0
const REPORT_LINES: int = 60

var _active: bool = false
var recover_menu: bool = false
var _data: Dictionary = {"session": {}, "abnormal": [], "races": [], "screens": []}
var _session: Dictionary = {}
var _task: int = -1
var _dirty: bool = false
var _last_sample_ms: int = 0
var _max_frame_ms: float = 0.0  ## longest frame since the last sample
var _skip_frame: bool = true  ## the first frame after start or resume is not a real frame
var _nav_start_ms: int = -1  ## Router went busy: the goto call
var _mem_warnings: int = 0
var _race: Dictionary = {}  ## the race being recorded, empty outside one
var _rs: Node = null
var _hooked: Object = null
var _load_t0: int = -1
var _go: bool = false
var _pipe_at_go: int = 0
var _pipe_base: int = 0
var _prev_us: int = 0
var _window_peak_ms: float = 0.0
var _window_start: int = 0
var _before: Array = []
var _finish: Dictionary = {}
var _finish_us: int = 0
var _results_ms: int = -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # the pause menu is still a screen worth sampling
	_active = DisplayServer.get_name() != "headless" and not _is_capture_run()
	set_process(_active)
	if not _active:
		return
	_data = parse(FileAccess.get_file_as_string(PATH) if FileAccess.file_exists(PATH) else "")
	recover_menu = interrupted_menu(_data["session"])
	_data = begin_session(_data)
	_session = {
		"build": BuildInfo.tag(), "model": OS.get_model_name(), "os": "%s %s" % [OS.get_name(), OS.get_version()],
		"start": Time.get_datetime_string_from_system(true), "state": "foreground", "up_s": 0, "first_menu_ms": -1,
		"screen": "", "rs": 1.0, "mem_warn": 0, "pipe": 0,
	}
	_pipe_base = _pipelines()
	Router.scene_changing.connect(func() -> void: _nav_start_ms = Time.get_ticks_msec())
	Router.scene_changed.connect(_on_scene_changed)
	_write(false)
	await RenderingServer.frame_post_draw
	_session["first_menu_ms"] = Time.get_ticks_msec()  # engine start to the first drawn frame
	_on_scene_changed(get_tree().current_scene.scene_file_path if get_tree().current_scene != null else "")


func _notification(what: int) -> void:
	if not _active:
		return
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_session["state"] = "background"
		_write(true)  # synchronous: the system may freeze the process right after
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		_session["state"] = "foreground"
		_skip_frame = true
		_write(false)
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		_session["state"] = "quit"
		_write(true)
	elif what == NOTIFICATION_OS_MEMORY_WARNING:
		_mem_warnings += 1
		_session["mem_warn"] = _mem_warnings


func _process(_delta: float) -> void:
	var us := Time.get_ticks_usec()
	var now: int = us / 1000
	# Slow motion and the offline driving pace scale delta, but never wall time.
	var ms: float = (us - _prev_us) / 1000.0
	_prev_us = us
	if _skip_frame:
		_skip_frame = false
	else:
		_max_frame_ms = maxf(_max_frame_ms, ms)
		_window_peak_ms = maxf(_window_peak_ms, ms)
		if not _race.is_empty() and _go and _finish.is_empty() and not get_tree().paused:
			_race["frames"] += 1
			_race["sum_ms"] += ms
			_race["slow"] += 1 if ms > SLOW_MS else 0
			_race["hitch"] += 1 if ms > HITCH_MS else 0
			_race["max_ms"] = maxf(_race["max_ms"], ms)
	if _rs != null and is_instance_valid(_rs):
		_hook_race()
	if _results_ms >= 0 and (now - _window_start >= 1000 or now - _results_ms >= FINISH_WINDOW_MS):
		_finish["samples"].append(_window_sample(now))
		if now - _results_ms >= FINISH_WINDOW_MS:
			_results_ms = -1
			_finish["last"] = "results+5s"
		_write(false)
	elif _go and _finish.is_empty() and not get_tree().paused and now - _window_start >= 1000:
		_before = trim(_before, _window_sample(now), 5)
	if _dirty and (_task < 0 or WorkerThreadPool.is_task_completed(_task)):
		_write(false)  # a write skipped because the last one was still running
	var every: int = SAMPLE_RACE_MS if not _race.is_empty() else SAMPLE_MENU_MS
	if now - _last_sample_ms >= every:
		_last_sample_ms = now
		_sample()
		_write(false)


## One small sample per second. Unavailable process and GPU counters are distinct from free memory.
func _window_sample(now: int) -> Dictionary:
	var footprint: int = -1
	if Engine.has_singleton("ThermalStateProvider"):
		var provider := Engine.get_singleton("ThermalStateProvider")
		if provider != null and provider.has_method("get_process_memory_bytes"):
			footprint = provider.call("get_process_memory_bytes")
	var video := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)
	var sample := {"ms": now, "frame_max_ms": snappedf(_window_peak_ms, 0.1),
		"process_ms": snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.01),
		"static_mb": roundi(OS.get_static_memory_usage() / MB), "process_mb": roundi(footprint / MB) if footprint > 0 else -1,
		"video_mb": roundi(video / MB) if video > 0 else -1, "objects": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"resources": int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)), "thermal": ThermalGuard._get_thermal_state(),
		"fps": Engine.get_frames_per_second(), "warnings": _mem_warnings, "pipelines": _pipelines() - _pipe_base}
	_window_peak_ms = 0.0
	_window_start = now
	return sample


## The existing async writer coalesces checkpoints if storage is busy. No profile or driver data.
func finish_step(stage: String) -> void:
	if not _active:
		return
	if stage == "results" and _finish.has("results_ms"):
		return  # replay exit is not another finish
	var us := Time.get_ticks_usec()
	if stage == "finish":
		_finish_us = us
		_finish = {"start_ms": us / 1000, "samples": _before, "event": _race.get("event", "")}
		_before = []
		_session["finish"] = _finish
		_finish["samples"].append(_window_sample(us / 1000))
	if _finish.is_empty():
		return
	_finish["last"] = stage
	_finish[stage + "_ms"] = snappedf((us - _finish_us) / 1000.0, 0.01)
	if stage == "results":
		_results_ms = us / 1000
		_window_start = _results_ms
		RenderingServer.frame_post_draw.connect(finish_step.bind("drawn"), CONNECT_ONE_SHOT)
	_write(false)


func profile_saved(duration_us: int, saved: bool) -> void:
	if not _finish.is_empty() and not _finish.has("results_ms"):
		_finish["save_ms"] = snappedf(duration_us / 1000.0, 0.01)
		_finish["saved"] = saved
		finish_step("saved" if saved else "save_failed")


func _on_scene_changed(path: String) -> void:
	await RenderingServer.frame_post_draw
	var now: int = Time.get_ticks_msec()
	var took: int = now - _nav_start_ms if _nav_start_ms >= 0 else 0
	var start: int = _nav_start_ms if _nav_start_ms >= 0 else now
	_nav_start_ms = -1
	var cur: Node = get_tree().current_scene
	_session["screen"] = path
	if not _finish.is_empty() and not _finish.has("exit_ms"):
		_finish["exit_ms"] = took
		_finish["to"] = path.get_file()
	if path == LoadingScreen.SCENE or cur is RaceScene:
		if _load_t0 < 0:
			_load_t0 = start
	if cur is RaceScene:
		_begin_race(cur)
	else:
		_finish_race()
		_session.erase("race_ctx")
		if path != LoadingScreen.SCENE:
			_load_t0 = -1
	_data["screens"] = trim(_data["screens"] as Array, {"p": path, "ms": took}, KEEP_SCREENS)
	_sample()
	_write(false)


func _begin_race(rs: Node) -> void:
	var t0: int = _load_t0  # a retry (Router.reload) ends the old race, which must not wipe this load's start
	_finish_race()
	_load_t0 = t0
	_rs = rs
	_session.erase("finish")
	_finish = {}
	_before = []
	_results_ms = -1
	_hooked = null
	_go = false
	_race = {"frames": 0, "sum_ms": 0.0, "slow": 0, "hitch": 0, "max_ms": 0.0, "comp": 0, "load_ms": -1, "mem": 0.0, "tex": 0.0,
		"vid": 0.0, "scale": 1.0, "thermal": 0, "event": "", "track": "", "hour": "", "preset": Settings.get_preset_id(), "laps": 0}
	_fill_race_ctx()


## The race manager appears after the scene's _ready, so the countdown hook is bound when it shows up.
func _hook_race() -> void:
	var rm: Object = _rs.get("race")
	if rm == null or rm == _hooked:
		return
	if _hooked != null or _go:
		_begin_race(_rs)  # in-place retry replaces the manager without a Router transition
	_hooked = rm
	rm.connect("countdown_tick", _on_tick)
	_fill_race_ctx()


func _on_tick(left: int) -> void:
	if _race.is_empty():
		return
	if _race["load_ms"] < 0 and _load_t0 >= 0:
		_race["load_ms"] = Time.get_ticks_msec() - _load_t0
	if left == 0:
		_go = true
		_window_start = Time.get_ticks_msec()
		_window_peak_ms = 0.0
		_pipe_at_go = _pipelines()


func _fill_race_ctx() -> void:
	var cfg: Object = _rs.get("config_used") if _rs != null else null
	if cfg != null:
		_race["event"] = str(cfg.get("event_id"))
		_race["track"] = str(cfg.get("track_scene")).get_file().get_basename()
		_race["hour"] = str(cfg.get("time_of_day"))
		_race["laps"] = int(cfg.get("laps"))
		_session["race_ctx"] = "event=%s track=%s hour=%s preset=%s laps=%d" % [_race["event"], _race["track"], _race["hour"], _race["preset"], _race["laps"]]


func _finish_race() -> void:
	if _race.is_empty():
		return
	if _go:
		_race["comp"] = _pipelines() - _pipe_at_go
	_race["thermal"] = ThermalGuard.step
	_sample()
	if _race["frames"] > 0 or _race["load_ms"] >= 0:
		var record := race_record(_race)
		if not _finish.is_empty():
			# Keep the full trace in the current session, not in every historical row on every write.
			var summary := _finish.duplicate()
			summary.erase("samples")
			record["finish"] = summary
		_data["races"] = trim(_data["races"] as Array, record, KEEP_RACES)
	_race = {}
	_rs = null
	_hooked = null
	_go = false
	_load_t0 = -1


func _sample() -> void:
	var tex: float = Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / MB
	var vid: float = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / MB
	var stat: float = Performance.get_monitor(Performance.MEMORY_STATIC) / MB
	_session["fps"] = roundi(Engine.get_frames_per_second())
	_session["max_ms"] = snappedf(_max_frame_ms, 0.1)
	_session["static_mb"] = roundi(stat)
	_session["tex_mb"] = roundi(tex)
	_session["vid_mb"] = roundi(vid)
	var avail: float = float(OS.get_memory_info().get("available", -1))  # -1 = the platform does not say
	_session["avail_mb"] = roundi(avail / MB) if avail >= 0.0 else -1
	_session["rs"] = snappedf(Settings.get_render_scale(), 0.01)
	_session["pipe"] = _pipelines() - _pipe_base
	_max_frame_ms = 0.0
	if not _race.is_empty():
		_race["mem"] = maxf(_race["mem"], stat)
		_race["tex"] = maxf(_race["tex"], tex)
		_race["vid"] = maxf(_race["vid"], vid)
		_race["scale"] = minf(_race["scale"], Settings.get_render_scale())


func _pipelines() -> int:
	var n: int = 0
	for m: int in [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE,
			Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]:
		n += int(Performance.get_monitor(m))
	return n


## Writes the file. The JSON text is made here; the disk write runs on a worker so the frame pays nothing. A write still
## running when the next one is due is skipped (dirty flag, the next sample retries). sync = on pause and quit.
func _write(sync: bool) -> void:
	if not _active:
		return
	if not sync and _task >= 0 and not WorkerThreadPool.is_task_completed(_task):
		_dirty = true
		return
	_dirty = false
	_session["up_s"] = Time.get_ticks_msec() / 1000
	_data["session"] = _session
	var text: String = JSON.stringify(_data)
	if sync:
		if _task >= 0:
			WorkerThreadPool.wait_for_task_completion(_task)
			_task = -1
		_save(text)
		return
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
	_task = WorkerThreadPool.add_task(_save.bind(text))


static func _save(text: String) -> void:
	var f: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(text)


static func _is_capture_run() -> bool:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			return true
	return false


## The text for the clipboard. Empty log (inactive or headless) still gives the header.
func report() -> String:
	_write_session_now()
	return report_text(_data)


func _write_session_now() -> void:
	if _active:
		_sample()
		_session["up_s"] = Time.get_ticks_msec() / 1000
		_data["session"] = _session


# ---- pure functions (tests drive these) ----


## A broken, missing or wrong-typed file gives the empty log.
static func parse(text: String) -> Dictionary:
	var out: Dictionary = {"session": {}, "abnormal": [], "races": [], "screens": []}
	var j := JSON.new()  # the instance form reports a bad file as an error code, not an engine error line
	var v: Variant = j.data if j.parse(text) == OK else null
	if not v is Dictionary:
		return out
	for key: String in ["abnormal", "races", "screens"]:
		if (v as Dictionary).get(key) is Array:
			out[key] = (v as Dictionary)[key]
	if (v as Dictionary).get("session") is Dictionary:
		out["session"] = (v as Dictionary)["session"]
	return out


## The last session ended abnormally when it was still "foreground" (a clean exit or a background pause writes another state).
static func is_abnormal(prev: Dictionary) -> bool:
	return prev.get("state", "") == "foreground"


## An unclean stop is a hint, not proof of a crash. Retry 3D on the next clean launch.
static func interrupted_menu(prev: Dictionary) -> bool:
	return is_abnormal(prev) and prev.get("screen", "") in ["", "res://ui/menus/main_menu.tscn"]


## Moves the previous session into the abnormal list when it ended abnormally. Returns the new log.
static func begin_session(data: Dictionary) -> Dictionary:
	var prev: Dictionary = data.get("session", {})
	if is_abnormal(prev):
		data["abnormal"] = trim(data["abnormal"] as Array, prev, KEEP_ABNORMAL)
	data["session"] = {}
	return data


## Appends item and keeps the newest cap entries.
static func trim(list: Array, item: Variant, cap: int) -> Array:
	var out: Array = list.duplicate()
	out.append(item)
	while out.size() > cap:
		out.remove_at(0)
	return out


static func race_record(r: Dictionary) -> Dictionary:
	var frames: int = int(r.get("frames", 0))
	var sum_ms: float = float(r.get("sum_ms", 0.0))
	return {
		"event": r.get("event", ""), "track": r.get("track", ""), "hour": r.get("hour", ""), "preset": r.get("preset", ""),
		"laps": r.get("laps", 0), "load_ms": r.get("load_ms", -1), "frames": frames,
		"avg_fps": snappedf(1000.0 * frames / sum_ms, 0.1) if sum_ms > 0.0 else 0.0,
		"slow_pct": snappedf(100.0 * int(r.get("slow", 0)) / frames, 0.1) if frames > 0 else 0.0,
		"over50": r.get("hitch", 0), "max_ms": snappedf(float(r.get("max_ms", 0.0)), 0.1), "comp": r.get("comp", 0),
		"mem": roundi(r.get("mem", 0.0)), "tex": roundi(r.get("tex", 0.0)), "vid": roundi(r.get("vid", 0.0)),
		"scale": snappedf(float(r.get("scale", 1.0)), 0.01), "thermal": r.get("thermal", 0),
	}


static func _end_line(s: Dictionary) -> String:
	var line := "  %s up %ss screen %s %s fps %s maxframe %sms mem static %s tex %s vid %s avail %sMB scale %s warn %s pipe %s" % [
		s.get("start", "?"), s.get("up_s", "?"), str(s.get("screen", "?")).get_file(), s.get("race_ctx", ""), s.get("fps", "?"),
		s.get("max_ms", "?"), s.get("static_mb", "?"), s.get("tex_mb", "?"), s.get("vid_mb", "?"), s.get("avail_mb", "?"),
		s.get("rs", "?"), s.get("mem_warn", 0), s.get("pipe", 0)]
	if s.get("finish") is Dictionary:
		line += " finish " + JSON.stringify(s["finish"])
	return line


## Plain text, at most REPORT_LINES lines, no personal data.
static func report_text(data: Dictionary) -> String:
	var s: Dictionary = data.get("session", {})
	var lines: PackedStringArray = []
	lines.append("FLIGHT LOG  build %s" % str(s.get("build", "?")))
	lines.append("device %s  %s  started %s" % [s.get("model", "?"), s.get("os", "?"), s.get("start", "?")])
	lines.append("first menu frame %s ms after process start  up %s s  state %s" % [s.get("first_menu_ms", "?"), s.get("up_s", "?"), s.get("state", "?")])
	lines.append("now:" + _end_line(s))
	var ab: Array = data.get("abnormal", [])
	lines.append("ABNORMAL ENDS (last %d): %d" % [KEEP_ABNORMAL, ab.size()])
	for i: int in range(ab.size() - 1, -1, -1):
		lines.append(_end_line(ab[i] as Dictionary) if ab[i] is Dictionary else "  ?")
	var races: Array = data.get("races", [])
	lines.append("RACES (last %d): %d" % [KEEP_RACES, races.size()])
	for i: int in range(races.size() - 1, -1, -1):
		var r: Variant = races[i]
		if not r is Dictionary:
			continue
		lines.append("  %s %s %s %s laps %s load %sms | %s frames avg %s fps >20ms %s%% >50ms %s max %sms comp %s | mem %s tex %s vid %s scale %s thermal %s" % [
			r.get("event", ""), r.get("track", ""), r.get("hour", ""), r.get("preset", ""), r.get("laps", 0), r.get("load_ms", -1),
			r.get("frames", 0), r.get("avg_fps", 0), r.get("slow_pct", 0), r.get("over50", 0), r.get("max_ms", 0), r.get("comp", 0),
			r.get("mem", 0), r.get("tex", 0), r.get("vid", 0), r.get("scale", 1), r.get("thermal", 0)])
		if r.get("finish") is Dictionary:
			var f: Dictionary = r["finish"]
			lines.append("  finish %s save %sms results %sms drawn %sms exit %sms" % [
				f.get("last", "?"), f.get("save_ms", "-"), f.get("results_ms", "-"), f.get("drawn_ms", "-"), f.get("exit_ms", "-")])
	var scr: Array = data.get("screens", [])
	lines.append("SCREENS (last %d, ms from goto to first frame): %d" % [KEEP_SCREENS, scr.size()])
	for i: int in range(scr.size() - 1, -1, -1):
		if scr[i] is Dictionary:
			lines.append("  %s %s ms" % [str(scr[i].get("p", "")).get_file(), scr[i].get("ms", 0)])
	if lines.size() > REPORT_LINES:
		lines.resize(REPORT_LINES)
	return "\n".join(lines)
