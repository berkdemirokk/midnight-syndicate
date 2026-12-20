class_name CarAudio
extends Node3D
## Engine, tyre, nitro and impact audio for one ArcadeCar. Add as a child of the car (or call bind()).
## Reads car state only (rpm_norm, gear, input.throttle, wheel_slip, speed_kmh, nitro_active, hit).
## Player: layered engine (EngineLayers: 2 adjacent bands x on/off load = 4 voices, pitch per band) + squeal +
## wet hiss + nitro + scrape + turbo (V6 only: boost model, whistle, whoosh, blow-off) + overrun pops + gear clunk +
## road roll and tyre scrub loops + impacts; a street reverb sits on the SFX and Engine buses (AudioLib.set_environment).
## Fallback when layered_engine is false or a loop is
## missing: the old 3 single engine loops.
## Opponent (is_player = false): 1 engine loop (voice budget) + squeal, positional with Doppler, quieter.

## 2026-12-14: the car's own rpm already falls by the gear ratio, so the extra dip is only the clutch's brief undershoot. At
## 0.22 for 0.2 s the note fell 1400 rpm too far and climbed back, which read as two shifts.
const SHIFT_TIME := 0.12  ## seconds of rpm dip + level dip after an upshift
const SHIFT_RPM_DIP := 0.05
const SHIFT_CUT_TIME := 0.08  ## upshift cut: throttle dip and volume duck, seconds
const SHIFT_CUT_THROTTLE := 0.4  ## throttle multiplier during the cut
const SHIFT_CUT_GAIN := 0.2  ## volume multiplier during the cut
## Downshift rev-match blip (cloud sprint 2026-12-02; the feel lane measured no downshift handling at all): for this
## long after a player downshift above walking pace the engine plays on-load at least DOWNSHIFT_BLIP_THROTTLE and the
## rpm reads DOWNSHIFT_RPM_KICK higher, so the heel-and-toe blip is heard; off throttle it may end in an overrun pop.
const DOWNSHIFT_BLIP_TIME := 0.12
const DOWNSHIFT_RPM_KICK := 0.08
const DOWNSHIFT_BLIP_THROTTLE := 0.75
const DOWNSHIFT_MIN_KMH := 25.0
const LIMITER_RPM_NORM := 0.98  ## limiter bounce starts at this rpm_norm with throttle on
const LIMITER_HZ := 16.0
const LIMITER_DEPTH := 0.45  ## bounce dips the engine gain by this fraction
## 2026-12-15: a car without gear ratios tops out at rpm_norm 0.964..0.966, under LIMITER_RPM_NORM, so its top speed was a flat drone.
## In the last gear near top speed it now flutters, gently.
const FLUTTER_RPM_NORM := 0.95
const FLUTTER_SPEED := 0.9  ## share of top speed
const FLUTTER_DEPTH := 0.25
## The player's engine is quieter at idle than at the top (the rival path always was): the level at rpm 0.7 and up is 1.0.
const ENGINE_LEVEL_IDLE := 0.70
## Launch (2026-12-15): the engine was no louder at the start than at cruise. Under LAUNCH_FULL_KMH with the throttle down it plays
## LAUNCH_BOOST louder (x1.35, +2.6 dB over the cruise level), the extra gone by LAUNCH_END_KMH; it comes in over the first
## LAUNCH_ONSET_KMH of rolling, so a car revving on the grid is not louder. The strongest voice stays at 0.86 x 1.35 x 1.15 = 1.34,
## under the +3 dB (1.41) cap of a 3D voice.
const LAUNCH_BOOST := 0.35
const LAUNCH_FULL_KMH := 40.0
const LAUNCH_END_KMH := 120.0
const LAUNCH_ONSET_KMH := 8.0
## Wave 4 (2026-12-04). Turbo (V6 family, or a spec with meta "turbo"): boost follows throttle x rpm with lag; the whistle loop
## plays at a pitch and level that follow boost, so spool and release are heard as a sweep; the blow-off needs boost to vent.
const TURBO_UP := 2.2  ## 1/s boost build rate (about 0.45 s to 63 %)
const TURBO_DOWN := 2.8  ## 1/s boost release rate: the whistle falls away over a third of a second after a lift
const WHISTLE_GAIN := 0.5
const BOV_MIN_BOOST := 0.3
## Overrun pops after a lift from power, per second at the lift, fading with a 1.4 s time constant (i4, v6, v8, hy). The V8 burbles most.
const OVERRUN_RATE: Array[float] = [2.0, 1.2, 5.0, 2.5]
const OVERRUN_FADE := 1.4
const OVERRUN_MAX_AGE := 3.5
const OVERRUN_MAX_POPS := 4  ## per lift; feathering the throttle must not turn the pipe into a machine gun (2026-12-14)
const OVERRUN_COOLDOWN := 5.0  ## seconds between two lifts that pop
const CLUNK_DB := -8.0  ## gearbox engagement thud on every upshift, scaled by throttle; downshifts are softer
const AIR_GAIN := 0.09  ## air rush at 200 km/h and up
const ROAD_GAIN := 0.36  ## tyre/asphalt roll noise at 260 km/h; it keeps growing past 120 (2026-12-14: it was flat from 140 on)
const SCRUB_GAIN := 0.24  ## the grit of a sliding tyre (drift range), under the squeal
const LAYER_DB := -2.0
const LAYER_GAIN := 0.8  ## linear, same level as LAYER_DB for the layered voices
const OPPONENT_DB := -6.0  ## -10 until 2026-12-14: a rival two car lengths away sat 14 dB under the player's own engine
const RIVAL_MID_FLOOR := 0.5  ## rival level floor (-6 dB): the mid weight is zero at redline
const HEAVY_HIT_IMPULSE := 6000.0
const MIN_HIT_IMPULSE := 700.0
const LOAD_TILT_ON := 1.15  ## on-load voices louder, off-load quieter, so lifting off is audible as a change of timbre
const LOAD_TILT_OFF := 0.6
## Every one-shot this script plays; RaceScene loads them before the race so the first nitro, shift or hit does not read a
## WAV on the main thread mid-race (docs/release/STARTUP_HITCH_AUDIT_2026-12-08.md, 2c).
const ONE_SHOTS: Array[StringName] = [&"nitro_ignite", &"blowoff", &"turbo_whoosh", &"shift_clunk", &"shift_crack",
	&"impact_heavy", &"impact_light", &"backfire_1", &"backfire_2", &"backfire_3"]
