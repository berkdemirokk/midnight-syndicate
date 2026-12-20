extends Node
## Graphics presets, audio buses, controls and language. Saved to user://settings.cfg.
## Graphics values come from GraphicsPreset (see graphics_preset.gd).

signal changed(section: String)
signal thermal_load_changed(reduced: bool)

const SECTION_GRAPHICS: String = "graphics"
const SECTION_AUDIO: String = "audio"
const SECTION_CONTROLS: String = "controls"
const SECTION_GENERAL: String = "general"
const PRESET_IDS: PackedStringArray = ["low", "medium", "high"]
const STEERING_MODES: PackedStringArray = ["buttons", "tilt", "assist"]
const LANGUAGES: PackedStringArray = ["tr", "en", "es", "ca"]
## Rival skill factor per difficulty (race_scene applies it on top of the event's skill, capped at 1.0).
const DIFFICULTY_IDS: PackedStringArray = ["easy", "normal", "hard"]
const DIFFICULTY_MULTS: PackedFloat32Array = [0.90, 1.0, 1.08]  ## hard 1.04 until 2026-12-09 (gap audit row 16: barely felt)
const BUZZ_GAP_MS: int = 250
const IMPACT_GAP_MS: int = 80  ## impacts skip BUZZ_GAP_MS but keep this short gap, so a grinding contact is not one long buzz
const REDUCED_MOTION_LEVELS: PackedStringArray = ["off", "low", "high"]
const CAMERA_STYLES: PackedStringArray = ["steady", "dynamic", "sport"]  ## steady: small speed/nitro lens change, no nitro pull-back (players prone to motion sickness)
const BLOOM_LEVELS: PackedStringArray = ["normal", "soft"]
const BLOOM_SOFT_MUL: float = 0.6  ## soft bloom: the preset's (and the hour's) glow at 60 %
## Frame rate caps offered in the settings screen (Engine.max_fps).
const FPS_CAPS: PackedInt32Array = [30, 60]
const PRESSURE_SMOOTH_S: float = 0.5
## Dynamic resolution without GPU timing (blind_resolution_tick; every iPhone: Godot's Metal driver reports no GPU time).
const MISS_OVER: float = 1.2  ## a frame this far over the budget is a missed one
const MISS_MEMORY_S: float = 4.0  ## missed frames fade from the count over about this long
const MISS_LIMIT: float = 3.0  ## count that steps the scale down: about one miss a second held; one hitch or a pair never does
const CALM_MISSES: float = 0.5  ## below this count the race runs clean
const LOAD_HITCH_MS: float = 100.0  ## longer frames are loading or the app coming back, not GPU load
const PROBE_WAIT_S: float = 12.0  ## clean seconds before one step up is tried; doubled each time that step fails
const PROBE_WAIT_MAX_S: float = 48.0
const PERF_MODES: PackedStringArray = ["performance", "quality"]  ## 60 FPS cap / stable 30 FPS cap
## Settings key -> AudioServer bus name. Missing buses are created at startup.
const AUDIO_BUSES: Dictionary = {"master": "Master", "music": "Music", "sfx": "SFX", "engine": "Engine", "ui": "UI"}
const DEFAULT_VOLUMES: Dictionary = {"master": 1.0, "music": 0.8, "sfx": 1.0, "engine": 1.0, "ui": 1.0}
const MUTE_DB: float = -80.0
## Float slack so that a step lands once per interval even after summing many frame deltas.
const TIME_EPS: float = 0.0001
## settings.cfg graphics revision. 1 (or missing): written while every desktop started on medium (migrate_preset).
const GRAPHICS_REV: int = 2
## Showroom screens (garage, main-menu stage) draw one static car, so on desktop Medium and High they render at native
## scale with at least this MSAA. Owner report 2026-12-03: Medium drew the garage car at 0.85 scale with no anti-aliasing
## while every reviewed capture was High. Garage High costs 1.4 ms a frame on the RTX 5060 Ti (desktop number).
const SHOWROOM_MSAA: Viewport.MSAA = Viewport.MSAA_4X

@export var config_path: String = "user://settings.cfg"
## Dynamic resolution: frames slower than dyn_slow_ms step the scale down, faster than
## dyn_fast_ms step it up. The gap between the two is the hysteresis band.
@export_range(1.0, 100.0, 0.5) var dyn_slow_ms: float = 18.0
@export_range(1.0, 100.0, 0.5) var dyn_fast_ms: float = 13.0
@export_range(0.01, 0.5, 0.01) var dyn_step: float = 0.05
@export_range(0.1, 10.0, 0.1) var dyn_step_interval_s: float = 1.0

