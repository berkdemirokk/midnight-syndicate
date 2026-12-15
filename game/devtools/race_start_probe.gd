extends Node
## Deterministic headless measurement of the first seconds of a race: the real RaceScene on a track, an autopilot
## player and rivals, sampled every 0.5 s after GO. Writes the field (place, speed, gaps, overtakes) as JSON.
##   godot --headless --fixed-fps 60 --path game res://devtools/race_start_boot.tscn -- --out=evidence/race_start/before.json
## Options: --track=bogaz|galata|maslak|city|yildirim|dolapdere|taksim|nisantasi  --seconds=20  --opponents=5  --tod=night  --skill=0.97  --label=text
##   --legacy  the autopilot as it was before: keeps its grid lane 150 m, does not pass cars held to a pace
##   --nopack  rivals without the early-race pack effect (the behaviour before this change)
##   --nolaunch  chase camera without the GO push (the behaviour before this change)
##   --lastslot  the player on the last grid slot (default: mid-grid)
##   --oldpack   the pack effect of 2da1e91b (10 % / 50 % throttle / 4 %, 15-30 s) without launch variance; with --lastslot it is that build
## Same seed, same numbers: no GPU, no window, no audio.

const RACE: String = "res://race/race_scene.tscn"
const CAR_SCENE: String = "res://vehicles/noctra_sable/noctra_sable.tscn"
const CAR_SPEC: String = "res://vehicles/specs/noctra_sable.tres"
const TRACKS: Dictionary = {
	"bogaz": "res://world/istanbul_bogaz/istanbul_bogaz.tscn",
	"galata": "res://world/istanbul_galata/istanbul_galata.tscn",
	"maslak": "res://world/istanbul_maslak/istanbul_maslak.tscn",
	"city": "res://world/city_01/city_01.tscn",
	"yildirim": "res://world/istanbul_yildirim/istanbul_yildirim.tscn",
	"dolapdere": "res://world/istanbul_dolapdere/istanbul_dolapdere.tscn",
	"taksim": "res://world/istanbul_taksim/istanbul_taksim.tscn",
	"nisantasi": "res://world/istanbul_nisantasi/istanbul_nisantasi.tscn",
}
const SAMPLE_S: float = 0.5
const GUARD_FRAMES: int = 3600
const TICK_S: float = 1.0 / 60.0
const CAM_EVERY: int = 6  ## physics ticks between camera samples (0.1 s)
const CAM_SECONDS: float = 3.0
const MIN_GAP_SPEED_MS: float = 8.0  ## gaps in seconds are read against at least this speed
const FIGHT_FROM_S: float = 6.0  ## fight measure: windows count from this race time
const FIGHT_M: float = 15.0  ## a rival this close (m) or within FIGHT_S is "in a fight"
const FIGHT_S: float = 1.0
const FIGHT_MIN_S: float = 5.0  ## a fight is this long at least
const PLACE_CHANGE_FROM_S: float = 12.0

var _scene: RaceScene
var _player_place_changes: Array = []
var _field_swaps: int = 0
var _last_places: Dictionary = {}
var _results: Array = []  ## --full: race_finished results
var _contacts: Array = []  ## merged hit events: {t, car, other (car name or "wall"), peak_impulse, ticks}
var _open_contact: Dictionary = {}  ## "car|other" -> index in _contacts of the event still running
const CONTACT_MERGE_S: float = 0.25  ## hit signals of one pair closer than this are one contact
const TOUCH_HALF_W_M: float = 2.2  ## another car's centre inside this half width and half length of a car = bodies touching
const TOUCH_HALF_L_M: float = 4.6
var _names: Dictionary = {}  ## car -> standings name
var _touch_open: Dictionary = {}  ## sorted pair key -> index in _touches of the running touch
var _touches: Array = []  ## {pair, t, last_t, ticks, min_speed_rel_kmh}
const CONTACT_CAR_RANGE_M: float = 3.4  ## another car this close to the hit point counts as the other party
const EDGE_RIDE_M: float = 1.2  ## car centre this close to the road edge (about 0.2 m of body to the wall) counts as wall riding
const EDGE_RIDE_MIN_KMH: float = 30.0
var _edge_s: Dictionary = {}  ## car -> seconds ridden along the road edge
var _peak_kmh: Dictionary = {}  ## car -> highest speed of the race (catch-up check: against the spec top speed)
var _peak_band: Dictionary = {}  ## car -> highest rubber-band factor its driver applied
var _peak_factor: Dictionary = {}  ## car -> highest skill x rubber band x pack factor of its driver (1.0 = the planned line speed; rivals must not exceed it, except the chase_speed of a leading player)
var _edge_log: Array = []  ## --edgelog: per-car lane state every EDGE_LOG_S while a car rides the edge or hits a wall
var _edge_log_on: bool = false
var _edge_log_next: Dictionary = {}  ## car -> race time of its next log line
const EDGE_LOG_S: float = 0.25


