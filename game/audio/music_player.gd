class_name MusicPlayer
extends Node
## Menu / race music with crossfade and a ducking hook. Works as an autoload
## (MusicPlayer="*res://audio/music_player.gd" is NOT needed: MusicPlayer.get_instance() creates it).
## Usage: MusicPlayer.get_instance().play_race(); .duck(-9.0, 0.15) on a stinger; .unduck(0.6).
## Race and pursuit play a rotation: each track plays once through, then the next one (never the same twice in a row).

const TRACK_MENU := &"music_race_moon"  ## 2026-12-14: it was music_menu_loop, 93 % of it under 200 Hz: a hum on a phone speaker. 7 dB more above 250 Hz
const TRACK_RACE := &"music_race_loop"  ## the old 60 s race loop; no longer played, kept so release() still drops it
const RACE_TRACKS := [&"music_race_town", &"music_race_field", &"music_race_next"]
const PURSUIT_TRACK := &"music_pursuit_battle"

static var _inst: MusicPlayer

## Level of the music relative to the SFX bus (the Music bus carries the user's volume setting).
@export var track_volume_db: float = -3.0
## Race and pursuit tracks sit this much lower than the menu track: under the engine instead of level with it
## (measured: docs/design/AUDIO_MEASURED.md). 2026-12-14: -7.5 (and TRACK_TRIM_DB) and no standing bed, it was -6 and a -5 dB bed for the
## whole race, which left the music 8 dB under the engine: hardly there on a phone speaker. Target 4 to 6 dB under it.
## Later the same day -7.5 to -4: on a phone speaker (nothing under 250 Hz) it still sat 10 to 12 dB under the engine.
const RACE_TRIM_DB: float = -6.0  ## 2026-12-15: -4.0 left the music at -1.2..-2.0 dB against the engine (guard: at most -3), the lowest the range test allows
## The louder tracks come down to the quietest one (music_race_next), so every race has its music at the same level.
const TRACK_TRIM_DB: Dictionary = {&"music_race_town": -1.1, &"music_race_field": -1.1, &"music_pursuit_battle": -1.5}
## Moments (2026-12-14): the music steps back for a hit or the nitro ignition and returns within half a second, through a
## scripted gain on the Music bus (AudioEffectAmplify "MusicBed" in default_bus_layout.tres). It replaced the standing
## race bed, and before that a sidechain compressor that pumped the music with every engine swell.
const DIP_ATTACK_DB_PER_S: float = 80.0
const DIP_RELEASE_DB_PER_S: float = 12.0
## Menu and garage (2026-12-15): 44 to 75 % of their energy sat under 200 Hz, which a phone speaker does not play, so the owner heard a
## quiet hum. While the menu track plays a 140 Hz low cut sits on the Music bus and the track is MENU_BOOST_DB louder. Arithmetic:
## the cut takes out the part of the bass the phone dropped anyway; +2 dB on what is left moves the 200 to 2000 Hz body up by 2 dB.
## Not measured: the race-against-menu gap was 2.7 LU of the 4 LU the guard allows.
const MENU_CUT_HZ: float = 140.0
const MENU_BOOST_DB: float = 2.0

var _players: Array[AudioStreamPlayer] = []
var _levels: Array[float] = [0.0, 0.0]
var _targets: Array[float] = [0.0, 0.0]
var _rates: Array[float] = [1.0, 1.0]
var _ids: Array[StringName] = [&"", &""]
var _rotation: Array = []  ## track ids the finished signal rotates through; empty for a single track
var _active: int = 0
var _duck_db: float = 0.0
var _duck_target_db: float = 0.0
var _duck_speed: float = 60.0
var _bed_fx: AudioEffectAmplify  ## the MusicBed effect on the Music bus; null when the bus has none
var _bed_db: float = 0.0
var _dip_target_db: float = 0.0
var _dip_hold: float = 0.0
var _menu_cut: AudioEffectHighPassFilter  ## low cut on the Music bus while the menu track plays
var _prepared: StringName = &""  ## race track picked and loaded by prepare_race(), played by the next play_race()


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # keeps playing and fading in the pause menu
	name = "MusicPlayer"
	for i: int in 2:
		var p := AudioStreamPlayer.new()
		p.bus = AudioLib.BUS_MUSIC
		p.volume_db = -80.0
		add_child(p)
		p.finished.connect(_on_track_finished.bind(p))
		_players.append(p)


