class_name PerfCard
extends CanvasLayer
## On-screen performance card for device sessions (ROADMAP step 4, plan Track F1). The owner photographs it on the
## iPhone: there is no Mac to read logs (BLOCKERS B1). It shows frame time (mean, p50, p95, p99), the share of frames over
## 20 ms, the average fps of the last full minute, the longest frame after GO, app and video memory, iOS memory
## warnings, the preset, the device and the pass line verdict. Keeps the last 10 minutes of frames in a ring buffer
## for the percentiles; the pass-line counters cover the whole session. Prints one summary line when the race scene
## ends and keeps the final card on screen until the next session, so the result can be photographed in the menus.
## Shown only when Settings.perf_card is on (off by default) in a device-test or debug build. Never created headless.
## iOS supplies a pressure level, not degrees. Keep the peak across races until this card is disposed.

const RING_CAP: int = 36000  ## 10 minutes at 60 Hz
const REFRESH_FRAMES: int = 60
## Percentiles come from a fixed-bucket histogram of the ring (0.1 ms buckets up to 250 ms, the last bucket holds every
## longer frame): O(1) per frame and a 2,500-step walk per refresh instead of sorting 36,000 samples.
const BUCKETS_PER_MS: float = 10.0
const BUCKETS: int = 2500
const LAYER: int = 90
const TEXT_PX: int = 18
const TOP_FRACTION: float = 0.1  ## card top edge, share of the screen height below the safe inset
const MS_PER_MIN: float = 60000.0
const BYTES_PER_MB: float = 1048576.0
const P50: float = 0.5
const P95: float = 0.95
const P99: float = 0.99
## The device pass line (ROADMAP step 4): at most 3 % of frames over 20 ms, minute-20 average at least 55 fps, no frame
## over 100 ms after the countdown, no memory warning.
const SLOW_FRAME_MS: float = 20.0
const SLOW_SHARE_MAX: float = 0.03
const MINUTE_FPS_MIN: float = 55.0
const HITCH_MS_MAX: float = 100.0
const PASS_MINUTES: int = 20

static var _inst: PerfCard = null

var _ring: PackedFloat32Array = PackedFloat32Array()
var _count: int = 0  ## valid samples in the ring, up to RING_CAP
var _next: int = 0  ## ring write index
var _sum: float = 0.0  ## running sum of the valid samples, so the mean costs O(1) per refresh
var _hist: PackedInt32Array = PackedInt32Array()  ## frame count per bucket, ring samples only
var _frames: int = 0
var _draws: int = 0
var _draw_min: int = 2147483647
var _draw_peak: int = 0
var _prims: int = 0
var _started_ms: int = 0
var _active: bool = false
var _seen_race: bool = false
var _since_refresh: int = 0
var _label: Label = null
## Whole-session counters for the pass line (not limited to the ring).
var _samples: int = 0
var _slow: int = 0  ## frames over SLOW_FRAME_MS
var _after_go: bool = false  ## false during loading and the countdown, true from GO on
var _max_after_go: float = 0.0
var _minute_ms: float = 0.0  ## frame time summed in the minute being filled
var _minute_frames: int = 0
var _minute_fps: PackedFloat32Array = PackedFloat32Array()  ## average fps of every full minute, in order
var _mem_mb: float = 0.0
var _mem_peak_mb: float = 0.0
var _vram_mb: float = 0.0
var _vram_peak_mb: float = 0.0
var _mem_warnings: int = 0
var _thermal_now: int = ThermalGuard.THERMAL_UNKNOWN
var _thermal_peak: int = ThermalGuard.THERMAL_UNKNOWN
var _race_hooked: RaceManager = null
var _race_scene: RaceScene = null
var _gpu_ms: float = 0.0  ## measured GPU time of the main viewport
var _mirror_line: String = "mirror off"
var _lightmap_mb: float = 0.0  ## LightmapGI textures of the race scene, counted once at the hook
var _lightmaps: int = 0