func _ready() -> void:
	MusicPlayer.get_instance()
	UiSounds.get_instance()
	_run.call_deferred()


func _run() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var track_key: String = "bogaz"
	var seconds: float = 20.0
	var opponents: int = 5
	var tod: String = "night"
	var skill: float = 0.97
	var label: String = ""
	var legacy: bool = false
	var nopack: bool = false
	var nolaunch: bool = false
	var last_slot: bool = false
	var old_pack: bool = false
	var out_path: String = "evidence/race_start/probe.json"
	var event_id: String = ""  # --event=<id>: the event's own config (rivals, skills, rubber band, laps, traffic), probe car and autopilot
	var full: bool = false  # --full: run until the race is finished (cap: laps x 200 s), --seconds is ignored
	var pai_spec: String = ""  # --pai=name=value,...: AIDriver exports of the player's autopilot only (player profiles)
	var p_mistake: float = -1.0  # --pmistake=0..1: the player's lapse rate (late brake point and steer wobble, AIDriver._tick_lapse)
	var ai_rivals_only: bool = false  # --ai-rivals: --ai= leaves the player's autopilot alone
	var ai_spec: String = ""  # --ai=name=value,...: AIDriver exports set on every driver, the player's autopilot included (A/B of a tunable)
	var reel: bool = false  # --reel: the gameplay_reel race (one model for the field, civilian traffic on) instead of the mixed, empty-street field
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--track="):
			track_key = a.trim_prefix("--track=")
		elif a.begins_with("--seconds="):
			seconds = a.trim_prefix("--seconds=").to_float()
		elif a.begins_with("--opponents="):
			opponents = a.trim_prefix("--opponents=").to_int()
		elif a.begins_with("--tod="):
			tod = a.trim_prefix("--tod=")
		elif a.begins_with("--skill="):
			skill = a.trim_prefix("--skill=").to_float()
		elif a.begins_with("--label="):
			label = a.trim_prefix("--label=")
		elif a == "--legacy":
			legacy = true
		elif a == "--nopack":
			nopack = true
		elif a == "--nolaunch":
			nolaunch = true
		elif a == "--lastslot":
			last_slot = true
		elif a == "--oldpack":
			old_pack = true
		elif a == "--edgelog":
			_edge_log_on = true
		elif a.begins_with("--event="):
			event_id = a.trim_prefix("--event=")
		elif a == "--full":
			full = true
		elif a.begins_with("--pai="):
			pai_spec = a.trim_prefix("--pai=")
		elif a.begins_with("--pmistake="):
			p_mistake = a.trim_prefix("--pmistake=").to_float()
		elif a == "--ai-rivals":
			ai_rivals_only = true
		elif a == "--reel":
			reel = true
		elif a.begins_with("--ai="):
			ai_spec = a.trim_prefix("--ai=")

		elif a.begins_with("--out="):
			out_path = a.trim_prefix("--out=")
	var cfg := RaceConfig.new()
	if event_id != "":
		cfg = EventCatalog.config_for(event_id)
		if cfg == null:
			push_error("race_start_probe: no event %s" % event_id)
			get_tree().quit(1)
			return
		track_key = event_id
		tod = cfg.time_of_day
		opponents = cfg.opponent_count
	else:
		if not TRACKS.has(track_key):  # a script error here left Godot running until the wrapper's timeout, with no JSON
			push_error("race_start_probe: no track %s (known: %s)" % [track_key, ", ".join(TRACKS.keys())])
			get_tree().quit(1)
			return
		cfg.laps = 2
		cfg.opponent_count = opponents
		cfg.track_scene = TRACKS[track_key]
		cfg.time_of_day = tod
		cfg.rival_mix = not reel
		cfg.traffic_enabled = reel
	cfg.use_garage_paint = false
	cfg.autopilot = true
	cfg.autopilot_skill = skill
	cfg.car_scene = CAR_SCENE  # the starter car, whatever the local save holds
	cfg.car_spec_path = CAR_SPEC
	if last_slot:
		cfg.player_grid_slot = -1
	_scene = (load(RACE) as PackedScene).instantiate() as RaceScene
	_scene.config = cfg
	get_tree().root.add_child(_scene)
	var waited: int = 0
	while waited < GUARD_FRAMES and (_scene.race == null or _scene.race.state != RaceManager.State.RACING):
		await get_tree().physics_frame
		waited += 1
	if _scene.race == null or _scene.race.state != RaceManager.State.RACING:
		push_error("race_start_probe: the race never started")
		get_tree().quit(1)
		return
	var race: RaceManager = _scene.race
	if legacy and _scene.player_ai != null:
		_scene.player_ai.grid_hold_m = 150.0
		_scene.player_ai.pass_held = false
	if ai_spec != "":
		var drivers: Array = []
		for car: ArcadeCar in _scene.cars:
			if car != _scene.player:
				drivers.append(car.get_node_or_null("AIDriver"))
		if not ai_rivals_only:
			drivers.append(_scene.player_ai)
		for d in drivers:
			if d == null:
				continue
			for kv: String in ai_spec.split(",", false):
				var parts: PackedStringArray = kv.split("=")
				if parts.size() == 2:
					d.set(parts[0], float(parts[1]))
	if _scene.player_ai != null:
		for kv: String in pai_spec.split(",", false):
			var parts: PackedStringArray = kv.split("=")
			if parts.size() == 2:
				_scene.player_ai.set(parts[0], float(parts[1]))
		if p_mistake >= 0.0:
			_scene.player_ai._p_mistake = clampf(p_mistake, 0.0, 1.0)
			_scene.player_ai._lapse_wait = _scene.player_ai.p_lapse_gap_s * (1.0 - 0.5 * _scene.player_ai._p_mistake) * 0.5
	if nolaunch:
		_scene.camera.launch_fov_deg = 0.0
		_scene.camera.launch_kick_back_m = 0.0
		_scene.camera.launch_trauma = 0.0
	if nopack or old_pack:
		for car: ArcadeCar in _scene.cars:
			var d: AIDriver = car.get_node_or_null("AIDriver") as AIDriver
			if d != null and car != _scene.player:
				d.pack_lead_slow = 0.0 if nopack else 0.10
				d.pack_chase_boost = 0.0 if nopack else 0.04
				d.pack_lead_throttle = 0.0 if nopack else 0.5
				if old_pack:  # the pack effect of wave/race-start (2da1e91b)
					d.pack_free_m = 12.0
					d.pack_full_s = 15.0
					d.pack_end_s = 30.0
					d.launch_react_max_s = 0.0
					d.launch_grip_var = 0.0
					d._launch_react = 0.0
					d._launch_cap = 1.0
	var player: ArcadeCar = _scene.player
	race.position_changed.connect(_on_position_changed)
	race.race_finished.connect(func(r: Array[Dictionary]) -> void: _results = r)
	if full:
		seconds = float(cfg.laps) * 200.0 + 60.0
	var first_frames: int = 0
	for st0: Dictionary in race.get_standings():
		_names[st0["car"]] = str(st0["name"])
	for c: ArcadeCar in _scene.cars:
		c.hit.connect(_on_car_hit.bind(c))
	var grid: Array = []
	for st: Dictionary in race.get_standings():
		grid.append({"name": st["name"], "car": (st["car"] as Node).name, "grid_distance_m": snappedf(float(st["distance"]), 0.01), "place": st["place"], "is_player": st["car"] == player, "lat_m": snappedf(_lat_of(st["car"] as Node3D), 0.01)})
	var samples: Array = []
	var cam_curve: Array = []
	var t_next: float = 0.0
	var frames: int = 0
	var max_frames: int = int(seconds / TICK_S) + 1
	while frames <= max_frames:
		if frames % CAM_EVERY == 0 and race.race_time <= CAM_SECONDS:
			cam_curve.append({"t": snappedf(race.race_time, 0.001), "fov_deg": snappedf(_scene.camera.fov, 0.001), "back_m": snappedf(_scene.camera.kick_back_m, 0.001), "launch_env": snappedf(_scene.camera.launch_envelope(), 0.001), "speed_kmh": snappedf(player.speed_kmh, 0.1)})
		if race.race_time > 0.0:
			_track_touches(race.race_time)
			_track_edges()
		if race.race_time >= t_next - 0.0001:
			samples.append(_sample(race, player, t_next))
			t_next += SAMPLE_S
		if full and race.race_time > 0.0 and race.get_position(player) == 1:
			first_frames += 1
		await get_tree().physics_frame
		frames += 1
		if full and race.state == RaceManager.State.FINISHED:
			break
	var summary: Dictionary = _summary(samples, seconds)
	if full:
		summary["finished"] = race.state == RaceManager.State.FINISHED
		summary["seconds_in_first"] = snappedf(first_frames * TICK_S, 0.1)
		var win_t: float = INF
		for r: Dictionary in _results:
			if int(r["position"]) == 1:
				win_t = float(r["total_time"])
		for r: Dictionary in _results:
			if r["is_player"]:
				summary["final_place"] = int(r["position"])
				summary["time_s"] = snappedf(float(r["total_time"]), 0.01)
				summary["gap_to_first_s"] = snappedf(float(r["total_time"]) - win_t, 0.01)
		summary["field"] = _results.size()
		summary["event"] = event_id
	summary["contacts"] = _contact_summary(player)
	summary["touches"] = _touch_summary(player)
	summary["ai_quality"] = _ai_quality()
	var report: Dictionary = {
		"label": label,
		"track": track_key,
		"tod": tod,
		"seconds_after_go": seconds,
		"opponents": opponents,
		"autopilot_skill": skill,
		"legacy_autopilot": legacy,
		"nopack": nopack,
		"nolaunch": nolaunch,
		"camera_curve": cam_curve,
		"grid": grid,
		"summary": summary,
		"player_place_changes": _player_place_changes,
		"contacts": _contacts,
		"touches": _touches,
		"samples": samples,
	}
	if _edge_log_on:
		report["edge_log"] = _edge_log
	var abs_path: String = out_path if out_path.is_absolute_path() else ProjectSettings.globalize_path("res://").path_join("../").path_join(out_path).simplify_path()
	DirAccess.make_dir_recursive_absolute(abs_path.get_base_dir())
	var f: FileAccess = FileAccess.open(abs_path, FileAccess.WRITE)
	if f == null:  # a script error here left the process hanging until the caller's timeout (40 min of a serial GPU queue)
		push_error("race_start_probe: cannot write %s (%s)" % [abs_path, error_string(FileAccess.get_open_error())])
		get_tree().quit(1)
		return
	f.store_string(JSON.stringify(report, "\t"))
	f.close()
	print("RACE_START_PROBE ", JSON.stringify(summary))
	print("RACE_START_PROBE wrote ", abs_path)
	_scene.queue_free()
	await get_tree().process_frame
	get_tree().quit(0)


