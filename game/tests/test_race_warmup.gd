extends "res://tests/test_case.gd"
## RaceWarmup: the route plan covers the route within the step cap, the light states fit the lamps the car has, and the
## node issues one job per (step, state), holds the scene's grid timer, hands over to the scene's camera, restores the
## frame cap and frees itself.

class StubTrack extends Node3D:
	var length: float = 900.0

	func get_point_at(offset: float) -> Vector3:
		return Vector3(offset, 0.0, 0.0)

	func get_point_ahead(offset: float, distance: float) -> Vector3:
		return get_point_at(offset + distance)


class StubScene extends Node:
	var _grid_t: float = 0.5
	var cars: Array = []
	var player: Node3D = null
	var camera: Camera3D = null
	var config_used: RaceConfig = null


func test_plan_covers_route_and_respects_cap() -> void:
	var p: PackedFloat32Array = RaceWarmup.plan(900.0, 30.0, 240)
	check(p.size() == 30, "900 m at 30 m steps is 30 views, got %d" % p.size())
	check(is_equal_approx(p[0], 0.0) and p[p.size() - 1] < 900.0 and p[p.size() - 1] > 850.0, "plan spans the route")
	var capped: PackedFloat32Array = RaceWarmup.plan(100000.0, 30.0, 240)
	check(capped.size() == 240, "cap holds, got %d" % capped.size())
	check(is_equal_approx(capped[1] - capped[0], 100000.0 / 240.0), "capped plan is thinned evenly")
	check(RaceWarmup.plan(0.0).is_empty(), "no route, no views")


func test_plan_extra_finds_classes_off_the_centre_line() -> void:
	var track := StubTrack.new()
	add(track)
	var base: PackedFloat32Array = RaceWarmup.plan(track.length)
	var none: Array[Vector2] = RaceWarmup.plan_extra(track, [], [], base, 10)
	check(none.is_empty(), "no lamps and no probes, no extra views")
	var lamp: Array[Vector4] = [Vector4(100.0, 1.0, 3.5, 1.5)]  ## only a car in the right lane meets it
	var extra: Array[Vector2] = RaceWarmup.plan_extra(track, lamp, [], base, 10)
	check(not extra.is_empty(), "a lamp only the right lane reaches adds a view")
	var lane_view: bool = false
	for e: Vector2 in extra:
		check(absf(e.x - 100.0) < 14.0, "extra view sits at the lamp, got %s" % e)
		lane_view = lane_view or e.y > 0.0
	check(lane_view, "one extra view is in the lamp's lane")
	var spot: Array[Vector4] = [Vector4(200.0, 6.0, 3.5, 12.0), Vector4(0.0, -1.0, 0.0, 0.5)]  ## a lamp head shining straight down
	var se: Array[Vector2] = RaceWarmup.plan_extra(track, [], [], base, 10, spot)
	check(not se.is_empty() and absf(se[0].x - 200.0) < 14.0, "a world spot adds a view where its cone meets the road, got %s" % [se])
	var probe: Array[AABB] = [AABB(Vector3(400.0, -1.0, 2.0), Vector3(40.0, 4.0, 4.0))]  ## beside the road
	var pe: Array[Vector2] = RaceWarmup.plan_extra(track, [], probe, base, 1)
	check(pe.size() == 1 and pe[0].x > 390.0 and pe[0].x < 450.0, "probe edge adds one capped view, got %s" % [pe])
	await cleanup([track])


func test_states_follow_the_lamps() -> void:
	var night: Array[Vector4i] = RaceWarmup.states_for(true, true, true)
	check(night.has(Vector4i(2, 1, 0, 1)) and night.has(Vector4i(2, 1, 1, 1)), "player with and without nitro")
	check(night.has(Vector4i(0, 0, 0, 0)), "idle rival state")
	check(night.has(Vector4i(1, 0, 0, 0)), "one spot state")
	var day: Array[Vector4i] = RaceWarmup.states_for(false, false, false)
	for s: Vector4i in day:
		check(s.x == 0 and s.y == 0 and s.w == 0, "day race has no spots, underglow or fill: %s" % s)
	check(day.size() == 2, "day keeps idle and nitro only, got %d" % day.size())
	for i: int in night.size():
		check(not night.slice(i + 1).has(night[i]), "no duplicate state %s" % night[i])