const SHIFT_CRACK_DB := -1.0  ## dry exhaust crack on a hard upshift at high revs (throttle and rpm above the limits below)
const SHIFT_CRACK_THROTTLE := 0.7
const SHIFT_CRACK_RPM := 0.6
## Nitro as an event: the ignite one-shot (intake hiss, then the burst) and a roar that opens over the engine, settles a
## little and goes out softly. NITRO_HISS is the hiss at the head of nitro_ignite.wav: the roar starts behind it.
const NITRO_HISS := 0.03  ## 0.12 until 2026-12-15: the punch came 120 ms and the full roar 220 ms after the tap
const NITRO_RAMP := 30.0  ## 1/s, roar gain ramp up (14 until 2026-12-15)
const NITRO_IGNITE_SKIP := 0.08  ## seconds of the quiet intake hiss at the head of nitro_ignite.wav that are not played
const NITRO_SURGE_S := 0.35  ## the engine surges for this long after the ignition
const NITRO_SURGE_RPM := 0.03  ## extra rpm_norm at the ignition, falling to 0
const NITRO_SURGE_LEVEL := 0.10  ## extra engine level at the ignition, falling to 0
const NITRO_BURN_RPM := 0.015  ## extra rpm_norm while the nitro burns
const NITRO_BURN_LEVEL := 0.05
const NITRO_GAIN := 0.52  ## 0.45 until 2026-12-15 (the roar was 3.4 dB over the engine in the last mix, the target is 4 and over the whole burn); steady roar; 0.9 sat 13 dB over the engine (measured); 0.37 until 2026-12-14: on a phone speaker it sat under the engine
## Haptics while the nitro burns (2026-12-14, there was one 30 ms tick): a firm hit at the start, then a soft pulse every NITRO_RUMBLE_S.
const NITRO_RUMBLE_S := 0.3
const NITRO_RUMBLE_MS := 60
const NITRO_RUMBLE_AMP := 0.3
const NITRO_PUNCH := 0.5  ## extra share at the ignition, gone after about a second
## The engine steps back under a hit, so a light contact is heard at full throttle: linear gain at the hit, then recovery.
const HIT_DUCK := 0.5
const HIT_HOLD := 0.10
const HIT_RECOVER := 3.0  ## 1/s
const SCRAPE_GAP := 0.5  ## hits closer together than this are one scrape along a wall: only its first hit, or a much heavier one, steps the engine and the music back
## Contact classes (2026-12-15), by the normal closing speed ArcadeCar reports in last_hit_speed_ms: a touch (paint rub, kerb kiss)
## is a quiet high tick with no engine duck and no music dip; a hit is the old impact; a crash adds the heavy sample, a low tail and the dip.
const TOUCH_MAX_MS := 2.0
const CRASH_MIN_MS := 8.0
const GROUND_QUIET_MS := 3.0  ## landings and kerb contacts under this make no sound at all
const TOUCH_DB_LOW := -14.0
const TOUCH_DB_HIGH := -9.0
const TOUCH_FADE_S := 0.08  ## fade-in of a touch sound, so a kiss does not click
const TOUCH_FADE_DB := 24.0  ## the touch starts this far under its level
const CRASH_TAIL_DELAY := 0.04
const CRASH_TAIL_DB := -6.0
const CRASH_TAIL_PITCH := 0.7
## The scrape loop follows a wall contact: level from SCRAPE_FROM_KMH up, quick attack, release that ends about 80 ms after the wall.
const SCRAPE_FROM_KMH := 25.0
const SCRAPE_SPAN_KMH := 120.0
const SCRAPE_MAX := 0.55
const SCRAPE_ATTACK := 40.0  ## 1/s
const SCRAPE_RELEASE := 12.0  ## 1/s
const SCRAPE_LOUD := 0.15  ## above this level the loop is the scrape and the wall's light impact taps are skipped
const PEAK_DECAY := 2.5  ## 1/s, throttle peak memory: the blow-off fires on a lift from a recent peak, even when the input eases off over a few frames
const HIT_COOLDOWN := 0.07  ## seconds between impact one-shots, so one crash is not 10 stacked voices
const AUDIBLE_FLOOR := 0.0001  ## band weight below this counts as silent
const STEAL_GAIN := 0.1  ## a silent band's slot may be taken by a new band once its voices are below this (-20 dB)
const VOICE_FADE := 40.0  ## 1/s, layered voice gain smoothing (about 25 ms time constant)
const RPM_SMOOTH_RATE := 60.0  ## 1/s, rpm follow rate: the pitch lags the car by about 1/rate (the car smooths its own rpm too, ArcadeCar.RPM_DISP_RATE); 40 until 2026-12-15

## Pitch at the firing order and high-shelf cutoff (Hz). Keep the note within 60 cents of
## the tachometer and below the top loop's 9000 rpm ceiling. No extra voices or buses.
const ENGINE_VOICES := {
	"noctra_sable": Vector2(1.006, 5000),
	"arden_havoc": Vector2(0.968, 1250),
	"noctra_azure": Vector2(0.987, 2250),
	"kestrel_marten": Vector2(1.031, 6900),
	"kestrel_gtr": Vector2(0.976, 4300),
	"noctra_meridian": Vector2(1.021, 1150),
	"kestrel_apex": Vector2(0.967, 1550),
	"bosfor_yildirim": Vector2(0.990, 2700),
	"kestrel_revenant": Vector2(1.009, 3650),
	"kestrel_vanta": Vector2(1.021, 7200),
	"noctra_titan": Vector2(1.018, 3100),
	"kestrel_strike": Vector2(0.978, 5450),
}

@export var is_player: bool = true
@export_range(0.0, 1.0) var wetness: float = 0.0  ## set by the weather system; scales tyre hiss on wet road
@export var layered_engine: bool = true  ## player only: false keeps the old single-loop engine
var scrape_level: float = 0.0  ## 0..1, follows the car's wall contact and speed (update_audio)
var last_contact_class: StringName = &""  ## &"touch", &"hit" or &"crash": the class of the last contact sound
var last_contact_db: float = -80.0  ## its level (a touch ends there after its fade-in)
var _hit_frame: int = -1
var _fade_p: AudioStreamPlayer3D
var _fade_stream: AudioStream
var _fade_t: float = 0.0
var _fade_db: float = 0.0
var _tail_t: float = -1.0
var _tail_db: float = 0.0

var car: ArcadeCar
var enabled: bool = true
var rpm_smooth: float = 0.0
var shift_timer: float = 0.0
var layered: bool = false  ## true while the player engine uses the layered bands
var engine_index: int = 2  ## EngineLayers.ENGINE_NAMES index for this car

var low: AudioStreamPlayer3D
var mid: AudioStreamPlayer3D
var high: AudioStreamPlayer3D
var mid2: AudioStreamPlayer3D  ## opponent with layered loops: odd bands (mid carries the even ones)
var rival_layered: bool = false  ## opponent plays its own engine family's band loops instead of the generic mid loop
var squeal: AudioStreamPlayer3D
var hiss: AudioStreamPlayer3D
var nitro: AudioStreamPlayer3D
var scrape: AudioStreamPlayer3D
var wind: AudioStreamPlayer3D  ## air rush at speed, player only
var air: AudioStreamPlayer3D  ## broadband air rush (generated loop) that a phone speaker plays, under the wind, player only
var whistle: AudioStreamPlayer3D  ## turbo whistle, played by boost on turbo cars, player only
var roll: AudioStreamPlayer3D  ## tyre and asphalt roll noise by speed, player only
var scrub: AudioStreamPlayer3D  ## sliding-tyre grit by slip, player only

