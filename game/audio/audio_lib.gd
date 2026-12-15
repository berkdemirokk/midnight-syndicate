class_name AudioLib
extends RefCounted
## Audio catalogue: stream ids -> generated WAV files (tools/audio_synth.py), bus names, bus helpers.
## Loops are also forced to loop at load time, so they loop even if an .import lost its smpl flag.

const BUS_MASTER := &"Master"
const BUS_MUSIC := &"Music"
const BUS_SFX := &"SFX"
const BUS_UI := &"UI"

const DIR := "res://assets/audio/"

## id -> [relative path, is_loop]
const FILES: Dictionary = {
	&"engine_low_loop": ["sfx/engine_low_loop.wav", true],
	&"engine_mid_loop": ["sfx/engine_mid_loop.wav", true],
	&"engine_high_loop": ["sfx/engine_high_loop.wav", true],
	&"eng_i4_b1_on": ["engine/i4_b1_on.wav", true],
	&"eng_i4_b1_off": ["engine/i4_b1_off.wav", true],
	&"eng_i4_b2_on": ["engine/i4_b2_on.wav", true],
	&"eng_i4_b2_off": ["engine/i4_b2_off.wav", true],
	&"eng_i4_b3_on": ["engine/i4_b3_on.wav", true],
	&"eng_i4_b3_off": ["engine/i4_b3_off.wav", true],
	&"eng_i4_b4_on": ["engine/i4_b4_on.wav", true],
	&"eng_i4_b4_off": ["engine/i4_b4_off.wav", true],
	&"eng_i4_b5_on": ["engine/i4_b5_on.wav", true],
	&"eng_i4_b5_off": ["engine/i4_b5_off.wav", true],
	&"eng_i4_b6_on": ["engine/i4_b6_on.wav", true],
	&"eng_i4_b6_off": ["engine/i4_b6_off.wav", true],
	&"eng_v6_b1_on": ["engine/v6_b1_on.wav", true],
	&"eng_v6_b1_off": ["engine/v6_b1_off.wav", true],
	&"eng_v6_b2_on": ["engine/v6_b2_on.wav", true],
	&"eng_v6_b2_off": ["engine/v6_b2_off.wav", true],
	&"eng_v6_b3_on": ["engine/v6_b3_on.wav", true],
	&"eng_v6_b3_off": ["engine/v6_b3_off.wav", true],
	&"eng_v6_b4_on": ["engine/v6_b4_on.wav", true],
	&"eng_v6_b4_off": ["engine/v6_b4_off.wav", true],
	&"eng_v6_b5_on": ["engine/v6_b5_on.wav", true],
	&"eng_v6_b5_off": ["engine/v6_b5_off.wav", true],
	&"eng_v6_b6_on": ["engine/v6_b6_on.wav", true],
	&"eng_v6_b6_off": ["engine/v6_b6_off.wav", true],
	&"eng_v8_b1_on": ["engine/v8_b1_on.wav", true],
	&"eng_v8_b1_off": ["engine/v8_b1_off.wav", true],
	&"eng_v8_b2_on": ["engine/v8_b2_on.wav", true],
	&"eng_v8_b2_off": ["engine/v8_b2_off.wav", true],
	&"eng_v8_b3_on": ["engine/v8_b3_on.wav", true],
	&"eng_v8_b3_off": ["engine/v8_b3_off.wav", true],
	&"eng_v8_b4_on": ["engine/v8_b4_on.wav", true],
	&"eng_v8_b4_off": ["engine/v8_b4_off.wav", true],
	&"eng_v8_b5_on": ["engine/v8_b5_on.wav", true],
	&"eng_v8_b5_off": ["engine/v8_b5_off.wav", true],
	&"eng_v8_b6_on": ["engine/v8_b6_on.wav", true],
	&"eng_v8_b6_off": ["engine/v8_b6_off.wav", true],
	&"eng_hy_b1_on": ["engine/hy_b1_on.wav", true],
	&"eng_hy_b1_off": ["engine/hy_b1_off.wav", true],
	&"eng_hy_b2_on": ["engine/hy_b2_on.wav", true],
	&"eng_hy_b2_off": ["engine/hy_b2_off.wav", true],
	&"eng_hy_b3_on": ["engine/hy_b3_on.wav", true],
	&"eng_hy_b3_off": ["engine/hy_b3_off.wav", true],
	&"eng_hy_b4_on": ["engine/hy_b4_on.wav", true],
	&"eng_hy_b4_off": ["engine/hy_b4_off.wav", true],
	&"eng_hy_b5_on": ["engine/hy_b5_on.wav", true],
	&"eng_hy_b5_off": ["engine/hy_b5_off.wav", true],
	&"eng_hy_b6_on": ["engine/hy_b6_on.wav", true],
	&"eng_hy_b6_off": ["engine/hy_b6_off.wav", true],
	&"turbo_whistle_loop": ["sfx/turbo_whistle_loop.wav", true],
	&"shift_clunk": ["sfx/shift_clunk.wav", false],
	&"shift_crack": ["sfx/shift_crack.wav", false],
	&"tyre_scrub_loop": ["sfx/tyre_scrub_loop.wav", true],
	&"road_noise_loop": ["sfx/road_noise_loop.wav", true],
	&"turbo_whoosh": ["sfx/turbo_whoosh.wav", false],
	&"blowoff": ["sfx/blowoff.wav", false],
	&"backfire_1": ["sfx/backfire_1.wav", false],
	&"backfire_2": ["sfx/backfire_2.wav", false],
	&"backfire_3": ["sfx/backfire_3.wav", false],
	&"tyre_squeal_loop": ["sfx/tyre_squeal_loop.wav", true],
	&"tyre_hiss_wet_loop": ["sfx/tyre_hiss_wet_loop.wav", true],
	&"nitro_ignite": ["sfx/nitro_ignite.wav", false],
	&"nitro_loop": ["sfx/nitro_loop.wav", true],
	&"impact_light": ["sfx/impact_light.wav", false],
	&"impact_heavy": ["sfx/impact_heavy.wav", false],
	&"scrape_loop": ["sfx/scrape_loop.wav", true],
	&"rain_loop": ["sfx/rain_loop.wav", true],
	&"air_loop": ["sfx/air_loop.wav", true],  # generated broadband air rush (tools/audio_synth/wave4_sfx.py)
	&"wind_loop": ["sfx/wind_loop.ogg", true],  # CC0 wind woosh (OpenGameArt, see ASSET_MANIFEST.json)
	&"city_bed_water": ["sfx/city_bed_water.wav", true],  # world beds, hum and horn: tools/audio_synth/world_sfx.py (WorldAudio)
	&"city_bed_street": ["sfx/city_bed_street.wav", true],
	&"traffic_hum_loop": ["sfx/traffic_hum_loop.wav", true],
	&"car_horn": ["sfx/car_horn.wav", false],
	&"ui_click": ["ui/ui_click.wav", false],
	&"ui_confirm": ["ui/ui_confirm.wav", false],
	&"ui_back": ["ui/ui_back.wav", false],
	&"countdown_beep": ["ui/countdown_beep.wav", false],
	&"countdown_go": ["ui/countdown_go.wav", false],
	&"race_finish_sting": ["ui/race_finish_sting.wav", false],
	&"cash_tick": ["ui/cash_tick.wav", false],
	&"music_menu_loop": ["music/music_menu_loop.wav", true],
	# CC0 tracks (public domain, OpenGameArt; see ASSET_MANIFEST.json). Not loops: MusicPlayer rotates them.
	&"music_race_town": ["music/race_pure_raceway.ogg", false],
	&"music_race_field": ["music/race_pure_raceway_climax.ogg", false],
	&"music_race_next": ["music/race_next_to_you.ogg", false],
	&"music_race_moon": ["music/race_cyberpunk_moonlight_sonata.ogg", false],
	&"music_pursuit_battle": ["music/pursuit_battle_theme_a.ogg", false],
}