func test_runs_every_job_holds_and_frees() -> void:
	var cap: int = Engine.max_fps
	var host: Node = add(Node.new())
	var track := StubTrack.new()
	host.add_child(track)
	var scene := StubScene.new()
	host.add_child(scene)
	var w: RaceWarmup = RaceWarmup.start(host, track, scene)
	var expected: PackedFloat32Array = RaceWarmup.plan(track.length)
	await frames(2)
	check(is_instance_valid(w) and not w.finished, "still running after 2 frames")
	check(scene._grid_t < -1.0e8, "grid timer held while the warm-up runs")
	var jobs: int = expected.size() * RaceWarmup.states_for(false, false, false).size()
	var seen := PackedFloat32Array()
	for i: int in jobs + 6:
		await frames(1)
		if is_instance_valid(w):
			seen = w.steps_visited
			check(w.jobs_done <= jobs, "never more jobs than planned")
	check(not is_instance_valid(w), "warm-up frees itself")
	var in_order: PackedFloat32Array = seen.duplicate()
	in_order.sort()
	check(in_order == expected, "every planned offset visited once (%d of %d)" % [seen.size(), expected.size()])
	check(scene._grid_t >= 0.0 and scene._grid_t <= RaceScene.GRID_BEAT_S - RaceWarmup.MIN_BEAT_S + 0.001, "grid timer released with a bounded credit, got %f" % scene._grid_t)
	check(Engine.max_fps == cap, "frame cap restored")
	check(host.get_node_or_null("RaceWarmup") == null, "no warm-up node left under the host")
	await cleanup([host])


## A phone draws at most 60 views a second, so guard_s can cut a long night lap: what was drawn by then must span all of it.
func test_a_cut_warm_up_still_spans_the_lap() -> void:
	var w := RaceWarmup.new()
	w._offsets = RaceWarmup.plan(2589.0)
	w._states = RaceWarmup.states_for(true, true, true)
	w._plan_jobs()
	check(w._job_s.size() == w._offsets.size() * w._states.size(), "every step under every state, got %d jobs" % w._job_s.size())
	for cut: Vector2 in [Vector2(0.54, 125.0), Vector2(0.3, 245.0)]:  # share of the jobs done, largest gap allowed (m)
		var drawn: Array = Array(w._job_s.slice(0, int(cut.x * w._job_s.size())))
		drawn.append(2589.0)
		drawn.sort()
		var gap: float = 0.0
		for i: int in range(1, drawn.size()):
			gap = maxf(gap, float(drawn[i]) - float(drawn[i - 1]))
		check(gap > 1.0 and gap <= cut.y, "cut at %.0f %%: the largest gap is %.0f m" % [cut.x * 100.0, gap])
	w.free()


func test_card_goes_on_from_the_loading_screen() -> void:
	var host: Node = add(Node.new())
	var track := StubTrack.new()
	host.add_child(track)
	var scene := StubScene.new()
	scene.config_used = EventCatalog.config_for("maslak_sprint")
	host.add_child(scene)
	LoadingScreen.warmup_from = LoadingScreen.LOAD_SHARE
	LoadingScreen.last_tip = 3
	var w: RaceWarmup = RaceWarmup.start(host, track, scene)
	await frames(2)
	var card: LoadingScreen = w._screen
	check(card != null and (card.get("_track") as Label).text == I18n.t("place.maslak"), "the warm-up shows the loading screen's card")
	check((card.get("_tip_label") as Label).text == I18n.t("menu.tip_4"), "with the same tip")
	var p: float = float(card.get("_progress"))
	check(p >= LoadingScreen.LOAD_SHARE and p < 0.6, "the bar goes on from the load's share, got %.2f" % p)
	check(is_zero_approx(LoadingScreen.warmup_from), "the next race opened without a loading screen starts from zero")
	await cleanup([host])


func test_guard_stops_a_slow_warm_up() -> void:
	var host: Node = add(Node.new())
	var track := StubTrack.new()
	track.length = 1.0e6
	host.add_child(track)
	var old_guard: float = RaceWarmup.guard_s
	RaceWarmup.guard_s = 0.05
	var w: RaceWarmup = RaceWarmup.start(host, track, null)
	await frames(30)
	RaceWarmup.guard_s = old_guard
	check(not is_instance_valid(w), "the guard ends a warm-up that cannot finish in time")
	await cleanup([host])


func test_early_free_and_restart_restore_vsync_and_cap() -> void:
	var cap: int = Engine.max_fps
	var vs: DisplayServer.VSyncMode = DisplayServer.window_get_vsync_mode()
	var host: Node = add(Node.new())
	var track := StubTrack.new()
	host.add_child(track)
	var scene := StubScene.new()
	host.add_child(scene)
	var w1: RaceWarmup = RaceWarmup.start(host, track, scene)
	await frames(2)
	var w2: RaceWarmup = RaceWarmup.start(host, track, scene)  ## restart mid warm-up
	await frames(2)
	check(not is_instance_valid(w1), "old warm-up ended by the restart")
	check(host.get_children().filter(func(n: Node) -> bool: return n is RaceWarmup).size() == 1, "one warm-up at a time")
	w2.free()  ## race left mid warm-up: no _finish
	check(Engine.max_fps == cap, "frame cap restored after early free, got %d" % Engine.max_fps)
	check(DisplayServer.window_get_vsync_mode() == vs, "vsync restored after early free")
	await cleanup([host])