## When false, setters change memory only and nothing is written to config_path.
## The capture harness turns this off so a screenshot run never rewrites the player's settings.
var autosave: bool = true
var steering_mode: String = "buttons"
var auto_accelerate: bool = true
var haptics: bool = true
var difficulty: String = "normal"  ## easy / normal / hard: rival skill, see difficulty_mult()
var reduced_motion: String = "high"  ## off: no speed blur or camera push-back, showroom camera and menu intro still; low: half the push-back, 3 blur taps, menu intro fades without the rise
var camera_style: String = "dynamic"
var bloom: String = "normal"
var language: String = "en"
## Frame-time card (ui/hud/perf_card.gd). Off by default everywhere; the Graphics tab switch (SHOW PERFORMANCE) turns
## it on, and that switch exists only in device-test builds (export feature "testflight", ios-perf-N) and debug builds.
var perf_card: bool = false
## Thermal step-down (ThermalGuard): on by default. While a step holds, _thermal_hold keeps the player's own preset, fps
## cap and dynamic-resolution choice; the file always gets those, never the session's stepped-down state.
var thermal_guard: bool = true
var _thermal_hold: Dictionary = {}
var thermal_pressure: int = 0
var thermal_load_reduced: bool:
	get:
		return thermal_pressure >= ThermalGuard.THERMAL_FAIR
var _native_thermal: bool = OS.has_feature("ios") or Engine.has_singleton("ThermalStateProvider")
var _next_thermal_ms: int = 0
var _race_active: bool = true
var _background: bool = false

var _presets: Dictionary = {}
var _preset_id: String = "medium"
var _default_preset: String = "medium"  ## what a fresh install starts on here (default_preset_id), kept for migrate_preset
var _showroom: bool = false  ## the attached viewport shows a showroom (set_showroom)
var _dynamic_resolution: bool = false
var _scale: float = 0.85
var fps_cap: int = 60
var _since_step: float = 0.0
var hold_dynamic: bool = false  ## RaceWarmup: its slow frames are shader compiles behind the card, they say nothing about the race
var _missed: float = 0.0  ## fading count of missed frames (blind_resolution_tick)
var _calm_s: float = 0.0  ## clean seconds since the last step
var _probe_wait: float = PROBE_WAIT_S
var _probing: bool = false  ## the last step was a try upwards that has not held yet
var _pressure: float = 0.0  ## smoothed pressure_ms while dynamic resolution runs, 0 = no sample yet
var _last_dynamic_us: int = 0
var _volumes: Dictionary = {}
var _viewport: Viewport = null
var _loading: bool = false
var _last_buzz_ms: int = -1000000
var _last_impact_buzz_ms: int = -1000000
var buzz_fired: int = 0  ## pulses that passed every gate (tests read it)
var buzz_test_mode: bool = false  ## tests: run the gates on desktop and count, without touching the motor


func _init() -> void:
	for id: String in PRESET_IDS:
		_presets[id] = GraphicsPreset.build(id)
	_volumes = DEFAULT_VOLUMES.duplicate()
	_default_preset = default_preset_id()
	_select_preset(_default_preset)


func _ready() -> void:
	_race_active = false
	if _native_thermal:
		process_mode = Node.PROCESS_MODE_ALWAYS  # pause still renders the world
	ensure_audio_buses()
	load_settings()
	_apply_fps_cap()
	for key: String in AUDIO_BUSES:
		_apply_bus(key)
	_apply_renderer()
	attach_viewport(get_tree().root)


