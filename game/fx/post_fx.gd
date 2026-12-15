class_name PostFx
extends CanvasLayer
## Finishing pass under the HUD (post_grade.gdshader): nitro-only radial blur, grade and vignette. Hidden on the Low preset.
## set_speed(kmh, nitro) each frame; set_time_of_day(id) once per race. A track with its own split tone calls
## set_track_tone; on Low that tone is carried by the race's environment instead (set_environment, _sync_low_tone).

const LAYER: int = 2  ## under the speed lines (5) and the HUD
const BLUR_RATE: float = 4.0  ## 1/s smoothing so the blur does not pop
const BURST_PEAK: float = 0.5  ## blur added on the frame nitro ignites
const BURST_DECAY: float = 6.0  ## 1/s, the ignition burst is gone in about half a second
const STREAK_RATE: float = 8.0  ## 1/s, nitro edge streaks fade in and out
## Extra blur samples by graphics preset. The speed blur stays off (2026-11-30: the owner saw the screen edges smear at speed,
## "yanlarda hep bir bulaniklik"). Since the 2026-12-09 speed-feel lane the taps are used ONLY while nitro burns (blur_for is 0
## without nitro): a short edge blur on the boost, inside this existing pass (no extra screen copy). Cost estimate for a
## phone-class GPU, not measured: 3 taps over the outer ~70 % of a 2556x1179 frame is about 6M extra texel reads,
## roughly 0.3-0.6 ms, and only during the boost. Low has no PostFx at all.
## 2026-12-15 (owner on the iPhone: "the sides cannot be made out"): no blur at all, nitro included. The taps stay 0 on every preset.
const BLUR_TAPS: Dictionary = {"low": 0, "medium": 0, "high": 0}
const NITRO_ONLY_BLUR: float = 0.0  ## (0.55 before 2026-12-15) blur level while nitro burns at speed (the shader keeps the centre sharp)
const NITRO_BLUR_FROM_KMH: float = 40.0  ## a boost from a standstill blurs less, full from NITRO_BLUR_FULL_KMH
const NITRO_BLUR_FULL_KMH: float = 140.0
const STEADY_BLUR_MUL: float = 0.5  ## Steady camera style: half the nitro blur
## Speed vignette (no blur: the 2026-11-30 ban stands): the grade's vignette deepens with speed and a little more on
## nitro, so the eye is pulled to the road ahead. Medium/High only (the whole pass is hidden on Low).
const VIG_FROM_KMH: float = 120.0
const VIG_FULL_KMH: float = 260.0
const VIG_SPEED_ADD: float = 0.04  ## (0.14 before 2026-12-15: dark sides at speed) added to the hour's vignette at VIG_FULL_KMH
const VIG_NITRO_ADD: float = 0.02  ## (0.06 before 2026-12-15)
const VIG_RATE: float = 3.0  ## 1/s smoothing

var _rect: ColorRect = ColorRect.new()
var _blur: float = 0.0
var _target: float = 0.0
var _burst: float = 0.0  ## decaying ignition blur
var _was_nitro: bool = false
var _streak: float = 0.0  ## eased nitro edge streak 0..1
var _taps: int = 5
var _vig_base: float = 0.32  ## the hour's vignette (set_time_of_day)
var _vig_add: float = 0.0  ## eased speed vignette
var _vig_target: float = 0.0
var _tone: Array = []  ## [shadow, highlight] while a track replaces the hour's split tone (set_track_tone)
var _env: Environment = null  ## the race's environment (set_environment): carries the track tone on Low


func _ready() -> void:
	layer = LAYER
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/post_grade.gdshader") as Shader
	_rect.material = mat
	add_child(_rect)
	Settings.changed.connect(_on_settings_changed)
	_on_settings_changed("")


func _exit_tree() -> void:
	if Settings.changed.is_connected(_on_settings_changed):
		Settings.changed.disconnect(_on_settings_changed)


func _on_settings_changed(_section: String) -> void:
	visible = Settings.get_preset_id() != "low"
	_taps = blur_taps_for(Settings.get_preset_id(), Settings.reduced_motion)
	(_rect.material as ShaderMaterial).set_shader_parameter("blur_taps", _taps)
	if _taps == 0:
		_blur = 0.0
		_burst = 0.0
	_sync_low_tone()


func _process(delta: float) -> void:
	_blur = lerpf(_blur, _target, 1.0 - exp(-BLUR_RATE * delta))
	_burst *= exp(-BURST_DECAY * delta)
	var sm: ShaderMaterial = _rect.material as ShaderMaterial
	sm.set_shader_parameter("blur", clampf(_blur + _burst, 0.0, 1.0))
	_streak = lerpf(_streak, 1.0 if (_was_nitro and _taps > 0) else 0.0, 1.0 - exp(-STREAK_RATE * delta))
	sm.set_shader_parameter("streak", _streak)
	_vig_add = lerpf(_vig_add, _vig_target, 1.0 - exp(-VIG_RATE * delta))
	sm.set_shader_parameter("vignette", _vig_base + _vig_add)


func set_speed(kmh: float, nitro: bool) -> void:
	if nitro and not _was_nitro and _taps > 0:
		_burst = BURST_PEAK * (STEADY_BLUR_MUL if Settings.camera_style == "steady" else 1.0)
	_was_nitro = nitro
	_target = clampf(blur_for(kmh, nitro, Settings.camera_style == "steady"), 0.0, 1.0) if _taps > 0 else 0.0
	_vig_target = 0.0 if Settings.reduced_motion == "off" else speed_vignette_for(kmh, nitro)