func _ready() -> void:
	AudioLib.ensure_buses()
	_bed_fx = _find_bed()
	var music_bus: int = AudioServer.get_bus_index(AudioLib.BUS_MUSIC)
	_menu_cut = AudioEffectHighPassFilter.new()
	_menu_cut.cutoff_hz = MENU_CUT_HZ
	AudioServer.add_bus_effect(music_bus, _menu_cut)
	AudioServer.set_bus_effect_enabled(music_bus, AudioServer.get_bus_effect_count(music_bus) - 1, false)
	for i: int in 2:
		_start(i)
	get_tree().auto_accept_quit = false  # the window X quits through _notification below, after release()


## Phone call, Control Centre, app switch (mobile): Master goes silent until the app is back in front, so no
## sound plays over the call and nothing blasts on return. Desktop focus loss is left alone (the capture harness
## runs off-screen without focus). Silent switch: the iOS session category stays at Godot's default Ambient,
## which obeys the switch and lets the player's own music play alongside.
var mute_on_interrupt: bool = OS.has_feature("mobile")


## Window close (X, Alt+F4) quits like the Quit button: music is released first, so no stream leaks at exit.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_quit_after_release()
	elif mute_on_interrupt and (what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT):
		AudioServer.set_bus_mute(0, true)
	elif mute_on_interrupt and (what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN):
		AudioServer.set_bus_mute(0, false)


## quit_on_close = false lets a test run the release without ending the process.
var quit_on_close: bool = true


func _quit_after_release() -> void:
	await release()
	if quit_on_close:
		get_tree().quit()


## Stops and drops both streams before quitting. A playback still running when the tree is freed stays in the
## AudioServer and shows up as a leaked AudioStreamWAV at exit; it needs a couple of frames to be released.
func release() -> void:
	if is_instance_valid(UiSounds._inst):
		for sound: AudioStreamPlayer in UiSounds._inst._pool:
			sound.stop()
			sound.stream = null
	stop(0.0)
	for p: AudioStreamPlayer in _players:
		p.stop()
		p.stream = null
	for i: int in 2:
		_levels[i] = 0.0
		_ids[i] = &""
	AudioLib._cache.erase(TRACK_MENU)
	AudioLib._cache.erase(TRACK_RACE)
	for id: StringName in RACE_TRACKS + [PURSUIT_TRACK]:
		AudioLib._cache.erase(id)
	await get_tree().process_frame
	await get_tree().process_frame


## Test and capture runners quit directly, bypassing the window close notification.
static func release_if_active() -> void:
	if is_instance_valid(_inst) and _inst.is_inside_tree():
		await _inst.release()
	# Fixed-fps test frames can finish before the audio thread mixes a single buffer.
	var tree := Engine.get_main_loop() as SceneTree
	var deadline := Time.get_ticks_msec() + 150
	while Time.get_ticks_msec() < deadline:
		OS.delay_msec(2)
		await tree.process_frame


static func get_instance() -> MusicPlayer:
	if is_instance_valid(_inst):
		return _inst
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	_inst = MusicPlayer.new()
	tree.root.add_child.call_deferred(_inst)
	return _inst


func play_menu(fade: float = 1.5) -> void:
	_set_rotation([TRACK_MENU], fade)  # not a looped file: the rotation starts it again when it ends


## Picks the next race track and loads its stream now (behind the loading card), so play_race() at GO does not read a
## 1-2 MB file on the main thread in the first racing frame (docs/release/STARTUP_HITCH_AUDIT_2026-12-08.md, 2b).
func prepare_race() -> StringName:
	# _set_rotation keeps the current race song across retries. Do not cache an unused second song.
	if RACE_TRACKS.has(current_track()):
		_prepared = &""
		return current_track()
	_prepared = _pick(RACE_TRACKS, _ids[_active])
	AudioLib.get_stream(_prepared)
	return _prepared


## A race track from RACE_TRACKS (keeps the current one when it already is a race track).
func play_race(fade: float = 1.0) -> void:
	_set_rotation(RACE_TRACKS, fade)


## The pursuit track; it restarts itself when it ends.
func play_pursuit(fade: float = 0.8) -> void:
	_set_rotation([PURSUIT_TRACK], fade)


func _find_bed() -> AudioEffectAmplify:
	var bus: int = AudioServer.get_bus_index(AudioLib.BUS_MUSIC)
	for k: int in AudioServer.get_bus_effect_count(bus):
		var fx: AudioEffect = AudioServer.get_bus_effect(bus, k)
		if fx is AudioEffectAmplify:
			return fx
	return null


func _set_rotation(pool: Array, fade: float) -> void:
	_rotation = pool
	if pool.has(current_track()):
		return
	var id: StringName = _prepared if pool.has(_prepared) else _pick(pool, _ids[_active])
	_prepared = &""
	_crossfade(id, fade)