func _process(_delta: float) -> void:
	if _background:
		return
	if thermal_guard and _native_thermal:
		var now: int = Time.get_ticks_msec()
		if now >= _next_thermal_ms:
			_next_thermal_ms = now + 1000
			ThermalGuard.observe_native(ThermalGuard._get_thermal_state(), now)
	if not _race_active:
		return  # a 30 FPS menu or results frame is not evidence of GPU pressure
	if _dynamic_resolution and not hold_dynamic and not _sharp(_showroom) and is_instance_valid(_viewport):
		var rid: RID = _viewport.get_viewport_rid()
		var now_us: int = Time.get_ticks_usec()
		var previous_us: int = _last_dynamic_us
		_last_dynamic_us = now_us
		if previous_us == 0:
			RenderingServer.viewport_set_measure_render_time(rid, true)
			return
		var delta: float = (now_us - previous_us) / 1000000.0  # unaffected by the race's time scale
		var gpu: float = RenderingServer.viewport_get_measured_render_time_gpu(rid)
		var cpu: float = RenderingServer.viewport_get_measured_render_time_cpu(rid)
		var p: float = pressure_ms(gpu, cpu, delta * 1000.0, get_fps_cap())
		if gpu <= 0.0:
			_pressure = 0.0
			if _viewport.get_camera_3d() != null:  # a 2D menu says nothing about the race: it would undo what the last race settled on
				blind_resolution_tick(p, delta)
			return
		# Smoothed over about half a second: one slow frame (a shared GPU, a spike) must not flip the scale; a sustained overload still does.
		_pressure = p if _pressure <= 0.0 else lerpf(_pressure, p, 1.0 - exp(-delta / PRESSURE_SMOOTH_S))
		dynamic_resolution_tick(_pressure, delta)
	else:
		_pressure = 0.0
		_last_dynamic_us = 0


## Frame time the dynamic-resolution controller reacts to. Under a frame cap the raw frame delta never drops below the cap
## interval, so it can never say "there is headroom"; the measured GPU and CPU render time can. Render time is scaled by
## 1.25 (a frame that uses 80 % of its budget reads as exactly on budget), and a real missed frame (delta over the
## budget by 20 %) always counts. No GPU timing (0, every iPhone): the raw delta, whatever the CPU says. Until 2026-12-14 the CPU
## time alone was read as headroom there, so each step down was taken back a second later. Pure, tested.
static func pressure_ms(gpu_ms: float, cpu_ms: float, delta_ms: float, cap: int) -> float:
	var budget: float = 1000.0 / float(maxi(cap, 1))
	if gpu_ms <= 0.0:
		return delta_ms
	return maxf(maxf(gpu_ms, cpu_ms) * 1.25, delta_ms if delta_ms > budget * 1.2 else 0.0)


## Keep menu, pause and background pacing separate from the player's race preference.
func set_race_active(on: bool) -> void:
	if _race_active == on:
		return
	_race_active = on
	_pressure = 0.0
	_last_dynamic_us = 0
	_apply_fps_cap()


func race_active() -> bool:
	return _race_active and not _background


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_RESUMED:
		_background = what == NOTIFICATION_APPLICATION_PAUSED
		if _background and _native_thermal:
			ThermalGuard.observe_native(ThermalGuard.THERMAL_UNKNOWN, Time.get_ticks_msec())
		_next_thermal_ms = 0
		_last_dynamic_us = 0
		_apply_fps_cap()


func _apply_fps_cap() -> void:
	var cap: int = get_fps_cap() if _race_active else 30
	Engine.max_fps = 15 if _background else engine_max_fps(cap, OS.has_feature("mobile"),
		DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED, DisplayServer.screen_get_refresh_rate())


## Engine.max_fps for a cap. On a phone whose vsynced display runs at the cap (iPhone 16: 60 Hz, cap 60) the sleep-based
## frame limiter only adds jitter on top of vsync: a frame that wakes a little late misses its vblank and shows twice
## (IPHONE_BAD_DIAGNOSIS_2026-12-08 cause D). There vsync alone paces the frames and the limiter is off (0). A 30 cap,
## an unknown refresh rate (<= 0), vsync off and desktop keep the limiter.
## A faster panel (120 Hz iPhones, limiter at 60 until 2026-12-14) has the same two clocks: Godot's iOS view already draws from
## a 60 Hz display link. 63 sets the limiter's grid (15.9 ms) just under that, so it never sleeps, while the Metal driver's
## shortest present time (1 / max_fps) still keeps a frame from showing after 8.3 ms. Engine source, not measured. Pure, tested.
static func engine_max_fps(cap: int, mobile: bool, vsync_on: bool, refresh_hz: float) -> int:
	if cap <= 30:
		return cap  # a variable-refresh display can leave 30 Hz at any time
	if mobile and vsync_on and refresh_hz > 0.0 and absf(refresh_hz - float(cap)) <= 1.5:
		return 0
	if mobile and vsync_on and cap == 60 and refresh_hz > 61.5:
		return 63
	return cap