func _on_car_hit(impulse: float, world_pos: Vector3, car: ArcadeCar) -> void:
	var t: float = _scene.race.race_time
	if t < 0.0:
		return
	var other: String = "wall"
	var best_d: float = CONTACT_CAR_RANGE_M
	for o: ArcadeCar in _scene.cars:
		if o == car:
			continue
		var d: float = o.global_position.distance_to(world_pos)
		if d < best_d:
			best_d = d
			other = str(_names.get(o, o.name))
	var key: String = "%s|%s" % [str(_names.get(car, car.name)), other]
	if _open_contact.has(key):
		var ev: Dictionary = _contacts[int(_open_contact[key])]
		if t - float(ev["last_t"]) <= CONTACT_MERGE_S:
			ev["last_t"] = snappedf(t, 0.001)
			ev["peak_impulse"] = maxf(float(ev["peak_impulse"]), snappedf(impulse, 1.0))
			ev["ticks"] = int(ev["ticks"]) + 1
			return
	_open_contact[key] = _contacts.size()
	_contacts.append({"t": snappedf(t, 0.01), "last_t": snappedf(t, 0.001), "car": str(_names.get(car, car.name)), "is_player": car == _scene.player, "other": other,
		"peak_impulse": snappedf(impulse, 1.0), "ticks": 1})


