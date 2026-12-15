extends "res://tests/test_case.gd"
## Regression: the career bot's drift_harbour session with the top-level Aerovane Valkyr (bosfor_yildirim, every part at level 5, the car
## of the late career) must run without a recovery. career_bot_cloud_s21.json logged stuck=2, tp=1 there: the handbrake pulse of the
## bot's first technique came on top of the AI's slide-rule brake (brake, handbrake and full throttle together), the car swung wide on
## the straight, hit the guard rail at 100+ km/h and stopped sideways at x500 z112. Deterministic at --fixed-fps 60.

const BOT: GDScript = preload("res://devtools/career_bot.gd")
const SCENE_PATH: String = "res://race/race_scene.tscn"
const SAVE: String = "user://test_drift_harbour_save.json"
const CAR: String = "bosfor_yildirim"
const EVENT: String = "drift_harbour"
const TELEPORT_M: float = 6.0


## Jolt orders its contacts by body id, so the bodies created and freed in a space before the session change its path. B36: the old
## open-loop technique 0 spun into the rail near s=1807 after 300+ dummy bodies (stuck=1); the closed-loop DriftAssist holds at 0,
## 300, 1000 and 3000 bodies x skills 0.96/0.97/0.98 (local probe). The suite runs the unperturbed session and one perturbed path
## (1000 bodies; body counts give only two paths, 0-150 and 300-5000). DRIFT_PROBE_N=0,300,1000,3000 runs the full probe locally.
const PERTURB_BODIES: Array[int] = [0, 1000]


func test_drift_harbour_runs_without_recovery() -> void:
	# Local probe: DRIFT_PROBE_N=0,300,..., DRIFT_PROBE_TECH=<technique values> and DRIFT_PROBE_SKILL=0.96 override the body counts,
	# the technique and the autopilot skill (B36 probe: skills 0.96/0.97/0.98 x 0/300 bodies).
	var counts: Array[int] = PERTURB_BODIES
	if OS.get_environment("DRIFT_PROBE_N") != "":
		counts = []
		for v: String in OS.get_environment("DRIFT_PROBE_N").split(",", false):
			counts.append(int(v))
	var dp: PackedStringArray = BOT.technique_args(0)
	if OS.get_environment("DRIFT_PROBE_TECH") != "":
		dp = OS.get_environment("DRIFT_PROBE_TECH").split(",", false)
	for n: int in counts:
		await _session(n, dp)


func _session(bodies: int, dp: PackedStringArray) -> void:
	var prev: String = GameState.save_path
	GameState.open_profile(SAVE)
	GameState.reset_profile()
	GameState.own_car(CAR)
	GameState.select_car(CAR)
	GameState.add_cash(100000000)
	for part: String in GameState.UPGRADE_PARTS:
		while GameState.get_upgrade_level(CAR, part) < GameState.MAX_UPGRADE_LEVEL and GameState.upgrade(CAR, part):
			pass
	# A fresh physics space: Jolt orders its contacts by body id, so the bodies earlier tests created and freed in the shared
	# root world change this 60 s session's path. The session then adds and frees `bodies` dummy boxes on purpose (B36).
	var prev_world: World3D = tree.root.world_3d
	var session_world := World3D.new()  # Keep the rendering scenario alive until the viewport detaches on restore.
	tree.root.world_3d = session_world
	if bodies > 0:
		var junk := Node3D.new()
		for i: int in bodies:
			var b := StaticBody3D.new()
			var cs := CollisionShape3D.new()
			cs.shape = BoxShape3D.new()
			b.add_child(cs)
			b.position = Vector3(i * 3.0, -500.0, 0.0)
			junk.add_child(b)
		add(junk)
		await frames(2)
		junk.free()
		await frames(2)
	var tag: String = "[%d bodies] " % bodies
	var cfg: RaceConfig = EventCatalog.config_for(EVENT)
	check(cfg != null and cfg.mode == RaceConfig.MODE_DRIFT, "drift_harbour is a drift session")
	if cfg != null:
		cfg.autopilot = true
		cfg.autopilot_skill = float(OS.get_environment("DRIFT_PROBE_SKILL")) if OS.get_environment("DRIFT_PROBE_SKILL") != "" else 0.97
		var scene: RaceScene = (load(SCENE_PATH) as PackedScene).instantiate() as RaceScene
		scene.config = cfg
		add(scene)
		for i: int in 600:
			if scene.race != null and scene.player != null:
				break
			await frames(1)
		check(scene.race != null and scene.player != null and scene.player_ai != null, tag + "the race built")
		if scene.race != null and scene.player_ai != null:
			BOT.attach_drift_assist(scene, dp)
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
			var score: float = scene.race.drift_score_now()
			print("drift_harbour %d bodies: score %.0f stuck %d resets %d tp %d" % [bodies, score, scene.player_ai.stuck_count, scene.player_ai.reset_count, teleports])
			check(scene.race.state == RaceManager.State.FINISHED, tag + "the session finished")
			check(scene.player_ai.stuck_count == 0, tag + "no stuck recovery (stuck=%d)" % scene.player_ai.stuck_count)
			check(scene.player_ai.reset_count == 0, tag + "no reset onto the line (resets=%d)" % scene.player_ai.reset_count)
			check(teleports == 0, tag + "no teleport (%d)" % teleports)
			# The fix must not stop the drifting: the session still earns at least the 1-star score of the event.
			check(score >= float((EventCatalog.find(EVENT)["star_scores"] as Array)[2]), tag + "drift score %.0f under the 1-star gate" % score)
			metric("drift_harbour_score" + ("" if bodies == 0 else "_%d" % bodies), roundi(score))
			metric("drift_harbour_stuck" + ("" if bodies == 0 else "_%d" % bodies), scene.player_ai.stuck_count)
			metric("drift_harbour_teleports" + ("" if bodies == 0 else "_%d" % bodies), teleports)
		scene.queue_free()
		await frames(5)
	tree.root.world_3d = prev_world
	GameState.open_profile(prev)
	for p2: String in [SAVE, SAVE + ".bak", SAVE + ".tmp"]:
		if FileAccess.file_exists(p2):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p2))