## Performance: 60 FPS cap. Quality: stable 30 FPS cap. Both keep dynamic resolution (when the preset allows it) and
## scale its thresholds to the cap (see dynamic_resolution_tick).
func get_perf_mode() -> String:
	return "quality" if get_fps_cap() == 30 else "performance"


func set_perf_mode(id: String) -> bool:
	if not PERF_MODES.has(id):
		return false
	return set_fps_cap(60 if id == "performance" else 30)


# --- graphics ---------------------------------------------------------------

## The preset a fresh install starts on. Phones: by device (phone_preset_for_model). Desktop with a
## discrete GPU: high. Medium there drew at 0.85 scale with no anti-aliasing and bought no frame time (RTX 5060 Ti,
## Bogaz day: 2.67 ms at scale 1.0, 2.68 ms at 0.67; evidence/gpu_verify/20261202_095647). Integrated, virtual, CPU and
## unknown adapters (the headless test run is one) keep medium. The menu names the presets Performance (low), Balanced
## (medium) and Quality (high); car paint reflections stay on all three (race_scene layer_paint), they go last.
static func default_preset_for(mobile: bool, adapter: RenderingDevice.DeviceType, model: String = "") -> String:
	if mobile:
		return phone_preset_for_model(model)
	return "high" if adapter == RenderingDevice.DEVICE_TYPE_DISCRETE_GPU else "medium"


## iPhone identifiers carry the chip generation: iPhone16,x is A17 Pro (15 Pro), iPhone17,x is A18 (16 series).
## Those start on Balanced, everything older or unknown (A16 and below, iPads, Android) on Performance. High is never
## auto-picked. shortcut: thresholds are a guess until the iPhone perf-card numbers exist (BLOCKERS B2); move
## BALANCED_MIN_IPHONE down once an A15/A16 phone holds 60 fps on Balanced.
const BALANCED_MIN_IPHONE: int = 16


static func phone_preset_for_model(model: String) -> String:
	var m: RegExMatch = RegEx.create_from_string("^iPhone(\\d+),").search(model)
	return "medium" if m != null and int(m.get_string(1)) >= BALANCED_MIN_IPHONE else "low"


static func default_preset_id() -> String:
	return default_preset_for(OS.has_feature("mobile"), RenderingServer.get_video_adapter_type(), OS.get_model_name())


## Preset to use for a stored one. Files of revision 1 hold "medium" for every desktop player who ever changed any
## setting (the preset is written with each save), so those move once to this machine's fresh default.
static func migrate_preset(stored: String, rev: int, fresh_default: String) -> String:
	return fresh_default if (rev < GRAPHICS_REV and stored == "medium") else stored


func get_preset() -> GraphicsPreset:
	return _presets[_preset_id] as GraphicsPreset


func get_preset_id() -> String:
	return _preset_id


func get_render_scale() -> float:
	return _scale


func get_dynamic_resolution() -> bool:
	return _dynamic_resolution


func get_fps_cap() -> int:
	return 30 if ThermalGuard.apply_now(fps_cap, thermal_pressure) else fps_cap


## Caps the frame rate through Engine.max_fps. Only values in FPS_CAPS are accepted.
func set_fps_cap(fps: int) -> bool:
	if not FPS_CAPS.has(fps):
		return false
	_drop_thermal_hold()  # the player's own pick replaces a thermal step
	fps_cap = fps
	_apply_fps_cap()
	_changed(SECTION_GRAPHICS)
	return true


func set_preset(id: String) -> bool:
	if not _presets.has(id):
		push_warning("Settings: unknown preset '%s'" % id)
		return false
	_drop_thermal_hold()
	_select_preset(id)
	_apply_renderer()
	if is_instance_valid(_viewport):
		apply_to_viewport(_viewport)
	_changed(SECTION_GRAPHICS)
	return true


## Ignored (stays off) unless the preset's scaling is confirmed on device.
func set_dynamic_resolution(on: bool) -> void:
	_drop_thermal_hold()
	var p: GraphicsPreset = get_preset()
	_dynamic_resolution = on and p.scaling_confirmed_on_device
	_since_step = 0.0
	if not _dynamic_resolution:
		_scale = p.effective_scale()
	if is_instance_valid(_viewport):
		_viewport.scaling_3d_scale = _viewport_scale(_showroom)
	_changed(SECTION_GRAPHICS)