## Bodies overlapping by their boxes, whatever the impulse (a light bump never reaches the hit signal's threshold).
func _track_touches(t: float) -> void:
	var cars: Array = _scene.cars
	for i: int in cars.size():
		for j: int in range(i + 1, cars.size()):
			var a: ArcadeCar = cars[i]
			var b: ArcadeCar = cars[j]
			var rel: Vector3 = a.global_transform.affine_inverse() * b.global_position
			var key: String = "%s + %s" % [str(_names.get(a, a.name)), str(_names.get(b, b.name))]
			if absf(rel.x) < TOUCH_HALF_W_M and absf(rel.z) < TOUCH_HALF_L_M:
				var rv: float = (a.linear_velocity - b.linear_velocity).length() * 3.6
				if _touch_open.has(key) and t - float(_touches[int(_touch_open[key])]["last_t"]) <= CONTACT_MERGE_S:
					var ev: Dictionary = _touches[int(_touch_open[key])]
					ev["last_t"] = snappedf(t, 0.001)
					ev["ticks"] = int(ev["ticks"]) + 1
					ev["max_rel_speed_kmh"] = maxf(float(ev["max_rel_speed_kmh"]), snappedf(rv, 0.1))
				else:
					_touch_open[key] = _touches.size()
					_touches.append({"pair": key, "t": snappedf(t, 0.01), "last_t": snappedf(t, 0.001), "ticks": 1, "max_rel_speed_kmh": snappedf(rv, 0.1)})