func _init() -> void:
	layer = LAYER
	_ring.resize(RING_CAP)
	_hist.resize(BUCKETS)


func _ready() -> void:
	var ins: Vector4 = MSTheme.safe_insets()
	_label = MSTheme.make_label("", "digits", MSTheme.px(TEXT_PX), MSTheme.ACCENT, true)
	# Top centre under the track progress bar: the standings sit top left, lap and time top right, gauges at the bottom.
	_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_label.offset_top = ins.y + TOP_FRACTION * get_viewport().get_visible_rect().size.y
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.0, 0.0, 0.0, 0.62)  # night sky and lit facades behind the text: a dark plate keeps it readable in a photo
	back.set_content_margin_all(8.0)
	_label.add_theme_stylebox_override("normal", back)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.visible = false
	add_child(_label)


## iOS sends this when the app is close to being killed for memory: one is enough to miss the pass line.
func _notification(what: int) -> void:
	if what == NOTIFICATION_OS_MEMORY_WARNING:
		_mem_warnings += 1


## Starts a session, or restarts it. The card appears at once; the ring buffer starts empty.
static func begin_session(tree: SceneTree) -> void:
	if not (Settings.perf_card and Settings.perf_card_allowed()) or DisplayServer.get_name() == "headless":
		return
	if _inst == null or not is_instance_valid(_inst):
		_inst = PerfCard.new()
		tree.root.add_child(_inst)
	_inst.reset()


static func end_session() -> void:
	if _inst != null and is_instance_valid(_inst):
		_inst.finish()


func reset() -> void:
	_count = 0
	_next = 0
	_sum = 0.0
	_hist.fill(0)
	_frames = 0
	_draw_min = 2147483647
	_draw_peak = 0
	_started_ms = Time.get_ticks_msec()
	_active = true
	_seen_race = false
	_since_refresh = 0
	_samples = 0
	_slow = 0
	_after_go = false
	_max_after_go = 0.0
	_minute_ms = 0.0
	_minute_frames = 0
	_minute_fps = PackedFloat32Array()
	_mem_peak_mb = 0.0
	_vram_peak_mb = 0.0
	_mem_warnings = 0
	_thermal_now = ThermalGuard.THERMAL_UNKNOWN
	_race_hooked = null
	_race_scene = null
	_mirror_line = "mirror off"
	_lightmap_mb = 0.0
	_lightmaps = 0
	_label.visible = true


## Adds one frame time sample in milliseconds. Keeps only the newest RING_CAP samples in the ring; the pass-line
## counters (slow share, longest frame after GO, minute averages) cover the whole session.
func record(frame_ms: float) -> void:
	if _count == RING_CAP:
		_sum -= _ring[_next]  # the slot about to be overwritten leaves the running sum and the histogram
		_hist[_bucket(_ring[_next])] -= 1
	_ring[_next] = frame_ms
	_hist[_bucket(frame_ms)] += 1
	_sum += frame_ms
	_next = (_next + 1) % RING_CAP
	_count = mini(_count + 1, RING_CAP)
	_samples += 1
	if frame_ms > SLOW_FRAME_MS:
		_slow += 1
	if _after_go:
		_max_after_go = maxf(_max_after_go, frame_ms)
	_minute_ms += frame_ms
	_minute_frames += 1
	if _minute_ms >= MS_PER_MIN - 0.5:  # half a millisecond of slack: 3600 x 16.667 ms sums to 59999.99
		_minute_fps.append(1000.0 * float(_minute_frames) / _minute_ms)
		_minute_ms = 0.0
		_minute_frames = 0