## Makes vp the viewport that dynamic resolution steps and that set_preset() updates. Ends showroom mode: a screen that
## wants it calls set_showroom(true) after attaching.
func attach_viewport(vp: Viewport) -> void:
	_viewport = vp
	_last_dynamic_us = 0
	_showroom = false
	apply_to_viewport(vp)


## Showroom mode for the attached viewport (the garage): see SHOWROOM_MSAA. The screen turns it off when it leaves.
func set_showroom(on: bool) -> void:
	_showroom = on
	if is_instance_valid(_viewport):
		apply_to_viewport(_viewport)


func is_showroom() -> bool:
	return _showroom


func apply_to_viewport(vp: Viewport) -> void:
	_apply_profile(vp, _showroom and vp == _viewport)


## The showroom profile for a showroom that draws into its own viewport (the main-menu stage).
func apply_showroom_to_viewport(vp: Viewport) -> void:
	_apply_profile(vp, true)


func _apply_profile(vp: Viewport, showroom: bool) -> void:
	var p: GraphicsPreset = get_preset()
	vp.msaa_3d = (maxi(p.msaa_3d, SHOWROOM_MSAA) as Viewport.MSAA) if _sharp(showroom) else p.msaa_3d
	vp.screen_space_aa = p.screen_space_aa
	vp.scaling_3d_scale = _viewport_scale(showroom)
	vp.anisotropic_filtering_level = p.anisotropy
	if vp is Window:  # the root window only: sub-viewports keep their own atlas (the mirror turns its off)
		vp.positional_shadow_atlas_size = p.positional_shadow_atlas_size()


## True when a showroom gets the sharp profile: Medium or High, desktop and phone alike (one static car; owner report on
## iPhone build 22, 2026-12-08: the garage car had no anti-aliasing at all). Low is the "weak machine" choice and keeps
## the preset values.
func _sharp(showroom: bool) -> bool:
	return showroom and _preset_id != "low"


func _viewport_scale(showroom: bool) -> float:
	return 1.0 if _sharp(showroom) else _scale


func apply_to_environment(env: Environment) -> void:
	var p: GraphicsPreset = get_preset()
	env.glow_enabled = p.glow_enabled
	env.glow_intensity = p.glow_intensity * bloom_mult()


## Bloom option: 1.0 normal, BLOOM_SOFT_MUL soft.
func bloom_mult() -> float:
	return BLOOM_SOFT_MUL if bloom == "soft" else 1.0


## Call once per frame with the frame time in ms and the delta in seconds. Returns the scale in use.
## Steps at most once per dyn_step_interval_s, and only when the frame time leaves the hysteresis band.
func dynamic_resolution_tick(frame_ms: float, delta_s: float) -> float:
	if not _dynamic_resolution:
		return _scale
	_since_step += delta_s
	if _since_step + TIME_EPS < dyn_step_interval_s:
		return _scale
	var next: float = _scale
	var k: float = 60.0 / float(maxi(get_fps_cap(), 1))  ## the thresholds are written for a 60 FPS budget; 30 FPS doubles them
	if frame_ms > dyn_slow_ms * k:
		next = _scale - dyn_step
	elif frame_ms < dyn_fast_ms * k:
		next = _scale + dyn_step
	_step_scale(next)
	return _scale


## Moves the scale to next inside the preset's range. False when that changes nothing.
func _step_scale(next: float) -> bool:
	var p: GraphicsPreset = get_preset()
	next = clampf(next, p.min_scaling_3d_scale, _scale if thermal_load_reduced else p.effective_scale())
	if is_equal_approx(next, _scale):
		return false
	_scale = next
	_since_step = 0.0
	if is_instance_valid(_viewport):
		_viewport.scaling_3d_scale = _viewport_scale(_showroom)
	return true