var _lv: Array[AudioStreamPlayer3D] = []  ## layered voices, index slot * 2 + load (load 0 off, 1 on)
var _slot_band := PackedInt32Array([-1, -1])  ## band held by each slot, -1 free
var _vgain := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])  ## smoothed linear gain per voice
var _vpitch := PackedFloat32Array([1.0, 1.0, 1.0, 1.0])
var _amp := PackedFloat32Array()  ## per-band audible amplitude, reused every frame
var _rpm_abs: float = 0.0
var _pitch_trim: float = 1.0
var _thr_eff: float = 0.0
var _cut_t: float = 0.0
var blip_timer: float = 0.0  ## seconds left of the downshift blip (public for tests)
var _duck: float = 1.0
var _limit_t: float = 0.0
var _bounce: float = 1.0
var _shots: Array[AudioStreamPlayer3D] = []
var _shot_next: int = 0
var _last_gear: int = 1
var _last_throttle: float = 0.0
var _nitro_prev: bool = false
var _nitro_gain: float = 0.0
var _nitro_age: float = 0.0  ## seconds since the nitro opened
var _nitro_boost: float = 0.0  ## extra engine level while the nitro burns
var _rumble_t: float = 0.0  ## seconds to the next nitro pulse under the thumb
var _hit_duck: float = 1.0  ## engine gain under a hit
var _hit_hold: float = 0.0
var _since_hit: float = SCRAPE_GAP
var _scrape_peak: float = 0.0  ## the heaviest hit of the current scrape
var _overrun_cool: float = 0.0
var _overrun_left: int = 0
var _squeal_gain: float = 0.0
var _shift_gain: float = 1.0
var _first: bool = true
var _turbo_armed: bool = true  ## armed again only after the throttle is released below the low threshold
var _turbo_wait: float = 0.0  ## brief launch window while the engine reaches boost
var _cool_turbo: float = 0.0
var _cool_bov: float = 0.0
var _cool_nitro_shot: float = 0.0  ## repeated nitro taps must not machine-gun the ignite / cut-off one-shots
var _thr_peak: float = 0.0
var _shift_pop_t: float = -1.0  ## time until the upshift pop, -1 none
var _clunk_t: float = -1.0  ## time until the gear clunk, -1 none
var _clunk_db: float = CLUNK_DB
var boost: float = 0.0  ## 0..1, modelled turbo boost (public for tests and the evidence log)
var _lift_age: float = -1.0  ## seconds since a lift from power, -1 while on power or long ago
var _on_power: bool = false
var _slip_max: float = 0.0
var _scrub_gain: float = 0.0
var on_setts: bool = false
var _sett_mix: float = 0.0
var _road_roll_gain: float = 0.0
var _wet_hiss_gain: float = 0.0
var _hit_cool: float = 0.0
var _last_hit_impulse: float = 0.0
var _pops: Array[float] = []  ## pending backfire times (seconds from now)
var _rng := RandomNumberGenerator.new()
var tyre: TyreAudio  ## player only: 4 per-wheel sliding voices; they replace the squeal loop's sound


func _ready() -> void:
	_rng.seed = 7
	AudioLib.ensure_buses()
	if is_player and AudioLib.environment_name == &"":
		AudioLib.set_environment(&"street")  # once; whoever knows the track may switch it later
	_build()
	if car == null:
		car = get_parent() as ArcadeCar
	bind(car)


func bind(c: ArcadeCar) -> void:
	if car != null and car.hit.is_connected(_on_car_hit):
		car.hit.disconnect(_on_car_hit)
	if car != null and car.touch.is_connected(_on_car_touch):
		car.touch.disconnect(_on_car_touch)
	car = c
	_first = true
	# A tuned spec is a duplicate without a resource path. Resolve the model once from the scene.
	if car != null:
		var visual := car.get_node_or_null(CarFactory.VISUAL_NAME)
		var id := CarBadge.car_id_of(visual.get_child(0)) if visual != null and visual.get_child_count() > 0 else ""
		var fallback := EngineLayers.trim_for_spec(car.spec)
		var voice: Vector2 = ENGINE_VOICES.get(id, Vector2(fallback, 5000))
		_pitch_trim = fallback if car.spec != null and car.spec.has_meta(&"engine_pitch_trim") else voice.x
		for p: AudioStreamPlayer3D in _engine_players():
			p.attenuation_filter_cutoff_hz = voice.y
	if car != null and is_player:
		car.hit.connect(_on_car_hit)
		car.touch.connect(_on_car_touch)


## Level of the player's engine by rpm_norm: ENGINE_LEVEL_IDLE at idle, 1.0 from rpm_norm 0.7.
static func engine_level(rpm: float) -> float:
	return lerpf(ENGINE_LEVEL_IDLE, 1.0, smoothstep(0.0, 0.7, rpm))


## Normalised crossfade weights (x low, y mid, z high) for an rpm 0..1; sum of squares = 1.
static func layer_gains(rpm: float) -> Vector3:
	var r: float = clampf(rpm, 0.0, 1.0)
	var wl: float = 1.0 - smoothstep(0.0, 0.5, r)
	var wh: float = smoothstep(0.4, 0.92, r)
	var wm: float = smoothstep(0.0, 0.3, r) * (1.0 - smoothstep(0.55, 0.95, r))
	var n: float = sqrt(wl * wl + wm * wm + wh * wh)
	if n < 0.0001:
		return Vector3(1, 0, 0)
	return Vector3(wl, wm, wh) / n


## Pitch multipliers for (low, mid, high) layers at an rpm.
static func layer_pitches(rpm: float) -> Vector3:
	var r: float = clampf(rpm, 0.0, 1.0)
	return Vector3(lerpf(0.72, 1.45, r), lerpf(0.62, 1.6, r), lerpf(0.72, 1.7, r))


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		# Let the mixer retire active loops during MusicPlayer's shutdown frames.
		enabled = false
		for voice: AudioStreamPlayer3D in _all_players():
			voice.stop()
			voice.stream = null


func set_enabled(on: bool) -> void:
	enabled = on
	for p: AudioStreamPlayer3D in _all_players():
		p.stream_paused = not on