func test_rig_has_a_second_ghost_set_ahead() -> void:
	var src := MeshInstance3D.new()
	src.mesh = BoxMesh.new()
	var specs: Array[Dictionary] = [{"src": src, "xf": Transform3D.IDENTITY}]
	var rig := Node3D.new()
	RaceWarmup._build_rig(rig, specs, [] as Array[Light3D], null)
	check(rig.get_child_count() == 3, "two ghost sets plus the fade set, got %d" % rig.get_child_count())
	check(is_equal_approx((rig.get_child(1) as Node3D).position.z, -RaceWarmup.AHEAD_M), "second set sits AHEAD_M in front (-Z)")
	RaceWarmup.ahead_set = false
	var rig2 := Node3D.new()
	RaceWarmup._build_rig(rig2, specs, [] as Array[Light3D], null)
	RaceWarmup.ahead_set = true
	check(rig2.get_child_count() == 2, "--noahead keeps one set plus the fade set")
	src.free()
	rig.free()
	rig2.free()


func test_rig_duplicates_lamps_with_kind_and_scaled_reach() -> void:
	var host: Node3D = add(Node3D.new()) as Node3D
	var player := Node3D.new()
	host.add_child(player)
	var omni := OmniLight3D.new()
	omni.omni_range = 3.0
	var spot := SpotLight3D.new()
	spot.spot_range = 10.0
	spot.spot_angle = 20.0
	player.add_child(omni)
	player.add_child(spot)
	var src := MeshInstance3D.new()
	src.mesh = BoxMesh.new()
	var specs: Array[Dictionary] = [{"src": src, "xf": Transform3D.IDENTITY}]
	var lamps: Array[Light3D] = [omni, spot]
	var rig := Node3D.new()
	host.add_child(rig)
	RaceWarmup._build_rig(rig, specs, lamps, player)
	check(rig.get_child_count() == 5, "2 ghost sets, the fade set and 2 lamps, got %d" % rig.get_child_count())
	var seen_omni: bool = false
	var seen_spot: bool = false
	for c: Node in rig.get_children():
		if c is OmniLight3D:
			seen_omni = true
			check(c.has_meta("warm_kind") and str(c.get_meta("warm_kind")) == "under", "omni copy tagged under")
			check(is_equal_approx((c as OmniLight3D).omni_range, 3.0 * RaceWarmup.REACH_SCALE), "omni reach scaled")
		elif c is SpotLight3D:
			seen_spot = true
			check(str(c.get_meta("warm_kind", "")) == "head", "spot copy tagged head")
			check(is_equal_approx((c as SpotLight3D).spot_range, 10.0 * RaceWarmup.REACH_SCALE), "spot reach scaled")
	check(seen_omni and seen_spot, "both lamp kinds present in the rig")
	src.free()
	await cleanup([host])


## The first nitro and the first hit must not compile on iPhone (lead, 2026-12-08): during the warm-up every player FX
## material draws on the rig, in front of the warm-up camera.
func test_warm_up_draws_every_car_fx_material() -> void:
	var host: Node = add(Node.new())
	var track := StubTrack.new()
	host.add_child(track)
	var scene := StubScene.new()
	host.add_child(scene)
	var w: RaceWarmup = RaceWarmup.start(host, track, scene)
	await frames(3)
	var fx: FxWarm = w.find_child("FxWarm", true, false) as FxWarm
	check(fx != null and fx.get_parent() == w._rig, "no FxWarm on the warm-up rig")
	if fx != null:
		check(fx.flames.is_emitting(), "nitro flame not drawn")
		check(fx.trail.is_showing() and fx.trail._im.get_surface_count() > 0, "air trail not drawn")
		check(fx.sparks.burst_count > 0, "sparks not burst")  # a one-shot emitter's flag is not reliable headless
		check(fx.sparks._debris.visible and fx.sparks._debris.emitting, "debris not drawn")
		check(fx.smoke._emitters[0].emitting and fx.smoke._emitters[1].emitting, "tyre smoke not drawn")
		var to_fx: Vector3 = fx.global_position - w._cam.global_position
		check(to_fx.dot(-w._cam.global_basis.z) > 1.0, "FX sit behind the warm-up camera: culled, nothing compiles")
	await cleanup([host])


## thin(): every stride-th view stays, and a view in between stays only when the light-class pattern there is new (here: the one
## view next to the only lamp), so a stretch that looks like a kept one is not flown twice.
func test_thin_keeps_every_stride_view_and_new_patterns() -> void:
	var track := StubTrack.new()
	var base: PackedFloat32Array = RaceWarmup.plan(track.length)  # 15 views, 60 m apart
	var lamps: Array[Vector4] = [Vector4(300.0, 3.0, 0.0, 20.0)]
	var none_p: Array[AABB] = []
	var none_s: Array[Vector4] = []
	var thin: PackedFloat32Array = RaceWarmup.thin(track, base, 2, lamps, none_p, none_s)
	check(thin.has(0.0) and thin.has(120.0) and thin.has(840.0), "every second view stays")
	check(thin.has(300.0), "the view that is the only one under the lamp stays")
	check(not thin.has(60.0) and not thin.has(180.0), "a view like its kept neighbours goes")
	check(thin.size() == 9, "8 even views and the lamp view, got %d" % thin.size())
	check(RaceWarmup.thin(track, base, 1, lamps, none_p, none_s) == base, "stride 1 keeps everything")
	track.free()