## The controller without GPU timing. Behind vsync a frame that fits reads 16.7 ms however light it is, so headroom cannot be
## seen: missed frames step the scale down, and after a clean stretch one step up is tried. A try that brings the misses back
## is undone and the next one waits twice as long (half as long again after one that held), so the scale settles instead of pumping. Returns the scale in use.
func blind_resolution_tick(frame_ms: float, delta_s: float) -> float:
	if not _dynamic_resolution or frame_ms > LOAD_HITCH_MS:
		return _scale
	var budget: float = 1000.0 / float(maxi(get_fps_cap(), 1))
	_missed *= exp(-delta_s / MISS_MEMORY_S)
	if frame_ms > budget * MISS_OVER:
		_missed += 1.0
	elif frame_ms < budget * 0.7:  # an early frame pays back a late one (the 30 cap's limiter on a 60 Hz panel)
		_missed = maxf(_missed - 1.0, 0.0)
	_since_step += delta_s
	if _missed < CALM_MISSES:
		_calm_s += delta_s
	if _probing and _calm_s >= PROBE_WAIT_S:  # the last try held
		_probing = false
		_probe_wait = maxf(_probe_wait * 0.5, PROBE_WAIT_S)
	if _since_step + TIME_EPS < dyn_step_interval_s:
		return _scale
	if _missed >= MISS_LIMIT:
		if _probing:
			_probe_wait = minf(_probe_wait * 2.0, PROBE_WAIT_MAX_S)
		_probing = false
		_missed = 0.0
		_calm_s = 0.0
		_step_scale(_scale - dyn_step)
	elif _calm_s >= _probe_wait:
		_calm_s = 0.0
		_probing = _step_scale(_scale + dyn_step)
	return _scale


## The tier and cap the player chose: the stored ones, also while a thermal step holds.
func chosen_preset_id() -> String:
	return str(_thermal_hold.get("preset", _preset_id))


func chosen_fps_cap() -> int:
	return int(_thermal_hold.get("fps", fps_cap))


func thermal_active() -> bool:
	return thermal_load_reduced or not _thermal_hold.is_empty()


## A live heat event must not rebuild viewport buffers or emit a full graphics change.
func set_thermal_pressure(level: int) -> void:
	if level == thermal_pressure:
		return
	var reduced: bool = thermal_load_reduced
	var old_cap: int = get_fps_cap()
	thermal_pressure = level
	if get_fps_cap() != old_cap or hold_dynamic:
		_apply_fps_cap()
	if reduced != thermal_load_reduced:
		thermal_load_changed.emit(thermal_load_reduced)


## True when dynamic resolution cannot give more (off, or at the preset's floor): the thermal step may come next.
func dynamic_at_floor() -> bool:
	return not _dynamic_resolution or _scale <= get_preset().min_scaling_3d_scale + TIME_EPS


## A thermal step (ThermalGuard.safe_point): switches tier and cap for this session without saving them.
func apply_thermal(id: String, cap: int) -> void:
	if not _presets.has(id) or not FPS_CAPS.has(cap):
		return
	if _thermal_hold.is_empty():
		_thermal_hold = {"preset": _preset_id, "fps": fps_cap, "dyn": _dynamic_resolution}
	_select_preset(id)
	_apply_renderer()
	if is_instance_valid(_viewport):
		apply_to_viewport(_viewport)
	fps_cap = cap
	_apply_fps_cap()
	changed.emit(SECTION_GRAPHICS)  # no save: session only


## Ends a thermal hold: back to the player's own tier, cap and dynamic resolution.
func _drop_thermal_hold() -> void:
	ThermalGuard.reset_session()
	set_thermal_pressure(ThermalGuard.THERMAL_NOMINAL)
	if _thermal_hold.is_empty():
		return
	var h: Dictionary = _thermal_hold
	_thermal_hold = {}
	_select_preset(str(h["preset"]))
	_dynamic_resolution = bool(h["dyn"])
	_apply_renderer()
	if is_instance_valid(_viewport):
		apply_to_viewport(_viewport)
	fps_cap = int(h["fps"])
	_apply_fps_cap()


func set_thermal_guard(on: bool) -> void:
	thermal_guard = on
	if not on:
		_drop_thermal_hold()
	_changed(SECTION_GRAPHICS)


func _select_preset(id: String) -> void:
	_preset_id = id
	var p: GraphicsPreset = _presets[id] as GraphicsPreset
	_dynamic_resolution = p.dynamic_resolution and p.scaling_confirmed_on_device
	_scale = p.effective_scale()
	_since_step = 0.0
	_missed = 0.0
	_calm_s = 0.0
	_probe_wait = PROBE_WAIT_S
	_probing = false


func _apply_renderer() -> void:
	RenderingServer.directional_shadow_atlas_set_size(get_preset().directional_shadow_size, false)
	RenderingServer.directional_soft_shadow_filter_set_quality(get_preset().shadow_filter)


# --- audio ------------------------------------------------------------------

func ensure_audio_buses() -> void:
	for key: String in AUDIO_BUSES:
		var bus_name: String = AUDIO_BUSES[key]
		if AudioServer.get_bus_index(bus_name) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)