## Binds the card to a race scene: countdown hook for the hitch clock, mirror and lightmap readings. The game's race
## scene is the current scene and binds itself; a capture scenario that adds a race scene as a child calls this.
func attach_race(rs: RaceScene) -> void:
	_seen_race = true
	if rs.race != null and rs.race != _race_hooked and not rs.race.countdown_tick.is_connected(on_countdown):
		rs.race.countdown_tick.connect(on_countdown)
		_race_hooked = rs.race
	if rs != _race_scene:
		_race_scene = rs
		var lm: Vector2 = lightmap_usage(rs)
		_lightmaps = int(lm.x)
		_lightmap_mb = lm.y


static func instance() -> PerfCard:
	return _inst if _inst != null and is_instance_valid(_inst) else null


## Countdown hook: 3, 2, 1 stop the hitch clock, 0 (GO) starts it. A retry counts down again.
func on_countdown(seconds_left: int) -> void:
	_after_go = seconds_left == 0


func sample_count() -> int:
	return _count


static func _bucket(frame_ms: float) -> int:
	return clampi(int(frame_ms * BUCKETS_PER_MS), 0, BUCKETS - 1)


## Percentiles right now (0.1 ms resolution, lower bucket edge).
func stats() -> Dictionary:
	var pct: Vector3 = _percentiles()
	return _summary(pct.x, pct.y, pct.z)


## p50, p95, p99 in one walk of the histogram.
func _percentiles() -> Vector3:
	if _count == 0:
		return Vector3.ZERO
	var last: float = float(_count - 1)
	var r50: int = int(floorf(P50 * last))
	var r95: int = int(floorf(P95 * last))
	var r99: int = int(floorf(P99 * last))
	var out := Vector3(-1.0, -1.0, -1.0)
	var seen: int = 0
	for b: int in BUCKETS:
		seen += _hist[b]
		if out.x < 0.0 and seen > r50:
			out.x = float(b) / BUCKETS_PER_MS
		if out.y < 0.0 and seen > r95:
			out.y = float(b) / BUCKETS_PER_MS
		if seen > r99:
			out.z = float(b) / BUCKETS_PER_MS
			break
	return out


func _summary(p50: float, p95: float, p99: float) -> Dictionary:
	var mins: int = _minute_fps.size()
	return {
		"frames": _frames,
		"mean_ms": _sum / float(_count) if _count > 0 else 0.0,
		"p50_ms": p50,
		"p95_ms": p95,
		"p99_ms": p99,
		"slow_share": float(_slow) / float(_samples) if _samples > 0 else 0.0,
		"max_after_go_ms": _max_after_go,
		"minute_fps": _minute_fps,
		"first_minute_fps": _minute_fps[0] if mins > 0 else 0.0,
		"last_minute_fps": _minute_fps[mins - 1] if mins > 0 else 0.0,
		"minute20_fps": _minute_fps[PASS_MINUTES - 1] if mins >= PASS_MINUTES else 0.0,
		"mem_mb": _mem_mb,
		"mem_peak_mb": _mem_peak_mb,
		"vram_mb": _vram_mb,
		"vram_peak_mb": _vram_peak_mb,
		"mem_warnings": _mem_warnings,
		"preset": Settings.get_preset_id(),
		"msaa": [0, 2, 4, 8][clampi(int(Settings.get_preset().msaa_3d), 0, 3)],  ## live preset MSAA as a sample count (0 = off)
		"thermal_step": ThermalGuard.step,  ## thermal step-downs applied this session (0 = none)
		"thermal_pending": ThermalGuard.pending,
		"thermal_now": _thermal_now,
		"thermal_peak": _thermal_peak,
		"gpu_ms": _gpu_ms,
		"mirror": _mirror_line,
		"lightmaps": _lightmaps,
		"lightmap_mb": _lightmap_mb,
		"draws": _draws,
		"draw_min": 0 if _frames == 0 else _draw_min,
		"draw_peak": _draw_peak,
		"prims": _prims,
		"minutes": float(Time.get_ticks_msec() - _started_ms) / MS_PER_MIN,
	}


