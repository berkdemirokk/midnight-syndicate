extends SceneTree
## Solo laps on every race track, to compare racing-line changes (2026-12-09: apex line clamped to the real kerbs).
## Per track, Low preset, no parked cars, fixed 60 fps, one Noctra Sable from grid slot 0:
##  - "ai": AIDriver skill 1.0, lane 0, seed 1, two laps through RaceManager. Rivals steer on the centre line plus bend
##    bias (AIDriver.use_racing_line is off), so this run is the control: it must not change with the apex line.
##  - "assist": PlayerDriver in the ASSIST steering mode with auto accelerate and no input, two laps by distance. The
##    assist steers at the racing line and holds its line speed: this is the consumer of the apex line.
## Per run: lap times, stuck recoveries and line resets (AI), seconds under 5 km/h after the start (assist),
## guard-wall contact time and episodes, hits (impulse over the car's hit_min_impulse). Per track: line-past-kerb samples
## (the test_corner_review measure, 4 m steps, car half width 1 m) and the smallest kerb room.
## godot --headless --fixed-fps 60 --path game -s res://devtools/line_lap_probe.gd -- --out=<file.json> [--only=city,taksim] [--modes=ai,assist]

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
const SPEC_PATH: String = "res://vehicles/specs/noctra_sable.tres"
const LAPS: int = 2
const LIMIT_S: float = 420.0
const HZ: float = 60.0
const CAR_HALF_W: float = 1.0
const SETTLE_FRAMES: int = 60
const SLOW_KMH: float = 5.0
const FINISHED: int = 3  ## RaceManager.State.FINISHED
const DRIVE_ACTIONS: PackedStringArray = ["accelerate", "brake", "steer_left", "steer_right", "handbrake", "nitro", "reset_car"]
## Game scripts are loaded at run time: autoload names (Settings) do not resolve while a SceneTree script compiles,
## so a class_name reference here would fail to compile CityBuilder and the cars.

var _laps: Array = []
var _hits: int = 0
var _settings: Node = null


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_settings = root.get_node("Settings")
	_settings.set("config_path", "user://settings_tests.cfg")
	_settings.set("autosave", false)
	_settings.call("set_preset", "low")
	await process_frame
	var out: String = "user://line_lap_probe.json"
	var only: PackedStringArray = PackedStringArray()
	var modes: PackedStringArray = PackedStringArray(["ai", "assist"])
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
		elif a.begins_with("--modes="):
			modes = a.trim_prefix("--modes=").split(",")
	var result: Dictionary = {}
	for key: String in TRACKS:
		if not only.is_empty() and not only.has(key):
			continue
		var row: Dictionary = {}
		for mode: String in modes:
			var city: Node3D = await _load(key)
			if not row.has("line_past_kerb_samples"):
				row.merge(_kerb_room(city))
			if mode == "ai":
				row[mode] = await _ai_run(city)
			else:
				row[mode] = await _assist_run(city)
			city.queue_free()
			for i: int in 5:
				await physics_frame
		result[key] = row
		print("LINE_LAP %s %s" % [key, JSON.stringify(row)])
	var f: FileAccess = FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify(result, "  "))
	f.close()
	quit(0)


func _load(key: String) -> Node3D:
	var city: Node3D = (load(String(TRACKS[key])) as PackedScene).instantiate()
	city.parked_car_count = 0
	root.add_child(city)
	for i: int in 3:
		await physics_frame
	return city


func _kerb_room(city: Node3D) -> Dictionary:
	var past: int = 0
	var worst: float = INF
	for i: int in int(city.length / 4.0):
		var s: float = float(i) * 4.0
		var span: Vector2 = city.get_kerb_span(s)
		var off: float = city.get_line_offset(s)
		var room: float = minf(off - span.x, span.y - off) - CAR_HALF_W
		worst = minf(worst, room)
		if room < 0.0:
			past += 1
	return {"line_past_kerb_samples": past, "line_min_room_m": snappedf(worst, 0.01), "load_time_ms": roundi(float(city.load_time_ms))}


func _new_car() -> RigidBody3D:
	for action: String in DRIVE_ACTIONS:
		Input.action_release(action)
	var car: RigidBody3D = load("res://vehicles/arcade_car.gd").new()
	car.spec = load(SPEC_PATH)
	root.add_child(car)
	_hits = 0
	car.hit.connect(func(_imp: float, _p: Vector3) -> void: _hits += 1)
	return car


