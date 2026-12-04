extends Node
## Race pack telemetry, not a test: the tod_tracks capture race (autopilot Noctra Sable at skill 0.97, 5 rivals from
## the catalog rival mix, slot 6) run headless at 60 Hz for the first --seconds after GO. Every 0.5 s of race time:
## each car's place, race distance and lateral offset. Summary per track: the player's place over time, the spread
## (leader to last, m), position changes between rivals and with the player, and pack moments (two cars within
## PACK_ALONG_M along and PACK_SIDE_M side by side). Scratch save, the owner's profile is never written.

const RACE_SCENE: String = "res://race/race_scene.tscn"
const SCRATCH_SAVE: String = "user://pack_telemetry_save.json"
const TRACKS: Dictionary = {"city": "res://world/city_01/city_01.tscn", "maslak": "res://world/istanbul_maslak/istanbul_maslak.tscn",
	"bogaz": "res://world/istanbul_bogaz/istanbul_bogaz.tscn"}
const SAMPLE_S: float = 0.5
const PACK_ALONG_M: float = 8.0  ## two cars this close along the line...
const PACK_SIDE_M: float = 4.0  ## ...and this close sideways are racing side by side (a pack moment)

var _out: String = ""
var _tracks: PackedStringArray = PackedStringArray(["city", "maslak", "bogaz"])
var _seconds: float = 30.0


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.trim_prefix("--out=")
		elif a.begins_with("--tracks="):
			_tracks = PackedStringArray(a.trim_prefix("--tracks=").split(","))
		elif a.begins_with("--seconds="):
			_seconds = float(a.trim_prefix("--seconds="))
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SCRATCH_SAVE + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SCRATCH_SAVE + suffix))
	get_node("/root/GameState").call("open_profile", SCRATCH_SAVE)
	var data: Dictionary = {"seconds": _seconds, "machine": "Windows 11 desktop, CPU headless sim at 60 Hz (not a phone)", "tracks": {}}
	for t: String in _tracks:
		data["tracks"][t] = await _one(t)
	var f: FileAccess = FileAccess.open(_out, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "  "))
		f.close()
	get_tree().quit(0)