## Crossfade to `id`. No-op when it already plays. fade <= 0 switches instantly. Leaves any rotation.
func play_track(id: StringName, fade: float = 1.5, restart: bool = false) -> void:
	_rotation = []
	if id == _ids[_active] and _targets[_active] > 0.0 and not restart:
		return
	_crossfade(id, fade)


func _pick(pool: Array, avoid: StringName) -> StringName:
	var choices: Array = pool.filter(func(id: Variant) -> bool: return id != avoid)
	if choices.is_empty():
		choices = pool
	return choices.pick_random()


## A rotation track ended on the audible player: start the next one. Stopped or fading-out players do nothing.
func _on_track_finished(p: AudioStreamPlayer) -> void:
	if _rotation.is_empty() or p != _players[_active] or _targets[_active] <= 0.0:
		return
	_crossfade(_pick(_rotation, _ids[_active]), 1.0)


func _crossfade(id: StringName, fade: float) -> void:
	var old: int = _active
	var nw: int = 1 - _active
	_targets[old] = 0.0
	_rates[old] = 1.0 / maxf(fade, 0.001)
	_players[nw].stop()
	_players[nw].stream = AudioLib.get_stream(id)
	_ids[nw] = id
	_targets[nw] = 1.0
	_rates[nw] = 1.0 / maxf(fade, 0.001)
	_levels[nw] = 0.0
	_active = nw
	if fade <= 0.0:
		_levels[old] = 0.0
		_levels[nw] = 1.0
	_start(nw)
	_apply()


func stop(fade: float = 1.0) -> void:
	for i: int in 2:
		_targets[i] = 0.0
		_rates[i] = 1.0 / maxf(fade, 0.001)


## Lower the music by `db` (negative) over `time` seconds, e.g. under a finish sting or a pause menu.
func duck(db: float = -10.0, time: float = 0.15) -> void:
	_duck_target_db = minf(db, 0.0)
	_duck_speed = absf(_duck_target_db - _duck_db) / maxf(time, 0.001)


func unduck(time: float = 0.6) -> void:
	duck(0.0, time)


## Short step back under one event: down fast, held for `hold` seconds, back in about half a second. No player, no effect.
static func dip(db: float, hold: float) -> void:
	if is_instance_valid(_inst):
		_inst._dip_target_db = minf(db, 0.0)
		_inst._dip_hold = maxf(_inst._dip_hold, hold)


func current_track() -> StringName:
	return _ids[_active] if _targets[_active] > 0.0 else &""


func current_player() -> AudioStreamPlayer:
	return _players[_active]


func duck_db() -> float:
	return _duck_db


func _start(i: int) -> void:
	var p: AudioStreamPlayer = _players[i]
	if is_inside_tree() and p.stream != null and not p.playing:
		p.play()


func _process(delta: float) -> void:
	_duck_db = move_toward(_duck_db, _duck_target_db, _duck_speed * delta)
	if _dip_hold > 0.0:
		_dip_hold -= delta
		_bed_db = move_toward(_bed_db, _dip_target_db, DIP_ATTACK_DB_PER_S * delta)
	else:
		_bed_db = move_toward(_bed_db, 0.0, DIP_RELEASE_DB_PER_S * delta)
	if _bed_fx != null:
		_bed_fx.volume_db = _bed_db
	for i: int in 2:
		_levels[i] = move_toward(_levels[i], _targets[i], _rates[i] * delta)
	_apply()


func _apply() -> void:
	var menu_now: bool = _targets[_active] > 0.0 and _ids[_active] == TRACK_MENU
	var music_bus: int = AudioServer.get_bus_index(AudioLib.BUS_MUSIC)
	for k: int in (AudioServer.get_bus_effect_count(music_bus) if _menu_cut != null and music_bus >= 0 else 0):
		if AudioServer.get_bus_effect(music_bus, k) == _menu_cut and AudioServer.is_bus_effect_enabled(music_bus, k) != menu_now:
			AudioServer.set_bus_effect_enabled(music_bus, k, menu_now)
	for i: int in 2:
		var p: AudioStreamPlayer = _players[i]
		p.volume_db = linear_to_db(maxf(_levels[i], 0.0001)) + track_volume_db + _duck_db + (MENU_BOOST_DB if _ids[i] == TRACK_MENU else RACE_TRIM_DB + float(TRACK_TRIM_DB.get(_ids[i], 0.0)))
		if _levels[i] <= 0.0 and _targets[i] <= 0.0 and p.playing:
			p.stop()