func _build() -> void:
	var near: bool = is_player
	layered = is_player and layered_engine and EngineLayers.loops_ready()
	if layered:
		for i: int in 4:
			_lv.append(_make_player(true))
	else:
		low = _loop_player(&"engine_low_loop", LAYER_DB, near) if is_player else null
		rival_layered = not is_player and EngineLayers.loops_ready()
		if rival_layered:
			mid = _make_player(false)
			mid2 = _make_player(false)
		else:
			mid = _loop_player(&"engine_mid_loop", LAYER_DB, near)
		high = _loop_player(&"engine_high_loop", LAYER_DB - 2.0, near) if is_player else null
	squeal = _loop_player(&"tyre_squeal_loop", -80.0, near)
	if is_player:
		hiss = _loop_player(&"tyre_hiss_wet_loop", -80.0, true)
		tyre = TyreAudio.new()
		tyre.setup(AudioLib.get_stream(&"tyre_squeal_loop"), _make_player.bind(true))
		nitro = _loop_player(&"nitro_loop", -80.0, true)
		nitro.attenuation_filter_db = 0.0  # Godot muffles a 3D voice above 5 kHz by how far it plays under 0 dB: 12 to 18 dB of hiss
		scrape = _loop_player(&"scrape_loop", -80.0, true)
		wind = _loop_player(&"wind_loop", -80.0, true)
		air = _loop_player(&"air_loop", -80.0, true)
		air.attenuation_filter_db = 0.0
		whistle = _loop_player(&"turbo_whistle_loop", -80.0, true)
		roll = _loop_player(&"road_noise_loop", -80.0, true)
		scrub = _loop_player(&"tyre_scrub_loop", -80.0, true)
		scrub.attenuation_filter_db = 0.0  # like the tyre voices: the grit keeps its top
		for i: int in 4:
			var p := _make_player(true)
			p.max_polyphony = 2
			p.attenuation_filter_db = 0.0  # hits, pops and hisses keep their top, like the nitro
			_shots.append(p)
	# Engine layers on the Engine bus (its own volume slider in Settings) when it exists.
	if AudioServer.get_bus_index(&"Engine") >= 0:
		for p: AudioStreamPlayer3D in _engine_players():
			p.bus = &"Engine"
	if whistle != null and AudioServer.get_bus_index(&"Engine") >= 0:
		whistle.bus = &"Engine"
	for p: AudioStreamPlayer3D in [low, mid, high, squeal, hiss, nitro, scrape, wind, air, whistle, roll, scrub]:
		if p != null and p.stream != null and p.is_inside_tree():
			p.play()


func _engine_players() -> Array[AudioStreamPlayer3D]:
	var out: Array[AudioStreamPlayer3D] = []
	for p: AudioStreamPlayer3D in [low, mid, mid2, high]:
		if p != null:
			out.append(p)
	out.append_array(_lv)
	return out


func _all_players() -> Array[AudioStreamPlayer3D]:
	var out: Array[AudioStreamPlayer3D] = []
	for p: AudioStreamPlayer3D in [low, mid, mid2, high, squeal, hiss, nitro, scrape, wind, air, whistle, roll, scrub]:
		if p != null:
			out.append(p)
	out.append_array(_lv)
	out.append_array(_shots)
	if tyre != null:
		out.append_array(tyre.players)
	return out


## Engine voices that are playing now: 4 at most for the player, 1 for an opponent.
func engine_voices_playing() -> int:
	var n: int = 0
	for p: AudioStreamPlayer3D in _engine_players():
		if p.playing:
			n += 1
	return n


## Band held by each layered slot (-1 free). For tests and the evidence log.
func slot_bands() -> PackedInt32Array:
	return _slot_band


## Per-voice state for the evidence log, voice index slot * 2 + load.
func voice_gain(v: int) -> float:
	return _vgain[v]


func voice_pitch(v: int) -> float:
	return _vpitch[v]


func throttle_effective() -> float:
	return _thr_eff


func rpm_abs() -> float:
	return _rpm_abs


func duck() -> float:
	return _duck


func bounce() -> float:
	return _bounce


func _make_player(near: bool) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.bus = AudioLib.BUS_SFX
	p.max_polyphony = 1
	if near:
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	else:
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p.unit_size = 9.0
		p.max_distance = 130.0
		p.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_PHYSICS_STEP
	add_child(p)
	return p


func _loop_player(id: StringName, db: float, near: bool) -> AudioStreamPlayer3D:
	var p := _make_player(near)
	p.stream = AudioLib.get_stream(id)
	p.volume_db = db
	return p


func _db(g: float) -> float:
	return linear_to_db(maxf(g, 0.00003))


func _process(delta: float) -> void:
	update_audio(delta)


## Called every frame; public so tests can step it with their own deltas.
func update_audio(delta: float) -> void:
	if car == null or not enabled:
		return
	var thr: float = car.input.throttle if car.input != null else 0.0
	var gear_now: int = car.gear
	if _first:
		_last_gear = gear_now  # Binding to a moving car is not a gear change.
	if gear_now > _last_gear and _last_gear >= 1:
		shift_timer = SHIFT_TIME
		_cut_t = SHIFT_CUT_TIME
		if is_player:
			_clunk_t = SHIFT_CUT_TIME  # the gear engages as the cut ends: a thud, harder on power
			_clunk_db = CLUNK_DB + lerpf(-6.0, 0.0, clampf(thr, 0.0, 1.0))
		if is_player and thr > 0.5 and rpm_smooth > 0.4:  # rpm_smooth still holds the revs of the gear just left
			Settings.buzz(18, 0.4)  ## tick under the thumb: the gear catching (10 ms at 0.25 until 2026-12-14, not felt)
			if thr > SHIFT_CRACK_THROTTLE and rpm_smooth > SHIFT_CRACK_RPM:
				_shift_pop_t = SHIFT_CUT_TIME * 0.5  ## in the middle of the cut, where the engine leaves room for it
	elif gear_now < _last_gear and gear_now >= 1 and is_player and car.speed_kmh > DOWNSHIFT_MIN_KMH:
		blip_timer = DOWNSHIFT_BLIP_TIME
		_clunk_t = DOWNSHIFT_BLIP_TIME
		_clunk_db = CLUNK_DB - 6.0
		if thr < 0.2 and car.rpm_norm > 0.45 and _rng.randf() < 0.3:
			_pops.append(_rng.randf_range(0.10, 0.18))  ## overrun pop as the blip falls away
	_last_gear = gear_now
	blip_timer = maxf(0.0, blip_timer - delta)
	_hit_cool = maxf(0.0, _hit_cool - delta)
	_update_contact_voices(delta)
	shift_timer = maxf(0.0, shift_timer - delta)
	_hit_hold = maxf(0.0, _hit_hold - delta)
	_since_hit += delta
	if _hit_hold <= 0.0:
		_hit_duck = move_toward(_hit_duck, 1.0, HIT_RECOVER * delta)
	_cut_t = maxf(0.0, _cut_t - delta)

	var rpm_t: float = car.rpm_norm
	if shift_timer > 0.0:
		rpm_t = maxf(0.0, rpm_t - SHIFT_RPM_DIP)
	elif blip_timer > 0.0:
		rpm_t = minf(1.0, rpm_t + DOWNSHIFT_RPM_KICK)
	# Rivals share the engine envelope but never run the player's nitro effects.
	if car.nitro_active and not _nitro_prev:
		_nitro_age = 0.0
	var surge: float = clampf(1.0 - _nitro_age / NITRO_SURGE_S, 0.0, 1.0) if car.nitro_active else 0.0
	if car.nitro_active:  # the engine climbs under the nitro, most at the ignition
		rpm_t = minf(1.0, rpm_t + NITRO_BURN_RPM + NITRO_SURGE_RPM * surge)
	_nitro_boost = (NITRO_BURN_LEVEL + NITRO_SURGE_LEVEL * surge) if car.nitro_active else 0.0
	_nitro_age += delta
	if _first:
		rpm_smooth = rpm_t
		_last_throttle = thr
		_turbo_armed = thr < 0.4  # attaching mid-acceleration is not a new throttle press
		_turbo_wait = 0.0
		_nitro_prev = car.nitro_active
		_first = false
	rpm_smooth = lerpf(rpm_smooth, rpm_t, 1.0 - exp(-RPM_SMOOTH_RATE * delta))  ## 40/s: about 25 ms lag, was 42 ms at 24/s
	_shift_gain = move_toward(_shift_gain, 0.55 if shift_timer > 0.0 else 1.0, 7.0 * delta)

	if layered:
		_update_layers(thr, delta)
	elif rival_layered:
		_update_rival(thr, delta)
	else:
		_update_engine(thr)
	_update_tyres(delta)
	if is_player:
		_update_nitro(delta)
		_update_turbo(thr, delta)
		_update_overrun(thr, delta)
		_update_road(delta)
		_update_hiss(delta)
		_update_wind()
		var want: float = clampf((car.speed_kmh - SCRAPE_FROM_KMH) / SCRAPE_SPAN_KMH, 0.0, 1.0) * SCRAPE_MAX if car.wall_contact_s() > 0.0 else 0.0
		scrape_level = move_toward(scrape_level, want, (SCRAPE_ATTACK if want > scrape_level else SCRAPE_RELEASE) * delta)
		var sc: float = clampf(scrape_level, 0.0, 1.0)
		scrape.pitch_scale = lerpf(0.85, 1.25, clampf(car.speed_kmh / 250.0, 0.0, 1.0))
		_set_loop(scrape, _db(sc * 0.8) if sc > 0.01 else -80.0)
	_nitro_prev = car.nitro_active
	_last_throttle = thr


