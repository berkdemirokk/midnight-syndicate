class_name WorldAudio
extends Node3D
## The sound of the city around the race (2026-12-15; before it only the player's engine and the music played):
## - a district bed on the SFX bus: water, far traffic and gulls for the Bosphorus roads, a traffic wash and a crowd murmur
##   for the other streets; it sinks a little as the player gets faster (the wind covers it);
## - an engine hum on the civilian cars nearest to the player, a 3D voice each, so a passing car pans from side to side and
##   changes pitch (Doppler); the pitch follows the car's speed;
## - a horn when the player hits a civilian car or shaves past one at speed (one horn per HORN_COOLDOWN_S).
## TrafficSystem adds one of these and hands it its car list; it needs no autoload (the preset id comes in with setup()).
## Voices: 1 bed + up to HUM_VOICES + HORN_VOICES. Balanced ("medium"): 1 + 3 + 2 = 6. Low: 1 + 2 + 1 = 4. High: 1 + 4 + 2 = 7.
## Work per physics frame: a position and a gain for each hum voice (3 on Balanced); the candidate search runs every 0.1 s over
## the traffic cars (10 on Balanced).

const BED_WATER := &"city_bed_water"
const BED_STREET := &"city_bed_street"
const HUM := &"traffic_hum_loop"
const HORN := &"car_horn"
## Levels. The bed loops are RMS 0.12 (-18.4 dBFS): -9 dB puts the bed at -27.4 dBFS, 8 dB under the engine stem of the last mix
## (-19.8) and 7.6 dB under the SFX stem (-19.7); added to that stem it raises it by 0.7 dB of the 3 dB the guard allows.
const BED_DB := -9.0
const BED_SPEED_DROP_DB := 4.0  ## the bed is this much lower at 250 km/h than standing
const BED_FADE_DB_PER_S := 20.0
## The hum loop is RMS 0.15 (-16.5 dBFS): -6 dB is -22.5 dBFS at the car, -3 dB more at 3 m, a pass 6 dB under the engine stem.
const HUM_DB := -6.0
const HUM_UNIT_M := 7.0
const HUM_NEAR_M := 28.0  ## full level inside this distance from the player
const HUM_FAR_M := 40.0  ## silent beyond; a car is given a voice inside HUM_FAR_M
const HUM_FADE_PER_S := 6.0  ## linear gain per second
const HUM_PITCH_LOW := 0.85  ## at a standstill
const HUM_PITCH_HIGH := 1.45  ## at HUM_PITCH_SPEED_MS
const HUM_PITCH_SPEED_MS := 18.0
const HORN_DB := -8.0  ## the horn is RMS 0.375 (-8.5 dBFS): -16.5 dBFS at the car
const HORN_COOLDOWN_S := 2.5
const HORN_NEAR_M := 3.8  ## a car this close to the player, centre to centre, with the player at HORN_MIN_KMH or more
const HORN_MIN_KMH := 100.0
const HORN_RANGE_M := 45.0  ## a hit this far from the player or more makes no horn
const ASSIGN_EVERY_S := 0.1
const TUNNEL_BED_DROP_DB := 5.0
const HUM_VOICES_LOW := 2
const HUM_VOICES_MEDIUM := 3
const HUM_VOICES_HIGH := 4
const HORN_VOICES := 2

var _cars: Array = []  ## TrafficSystem.cars (shared array); read through Node3D, no TrafficCar type needed here
var _player: Node3D
var _bed: AudioStreamPlayer
var _quay: AudioStreamPlayer
var _district: Node3D
var _bed_db: float = -60.0
var _hum: Array[AudioStreamPlayer3D] = []
var _hum_car: Array[Node3D] = []  ## the car each hum voice follows, null while free or fading out
var _hum_gain := PackedFloat32Array()
var _horns: Array[AudioStreamPlayer3D] = []
var _horn_next: int = 0
var _horn_cool: float = 0.0
var _assign_t: float = 0.0
var _roof_last: bool = false
var _under_roof: bool = false
var _rng := RandomNumberGenerator.new()


