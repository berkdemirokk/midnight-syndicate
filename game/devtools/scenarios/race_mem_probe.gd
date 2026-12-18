extends "res://devtools/capture_scenario.gd"
## Memory per race transition (devtools, windowed GPU run, one final validation shot). Builds the real race scene, waits for GO plus
## --hold seconds, frees it, waits for the free to settle, and prints one line per race with video, texture, buffer
## and static memory, object/resource/node counts and load/unload times. Tells a plateau from a per-race build-up.
## Args: --seq=city:day,city:night,... (explicit order) or --tracks=city,maslak --tods=day --repeat=10, --hold=5.
## Example: --capture=race_mem_probe --tracks=city --tods=day --repeat=10
## --cycle: 14 races over city, maslak, bogaz, dolapdere, taksim, nisantasi, yildirim twice, time of day cycling day, sunset, night.
## With 4 or more races the probe fails when video or static memory after a free grew more than GROWTH_LIMIT from race 3 to the last.

const SCENE: String = "res://race/race_scene.tscn"
const CAR_SCENE: String = "res://vehicles/noctra_sable/noctra_sable.tscn"
const CAR_SPEC: String = "res://vehicles/specs/noctra_sable.tres"
const TRACKS: Dictionary = {
	"city": "res://world/city_01/city_01.tscn",
	"maslak": "res://world/istanbul_maslak/istanbul_maslak.tscn",
	"bogaz": "res://world/istanbul_bogaz/istanbul_bogaz.tscn",
	"galata": "res://world/istanbul_galata/istanbul_galata.tscn",
	"yildirim": "res://world/istanbul_yildirim/istanbul_yildirim.tscn",
	"dolapdere": "res://world/istanbul_dolapdere/istanbul_dolapdere.tscn",
	"taksim": "res://world/istanbul_taksim/istanbul_taksim.tscn",
	"nisantasi": "res://world/istanbul_nisantasi/istanbul_nisantasi.tscn",
}
const WAIT_MAX_S: float = 40.0
const SETTLE_FRAMES: int = 60
const CYCLE_TRACKS: Array[String] = ["city", "maslak", "bogaz", "dolapdere", "taksim", "nisantasi", "yildirim"]
const CYCLE_TODS: Array[String] = ["day", "sunset", "night"]
const GROWTH_LIMIT: float = 0.05
const GROWTH_FROM_RACE: int = 3

var _go: bool = false
var _freed_video := PackedFloat64Array()  ## MB after each free, index = race - 1
var _freed_static := PackedFloat64Array()


func run() -> void:
	var seq: Array[String] = []
	if OS.get_cmdline_user_args().has("--cycle"):
		for r: int in CYCLE_TRACKS.size() * 2:
			seq.append("%s:%s" % [CYCLE_TRACKS[r % CYCLE_TRACKS.size()], CYCLE_TODS[r % CYCLE_TODS.size()]])
	elif _arg("--seq=") != "":
		for s: String in _arg("--seq=").split(","):
			seq.append(s)
	else:
		var rep: int = maxi(1, int(_arg("--repeat=")) if _arg("--repeat=") != "" else 1)
		for _r: int in rep:
			for t: String in _list_arg("--tracks=", PackedStringArray(["city"])):
				for tod: String in _list_arg("--tods=", PackedStringArray(["day"])):
					seq.append("%s:%s" % [t, tod])
	var hold: float = float(_arg("--hold=")) if _arg("--hold=") != "" else 5.0
	tree.auto_accept_quit = false
	_print_line("start", "-", 0, 0)
	for i: int in seq.size():
		var t: String = seq[i].get_slice(":", 0)
		var tod: String = seq[i].get_slice(":", 1)
		if not TRACKS.has(t):
			cap.fail("unknown track %s" % t)
			return
		var cfg := RaceConfig.new()
		cfg.use_garage_paint = false
		cfg.autopilot = true
		cfg.laps = 2
		cfg.opponent_count = 5
		cfg.track_scene = String(TRACKS[t])
		cfg.car_scene = CAR_SCENE
		cfg.car_spec_path = CAR_SPEC
		cfg.time_of_day = tod
		cfg.rival_mix = true
		_go = false
		var t0: int = Time.get_ticks_msec()
		var scene: RaceScene = (load(SCENE) as PackedScene).instantiate() as RaceScene
		scene.config = cfg
		tree.root.add_child(scene)
		scene.race.race_started.connect(func() -> void: _go = true)
		var waited: float = 0.0
		while not _go and waited < WAIT_MAX_S:
			await cap.wait_seconds(0.1)
			waited += 0.1
		var load_ms: int = Time.get_ticks_msec() - t0
		if not _go:
			cap.fail("%s: race never started" % seq[i])
		await _sample_frames(seq[i], hold)
		_print_line("race %d %s" % [i + 1, seq[i]], "loaded", load_ms, 0)
		if i == seq.size() - 1:
			await cap.shot("last_race_%s_%s" % [t, tod])
		var t1: int = Time.get_ticks_msec()
		scene.queue_free()
		await cap.wait_frames(SETTLE_FRAMES)
		_print_line("race %d %s" % [i + 1, seq[i]], "freed", load_ms, Time.get_ticks_msec() - t1)
		_freed_video.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0)
		_freed_static.append(OS.get_static_memory_usage() / 1048576.0)
	print("race_mem_probe: done %d races" % seq.size())
	_check_growth()


