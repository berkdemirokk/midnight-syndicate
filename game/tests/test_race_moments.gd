extends "res://tests/test_case.gd"
## Round 2 race moments: knockdown, slipstream, slow motion safety (race/knockdown.gd, slipstream.gd, slow_mo.gd).

const SCENE_PATH: String = "res://race/race_scene.tscn"
const MISSING_PATH: String = "res://missing.tscn"


func _cfg(opponents: int = 1) -> RaceConfig:
	var c := RaceConfig.new()
	c.autopilot = true
	c.laps = 1
	c.opponent_count = opponents
	c.track_scene = MISSING_PATH
	c.car_scene = MISSING_PATH
	return c


func _scene(cfg: RaceConfig) -> RaceScene:
	var scene: RaceScene = (load(SCENE_PATH) as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	add(scene)
	return scene


func _wait_racing(scene: RaceScene) -> void:
	for i: int in 60 * 20:
		await frames(1)
		if scene.race != null and scene.race.state == RaceManager.State.RACING and scene.player.speed_kmh > 40.0:
			return


func test_hard_hit_knocks_a_rival_down_and_it_drives_again() -> void:
	var old_rm: String = Settings.reduced_motion
	Settings.reduced_motion = "off"  # headless runs far faster than real time: no slow motion under the timers
	var scene: RaceScene = _scene(_cfg())
	await _wait_racing(scene)
	var kd: Knockdown = scene.find_child("Knockdown", true, false) as Knockdown
	check(kd != null, "race scene has no Knockdown node")
	if kd == null:
		await cleanup([scene])
		return
	var rival: ArcadeCar = kd.rivals[0]
	var ai: AIDriver = rival.get_node("AIDriver") as AIDriver
	var nitro0: float = 0.2
	scene.player.nitro_amount = nitro0
	check(not kd.check_hit(rival, Knockdown.MIN_CLOSING_MS - 2.0, 6.0, 140.0), "a rub knocked the rival down")
	check(not kd.check_hit(rival, 12.0, 6.0, 60.0), "a hit at 60 km/h knocked the rival down")
	check(not kd.check_hit(rival, 12.0, 0.5, 140.0), "a rival ramming the player counted as a knockdown")
	check(kd.check_hit(rival, 12.0, 6.0, 140.0), "a hard hit did not knock the rival down")
	var side := (rival.global_position - scene.player.global_position).dot(scene.player.global_basis.x)
	check(rival.angular_velocity.y * side <= 0.0, "knockdown turned the rival into the player")
	check(Knockdown.DOWN_S < 2.0, "driver must have time to recover inside two seconds")
	check(not ai.enabled and kd.is_down(rival), "the knocked rival still drives")
	check(scene.player.nitro_amount >= nitro0 + Knockdown.NITRO_REWARD - 0.01, "no nitro reward")
	check(not kd.check_hit(rival, 12.0, 6.0, 140.0), "a second knockdown inside the cooldown")
	await frames(int((Knockdown.DOWN_S + 0.3) * 60.0))
	check(ai.enabled and not kd.is_down(rival), "the rival never got its AI back")
	await frames(60 * 3)
	check(rival.speed_kmh > 30.0, "the rival is still standing %.0f km/h, 3 s after its knockdown" % rival.speed_kmh)
	Settings.reduced_motion = old_rm
	await cleanup([scene])


func test_closing_speed_is_the_player_towards_the_rival() -> void:
	var n := Vector3(0.0, 0.0, -1.0)
	check_range(Knockdown.closing_ms(Vector3(0, 0, -40), Vector3(0, 0, -30), n), 9.9, 10.1, "rear hit closing")
	check_range(Knockdown.closing_ms(Vector3(0, 0, -30), Vector3(0, 0, -30), n), -0.1, 0.1, "same speed closing")


func test_time_scale_is_one_after_pause_retry_and_exit() -> void:
	var scene: RaceScene = _scene(_cfg())
	await _wait_racing(scene)
	var sm: SlowMo = scene.find_child("SlowMo", true, false) as SlowMo
	check(sm != null, "race scene has no SlowMo node")
	if sm == null:
		await cleanup([scene])
		return
	check(sm.trigger(0.35, 5.0, 0.25, true), "slow motion refused at reduced motion high")
	check(is_equal_approx(Engine.time_scale, 0.35), "time scale not lowered")
	check(not sm.trigger(0.35, 1.0), "a second moment inside the gap started")
	tree.paused = true
	await tree.process_frame
	await tree.process_frame
	tree.paused = false
	check(Engine.time_scale == 1.0, "time scale left at %.2f after a pause" % Engine.time_scale)
	sm = scene.find_child("SlowMo", true, false) as SlowMo
	sm.trigger(0.35, 5.0, 0.25, true)
	scene.retry()
	await frames(30)
	check(Engine.time_scale == 1.0, "time scale left at %.2f after retry" % Engine.time_scale)
	sm = scene.find_child("SlowMo", true, false) as SlowMo
	check(sm != null, "retry built no new SlowMo")
	sm.trigger(0.35, 5.0, 0.25, true)
	await cleanup([scene])
	check(Engine.time_scale == 1.0, "time scale left at %.2f after leaving the race" % Engine.time_scale)
	Engine.time_scale = 1.0


func test_player_pace_survives_moments_and_resets_outside_racing() -> void:
	var cfg := _cfg(0)
	cfg.autopilot = false
	var scene := _scene(cfg)
	for i: int in 600:
		await frames(1)
		if scene.race != null and scene.race.state == RaceManager.State.RACING:
			break
	var sm := scene.find_child("SlowMo", true, false) as SlowMo
	check(is_equal_approx(Engine.time_scale, 0.8), "offline player gets 25% more reaction time")
	var t0 := scene.race.race_time
	await frames(120)
	check_range(scene.race.race_time - t0, 1.56, 1.64, "simulation seconds in 120 physics ticks")
	sm.trigger(0.35, 1.0, 0.25, true)
	sm.restore()
	check(is_equal_approx(Engine.time_scale, 0.8), "moment restores race pace")
	tree.paused = true
	await tree.process_frame
	await tree.process_frame
	check(Engine.time_scale == 1.0, "pause menu runs at normal speed")
	tree.paused = false
	await frames(2)
	check(is_equal_approx(Engine.time_scale, 0.8), "resume restores race pace")
	scene._set_results_up(true)
	check(Engine.time_scale == 1.0, "results at normal speed")
	scene._set_results_up(false)
	check(is_equal_approx(Engine.time_scale, 0.8), "replay matches offline player pace")
	await cleanup([scene])
	check(Engine.time_scale == 1.0, "leaving mid-race restores normal speed")


func test_no_slow_motion_with_reduced_motion() -> void:
	var sm := SlowMo.new()
	add(sm)
	var old: String = Settings.reduced_motion
	Settings.reduced_motion = "off"
	check(not sm.trigger(0.35, 1.0), "slow motion with reduced motion off")
	Settings.reduced_motion = "low"
	check(not sm.trigger(0.35, 1.0), "slow motion with reduced motion low")
	Settings.reduced_motion = old
	check(Engine.time_scale == 1.0, "time scale changed")
	await cleanup([sm])


func test_no_knockdown_in_a_net_race() -> void:
	var cfg: RaceConfig = _cfg(0)
	cfg.net_hold_grid = true
	var scene: RaceScene = _scene(cfg)
	await frames(30)
	check(scene.find_child("Knockdown", true, false) == null, "a net race has a Knockdown node")
	check(scene.find_child("Slipstream", true, false) == null, "a net race has a Slipstream node")
	await cleanup([scene])
	var session: Node = tree.root.get_node_or_null("NetSession")  # a net race makes it on the root
	if session != null:
		session.free()


func test_slipstream_pushes_behind_a_rival_and_not_beside_it() -> void:
	var fwd := Vector3(0, 0, -1)
	var right := Vector3(1, 0, 0)
	check(Slipstream.in_draft(Vector3(0.5, 0, -10), fwd, right, 150.0), "10 m behind at 150 km/h is not a draft")
	check(not Slipstream.in_draft(Vector3(3.0, 0, -10), fwd, right, 150.0), "3 m to the side is a draft")
	check(not Slipstream.in_draft(Vector3(0.0, 0, -3), fwd, right, 150.0), "3 m behind is a draft")
	check(not Slipstream.in_draft(Vector3(0.0, 0, -30), fwd, right, 150.0), "30 m behind is a draft")
	check(not Slipstream.in_draft(Vector3(0.0, 0, -10), fwd, right, 100.0), "100 km/h is a draft")
	var scene: RaceScene = _scene(_cfg())
	await _wait_racing(scene)
	var sl: Slipstream = scene.find_child("Slipstream", true, false) as Slipstream
	check(sl != null, "race scene has no Slipstream node")
	if sl == null:
		await cleanup([scene])
		return
	var p: ArcadeCar = scene.player
	var rival: ArcadeCar = sl.rivals[0]
	var ai: AIDriver = rival.get_node("AIDriver") as AIDriver
	ai.enabled = false  # a parked stand-in: the rival stays where the test puts it
	rival.freeze = true
	var xf: Transform3D = p.global_transform
	var f: Vector3 = -xf.basis.z.normalized()
	var r: Vector3 = xf.basis.x.normalized()
	p.linear_velocity = f * 45.0  # 162 km/h
	p.nitro_amount = 0.1
	rival.global_position = xf.origin + f * 12.0
	for i: int in 45:
		p.linear_velocity = f * 45.0
		rival.global_position = p.global_position + f * 12.0
		await tree.physics_frame
	check(sl.active, "no slipstream push 12 m behind a rival after 0.75 s")
	check(p.nitro_amount > 0.1, "no extra nitro in the draft")
	var gain: float = p.linear_velocity.dot(f) - 45.0
	check(gain > -3.0, "speed collapsed in the draft")
	# Beside the rival: after the grace the push is gone.
	sl._grace = 0.0
	sl._t = 0.0
	for i: int in 5:
		p.linear_velocity = f * 45.0
		rival.global_position = p.global_position + f * 12.0 + r * 4.0
		await tree.physics_frame
	check(not sl.active and sl.fill == 0.0, "slipstream on while the rival is 4 m to the side")
	await cleanup([scene])