## The bed that belongs to a place. hint is the scene paths and names around the track; the Bosphorus roads ("bogaz": Ortakoy
## and its neighbours) get the water bed, everything else the street bed.
static func bed_for_hint(hint: String) -> StringName:
	return BED_WATER if hint.to_lower().contains("bogaz") else BED_STREET


## Scene file paths and node names from n up to the root, joined: where the bed is decided from.
static func hint_for(n: Node) -> String:
	var parts: PackedStringArray = []
	var cur: Node = n
	while cur != null:
		parts.append(String(cur.name))
		if cur.scene_file_path != "":
			parts.append(cur.scene_file_path)
		cur = cur.get_parent()
	return " ".join(parts)


static func galata_water_mix(x: float) -> float:
	# Galata centreline: the quay lies at x=300..312 m, the bank street at x<=230.
	# Track-local position works in either direction and after a recovery.
	return smoothstep(245.0, 300.0, x)


static func hum_voices_for_preset(preset_id: String, water_crossfade: bool = false) -> int:
	# Galata spends the farthest traffic voice on its second ambience loop.
	var reserved := int(water_crossfade)
	match preset_id:
		"low":
			return HUM_VOICES_LOW - reserved
		"high":
			return HUM_VOICES_HIGH - reserved
	return HUM_VOICES_MEDIUM - reserved


## Pitch of a civilian hum at a speed in m/s.
static func hum_pitch(speed_ms: float) -> float:
	return lerpf(HUM_PITCH_LOW, HUM_PITCH_HIGH, clampf(absf(speed_ms) / HUM_PITCH_SPEED_MS, 0.0, 1.0))


## Linear level of a hum by the distance from the player: 1 inside HUM_NEAR_M, 0 from HUM_FAR_M.
static func hum_distance_gain(d: float) -> float:
	return 1.0 - smoothstep(HUM_NEAR_M, HUM_FAR_M, d)


func setup(cars_in: Array, player_in: Node3D, hint: String, preset_id: String, district: Node3D = null) -> void:
	_district = district
	_cars = cars_in
	_player = player_in
	_rng.seed = 5
	AudioLib.ensure_buses()
	_bed = _start_bed(bed_for_hint(hint))
	if _bed != null and hint.to_lower().contains("istanbul_galata"):
		_quay = _start_bed(BED_WATER)
	var hum_stream := AudioLib.get_stream(HUM)
	var horn_stream := AudioLib.get_stream(HORN)
	for i: int in (hum_voices_for_preset(preset_id, _quay != null) if hum_stream != null else 0):
		var p := _voice(hum_stream, HUM_UNIT_M, HUM_FAR_M + 8.0)
		p.volume_db = -80.0
		_hum.append(p)
		_hum_car.append(null)
		_hum_gain.append(0.0)
	for i: int in (1 if preset_id == "low" else HORN_VOICES) if horn_stream != null else 0:
		var h := _voice(horn_stream, 10.0, 70.0)
		h.attenuation_filter_db = 0.0  # a horn keeps its top
		_horns.append(h)


func _start_bed(id: StringName) -> AudioStreamPlayer:
	var stream := AudioLib.get_stream(id)
	if stream == null:
		return null
	var bed := AudioStreamPlayer.new()
	bed.bus = AudioLib.BUS_SFX
	bed.stream = stream
	bed.volume_db = _bed_db
	add_child(bed)
	bed.play()
	return bed