## Layered player engine: at most two adjacent bands (4 voices) at once, each with its own on/off pair.
func _update_layers(thr: float, delta: float) -> void:
	var sp: CarSpec = car.spec
	var idle: float = sp.idle_rpm if sp != null else 1000.0
	var redline: float = sp.redline_rpm if sp != null else 7500.0
	var eng: int = EngineLayers.engine_for_spec(sp)
	if eng != engine_index:
		engine_index = eng
		for s: int in 2:
			_free_slot(s)
	_rpm_abs = idle + clampf(rpm_smooth, 0.0, 1.0) * (redline - idle)
	_thr_eff = thr * (SHIFT_CUT_THROTTLE if _cut_t > 0.0 else 1.0)
	if blip_timer > 0.0:
		_thr_eff = maxf(_thr_eff, DOWNSHIFT_BLIP_THROTTLE)
	var duck_t: float = SHIFT_CUT_GAIN if _cut_t > 0.0 else 1.0
	_duck = lerpf(_duck, duck_t, 1.0 - exp(-120.0 * delta))
	_limit_t += delta
	var bounce_t: float = 1.0
	if car.rpm_norm >= LIMITER_RPM_NORM and thr > 0.5:
		bounce_t = 1.0 - LIMITER_DEPTH * (0.5 - 0.5 * cos(TAU * LIMITER_HZ * _limit_t))
	elif thr > 0.5 and sp != null and car.rpm_norm >= FLUTTER_RPM_NORM and car.gear >= sp.gear_count and car.speed_kmh > FLUTTER_SPEED * sp.top_speed_kmh:
		bounce_t = 1.0 - FLUTTER_DEPTH * (0.5 - 0.5 * cos(TAU * LIMITER_HZ * _limit_t))
	_bounce = lerpf(_bounce, bounce_t, 1.0 - exp(-200.0 * delta))  ## fast enough to keep the 16 Hz bounce in its shape

	var rpm_snd: float = _rpm_abs * _pitch_trim
	var w: PackedFloat32Array = EngineLayers.band_weights(rpm_snd, _thr_eff)
	_assign_slots(w)
	var level: float = engine_level(rpm_smooth) * (1.0 + _nitro_boost)
	if is_player:
		var launch_span: float = clampf((LAUNCH_END_KMH - car.speed_kmh) / (LAUNCH_END_KMH - LAUNCH_FULL_KMH), 0.0, 1.0)
		level *= 1.0 + LAUNCH_BOOST * clampf(thr, 0.0, 1.0) * launch_span * clampf(car.speed_kmh / LAUNCH_ONSET_KMH, 0.0, 1.0)
	var k: float = 1.0 - exp(-VOICE_FADE * delta)
	for s: int in 2:
		var b: int = _slot_band[s]
		for l: int in 2:
			var v: int = s * 2 + l
			var target: float = 0.0
			if b >= 0:
				target = w[b * 2 + l] * (LOAD_TILT_ON if l == 1 else LOAD_TILT_OFF) * EngineLayers.loop_norm(eng, b, l) * LAYER_GAIN * _duck * _bounce * _shift_gain * _hit_duck * level
				_vpitch[v] = EngineLayers.band_pitch(rpm_snd, b)
				_lv[v].pitch_scale = _vpitch[v]
			_vgain[v] = lerpf(_vgain[v], target, k)
			_lv[v].volume_db = _db(_vgain[v])


## Frees slots whose band has gone quiet and faded out, then gives a slot to each newly audible band.
func _assign_slots(w: PackedFloat32Array) -> void:
	if _amp.size() != EngineLayers.BANDS:
		_amp.resize(EngineLayers.BANDS)
	for b: int in EngineLayers.BANDS:
		_amp[b] = maxf(w[b * 2], w[b * 2 + 1])
	for s: int in 2:
		var b: int = _slot_band[s]
		if b >= 0 and _amp[b] <= AUDIBLE_FLOOR and _vgain[s * 2] < 0.001 and _vgain[s * 2 + 1] < 0.001:
			_free_slot(s)
	for b: int in EngineLayers.BANDS:
		if _amp[b] <= AUDIBLE_FLOOR or _slot_band.find(b) >= 0:
			continue
		var s: int = _slot_band.find(-1)
		if s < 0:
			s = _steal_slot()
		if s < 0:
			break  # two adjacent bands at most; a band that finds no free slot waits until one frees
		_slot_band[s] = b
		for l: int in 2:
			var v: int = s * 2 + l
			_lv[v].stream = AudioLib.get_stream(EngineLayers.loop_id(engine_index, b, l))
			_vgain[v] = 0.0
			_lv[v].volume_db = -80.0
			_lv[v].play()


## After a fast rpm drop (upshift) both slots can still hold fading bands of the old rpm while the new band
## waits, which left the engine near silent for about 150 ms. Take the quieter slot whose band is silent once
## it is below STEAL_GAIN; -1 when no slot qualifies.
func _steal_slot() -> int:
	var best: int = -1
	var best_g: float = STEAL_GAIN
	for s: int in 2:
		var g: float = maxf(_vgain[s * 2], _vgain[s * 2 + 1])
		if _amp[_slot_band[s]] <= AUDIBLE_FLOOR and g < best_g:
			best = s
			best_g = g
	if best >= 0:
		_free_slot(best)
	return best


func _free_slot(s: int) -> void:
	_slot_band[s] = -1
	for l: int in 2:
		var v: int = s * 2 + l
		_vgain[v] = 0.0
		if _lv[v].playing:
			_lv[v].stop()