## Wall contact bookkeeping for one physics tick: [seconds, episodes, in_contact, at[]].
func _wall_tick(w: Array, car: RigidBody3D, city: Node3D) -> void:
	var on: bool = float(car.call("wall_contact_s")) > 0.0
	if on:
		w[0] = float(w[0]) + 1.0 / HZ
		if not bool(w[2]):
			w[1] = int(w[1]) + 1
			if (w[3] as Array).size() < 12:
				(w[3] as Array).append([roundi(city.get_progress(car.global_position)), roundi(car.speed_kmh)])
	w[2] = on


func _ai_run(city: Node3D) -> Dictionary:
	var car: RigidBody3D = _new_car()
	var d: Node = load("res://ai/ai_driver.gd").new()
	d.name = "AIDriver"
	d.skill = 1.0
	d.lane_offset = 0.0
	d.noise_seed = 1
	car.add_child(d)
	var manager: Node = load("res://race/race_manager.gd").new()
	manager.total_laps = LAPS
	root.add_child(manager)
	_laps = []
	manager.lap_completed.connect(func(_c: Variant, _lap: int, lap_time: float) -> void: _laps.append(snappedf(lap_time, 0.01)))
	var cars: Array = Array([car], TYPE_OBJECT, &"RigidBody3D", car.get_script())  # Array[ArcadeCar] for setup()
	manager.call("setup", city, cars, null, PackedStringArray(["Solo"]))
	manager.start_countdown()
	var ticks: int = 0
	var w: Array = [0.0, 0, false, []]
	while int(manager.state) != FINISHED and ticks < roundi(LIMIT_S * HZ):
		await physics_frame
		ticks += 1
		_wall_tick(w, car, city)
	var row: Dictionary = {"finished": int(manager.state) == FINISHED, "laps_s": _laps.duplicate(), "stuck": d.stuck_count,
		"resets": d.reset_count, "wall_contact_s": snappedf(float(w[0]), 0.01), "wall_episodes": w[1], "wall_at_s_kmh": w[3], "hits": _hits}
	manager.queue_free()
	car.queue_free()
	return row


func _assist_run(city: Node3D) -> Dictionary:
	var car: RigidBody3D = _new_car()
	car.global_transform = city.get_grid_transform(0)
	var pd: Node = load("res://vehicles/player_driver.gd").new()
	pd.name = "PlayerDriver"
	pd.enabled = false
	car.add_child(pd)
	pd.call("set_track", city)
	var saved_mode: Variant = _settings.get("steering_mode")
	var saved_auto: Variant = _settings.get("auto_accelerate")
	_settings.set("steering_mode", "assist")
	_settings.set("auto_accelerate", true)
	for i: int in SETTLE_FRAMES:
		await physics_frame
	pd.enabled = true
	var last_s: float = city.get_progress(car.global_position)
	var dist: float = 0.0
	var ticks: int = 0
	var laps: Array = []
	var lap_start: int = 0
	var slow_s: float = 0.0
	var w: Array = [0.0, 0, false, []]
	while laps.size() < LAPS and ticks < roundi(LIMIT_S * HZ):
		await physics_frame
		ticks += 1
		var s: float = city.get_progress(car.global_position, last_s)
		var step: float = s - last_s
		if step < -city.length * 0.5:
			step += city.length
		elif step > city.length * 0.5:
			step -= city.length
		dist += step
		last_s = s
		if dist >= city.length * float(laps.size() + 1):
			laps.append(snappedf(float(ticks - lap_start) / HZ, 0.01))
			lap_start = ticks
		if ticks > roundi(5.0 * HZ) and float(car.speed_kmh) < SLOW_KMH:
			slow_s += 1.0 / HZ
		_wall_tick(w, car, city)
	_settings.set("steering_mode", saved_mode)
	_settings.set("auto_accelerate", saved_auto)
	var row: Dictionary = {"finished": laps.size() == LAPS, "laps_s": laps, "slow_s": snappedf(slow_s, 0.01),
		"wall_contact_s": snappedf(float(w[0]), 0.01), "wall_episodes": w[1], "wall_at_s_kmh": w[3], "hits": _hits}
	car.queue_free()
	return row