func _voice(stream: AudioStream, unit_m: float, max_m: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.bus = AudioLib.BUS_SFX
	p.max_polyphony = 1
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	p.unit_size = unit_m
	p.max_distance = max_m
	p.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_PHYSICS_STEP
	add_child(p)
	return p


## A civilian car hit something (TrafficSystem calls this): it honks when the player is near enough to hear it.
func horn_for(car: Node3D) -> void:
	if car == null or _player == null or _horns.is_empty() or _horn_cool > 0.0:
		return
	if car.global_position.distance_to(_player.global_position) > HORN_RANGE_M:
		return
	_horn_cool = HORN_COOLDOWN_S
	var h: AudioStreamPlayer3D = _horns[_horn_next]
	_horn_next = (_horn_next + 1) % _horns.size()
	h.global_position = car.global_position
	h.volume_db = HORN_DB
	h.pitch_scale = _rng.randf_range(0.92, 1.08)
	h.play()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_player):
		return
	var sv: Variant = _player.get("speed_kmh")  # a test stand-in without the property reads as standing still
	var speed_kmh: float = float(sv) if sv is float else 0.0
	if _bed != null:
		var want: float = BED_DB - BED_SPEED_DROP_DB * clampf(speed_kmh / 250.0, 0.0, 1.0)
		if _under_roof:
			want -= TUNNEL_BED_DROP_DB
		_bed_db = move_toward(_bed_db, want, BED_FADE_DB_PER_S * delta)
		if _quay != null:
			var pos := _player.global_position
			var mix := galata_water_mix(_district.to_local(pos).x if is_instance_valid(_district) else pos.x)
			var gain := db_to_linear(_bed_db)
			_bed.volume_linear = gain * sqrt(1.0 - mix)
			_quay.volume_linear = gain * sqrt(mix)
		else:
			_bed.volume_db = _bed_db
	_horn_cool = maxf(0.0, _horn_cool - delta)
	_assign_t -= delta
	if _assign_t <= 0.0:
		_assign_t = ASSIGN_EVERY_S
		_update_roof()
		_assign()
	var pp: Vector3 = _player.global_position
	for i: int in _hum.size():
		var c: Node3D = _hum_car[i]
		var p: AudioStreamPlayer3D = _hum[i]
		var target: float = 0.0
		if c != null and is_instance_valid(c):
			p.global_position = c.global_position
			var d: float = c.global_position.distance_to(pp)
			target = hum_distance_gain(d)
			p.pitch_scale = hum_pitch(float(c.get("speed")))
			if d < HORN_NEAR_M and speed_kmh >= HORN_MIN_KMH:
				horn_for(c)  # shaved past at speed: the civilian leans on the horn
		else:
			_hum_car[i] = null
		_hum_gain[i] = move_toward(_hum_gain[i], target, HUM_FADE_PER_S * delta)
		if _hum_gain[i] < 0.002 and _hum_car[i] == null:
			if p.playing:
				p.stop()
			continue
		p.volume_db = HUM_DB + linear_to_db(maxf(_hum_gain[i], 0.0001))
		if not p.playing:
			p.play(_rng.randf() * 0.9)


## Use the traffic cadence in any weather. Two agreeing samples ignore signs and bridge seams.
func _update_roof() -> void:
	if not is_instance_valid(_district) or not _player.is_inside_tree():
		return
	var pos := _player.global_position
	var ray := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 1.5, pos + Vector3.UP * 14.0, 1)
	ray.hit_back_faces = true
	var covered := not _player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
	if covered == _roof_last and covered != _under_roof:
		_under_roof = covered
		if AudioLib.environment_name == &"street" or AudioLib.environment_name == &"tunnel":
			AudioLib.set_environment(&"tunnel" if covered else &"street")
	_roof_last = covered


func _exit_tree() -> void:
	if _under_roof and AudioLib.environment_name == &"tunnel":
		AudioLib.set_environment(&"street")
	_under_roof = false
	_roof_last = false


## Gives the hum voices to the nearest civilian cars inside HUM_FAR_M; a voice whose car has left fades out before it is reused.
func _assign() -> void:
	if _hum.is_empty():
		return
	var pp: Vector3 = _player.global_position
	var cand: Array = []
	for o: Variant in _cars:
		var c := o as Node3D
		if c != null and c.visible and bool(c.get("placed")):
			var d: float = c.global_position.distance_to(pp)
			if d < HUM_FAR_M:
				cand.append([d, c])
	cand.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var want: Array[Node3D] = []
	for k: int in mini(cand.size(), _hum.size()):
		want.append(cand[k][1] as Node3D)
	for i: int in _hum.size():
		if _hum_car[i] != null and not want.has(_hum_car[i]):
			_hum_car[i] = null  # fades out, then the voice stops
	for c: Node3D in want:
		if _hum_car.has(c):
			continue
		for i: int in _hum.size():
			if _hum_car[i] == null and _hum_gain[i] < 0.02:
				_hum_car[i] = c
				_hum[i].global_position = c.global_position
				_hum_gain[i] = 0.0
				break