## Opponent engine on its own family's band loops (on-load set), two positional voices. Adjacent bands always
## differ in parity, so mid takes the even bands and mid2 the odd ones: a voice only changes loop when its old
## band has faded to silence, and no slot bookkeeping is needed. Louder with rpm and throttle.
func _update_rival(thr: float, delta: float) -> void:
	var sp: CarSpec = car.spec
	var idle: float = sp.idle_rpm if sp != null else 1000.0
	var redline: float = sp.redline_rpm if sp != null else 7500.0
	engine_index = EngineLayers.engine_for_spec(sp)
	_rpm_abs = idle + clampf(rpm_smooth, 0.0, 1.0) * (redline - idle)
	var rpm_snd := _rpm_abs * _pitch_trim
	var w: PackedFloat32Array = EngineLayers.band_weights(rpm_snd, 1.0)
	var level: float = lerpf(0.55, 1.0, clampf(rpm_smooth, 0.0, 1.0)) * lerpf(0.6, 1.0, clampf(thr, 0.0, 1.0)) * _shift_gain
	var k: float = 1.0 - exp(-VOICE_FADE * delta)
	for parity: int in 2:
		var p: AudioStreamPlayer3D = mid if parity == 0 else mid2
		var band: int = -1
		var wb: float = 0.0
		for b: int in range(parity, EngineLayers.BANDS, 2):
			if w[b * 2 + 1] > wb:
				wb = w[b * 2 + 1]
				band = b
		var target: float = 0.0
		if band >= 0 and wb > AUDIBLE_FLOOR:
			var id: StringName = EngineLayers.loop_id(engine_index, band, 1)
			var s: AudioStream = AudioLib.get_stream(id)
			if p.stream != s and _vgain[parity] < 0.02:
				p.stream = s
				if p.is_inside_tree():
					p.play(_rng.randf_range(0.0, 1.5))  # rivals on the same family do not phase-lock
			if p.stream == s:
				target = wb * EngineLayers.loop_norm(engine_index, band, 1) * LAYER_GAIN * level
				p.pitch_scale = EngineLayers.band_pitch(rpm_snd, band)
		_vgain[parity] = lerpf(_vgain[parity], target, k)
		p.volume_db = _db(_vgain[parity]) + OPPONENT_DB
		if not p.playing and p.stream != null and p.is_inside_tree() and target > 0.0:
			p.play(_rng.randf_range(0.0, 1.5))
		elif p.playing and target <= 0.0 and _vgain[parity] < 0.001:
			p.stop()  # a silent band voice frees its mixer slot


## Louder of the rival engine voices in dB (tests and the evidence log).
func rival_engine_db() -> float:
	if not rival_layered:
		return mid.volume_db if mid != null else -80.0
	return maxf(mid.volume_db, mid2.volume_db)


func _update_engine(thr: float) -> void:
	# The fallback path plays the old single loops, but the engine family still decides the turbo and the
	# overrun pop rate; without this a V6 on the fallback lost its whistle and popped at the V8's rate.
	engine_index = EngineLayers.engine_for_spec(car.spec)
	var g: Vector3 = layer_gains(rpm_smooth)
	var pit: Vector3 = layer_pitches(rpm_smooth)
	var drive: float = lerpf(0.5, 1.0, thr) * _shift_gain
	if is_player:
		low.pitch_scale = pit.x
		low.volume_db = _db(g.x * drive) + LAYER_DB
		mid.pitch_scale = pit.y
		mid.volume_db = _db(g.y * drive) + LAYER_DB
		high.pitch_scale = pit.z
		high.volume_db = _db(g.z * drive * lerpf(0.65, 1.0, thr)) + LAYER_DB - 2.0
	else:
		# Opponents: one loop (the old engine_mid_loop) at the mid pitch, quieter; no separate high layer.
		# Level follows rpm as the old path did (low+mid share), floored so the rival is not silent at redline.
		mid.pitch_scale = pit.y
		mid.volume_db = _db(maxf(sqrt(g.x * g.x + g.y * g.y), RIVAL_MID_FLOOR) * drive) + LAYER_DB + OPPONENT_DB


func _update_tyres(delta: float) -> void:
	var slip: float = 0.0
	for i: int in car.wheel_slip.size():
		var s: float = car.wheel_slip[i] * (1.0 if i >= 2 else 0.8)
		slip = maxf(slip, s)
	_slip_max = slip
	var target: float = smoothstep(0.3, 0.9, slip) * smoothstep(8.0, 40.0, car.speed_kmh)
	if not car.is_grounded:
		target = 0.0
	_squeal_gain = move_toward(_squeal_gain, target, (6.0 if target > _squeal_gain else 4.0) * delta)
	squeal.pitch_scale = 0.88 + 0.3 * slip + 0.15 * clampf(car.speed_kmh / 250.0, 0.0, 1.0)
	var db: float = _db(_squeal_gain * 0.4) + (0.0 if is_player else OPPONENT_DB)
	if tyre != null:
		# Wheel voices carry the sound. The squeal loop stays silent; its level is still set for the tests.
		tyre.update(car.wheel_slip, car.speed_kmh, car.is_grounded, delta)
		squeal.volume_db = db if _squeal_gain > 0.005 else -80.0
		if squeal.playing:
			squeal.stop()
		return
	_set_loop(squeal, db if _squeal_gain > 0.005 else -80.0)


func _update_hiss(delta: float) -> void:
	var target: float = wetness * smoothstep(20.0, 180.0, car.speed_kmh) * (1.0 if car.is_grounded else 0.0)
	# A short ramp avoids an abrupt discontinuity when wheel contact flickers over bumps.
	_wet_hiss_gain = move_toward(_wet_hiss_gain, target, 6.0 * delta)
	hiss.pitch_scale = 0.9 + 0.3 * clampf(car.speed_kmh / 250.0, 0.0, 1.0)
	_set_loop(hiss, _db(_wet_hiss_gain * 0.6) if _wet_hiss_gain > 0.01 else -80.0)


## Air rush from city speeds (2026-12-15): the old curve was silent below 90 km/h and -25 dB at 100. The wind file is a low
## drone, so a generated broadband air loop rides under it; the top of the curve (200 km/h and up) is where it was.
func _update_wind() -> void:
	var kmh: float = car.speed_kmh
	var g: float = 1.0 if car.is_grounded else 0.5
	var lvl: float = pow(smoothstep(35.0, 260.0, kmh), 1.0) * g
	wind.pitch_scale = 0.95 + 0.15 * clampf(kmh / 250.0, 0.0, 1.0)  # 0.85..1.15 until 2026-12-15: it read as a tone
	_set_loop(wind, _db(lvl * 0.95) if lvl > 0.01 else -80.0)
	var air_l: float = AIR_GAIN * smoothstep(20.0, 200.0, kmh) * g
	air.pitch_scale = 0.9 + 0.2 * clampf(kmh / 250.0, 0.0, 1.0)
	_set_loop(air, _db(air_l) if air_l > 0.005 else -80.0)