func _one(key: String) -> Dictionary:
	var cfg := RaceConfig.new()  # same as tod_tracks._one
	cfg.use_garage_paint = false
	cfg.autopilot = true
	cfg.laps = 2
	cfg.opponent_count = 5
	cfg.track_scene = String(TRACKS[key])
	cfg.car_scene = "res://vehicles/noctra_sable/noctra_sable.tscn"
	cfg.car_spec_path = "res://vehicles/specs/noctra_sable.tres"
	cfg.time_of_day = "night"
	cfg.rival_mix = true
	var scene: RaceScene = (load(RACE_SCENE) as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	add_child(scene)
	await get_tree().process_frame
	while scene.race == null or scene.race.state != RaceManager.State.RACING:
		await get_tree().physics_frame
	await get_tree().physics_frame
	for a: String in OS.get_cmdline_user_args():  # experiment switches: --set=<AIDriver property>=<float> on every rival
		if a.begins_with("--set="):
			for car: ArcadeCar in scene.cars:
				var dd: AIDriver = car.get_node_or_null("AIDriver") as AIDriver
				if dd != null and car != scene.player:
					var kv: PackedStringArray = a.trim_prefix("--set=").split("=")
					dd.set(kv[0], bool(int(kv[1])) if typeof(dd.get(kv[0])) == TYPE_BOOL else float(kv[1]))
	var roster: Array = []
	for car: ArcadeCar in scene.cars:
		var d: AIDriver = car.get_node_or_null("AIDriver") as AIDriver
		roster.append({"name": String(car.name), "player": car == scene.player, "top_kmh": roundi(car.spec.top_speed_kmh),
			"skill": snappedf(d.skill, 0.001) if d != null else null, "grid_hold": d.get("_grid_hold") if d != null else null, "go_s": d.get("_go_s") if d != null else null, "go_lat": d.get("_go_lat") if d != null else null})
	var samples: Array = []
	var contacts: Array = [0]
	for car: ArcadeCar in scene.cars:
		car.hit.connect(func(_i: float, _p: Vector3) -> void: contacts[0] += 1)
	var next_t: float = 0.0
	var prev_order: Array = []
	var swaps_rivals: int = 0
	var swaps_player: int = 0
	var pack_samples: int = 0
	var player_pack_samples: int = 0
	while scene.race.race_time < _seconds and scene.race.state == RaceManager.State.RACING:  # a race that ends first stops the clock
		await get_tree().physics_frame
		if scene.race.race_time < next_t:
			continue
		next_t += SAMPLE_S
		var st: Array = scene.race.get_standings()
		var order: Array = []
		var row: Array = []
		for e: Dictionary in st:
			var car: ArcadeCar = e["car"]
			var s: float = scene.track.get_progress(car.global_position)
			order.append(car)
			row.append([int(e["place"]), snappedf(float(e["distance"]), 0.1), snappedf(scene.track.get_lateral_offset(car.global_position, s), 0.1), roundi(car.speed_kmh), car == scene.player])
		if not prev_order.is_empty():
			for i: int in order.size():
				var j: int = prev_order.find(order[i])
				if j > i:  # moved up: count the cars it passed
					for k: int in range(i, j):
						if order[i] == scene.player or prev_order[k] == scene.player:
							swaps_player += 1
						else:
							swaps_rivals += 1
		prev_order = order
		var any_pack: bool = false
		var player_pack: bool = false
		for a: int in row.size():
			for b: int in range(a + 1, row.size()):
				if absf(float(row[a][1]) - float(row[b][1])) < PACK_ALONG_M and absf(float(row[a][2]) - float(row[b][2])) < PACK_SIDE_M:
					any_pack = true
					if bool(row[a][4]) or bool(row[b][4]):
						player_pack = true
		pack_samples += int(any_pack)
		player_pack_samples += int(player_pack)
		var dist: Array = []
		for r: Array in row:
			dist.append(float(r[1]))
		var player_place: int = scene.race.get_position(scene.player)
		samples.append({"t": snappedf(scene.race.race_time, 0.01), "player_place": player_place,
			"spread_m": snappedf(float(dist.max()) - float(dist.min()), 0.1), "pack": any_pack, "cars": row})
	var places: Array = []
	for smp: Dictionary in samples:
		places.append(smp["player_place"])
	var stuck: int = 0
	for car: ArcadeCar in scene.cars:
		var d: AIDriver = car.get_node_or_null("AIDriver") as AIDriver
		stuck += d.stuck_count if d != null else 0
	var rec: Dictionary = {"roster": roster, "end_race_time": snappedf(scene.race.race_time, 0.01), "finished": scene.race.state == RaceManager.State.FINISHED, "contact_events": contacts[0], "stuck_events": stuck, "player_place_every_0_5s": places, "overtakes_between_rivals": swaps_rivals,
		"overtakes_with_player": swaps_player, "pack_moment_share": snappedf(float(pack_samples) / maxf(samples.size(), 1.0), 0.01),
		"player_in_pack_share": snappedf(float(player_pack_samples) / maxf(samples.size(), 1.0), 0.01),
		"spread_m_at_10s": _at(samples, 10.0, "spread_m"), "spread_m_at_30s": _at(samples, _seconds - SAMPLE_S, "spread_m"),
		"player_place_at_5s": _at(samples, 5.0, "player_place"), "player_place_at_10s": _at(samples, 10.0, "player_place"), "samples": samples}
	print("pack_telemetry %s: places %s rival_swaps=%d player_swaps=%d pack=%.2f player_pack=%.2f spread10=%s spread30=%s contacts=%d stuck=%d" % [key, str(places), swaps_rivals, swaps_player,
		rec["pack_moment_share"], rec["player_in_pack_share"], str(rec["spread_m_at_10s"]), str(rec["spread_m_at_30s"]), contacts[0], stuck])
	scene.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	return rec


func _at(samples: Array, t: float, field: String) -> Variant:
	for smp: Dictionary in samples:
		if float(smp["t"]) >= t:
			return smp[field]
	return null