func _touch_summary(player: ArcadeCar) -> Dictionary:
	var pname: String = str(_names.get(player, player.name))
	var with_player: int = 0
	var worst: float = 0.0
	for ev: Dictionary in _touches:
		if str(ev["pair"]).contains(pname):
			with_player += 1
			worst = maxf(worst, float(ev["max_rel_speed_kmh"]))
	return {"touch_events": _touches.size(), "touch_events_with_player": with_player, "worst_player_touch_rel_speed_kmh": worst}


## Car-car contacts (each pair is reported by both cars, so a pair is counted once) and wall contacts, per party.
func _contact_summary(player: ArcadeCar) -> Dictionary:
	var pairs: Dictionary = {}
	var walls: Dictionary = {}
	var player_car_hits: int = 0
	var player_car_peak: float = 0.0
	var player_wall_hits: int = 0
	var player_wall_peak: float = 0.0
	var rival_car_hits: int = 0
	var rival_wall_hits: int = 0
	var worst_pair: float = 0.0
	for ev: Dictionary in _contacts:
		var peak: float = float(ev["peak_impulse"])
		if ev["other"] == "wall":
			walls[ev["car"]] = int(walls.get(ev["car"], 0)) + 1
			if ev["is_player"]:
				player_wall_hits += 1
				player_wall_peak = maxf(player_wall_peak, peak)
			else:
				rival_wall_hits += 1
		else:
			var names: Array = [str(ev["car"]), str(ev["other"])]
			names.sort()
			var pk: String = "%s + %s @%.1fs" % [names[0], names[1], float(ev["t"])]
			pairs[pk] = maxf(float(pairs.get(pk, 0.0)), peak)
			worst_pair = maxf(worst_pair, peak)
			if ev["is_player"]:
				player_car_hits += 1
				player_car_peak = maxf(player_car_peak, peak)
	return {"car_car_pair_contacts": pairs.size(), "car_car_pairs": pairs, "worst_car_car_impulse": worst_pair,
		"player_car_car_contacts": player_car_hits, "player_car_car_peak_impulse": player_car_peak,
		"player_wall_contacts": player_wall_hits, "player_wall_peak_impulse": player_wall_peak,
		"rival_wall_contacts": rival_wall_hits, "wall_contacts_by_car": walls}


func _on_position_changed(car: ArcadeCar, place: int) -> void:
	var t: float = _scene.race.race_time
	if t <= 0.0:
		return
	if car == _scene.player:
		_player_place_changes.append({"t": snappedf(t, 0.01), "place": place})
	var prev: int = int(_last_places.get(car, 0))
	if prev != 0 and prev != place:
		_field_swaps += 1
	_last_places[car] = place


