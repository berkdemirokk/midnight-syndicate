extends "res://devtools/capture_scenario.gd"
## Rival nitro on the wet Bogaz night road: real race, autopilot player behind the pack. RIVAL_SHOT_S after GO every
## rival's nitro flames are switched on (as the AI does on a straight) and two shots are taken back to back:
## rival_nitro_pool (the NitroPool road glow rivals have instead of a light) and rival_nitro_none (pools hidden: the
## 014cc1f3 look). Run with --rivallight to build the old rival OmniLight (5beffe7b look), shot rival_nitro_light.
##   godot --path game --audio-driver Dummy --resolution 1920x1080 --position 20000,0 res://devtools/capture_boot.tscn -- --capture=rival_nitro --preset=high

const SCENE: String = "res://race/race_scene.tscn"
const TRACK: String = "res://world/istanbul_bogaz/istanbul_bogaz.tscn"
const CAR_SCENE: String = "res://vehicles/noctra_sable/noctra_sable.tscn"
const CAR_SPEC: String = "res://vehicles/specs/noctra_sable.tres"
const RIVAL_SHOT_S: float = 6.0
const GUARD_MS: int = 150000


func run() -> void:
	var light: bool = OS.get_cmdline_user_args().has("--rivallight")
	NitroFlame.diag_rival_light = light
	var cfg := RaceConfig.new()
	cfg.use_garage_paint = false
	cfg.autopilot = true
	cfg.opponent_count = 5
	cfg.track_scene = TRACK
	cfg.car_scene = CAR_SCENE
	cfg.car_spec_path = CAR_SPEC
	cfg.time_of_day = "night"
	var scene: RaceScene = (load(SCENE) as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	tree.root.add_child(scene)
	var started: int = Time.get_ticks_msec()
	while scene.race == null or scene.race.state != RaceManager.State.RACING:
		await cap.wait_frames(1)
		if Time.get_ticks_msec() - started > GUARD_MS:
			cap.fail("rival_nitro: race never reached RACING")
			return
	await cap.wait_seconds(RIVAL_SHOT_S)
	var flames: Array[NitroFlame] = []
	for c: ArcadeCar in scene.cars:
		if c == scene.player:
			continue
		for n: Node in c.get_children():
			if n is CarFx:
				flames.append((n as CarFx).flames)
	if flames.is_empty():
		cap.fail("rival_nitro: no rival CarFx found")
		return
	for f: NitroFlame in flames:
		f.set_active(true)
	await cap.wait_frames(3)
	if light:
		await cap.shot("rival_nitro_light")
		return
	await cap.shot("rival_nitro_pool")
	for f: NitroFlame in flames:
		var pool: Node3D = f.get_node_or_null("NitroPool") as Node3D
		if pool != null:
			pool.visible = false
	await cap.wait_frames(1)
	await cap.shot("rival_nitro_none")