func get_volume(key: String) -> float:
	return _volumes[key]


## linear 0..1, stored in settings and applied to the bus in dB.
func set_volume(key: String, linear: float) -> void:
	if not AUDIO_BUSES.has(key):
		push_warning("Settings: unknown audio bus '%s'" % key)
		return
	_volumes[key] = clampf(linear, 0.0, 1.0)
	_apply_bus(key)
	_changed(SECTION_AUDIO)


func _apply_bus(key: String) -> void:
	var bus_name: String = AUDIO_BUSES[key]
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	var v: float = _volumes[key]
	AudioServer.set_bus_volume_db(idx, MUTE_DB if v <= 0.0 else linear_to_db(v))


# --- controls and language --------------------------------------------------

func set_steering_mode(mode: String) -> bool:
	if not STEERING_MODES.has(mode):
		return false
	steering_mode = mode
	_changed(SECTION_CONTROLS)
	return true


func set_auto_accelerate(on: bool) -> void:
	auto_accelerate = on
	_changed(SECTION_CONTROLS)


func set_haptics(on: bool) -> void:
	haptics = on
	_changed(SECTION_CONTROLS)


## Vibrates for ms on phone builds when haptics is on. Desktop and headless runs do nothing.
## Pulses closer than BUZZ_GAP_MS apart are dropped, so a hit burst does not turn into a constant buzz.
## impact = true (car hits): skips BUZZ_GAP_MS and does not start it, so a hit never swallows the nitro or drift pulse
## after it; impacts only keep IMPACT_GAP_MS between themselves. Returns true when the pulse fired.
func buzz(ms: int, amp: float = 0.5, impact: bool = false) -> bool:
	if not haptics or not (OS.has_feature("mobile") or buzz_test_mode):
		return false
	var now: int = Time.get_ticks_msec()
	if impact:
		if now - _last_impact_buzz_ms < IMPACT_GAP_MS:
			return false
		_last_impact_buzz_ms = now
	else:
		if now - _last_buzz_ms < BUZZ_GAP_MS:
			return false
		_last_buzz_ms = now
	buzz_fired += 1
	if not buzz_test_mode:
		Input.vibrate_handheld(ms, amp)
	return true


func set_difficulty(id: String) -> bool:
	if not DIFFICULTY_IDS.has(id):
		return false
	difficulty = id
	_changed(SECTION_CONTROLS)
	return true


## Multiplier on the rival skill of the event (1.0 on normal).
func difficulty_mult() -> float:
	return DIFFICULTY_MULTS[DIFFICULTY_IDS.find(difficulty)]


func set_reduced_motion(level: String) -> bool:
	if not REDUCED_MOTION_LEVELS.has(level):
		return false
	reduced_motion = level
	_changed(SECTION_CONTROLS)
	return true


func set_camera_style(style: String) -> bool:
	if not CAMERA_STYLES.has(style):
		return false
	camera_style = style
	_changed(SECTION_CONTROLS)
	return true


func set_bloom(level: String) -> bool:
	if not BLOOM_LEVELS.has(level):
		return false
	bloom = level
	_changed(SECTION_GRAPHICS)
	return true


func set_language(lang: String) -> bool:
	if not LANGUAGES.has(lang):
		return false
	language = lang
	_changed(SECTION_GENERAL)
	return true


## The card and its switch exist only here: a store build never shows them, whatever the settings file says.
static func perf_card_allowed() -> bool:
	return OS.has_feature("testflight") or OS.is_debug_build()


func set_perf_card(on: bool) -> void:
	perf_card = on
	_changed(SECTION_GENERAL)


## Emits changed, and writes config_path first unless autosave is off or a load is in progress.
func _changed(section: String) -> void:
	if autosave and not _loading:
		save_settings()
	changed.emit(section)


# --- persistence ------------------------------------------------------------