## Fails the run when memory after a free rose by more than GROWTH_LIMIT between race GROWTH_FROM_RACE and the last race.
func _check_growth() -> void:
	if _freed_video.size() <= GROWTH_FROM_RACE:
		return
	for pair: Array in [["video_mb", _freed_video], ["static_mb", _freed_static]]:
		var a: PackedFloat64Array = pair[1]
		var base: float = a[GROWTH_FROM_RACE - 1]
		var rise: float = a[a.size() - 1] / maxf(base, 1.0) - 1.0
		print("race_mem_probe: growth %s race %d %.1f -> race %d %.1f (%.1f %%)" % [pair[0], GROWTH_FROM_RACE, base, a.size(), a[a.size() - 1], rise * 100.0])
		if rise > GROWTH_LIMIT:
			cap.fail("%s grew %.1f %% after free from race %d (limit %.0f %%)" % [pair[0], rise * 100.0, GROWTH_FROM_RACE, GROWTH_LIMIT * 100.0])


# Measure wall time between process frames after GO, excluding scene construction.
func _sample_frames(label: String, seconds: float) -> void:
	var samples := PackedInt64Array()
	var start := Time.get_ticks_usec()
	var last := start
	while last - start < seconds * 1000000.0:
		await tree.process_frame
		var now := Time.get_ticks_usec()
		samples.append(now - last)
		last = now
	var count := samples.size()
	if count == 0:
		return
	samples.sort()
	var over_40: int = 0  # hitches: a frame of three 15.6 ms timer ticks or more (two ticks is what the limiter gives a hidden window)
	for us: int in samples:
		if us > 40000:
			over_40 += 1
	print("race_frames: %s frames %d fps %.2f p95_ms %.3f p99_ms %.3f draws %d primitives %d p50_ms %.3f max_ms %.3f over_40ms %d" % [
		label, count, count * 1000000.0 / (last - start),
		samples[ceili(count * 0.95) - 1] / 1000.0, samples[ceili(count * 0.99) - 1] / 1000.0,
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		samples[ceili(count * 0.5) - 1] / 1000.0, samples[count - 1] / 1000.0, over_40])


func _print_line(tag: String, phase: String, load_ms: int, unload_ms: int) -> void:
	const MB: float = 1048576.0
	print("race_mem_probe: %s %s video_mb %.1f texture_mb %.1f buffer_mb %.1f static_mb %.1f objects %d resources %d nodes %d load_ms %d unload_ms %d" % [
		tag, phase,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / MB,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / MB,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / MB,
		OS.get_static_memory_usage() / MB,
		int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		load_ms, unload_ms])


func _arg(prefix: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.trim_prefix(prefix)
	return ""


func _list_arg(prefix: String, fallback: PackedStringArray) -> PackedStringArray:
	var v: String = _arg(prefix)
	return PackedStringArray(v.split(",")) if v != "" else fallback
