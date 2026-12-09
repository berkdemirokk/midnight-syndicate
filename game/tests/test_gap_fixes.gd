extends "res://tests/test_case.gd"
## Gap audit 2026-12-09 code fixes (docs/release/GAP_AUDIT_2026-12-09.md), one test group per audit row.
## Runs on the development circuit (missing track/car paths force the fallbacks). Run at --fixed-fps 60.

const SCENE_PATH: String = "res://race/race_scene.tscn"
const MISSING_PATH: String = "res://does_not_exist/none.tscn"
const SETTLE_FRAMES: int = 6


func _cfg(opponents: int = 1) -> RaceConfig:
	var c := RaceConfig.new()
	c.autopilot = true
	c.laps = 1
	c.opponent_count = opponents
	c.track_scene = MISSING_PATH
	c.car_scene = MISSING_PATH
	return c


func _make_scene(cfg: RaceConfig) -> RaceScene:
	var scene: RaceScene = (load(SCENE_PATH) as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	add(scene)
	return scene


# --- Row 2: retry frees the old world before building the new race ---------------------------------------------------

func test_row2_retry_never_keeps_two_worlds() -> void:
	var scene: RaceScene = _make_scene(_cfg())
	await frames(SETTLE_FRAMES)
	var old_world: Node = scene._world
	var old_race: RaceManager = scene.race
	check(old_world != null and old_race != null, "first race was not built")
	scene.retry()
	scene.retry()  # a double tap while the old world is still being freed must not build twice
	var overlap: bool = false
	for i: int in SETTLE_FRAMES:
		await tree.process_frame
		if scene._world != null and is_instance_valid(old_world):
			overlap = true
		await tree.physics_frame
		if scene._world != null and is_instance_valid(old_world):
			overlap = true
	check(not overlap, "the new world was built while the old one still existed")
	check(not is_instance_valid(old_world), "old world was not freed")
	check(scene.race != null and scene.race != old_race, "retry did not build a new race")
	check(scene.race != null and scene.race.state == RaceManager.State.GRID, "retried race did not start at GRID")
	var worlds: int = 0
	for c: Node in scene.get_children():
		if c is Node3D and c.find_children("*", "Track", true, false).size() > 0:
			worlds += 1
	check(worlds == 1, "expected one world under the race scene, found %d" % worlds)
	await cleanup([scene])


func test_row2_pause_restart_still_works() -> void:
	var scene: RaceScene = _make_scene(_cfg())
	await frames(SETTLE_FRAMES)
	var old_race: RaceManager = scene.race
	scene.pause_menu.pause()
	check(tree.paused, "pause menu did not pause the tree")
	scene.pause_menu._on_restart()
	for i: int in SETTLE_FRAMES:
		await tree.process_frame
	check(not tree.paused, "restart left the tree paused")
	check(scene.race != null and scene.race != old_race, "pause restart did not build a new race")
	check(scene.race != null and scene.race.state == RaceManager.State.GRID, "pause restart did not start at GRID")
	await cleanup([scene])


func test_row2_unused_preloaded_track_is_released() -> void:
	# A preload for another track (or any preload when the race does not use it) must not stay pinned.
	var other: PackedScene = PackedScene.new()
	other.take_over_path("res://does_not_exist/other_track.tscn")
	RaceScene.preloaded_track = other
	var scene: RaceScene = _make_scene(_cfg())
	await frames(2)
	check(RaceScene.preloaded_track == null, "race kept an unused preloaded track")
	RaceScene.preloaded_track = other
	scene.retry()
	check(RaceScene.preloaded_track == null, "retry kept a preloaded track")
	await frames(SETTLE_FRAMES)
	RaceScene.preloaded_track = other
	await cleanup([scene])
	check(RaceScene.preloaded_track == null, "leaving the race kept a preloaded track")
	RaceScene.preloaded_track = null