func _update_nitro(delta: float) -> void:
	var on: bool = car.nitro_active
	_cool_nitro_shot = maxf(0.0, _cool_nitro_shot - delta)
	if on and not _nitro_prev:
		_rumble_t = NITRO_RUMBLE_S
	_rumble_t -= delta
	if on and _rumble_t <= 0.0:
		Settings.buzz(NITRO_RUMBLE_MS, NITRO_RUMBLE_AMP)
		_rumble_t = NITRO_RUMBLE_S
	if on != _nitro_prev and _cool_nitro_shot <= 0.0:
		if on:
			_one_shot(&"nitro_ignite", -3.0, 1.0, NITRO_IGNITE_SKIP)
			_one_shot(&"turbo_whoosh", -17.0, 0.85)  # a broadband push that a phone speaker plays, for every car
			MusicPlayer.dip(-3.5, 0.15)
		else:
			_one_shot(&"blowoff", -6.0, 0.8)  ## nitro cut-off hiss
		_cool_nitro_shot = 0.3
	_nitro_gain = move_toward(_nitro_gain, 1.0 if on and _nitro_age >= NITRO_HISS else 0.0, (NITRO_RAMP if on else 2.2) * delta)
	nitro.pitch_scale = 0.9 + 0.25 * clampf(car.speed_kmh / 300.0, 0.0, 1.0)
	var punch: float = 1.0 + NITRO_PUNCH * exp(-_nitro_age / 0.45)
	_set_loop(nitro, _db(_nitro_gain * _nitro_gain * NITRO_GAIN * punch) if _nitro_gain > 0.005 else -80.0)


func _update_turbo(thr: float, delta: float) -> void:
	_cool_turbo = maxf(0.0, _cool_turbo - delta)
	_cool_bov = maxf(0.0, _cool_bov - delta)
	_update_boost(thr, delta)
	# Hysteresis detects gradual touch/analog input, not just a jump from <0.4 to >0.8 in one frame.
	_turbo_wait = maxf(0.0, _turbo_wait - delta)
	if thr < 0.4:
		_turbo_armed = true
		_turbo_wait = 0.0
	if _turbo_armed and thr > 0.8:
		_turbo_armed = false
		# Only a fresh press outside cooldown may wait briefly for launch RPM.
		# A press during cooldown is consumed, preventing a stale delayed whoosh.
		if _cool_turbo <= 0.0:
			_turbo_wait = 0.8
	if _turbo_wait > 0.0 and thr > 0.8 and car.rpm_norm > 0.25 and has_turbo():
		_one_shot(&"turbo_whoosh", -12.0, _rng.randf_range(0.95, 1.05))
		_turbo_wait = 0.0
		_cool_turbo = 1.5
	_thr_peak = maxf(thr, _thr_peak - PEAK_DECAY * delta)
	if thr < 0.15 and _thr_peak > 0.7 and car.rpm_norm > 0.45 and _cool_bov <= 0.0 and boost >= BOV_MIN_BOOST:
		# the more boost there is to vent, the louder; the sample is quiet, so it sits near 0 dB at full boost
		_one_shot(&"blowoff", lerpf(-9.0, -3.0, clampf((boost - BOV_MIN_BOOST) / (1.0 - BOV_MIN_BOOST), 0.0, 1.0)), _rng.randf_range(0.95, 1.05))  # +3 dB put its peak over full scale
		_cool_bov = 1.0
		_thr_peak = 0.0
		if car.rpm_norm > 0.65 and _rng.randf() < 0.6:
			_pops.append(_rng.randf_range(0.08, 0.2))
			if _rng.randf() < 0.5:
				_pops.append(_rng.randf_range(0.2, 0.4))
	if _shift_pop_t >= 0.0:
		_shift_pop_t -= delta
		if _shift_pop_t < 0.0:
			_one_shot(&"shift_crack", SHIFT_CRACK_DB, _rng.randf_range(0.92, 1.08))
			_shift_pop_t = -1.0
	if _clunk_t >= 0.0:
		_clunk_t -= delta
		if _clunk_t < 0.0:
			_one_shot(&"shift_clunk", _clunk_db, _rng.randf_range(0.92, 1.08))
			_clunk_t = -1.0
	var i: int = _pops.size() - 1
	while i >= 0:
		_pops[i] -= delta
		if _pops[i] <= 0.0:
			_one_shot(StringName("backfire_%d" % _rng.randi_range(1, 3)), _rng.randf_range(-12.0, -7.0), _rng.randf_range(0.9, 1.1))
			_pops.remove_at(i)
		i -= 1


## V6 by default, unless explicitly overridden on this engine.
func has_turbo() -> bool:
	if car == null or car.spec == null:
		return false
	return bool(car.spec.get_meta(&"turbo", EngineLayers.engine_for_spec(car.spec) == 1))


## Boost follows throttle and rpm with lag (builds slower than it releases); the whistle sweeps with it.
func _update_boost(thr: float, delta: float) -> void:
	var tgt: float = 0.0
	if has_turbo():
		# The downshift rev-match blip spins the engine up, so the turbo spins with it: without this the
		# whistle fell away during a blip even though the engine was pulled to DOWNSHIFT_RPM_KICK.
		var drive: float = maxf(thr, DOWNSHIFT_BLIP_THROTTLE if blip_timer > 0.0 else 0.0)
		tgt = clampf(drive, 0.0, 1.0) * smoothstep(0.18, 0.62, car.rpm_norm)
	boost = lerpf(boost, tgt, 1.0 - exp(-(TURBO_UP if tgt > boost else TURBO_DOWN) * delta))
	if whistle == null:
		return
	var lvl: float = pow(boost, 1.6) * WHISTLE_GAIN * _shift_gain
	whistle.pitch_scale = lerpf(0.5, 1.9, boost)
	_set_loop(whistle, _db(lvl) if lvl > 0.005 else -80.0)


## Overrun crackle: for a couple of seconds after a lift from power at rpm the pipe pops at random, the V8 most.
func _update_overrun(thr: float, delta: float) -> void:
	_overrun_cool = maxf(0.0, _overrun_cool - delta)
	if thr > 0.6:
		_on_power = true
		_lift_age = -1.0
	elif _on_power and thr < 0.12:
		_on_power = false
		_lift_age = 0.0  # just lifted
		_overrun_left = 0
		if _overrun_cool <= 0.0 and car.rpm_norm >= 0.45:
			_overrun_left = OVERRUN_MAX_POPS
			_overrun_cool = OVERRUN_COOLDOWN
	elif _lift_age >= 0.0:
		if thr > 0.25:
			_lift_age = -1.0
		else:
			_lift_age += delta
			if _lift_age > OVERRUN_MAX_AGE:
				_lift_age = -1.0
	if _lift_age < 0.0 or _overrun_left <= 0 or car.rpm_norm < 0.45 or car.speed_kmh < 30.0:
		return
	var rate: float = OVERRUN_RATE[clampi(engine_index, 0, 3)] * exp(-_lift_age / OVERRUN_FADE) * lerpf(0.5, 1.0, clampf(car.rpm_norm, 0.0, 1.0))
	if _pops.is_empty() and _rng.randf() < rate * delta:
		_pops.append(_rng.randf_range(0.02, 0.10))
		_overrun_left -= 1