## Real-recording engine loops (wave7 prototype; sources and licences in
## assets_src/third_party/audio_cc0/freesound-engine-references/source.json): preferred when the
## file exists; the synthesised loop in FILES stays as the fallback. Same id -> [path, is_loop] shape.
const REAL_OVERRIDES: Dictionary = {
	&"eng_v8_b1_on": ["engine_real/v8_b1_on.wav", true],
	&"eng_v8_b1_off": ["engine_real/v8_b1_off.wav", true],
	&"eng_v8_b2_on": ["engine_real/v8_b2_on.wav", true],
	&"eng_v8_b2_off": ["engine_real/v8_b2_off.wav", true],
	&"eng_v8_b3_on": ["engine_real/v8_b3_on.wav", true],
	&"eng_v8_b3_off": ["engine_real/v8_b3_off.wav", true],
	&"eng_v8_b4_on": ["engine_real/v8_b4_on.wav", true],
	&"eng_v8_b4_off": ["engine_real/v8_b4_off.wav", true],
	&"eng_v8_b5_on": ["engine_real/v8_b5_on.wav", true],
	&"eng_v8_b5_off": ["engine_real/v8_b5_off.wav", true],
	&"eng_v8_b6_on": ["engine_real/v8_b6_on.wav", true],
	&"eng_v8_b6_off": ["engine_real/v8_b6_off.wav", true],
	&"eng_i4_b1_on": ["engine_real/i4_b1_on.wav", true],
	&"eng_i4_b1_off": ["engine_real/i4_b1_off.wav", true],
	&"eng_i4_b2_on": ["engine_real/i4_b2_on.wav", true],
	&"eng_i4_b2_off": ["engine_real/i4_b2_off.wav", true],
	&"eng_i4_b3_on": ["engine_real/i4_b3_on.wav", true],
	&"eng_i4_b3_off": ["engine_real/i4_b3_off.wav", true],
	&"eng_i4_b4_on": ["engine_real/i4_b4_on.wav", true],
	&"eng_i4_b4_off": ["engine_real/i4_b4_off.wav", true],
	&"eng_i4_b5_on": ["engine_real/i4_b5_on.wav", true],
	&"eng_i4_b5_off": ["engine_real/i4_b5_off.wav", true],
	&"eng_i4_b6_on": ["engine_real/i4_b6_on.wav", true],
	&"eng_i4_b6_off": ["engine_real/i4_b6_off.wav", true],
	&"eng_v6_b1_on": ["engine_real/v6_b1_on.wav", true],
	&"eng_v6_b1_off": ["engine_real/v6_b1_off.wav", true],
	&"eng_v6_b2_on": ["engine_real/v6_b2_on.wav", true],
	&"eng_v6_b2_off": ["engine_real/v6_b2_off.wav", true],
	&"eng_v6_b3_on": ["engine_real/v6_b3_on.wav", true],
	&"eng_v6_b3_off": ["engine_real/v6_b3_off.wav", true],
	&"eng_v6_b4_on": ["engine_real/v6_b4_on.wav", true],
	&"eng_v6_b4_off": ["engine_real/v6_b4_off.wav", true],
	&"eng_v6_b5_on": ["engine_real/v6_b5_on.wav", true],
	&"eng_v6_b5_off": ["engine_real/v6_b5_off.wav", true],
	&"eng_v6_b6_on": ["engine_real/v6_b6_on.wav", true],
	&"eng_v6_b6_off": ["engine_real/v6_b6_off.wav", true],
}