## Wall riding: seconds each car spends at speed with its centre within EDGE_RIDE_M of the road edge.
func _track_edges() -> void:
	for car: ArcadeCar in _scene.cars:
		_peak_kmh[car] = maxf(float(_peak_kmh.get(car, 0.0)), car.speed_kmh)
		var ad: AIDriver = car.get_node_or_null("AIDriver") as AIDriver
		if ad != null:
			_peak_band[car] = maxf(float(_peak_band.get(car, 1.0)), ad.get_rubber_band())
			if car != _scene.player:
				_peak_factor[car] = maxf(float(_peak_factor.get(car, 0.0)), ad.skill * ad.get_rubber_band() * ad.get_pack_factor())
		var s: float = _scene.track.get_progress(car.global_position)
		var lat: float = _scene.track.get_lateral_offset(car.global_position, s)
		var span: Vector2 = _scene.track.get_road_span(s)
		var edge: bool = minf(lat - span.x, span.y - lat) < EDGE_RIDE_M
		if _edge_log_on:
			_log_edge(car, s, lat, span, edge and car.speed_kmh >= EDGE_RIDE_MIN_KMH)  # every car, so the car beside an edge rider has a trace too
		if car.speed_kmh < EDGE_RIDE_MIN_KMH:
			continue
		if edge:
			_edge_s[car] = float(_edge_s.get(car, 0.0)) + TICK_S


## One diagnostic line of a car's lane state (what its AIDriver aims for and why).
func _log_edge(car: ArcadeCar, s: float, lat: float, span: Vector2, edge: bool) -> void:
	var t: float = _scene.race.race_time
	if t < float(_edge_log_next.get(car, 0.0)):
		return
	_edge_log_next[car] = t + EDGE_LOG_S
	var d: AIDriver = car.get_node_or_null("AIDriver") as AIDriver
	if d == null:
		d = _scene.player_ai if car == _scene.player else null
	var e: Dictionary = {"t": snappedf(t, 0.01), "car": str(_names.get(car, car.name)), "s": snappedf(s, 0.1), "lat": snappedf(lat, 0.01),
		"span": [snappedf(span.x, 0.01), snappedf(span.y, 0.01)], "kmh": snappedf(car.speed_kmh, 0.1), "curv": snappedf(_scene.track.get_curvature(s), 0.0001), "edge": edge}
	if d != null:
		var lim: Vector2 = d._lane_limits(s)
		var v: float = maxf(car.forward_speed, 0.0)
		e.merge({"yaw_gain": snappedf(d._yaw_gain, 0.01), "slip_cut": snappedf(d._slip_cut, 0.01), "lane_cmd": snappedf(d._lane_cmd, 0.01), "lim": [snappedf(lim.x, 0.01), snappedf(lim.y, 0.01)], "shift": snappedf(d._shift, 0.01),
			"line_base": snappedf(d._line_base(s, v), 0.01), "taste": snappedf(d._p_lane * d.p_lane_max, 0.01), "pass": d._pass_side,
			"defend": d._defend_side, "held": d._held, "grid_hold": d._grid_hold and d._race_m < d.grid_hold_m,
			"want_raw": snappedf(d.lane_offset + d._shift + d._line_base(s, v) + d._p_lane * d.p_lane_max, 0.01)})
		var near: Array = []
		for i: int in d._near_n:
			var n: AIDriver.NearCar = d._near[i]
			if absf(n.along) < 25.0:
				near.append([str(_names.get(n.car, n.car.name)) if not n.obstacle else "traffic", snappedf(n.along, 0.1), snappedf(n.dl, 0.01), snappedf(n.speed * 3.6, 0.1)])
		e["near"] = near
	_edge_log.append(e)


## Per car: stuck recoveries, teleports, wall hits and seconds of wall riding (AIDriver.stuck_count / reset_count).
func _ai_quality() -> Dictionary:
	var out: Dictionary = {}
	for car: ArcadeCar in _scene.cars:
		var d: AIDriver = car.get_node_or_null("AIDriver") as AIDriver
		if d == null:
			d = _scene.player_ai if car == _scene.player else null
		var walls: int = 0
		for ev: Dictionary in _contacts:
			if ev["other"] == "wall" and ev["car"] == str(_names.get(car, car.name)):
				walls += 1
		out[str(_names.get(car, car.name))] = {"stuck": d.stuck_count if d != null else -1, "resets": d.reset_count if d != null else -1,
			"wall_hits": walls, "edge_ride_s": snappedf(float(_edge_s.get(car, 0.0)), 0.1), "is_player": car == _scene.player,
			"peak_kmh": snappedf(float(_peak_kmh.get(car, 0.0)), 0.1), "top_kmh": car.spec.top_speed_kmh if car.spec != null else -1.0,
			"peak_band": snappedf(float(_peak_band.get(car, 1.0)), 0.001), "peak_plan_share": snappedf(float(_peak_factor.get(car, 0.0)), 0.001)}
	return out