## Tyre and asphalt roll noise by speed (fades as the tyres let go), and the grit of a slide on top of the squeal.
func _update_road(delta: float) -> void:
	var g: float = 1.0 if car.is_grounded else 0.0
	var spd: float = car.speed_kmh
	var roll_l: float = (0.55 * smoothstep(6.0, 110.0, spd) + 0.45 * smoothstep(90.0, 260.0, spd)) * g * (1.0 - 0.6 * smoothstep(0.4, 0.9, _slip_max))
	_road_roll_gain = move_toward(_road_roll_gain, roll_l, 6.0 * delta)
	_sett_mix = move_toward(_sett_mix, 1.0 if on_setts else 0.0, delta * 5.0)
	roll.pitch_scale = (0.7 + 0.7 * clampf(spd / 250.0, 0.0, 1.0)) * (1.0 - 0.18 * _sett_mix)
	_set_loop(roll, _db(_road_roll_gain * ROAD_GAIN * (1.0 + 0.38 * _sett_mix)) if _road_roll_gain > 0.01 else -80.0)
	var sc: float = smoothstep(0.55, 1.0, _slip_max) * smoothstep(10.0, 50.0, spd) * g
	_scrub_gain = move_toward(_scrub_gain, sc, (5.0 if sc > _scrub_gain else 3.0) * delta)
	scrub.pitch_scale = 0.85 + 0.25 * _slip_max
	_set_loop(scrub, _db(_scrub_gain * SCRUB_GAIN) if _scrub_gain > 0.01 else -80.0)


func _set_loop(p: AudioStreamPlayer3D, db: float) -> void:
	p.volume_db = db
	if db > -60.0:
		if not p.playing and p.stream != null and p.is_inside_tree():
			p.play()
	elif p.playing:
		p.stop()


func _one_shot(id: StringName, db: float, pitch: float, from: float = 0.0) -> AudioStreamPlayer3D:
	if _shots.is_empty() or not is_inside_tree():
		return null
	var s := AudioLib.get_stream(id)
	if s == null:
		return null
	var p: AudioStreamPlayer3D = _shots[_shot_next]
	_shot_next = (_shot_next + 1) % _shots.size()
	p.stream = s
	p.volume_db = db
	p.pitch_scale = pitch
	p.play(from)
	return p


func _on_car_hit(impulse: float, _world_pos: Vector3) -> void:
	_hit_frame = Engine.get_physics_frames()  # the touch signal of this tick is then not a second sound
	if impulse < MIN_HIT_IMPULSE or (_hit_cool > 0.0 and impulse < _last_hit_impulse * 2.0):
		return  # inside the cooldown only a clearly heavier hit (the wall after a scrape) plays
	_hit_cool = HIT_COOLDOWN
	if _since_hit >= SCRAPE_GAP:
		_scrape_peak = 0.0
	var fresh: bool = impulse >= _scrape_peak * 2.0
	_scrape_peak = maxf(_scrape_peak, impulse)
	_since_hit = 0.0
	_last_hit_impulse = impulse
	var kind: StringName = car.last_hit_kind
	var speed: float = car.last_hit_speed_ms
	if kind == &"":  # a car that did not classify the contact: read it as a wall hit of this impulse
		kind = ArcadeCar.KIND_WALL
		speed = impulse / car.mass
	if kind == ArcadeCar.KIND_GROUND and speed < GROUND_QUIET_MS:
		return
	if kind == ArcadeCar.KIND_WALL and not fresh and scrape_level > SCRAPE_LOUD and impulse < HEAVY_HIT_IMPULSE:
		return  # the scrape loop is the sound of a grind: no tap train on top of it
	if speed < TOUCH_MAX_MS:
		_touch_sound(speed)
		return
	# Level and pitch follow the impulse: a scrape tap is high and thin, a wall hit low and loud, and a heavy
	# one adds the light impact underneath for the crunch.
	var f: float = clampf(impulse / 20000.0, 0.0, 1.0)
	var db: float = lerpf(-5.0, 1.0, sqrt(f))  # 2026-12-14: from -12..-1: a light contact sat 3 dB under a full-throttle engine (measured)
	if fresh:
		_hit_duck = minf(_hit_duck, lerpf(HIT_DUCK + 0.2, HIT_DUCK, sqrt(f)))
		_hit_hold = HIT_HOLD
		MusicPlayer.dip(-3.5, 0.12)
	var pitch: float = lerpf(1.2, 0.8, f) * _rng.randf_range(0.95, 1.05)
	last_contact_db = db
	if speed >= CRASH_MIN_MS:
		last_contact_class = &"crash"
		_one_shot(&"impact_heavy", db, pitch)
		_one_shot(&"impact_light", db - 5.0, pitch * 0.9)
		_tail_t = CRASH_TAIL_DELAY
		_tail_db = db + CRASH_TAIL_DB
	elif impulse >= HEAVY_HIT_IMPULSE:
		last_contact_class = &"hit"
		_one_shot(&"impact_heavy", db, pitch)
		_one_shot(&"impact_light", db - 5.0, pitch * 0.9)
	else:
		last_contact_class = &"hit"
		_one_shot(&"impact_light", db, pitch)


## Paint rubs and kerb kisses (car.touch under hit_min_impulse): a quiet impact only, no duck, no dip.
func _on_car_touch(kind: StringName, speed_ms: float, _world_pos: Vector3) -> void:
	if kind == ArcadeCar.KIND_GROUND or speed_ms >= TOUCH_MAX_MS or _hit_frame == Engine.get_physics_frames():
		return
	if kind == ArcadeCar.KIND_WALL and scrape_level > SCRAPE_LOUD:
		return
	_touch_sound(speed_ms)


func _touch_sound(speed_ms: float) -> void:
	var db: float = lerpf(TOUCH_DB_LOW, TOUCH_DB_HIGH, clampf(speed_ms / TOUCH_MAX_MS, 0.0, 1.0))
	last_contact_class = &"touch"
	last_contact_db = db
	var p: AudioStreamPlayer3D = _one_shot(&"impact_light", db - TOUCH_FADE_DB, _rng.randf_range(1.1, 1.3))
	if p != null:
		_fade_p = p
		_fade_stream = p.stream
		_fade_t = 0.0
		_fade_db = db


## The fade-in of a touch and the delayed low tail of a crash.
func _update_contact_voices(delta: float) -> void:
	if _fade_p != null:
		_fade_t += delta
		var same: bool = _fade_p.stream == _fade_stream
		if same:
			_fade_p.volume_db = _fade_db - TOUCH_FADE_DB * maxf(0.0, 1.0 - _fade_t / TOUCH_FADE_S)
		if not same or _fade_t >= TOUCH_FADE_S:
			_fade_p = null
	if _tail_t >= 0.0:
		_tail_t -= delta
		if _tail_t < 0.0:
			_one_shot(&"impact_heavy", _tail_db, CRASH_TAIL_PITCH)