static var _cache: Dictionary = {}


static func has_id(id: StringName) -> bool:
	return FILES.has(id)


static func is_loop(id: StringName) -> bool:
	return FILES.has(id) and (FILES[id] as Array)[1]


## Returns the (cached) stream or null with a warning when the id or file is missing.
static func get_stream(id: StringName) -> AudioStream:
	if _cache.has(id):
		return _cache[id]
	if not FILES.has(id):
		push_warning("AudioLib: unknown sound id '%s'" % id)
		return null
	var entry: Array = FILES[id]
	var path: String = entry[0] as String
	if REAL_OVERRIDES.has(id) and ResourceLoader.exists(DIR + (REAL_OVERRIDES[id][0] as String)):
		path = REAL_OVERRIDES[id][0]  # real-recording prototype; a missing file keeps the synthesised loop
	var s := load(DIR + path) as AudioStream
	if s == null:
		push_warning("AudioLib: cannot load %s" % entry[0])
		return null
	var ogg := s as AudioStreamOggVorbis
	if ogg != null:
		ogg.loop = entry[1]  # OGG loops come from this flag (the .import loop param is not relied on)
	var wav := s as AudioStreamWAV
	if wav != null:
		if entry[1]:
			# The importer already reads the smpl chunk; this only repairs a lost flag.
			# (data may be QOA/ADPCM compressed, so derive the end from the length, not the byte count.)
			if wav.loop_mode == AudioStreamWAV.LOOP_DISABLED:
				wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
				wav.loop_begin = 0
				wav.loop_end = int(wav.get_length() * wav.mix_rate) - 1
		else:
			wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	_cache[id] = s
	return s