## The pass line on a stats() dictionary: "pass", "miss", or "wait" while fewer than PASS_MINUTES full minutes exist.
## Every miss names its rule, so one photo says what failed.
static func verdict(s: Dictionary) -> String:
	var misses: PackedStringArray = PackedStringArray()
	if float(s.slow_share) > SLOW_SHARE_MAX:
		misses.append(">20ms")
	if float(s.max_after_go_ms) > HITCH_MS_MAX:
		misses.append("hitch")
	if int(s.mem_warnings) > 0:
		misses.append("memwarn")
	var full: bool = (s.minute_fps as PackedFloat32Array).size() >= PASS_MINUTES
	if full and float(s.minute20_fps) < MINUTE_FPS_MIN:
		misses.append("min20")
	if not misses.is_empty():
		return "MISS " + " ".join(misses)
	return "PASS" if full else "wait (%d/%d min)" % [(s.minute_fps as PackedFloat32Array).size(), PASS_MINUTES]


func _process(delta: float) -> void:
	if not _active:
		return
	var tree: SceneTree = get_tree()
	var rs: RaceScene = tree.current_scene as RaceScene
	if rs != null:
		attach_race(rs)
	elif _seen_race and not (is_instance_valid(_race_scene) and _race_scene.is_inside_tree()):
		finish()  # the race scene has gone: the session is over
		return
	record(delta * 1000.0)
	_frames += 1
	_draws = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	_prims = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	_draw_min = mini(_draw_min, _draws)
	_draw_peak = maxi(_draw_peak, _draws)
	_since_refresh += 1
	if _since_refresh >= REFRESH_FRAMES or _frames == 120:
		_since_refresh = 0
		_refresh()


## LightmapGI count and texture memory under root (MB). Computed from size, layer count and format (a 4x4 Image of the
## format gives the bytes per pixel, block-compressed formats included), so nothing is read back from the GPU.
static func lightmap_usage(root: Node) -> Vector2:
	var n: int = 0
	var bytes: float = 0.0
	for node: Node in root.find_children("*", "LightmapGI", true, false):
		n += 1
		var data: LightmapGIData = (node as LightmapGI).light_data
		if data == null:
			continue
		for tex: Variant in data.get("lightmap_textures") as Array:
			var layered: TextureLayered = tex as TextureLayered
			if layered == null or layered.get_layers() == 0:
				continue
			var px_bytes: float = float(Image.create_empty(4, 4, false, layered.get_format()).get_data_size()) / 16.0
			var mips: float = 4.0 / 3.0 if layered.has_mipmaps() else 1.0
			bytes += px_bytes * float(layered.get_width() * layered.get_height() * layered.get_layers()) * mips
	return Vector2(n, bytes / BYTES_PER_MB)


## The High wet-road mirror: resolution fraction, render-target size, its share of the screen pixels; and the frame's GPU ms.
func _sample_mirror() -> void:
	var root_rid: RID = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(root_rid, true)
	_gpu_ms = RenderingServer.viewport_get_measured_render_time_gpu(root_rid)
	var pr: PlanarReflection = _race_scene._reflection if is_instance_valid(_race_scene) else null
	if pr == null or not pr.is_enabled() or pr.viewport() == null:
		_mirror_line = "mirror off"
		return
	# Godot 4.7.2 returns 0 GPU ms for this SubViewport (checked on the RTX 5060 Ti), so the card shows the mirror's
	# pixel share of the screen; its cost is the main gpu ms with the mirror on against High without it.
	var vp: SubViewport = pr.viewport()
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var share: float = float(vp.size.x * vp.size.y) / maxf(1.0, screen.x * screen.y)
	_mirror_line = "mirror %.2f %dx%d (%.0f%% of screen px)%s" % [pr.resolution_fraction, vp.size.x, vp.size.y, 100.0 * share,
		" every 2nd frame" if pr.every_second_frame else ""]