func save_settings() -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value(SECTION_GRAPHICS, "rev", GRAPHICS_REV)
	cfg.set_value(SECTION_GRAPHICS, "preset", chosen_preset_id())
	cfg.set_value(SECTION_GRAPHICS, "fps_cap", chosen_fps_cap())
	cfg.set_value(SECTION_GRAPHICS, "thermal_guard", thermal_guard)
	for key: String in AUDIO_BUSES:
		cfg.set_value(SECTION_AUDIO, key, _volumes[key])
	cfg.set_value(SECTION_CONTROLS, "steering_mode", steering_mode)
	cfg.set_value(SECTION_CONTROLS, "auto_accelerate", auto_accelerate)
	cfg.set_value(SECTION_CONTROLS, "haptics", haptics)
	cfg.set_value(SECTION_CONTROLS, "difficulty", difficulty)
	cfg.set_value(SECTION_CONTROLS, "reduced_motion", reduced_motion)
	cfg.set_value(SECTION_CONTROLS, "camera_style", camera_style)
	cfg.set_value(SECTION_GRAPHICS, "bloom", bloom)
	cfg.set_value(SECTION_GENERAL, "language", language)
	cfg.set_value(SECTION_GENERAL, "perf_card", perf_card)
	# Atomic: write a temp file, then rename over the old one (an iOS kill mid-write left a truncated file and reset every
	# setting; the profile save in GameState already works this way).
	var tmp: String = config_path + ".tmp"
	var ok: bool = cfg.save(tmp) == OK
	if ok:
		ok = DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(config_path)) == OK
	if not ok:
		push_warning("Settings: cannot write %s" % config_path)
	return ok


## Invalid values in the file fall back to the current value. Returns false if the file is missing.
func load_settings() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(config_path) != OK:
		return false
	_loading = true
	var rev: Variant = cfg.get_value(SECTION_GRAPHICS, "rev", 1)
	var stored: String = _read_string(cfg, SECTION_GRAPHICS, "preset", _preset_id, PRESET_IDS)
	set_preset(migrate_preset(stored, int(rev) if rev is int else 1, _default_preset))
	# Dynamic resolution follows the preset. Until 2026-12-14 the file's "dynamic_resolution" was read here: no screen offers
	# that switch, and the false in every older file would keep the phone's Balanced without it.
	set_fps_cap(_read_fps(cfg))
	for key: String in AUDIO_BUSES:
		_volumes[key] = _read_float(cfg, SECTION_AUDIO, key, _volumes[key], 0.0, 1.0)
		_apply_bus(key)
	steering_mode = _read_string(cfg, SECTION_CONTROLS, "steering_mode", steering_mode, STEERING_MODES)
	auto_accelerate = _read_bool(cfg, SECTION_CONTROLS, "auto_accelerate", auto_accelerate)
	haptics = _read_bool(cfg, SECTION_CONTROLS, "haptics", haptics)
	difficulty = _read_string(cfg, SECTION_CONTROLS, "difficulty", difficulty, DIFFICULTY_IDS)
	reduced_motion = _read_string(cfg, SECTION_CONTROLS, "reduced_motion", reduced_motion, REDUCED_MOTION_LEVELS)
	camera_style = _read_string(cfg, SECTION_CONTROLS, "camera_style", camera_style, CAMERA_STYLES)
	bloom = _read_string(cfg, SECTION_GRAPHICS, "bloom", bloom, BLOOM_LEVELS)
	language = _read_string(cfg, SECTION_GENERAL, "language", language, LANGUAGES)
	perf_card = _read_bool(cfg, SECTION_GENERAL, "perf_card", perf_card)
	thermal_guard = _read_bool(cfg, SECTION_GRAPHICS, "thermal_guard", thermal_guard)
	_loading = false
	for section: String in [SECTION_GRAPHICS, SECTION_AUDIO, SECTION_CONTROLS, SECTION_GENERAL]:
		changed.emit(section)
	return true


func _read_fps(cfg: ConfigFile) -> int:
	var v: Variant = cfg.get_value(SECTION_GRAPHICS, "fps_cap", fps_cap)
	if (v is int or v is float) and FPS_CAPS.has(int(v)):
		return int(v)
	return fps_cap


func _read_bool(cfg: ConfigFile, section: String, key: String, fallback: bool) -> bool:
	var v: Variant = cfg.get_value(section, key, fallback)
	return v if v is bool else fallback


func _read_float(cfg: ConfigFile, section: String, key: String, fallback: float, lo: float, hi: float) -> float:
	var v: Variant = cfg.get_value(section, key, fallback)
	if v is float or v is int:
		return clampf(float(v), lo, hi)
	return fallback


func _read_string(cfg: ConfigFile, section: String, key: String, fallback: String, allowed: PackedStringArray) -> String:
	var v: Variant = cfg.get_value(section, key, fallback)
	if v is String and allowed.has(v):
		return v
	return fallback