## Create Music/SFX/UI buses when the project's bus layout did not load (idempotent).
static func ensure_buses() -> void:
	for b: StringName in [BUS_MUSIC, BUS_SFX, BUS_UI]:
		if AudioServer.get_bus_index(b) == -1:
			AudioServer.add_bus()
			var i: int = AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, b)
			AudioServer.set_bus_send(i, BUS_MASTER)


## Environment presets for the reverb on the SFX and Engine buses: [room_size, damping, wet SFX, wet Engine, predelay ms].
## "street" is the Bosphorus waterfront street between buildings: a short, dull room with one early slap.
const ENVIRONMENTS: Dictionary = {
	&"street": [0.42, 0.62, 0.15, 0.10, 38.0],
	&"tunnel": [0.80, 0.35, 0.32, 0.24, 20.0],
	&"open": [0.20, 0.80, 0.04, 0.03, 60.0],
	&"off": [0.0, 0.0, 0.0, 0.0, 0.0],
}
const ENV_EFFECT_NAME := "Environment"

static var environment_name: StringName = &""


## Puts one AudioEffectReverb on the SFX and Engine buses (created when missing) and sets it for `preset`. Idempotent;
## "off" disables the effects. Each reverb costs one Freeverb per bus: measured in evidence/audio/wave4/.
static func set_environment(preset: StringName = &"street") -> void:
	if not ENVIRONMENTS.has(preset):
		push_warning("AudioLib: unknown environment '%s'" % preset)
		return
	ensure_buses()
	if AudioServer.get_bus_index(&"Engine") == -1:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, &"Engine")
	var cfg: Array = ENVIRONMENTS[preset]
	var wets: Array[float] = [cfg[2], cfg[3]]
	var names: Array[StringName] = [BUS_SFX, &"Engine"]
	for k: int in 2:
		var bus: int = AudioServer.get_bus_index(names[k])
		var fx: int = -1
		for e: int in AudioServer.get_bus_effect_count(bus):
			if AudioServer.get_bus_effect(bus, e).resource_name == ENV_EFFECT_NAME:
				fx = e
		if fx == -1:
			var r := AudioEffectReverb.new()
			r.resource_name = ENV_EFFECT_NAME
			r.dry = 1.0
			r.spread = 1.0
			r.hipass = 0.12
			AudioServer.add_bus_effect(bus, r)
			fx = AudioServer.get_bus_effect_count(bus) - 1
		var rv := AudioServer.get_bus_effect(bus, fx) as AudioEffectReverb
		rv.room_size = cfg[0]
		rv.damping = cfg[1]
		rv.wet = wets[k]
		rv.predelay_msec = cfg[4]
		rv.predelay_feedback = 0.25
		AudioServer.set_bus_effect_enabled(bus, fx, preset != &"off")
	environment_name = preset


static func set_bus_linear(bus: StringName, linear: float) -> void:
	var i: int = AudioServer.get_bus_index(bus)
	if i == -1:
		return
	var l: float = clampf(linear, 0.0, 1.0)
	AudioServer.set_bus_mute(i, l <= 0.0001)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(l, 0.0001)))


static func get_bus_linear(bus: StringName) -> float:
	var i: int = AudioServer.get_bus_index(bus)
	if i == -1:
		return 1.0
	return 0.0 if AudioServer.is_bus_mute(i) else db_to_linear(AudioServer.get_bus_volume_db(i))