func _lat_of(car: Node3D) -> float:
	var s: float = _scene.track.get_progress(car.global_position)
	return _scene.track.get_lateral_offset(car.global_position, s)


func _sample(race: RaceManager, player: ArcadeCar, t: float) -> Dictionary:
	var st: Array = race.get_standings()
	var me: Dictionary = {}
	for e: Dictionary in st:
		if e["car"] == player:
			me = e
	var my_d: float = float(me["distance"])
	var my_v: float = maxf(player.speed_kmh / 3.6, MIN_GAP_SPEED_MS)
	var ahead_m: float = INF
	var behind_m: float = INF
	var ahead_name: String = ""
	var cars: Array = []
	for e: Dictionary in st:
		var car: ArcadeCar = e["car"]
		var rel: float = float(e["distance"]) - my_d
		cars.append({"name": e["name"], "place": e["place"], "speed_kmh": snappedf(car.speed_kmh, 0.1), "rel_m": snappedf(rel, 0.1)})
		if car == player:
			continue
		if rel > 0.0 and rel < ahead_m:
			ahead_m = rel
			ahead_name = str(e["name"])
		elif rel <= 0.0 and -rel < behind_m:
			behind_m = -rel
	var leader_m: float = 0.0
	var last_m: float = 0.0
	for e: Dictionary in st:
		leader_m = maxf(leader_m, float(e["distance"]) - my_d)
		last_m = maxf(last_m, my_d - float(e["distance"]))
	return {
		"t": snappedf(t, 0.01),
		"place": race.get_position(player),
		"player_kmh": snappedf(player.speed_kmh, 0.1),
		"player_gear": player.gear,
		"gap_ahead_m": snappedf(ahead_m, 0.1) if ahead_m < INF else null,
		"gap_ahead_s": snappedf(ahead_m / my_v, 0.01) if ahead_m < INF else null,
		"gap_behind_m": snappedf(behind_m, 0.1) if behind_m < INF else null,
		"gap_behind_s": snappedf(behind_m / my_v, 0.01) if behind_m < INF else null,
		"leader_ahead_m": snappedf(leader_m, 0.1),
		"last_behind_m": snappedf(last_m, 0.1),
		"field_spread_m": snappedf(_spread(st), 0.1),
		"field": cars,
	}


func _spread(st: Array) -> float:
	var hi: float = -INF
	var lo: float = INF
	for e: Dictionary in st:
		hi = maxf(hi, float(e["distance"]))
		lo = minf(lo, float(e["distance"]))
	return hi - lo


func _summary(samples: Array, seconds: float) -> Dictionary:
	var made: int = 0
	var lost: int = 0
	var prev: int = int(samples[0]["place"])
	for c: Dictionary in _player_place_changes:
		var p: int = int(c["place"])
		if p < prev:
			made += 1
		elif p > prev:
			lost += 1
		prev = p
	var at: Dictionary = {}
	for key: float in [2.0, 5.0, 10.0, 15.0]:
		for s: Dictionary in samples:
			if absf(float(s["t"]) - key) < 0.01:
				at["t%d" % int(key)] = {"place": s["place"], "gap_ahead_s": s["gap_ahead_s"], "gap_behind_s": s["gap_behind_s"], "spread_m": s["field_spread_m"], "player_kmh": s["player_kmh"]}
	var worst_ahead_s: float = 0.0
	var best_place: int = 99
	var worst_place: int = 0
	var places_15: Array = []
	for s: Dictionary in samples:
		if float(s["t"]) > 15.0:
			continue
		best_place = mini(best_place, int(s["place"]))
		worst_place = maxi(worst_place, int(s["place"]))
		places_15.append(int(s["place"]))
		if s["gap_ahead_s"] != null:
			worst_ahead_s = maxf(worst_ahead_s, float(s["gap_ahead_s"]))
	var last_place_s: float = 0.0
	for p: int in places_15:
		if p >= int(samples[0]["field"].size()):
			last_place_s += SAMPLE_S
	return {
		"fight": _fight_stats(samples),
		"overtakes_made": made,
		"overtakes_lost": lost,
		"field_place_swaps": _field_swaps,
		"final_place": samples[samples.size() - 1]["place"],
		"best_place_first_15s": best_place,
		"worst_place_first_15s": worst_place,
		"seconds_in_last_place_first_15s": last_place_s,
		"max_gap_ahead_s_first_15s": snappedf(worst_ahead_s, 0.01),
		"at": at,
		"window_s": seconds,
	}