## Vignette added on top of the hour's grade at this speed.
static func speed_vignette_for(kmh: float, nitro: bool) -> float:
	return smoothstep(VIG_FROM_KMH, VIG_FULL_KMH, kmh) * VIG_SPEED_ADD + (VIG_NITRO_ADD if nitro else 0.0)


## Blur samples for a graphics preset and a reduced_motion level: off 0, low at most 3, high as the preset.
static func blur_taps_for(preset_id: String, motion: String) -> int:
	if motion == "off":
		return 0
	var taps: int = int(BLUR_TAPS.get(preset_id, 5))
	return mini(taps, 3) if motion == "low" else taps


## Nitro-only blur level: 0 without nitro at any speed (the speed blur ban stands), NITRO_ONLY_BLUR at speed while nitro burns.
static func blur_for(kmh: float, nitro: bool, steady: bool = false) -> float:
	if not nitro:
		return 0.0
	var k: float = lerpf(0.4, 1.0, smoothstep(NITRO_BLUR_FROM_KMH, NITRO_BLUR_FULL_KMH, kmh))
	return NITRO_ONLY_BLUR * k * (STEADY_BLUR_MUL if steady else 1.0)


func get_blur() -> float:
	return _blur


## The race's environment, from RaceScene once per race.
func set_environment(env: Environment) -> void:
	if _env != null and _env != env:
		_env.adjustment_color_correction = null
	_env = env
	_sync_low_tone()


## A track's own split tone for the hour, in place of the hour's tints; saturation scales the hour's (BogazWaterfront).
func set_track_tone(shadow: Vector3, highlight: Vector3, saturation: float) -> void:
	var m: ShaderMaterial = _rect.material as ShaderMaterial
	m.set_shader_parameter("track_shadow", shadow)
	m.set_shader_parameter("track_highlight", highlight)
	m.set_shader_parameter("track_saturation", saturation)
	m.set_shader_parameter("track_tone", 1.0)
	_tone = [shadow, highlight]
	_sync_low_tone()


## Back to the hour's own grade (the pass may outlive the track).
func clear_track_tone() -> void:
	var m: ShaderMaterial = _rect.material as ShaderMaterial
	m.set_shader_parameter("track_tone", 0.0)
	m.set_shader_parameter("track_saturation", 1.0)
	_tone = []
	_sync_low_tone()


## Low hides this pass, and a track's split tone went with it: the Bogaz dusk and night lost their cool shade on the preset a
## phone is most likely to run. On Low the tone goes into the environment's colour correction instead: one small table read
## by the tonemap that runs anyway, so no screen copy and no extra pass. Only the track tone: the hour's own grade (contrast,
## saturation, vignette) stays off on Low, whose exposure is tuned without it (TrackGrade low_exposure).
func _sync_low_tone() -> void:
	if _env == null:
		return
	var on: bool = not visible and not _tone.is_empty()
	_env.adjustment_color_correction = tone_table(_tone[0], _tone[1]) if on else null
	if on:
		_env.adjustment_enabled = true  # the table is read only with adjustments on (a graded track has them on already)


## A split tone as a 1D colour table for Environment.adjustment_color_correction: what post_grade.gdshader does with its
## tints, per channel instead of by luma (the same on greys, close on the muted colours of a street).
static func tone_table(shadow: Vector3, highlight: Vector3) -> ImageTexture:
	var img := Image.create(256, 1, false, Image.FORMAT_RGBAH)
	for i: int in 256:
		var x: float = (float(i) + 0.5) / 256.0  # the value whose lookup lands on the centre of texel i
		var t: Vector3 = shadow.lerp(highlight, smoothstep(0.05, 0.7, x))
		img.set_pixel(i, 0, Color(x * t.x, x * t.y, x * t.z))
	return ImageTexture.create_from_image(img)


## Grade per hour: richer and cooler at night, cleaner by day, warm at sunset.
func set_time_of_day(tod_id: String) -> void:
	var m: ShaderMaterial = _rect.material as ShaderMaterial
	match tod_id:
		"day":
			_grade(m, 1.02, 1.05, Color(0.99, 1.0, 1.02), Color(1.02, 1.0, 0.97), 0.14)  # vignettes 0.18 / 0.26 / 0.28 before 2026-12-15
		"sunset":
			# Warm-neutral shadows: the cool 0.95/0.93/1.06 tint turned building-shaded asphalt navy on High (PostFx is hidden on Low, which stays grey).
			_grade(m, 1.1, 1.07, Color(1.0, 0.98, 0.96), Color(1.07, 1.0, 0.92), 0.2)
		_:
			_grade(m, 1.16, 1.1, Color(0.9, 0.95, 1.12), Color(1.05, 1.0, 0.95), 0.2)  # vignette 0.36 until 2026-12-14: the corners went black


func _grade(m: ShaderMaterial, sat: float, con: float, shadows: Color, highlights: Color, vig: float) -> void:
	m.set_shader_parameter("saturation", sat)
	m.set_shader_parameter("contrast", con)
	m.set_shader_parameter("shadow_tint", shadows)
	m.set_shader_parameter("highlight_tint", highlights)
	_vig_base = vig
	m.set_shader_parameter("vignette", vig + _vig_add)