func _sample_memory() -> void:
	_mem_mb = float(OS.get_static_memory_usage()) / BYTES_PER_MB
	_vram_mb = float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)) / BYTES_PER_MB
	_mem_peak_mb = maxf(_mem_peak_mb, _mem_mb)
	_vram_peak_mb = maxf(_vram_peak_mb, _vram_mb)


func _observe_heat(level: int) -> void:
	_thermal_now = level
	_thermal_peak = maxi(_thermal_peak, level)


static func _heat_name(level: int) -> String:
	return ["nominal", "fair", "serious", "critical"][level] if level >= 0 and level <= 3 else "n/a"


func _refresh() -> void:
	_observe_heat(ThermalGuard._get_thermal_state())
	_sample_memory()
	_sample_mirror()
	_label.text = card_text(stats())


## The card, six short lines. Public so the tests can read what the photo will show.
static func card_text(s: Dictionary) -> String:
	var drift: String = "drift n/a"
	if (s.minute_fps as PackedFloat32Array).size() >= 2:
		drift = "drift %+.1f fps" % (float(s.last_minute_fps) - float(s.first_minute_fps))
	return "\n".join([
		"PERF %s  scale %.2f  %s  %s %s  %.1f min  %s" % [s.preset, Settings.get_render_scale(), OS.get_model_name(),
			OS.get_name(), OS.get_version(), s.minutes, BuildInfo.tag() if not BuildInfo.tag().is_empty() else "dev build"],
		"%.1f ms mean  %.1f p50  %.1f p95  %.1f p99  >20ms %.1f%%  max after GO %.0f ms" % [
			s.mean_ms, s.p50_ms, s.p95_ms, s.p99_ms, 100.0 * float(s.slow_share), s.max_after_go_ms],
		"last %.1f  first %.1f  min20 %.1f fps  thermal %s peak %s (%s)  step %d%s" % [
			s.last_minute_fps, s.first_minute_fps, s.minute20_fps, _heat_name(s.thermal_now), _heat_name(s.thermal_peak),
			drift, s.thermal_step, "+" if s.thermal_pending else ""],
		"mem %.0f MB (peak %.0f)  vram %.0f MB (peak %.0f)  mem warnings %d" % [
			s.mem_mb, s.mem_peak_mb, s.vram_mb, s.vram_peak_mb, s.mem_warnings],
		"%d draws (min %d, peak %d)  %dk prims  %s" % [s.draws, s.draw_min, s.draw_peak, int(s.prims) / 1000, verdict(s)],
		"gpu %.2f ms  msaa %dx  %s  lightmaps %d (%.1f MB)" % [s.gpu_ms, s.msaa, s.mirror, s.lightmaps, s.lightmap_mb],
	])


## Prints the session summary once. The final card stays on screen (frozen) until the next session starts, so the
## owner can photograph it on the results or menu screens; Settings > perf card off hides it.
func finish() -> void:
	if not _active:
		return
	_refresh()
	var s: Dictionary = stats()
	print("PERF session preset=%s frames=%d mean_ms=%.2f p50_ms=%.2f p95_ms=%.2f p99_ms=%.2f slow_share=%.4f max_after_go_ms=%.1f minute_fps=%s mem_peak_mb=%.0f vram_peak_mb=%.0f mem_warnings=%d thermal_step=%d draws_min=%d draws_peak=%d prims=%d minutes=%.2f verdict=%s" % [
		s.preset, s.frames, s.mean_ms, s.p50_ms, s.p95_ms, s.p99_ms, s.slow_share, s.max_after_go_ms, str(Array(s.minute_fps)),
		s.mem_peak_mb, s.vram_peak_mb, s.mem_warnings, s.thermal_step, s.draw_min, s.draw_peak, _prims, s.minutes, verdict(s)])
	_active = false
	_label.text = "LAST RACE\n" + card_text(s)
	_label.visible = Settings.perf_card