## Race-tension measure (directive #054 T1), from the 0.5 s samples: a fight is ONE rival within FIGHT_M (or FIGHT_S) of the
## player for FIGHT_MIN_S or more counted from FIGHT_FROM_S, or a player place change from FIGHT_FROM_S that is not inside
## such a window (+-1 s). Per rival, so a fight with one car that ends and one with the next car are two fights. Also: the place
## changes after 12 s, the median distance to the nearest rival, the share of the time with a rival within 15 m and 25 m, and the
## player's average speed (GO to the last sample).
func _fight_stats(samples: Array) -> Dictionary:
	var windows: Array = []  ## [rival, from_t, to_t]
	var run: Dictionary = {}  ## rival -> [start, last close sample time]
	var nearest: Array = []
	var in15: int = 0
	var in25: int = 0
	var timed: int = 0
	var speed_sum: float = 0.0
	var speed_n: int = 0
	var names: Array = []
	for s: Dictionary in samples:
		var t: float = float(s["t"])
		if t > 0.0:
			speed_sum += float(s["player_kmh"])
			speed_n += 1
		var near_m: float = INF
		var closing: Dictionary = {}
		var my_v: float = maxf(float(s["player_kmh"]) / 3.6, MIN_GAP_SPEED_MS)
		for c: Dictionary in s["field"]:
			if str(c["name"]) == str(_names.get(_scene.player, "")):
				continue
			var d: float = absf(float(c["rel_m"]))
			near_m = minf(near_m, d)
			if t >= FIGHT_FROM_S and (d <= FIGHT_M or d / my_v <= FIGHT_S):
				closing[str(c["name"])] = true
			if not names.has(str(c["name"])):
				names.append(str(c["name"]))
		if t >= FIGHT_FROM_S:
			timed += 1
			if near_m < INF:
				nearest.append(near_m)
			if near_m <= 15.0:
				in15 += 1
			if near_m <= 25.0:
				in25 += 1
		for n: String in names:
			if closing.has(n):
				if not run.has(n):
					run[n] = [t, t]
				else:
					run[n][1] = t
			elif run.has(n):
				if float(run[n][1]) - float(run[n][0]) + SAMPLE_S >= FIGHT_MIN_S:
					windows.append([n, run[n][0], run[n][1] + SAMPLE_S])
				run.erase(n)
	for n: String in run:
		if float(run[n][1]) - float(run[n][0]) + SAMPLE_S >= FIGHT_MIN_S:
			windows.append([n, run[n][0], run[n][1] + SAMPLE_S])
	var changes_6: int = 0
	var changes_12: int = 0
	var loose_changes: int = 0
	for c: Dictionary in _player_place_changes:
		var ct: float = float(c["t"])
		if ct >= FIGHT_FROM_S:
			changes_6 += 1
			var inside: bool = false
			for w: Array in windows:
				if ct >= float(w[1]) - 1.0 and ct <= float(w[2]) + 1.0:
					inside = true
			if not inside:
				loose_changes += 1
		if ct >= PLACE_CHANGE_FROM_S:
			changes_12 += 1
	nearest.sort()
	return {"fights": windows.size() + loose_changes, "fight_windows": windows.size(), "fight_windows_t": windows, "fights_incl_all_place_changes": windows.size() + changes_6,
		"place_changes_after_6s": changes_6, "place_changes_after_12s": changes_12,
		"median_nearest_rival_m": snappedf(float(nearest[nearest.size() / 2]), 0.1) if not nearest.is_empty() else -1.0,
		"share_within_15m": snappedf(float(in15) / maxf(timed, 1), 0.01), "share_within_25m": snappedf(float(in25) / maxf(timed, 1), 0.01),
		"player_avg_kmh": snappedf(speed_sum / maxf(speed_n, 1), 0.1)}
