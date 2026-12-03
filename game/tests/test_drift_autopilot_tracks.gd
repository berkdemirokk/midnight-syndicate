extends "res://tests/test_case.gd"
## Regression: the career bot's drift sessions on drift_bogaz, dolapdere_drift and taksim_drift with the top-level Ardore Vampa
## (bosfor_yildirim, every part at level 5) take the first per-event technique (career_bot.gd EVENT_DRIFT_TECHNIQUES) and must run
## without a stuck recovery or a reset. CI career bot run 46885656775 logged stuck 3 (bogaz, two races), 1 and 1 there: a pulse or the
## sustain throttle kept pushing with the nose 40 to 60 deg off the line, the car crossed the road sideways at 90 km/h and stopped at
## the opposite guard rail. Deterministic at --fixed-fps 60. One session per test function (60 to 75 s of game time each).

const BOT: GDScript = preload("res://devtools/career_bot.gd")
const SCENE_PATH: String = "res://race/race_scene.tscn"
const SAVE: String = "user://test_drift_tracks_save.json"
const CAR: String = "bosfor_yildirim"
const TELEPORT_M: float = 6.0


func test_drift_bogaz_without_recovery() -> void:
	await _session("drift_bogaz", 800.0)


func test_dolapdere_drift_without_recovery() -> void:
	await _session("dolapdere_drift", 100.0)


func test_taksim_drift_without_recovery() -> void:
	await _session("taksim_drift", 100.0)


func test_every_event_technique_has_the_full_value_list() -> void:
	for id: String in BOT.EVENT_DRIFT_TECHNIQUES:
		for t: Array in BOT.EVENT_DRIFT_TECHNIQUES[id]:
			check(t.size() == 12, "%s technique has its 12 values" % id)
		check(BOT.technique_args(0, id).size() == 12, "%s try 0 uses its own technique" % id)
		check(BOT.technique_args(BOT.EVENT_DRIFT_TECHNIQUES[id].size(), id).size() == 8, "%s falls back to the default list after its own" % id)
	check(BOT.technique_args(0).size() == 8, "an event without its own technique takes the default list")


func _session(event: String, min_score: float) -> void:
	var prev: String = GameState.save_path
	GameState.open_profile(SAVE)
	GameState.reset_profile()
	GameState.own_car(CAR)
	GameState.select_car(CAR)
	GameState.add_cash(100000000)
	for part: String in GameState.UPGRADE_PARTS:
		while GameState.get_upgrade_level(CAR, part) < GameState.MAX_UPGRADE_LEVEL and GameState.upgrade(CAR, part):
			pass
	var cfg: RaceConfig = EventCatalog.config_for(event)
	check(cfg != null and cfg.mode == RaceConfig.MODE_DRIFT, event + " is a drift session")
	if cfg != null:
		cfg.autopilot = true
		cfg.autopilot_skill = 0.97
		var scene: RaceScene = (load(SCENE_PATH) as PackedScene).instantiate() as RaceScene
		scene.config = cfg
		add(scene)
		for i: int in 600:
			if scene.race != null and scene.player != null:
				break
			await frames(1)
		check(scene.race != null and scene.player != null and scene.player_ai != null, "the race built")
		if scene.race != null and scene.player_ai != null:
			BOT.attach_drift_assist(scene, BOT.technique_args(0, event))
			var vals: Dictionary = BOT.PLAYER_AI.duplicate()
			vals.merge(BOT.PLAYER_STYLES[0], true)
			for k: String in vals:
				scene.player_ai.set(k, float(vals[k]))
			var last: Vector3 = Vector3.INF
			var teleports: int = 0
			var frames_run: int = 0
			while frames_run < int((cfg.time_limit_s + 60.0) * 60.0) and scene.race.state != RaceManager.State.FINISHED:
				await frames(1)
				frames_run += 1
				if scene.race.state != RaceManager.State.RACING:
					continue
				var p: Vector3 = scene.player.global_position
				if last != Vector3.INF and p.distance_to(last) > TELEPORT_M:
					teleports += 1
				last = p
			check(scene.race.state == RaceManager.State.FINISHED, event + " session finished")
			check(scene.player_ai.stuck_count == 0, "%s no stuck recovery (stuck=%d)" % [event, scene.player_ai.stuck_count])
			check(scene.player_ai.reset_count == 0, "%s no reset onto the line (resets=%d)" % [event, scene.player_ai.reset_count])
			check(teleports == 0, "%s no teleport (%d)" % [event, teleports])
			var score: float = scene.race.drift_score_now()
			check(score >= min_score, "%s drift score %.0f under %.0f: the technique must still drift" % [event, score, min_score])
			metric(event + "_score", roundi(score))
			metric(event + "_stuck", scene.player_ai.stuck_count)
		scene.queue_free()
		await frames(5)
	GameState.open_profile(prev)
	for p2: String in [SAVE, SAVE + ".bak", SAVE + ".tmp"]:
		if FileAccess.file_exists(p2):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p2))
