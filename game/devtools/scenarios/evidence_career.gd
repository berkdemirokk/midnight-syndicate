extends "res://devtools/capture_scenario.gd"
## Career evidence from real finished races on a throwaway profile (autopilot player, real rival names):
##   results_first_win      the first career race won on a new profile: results with the goal and milestone toast
##   map_under_attack       the city map after 12 more career races: district 1 is challenged back
##   results_defended       the defence race (the district's boss race) won in a fast car
##   results_lost           the next defence lost in the slow classic
## Options: --only=results stops after the first shot (the store results frame; use --phone --size=2868x1320 and
## --lang=tr|en), --phone uses the phone layout.

const RACE: String = "res://race/race_scene.tscn"
const MAP: String = "res://ui/menus/district_map.tscn"
const PROFILE: String = "user://capture_evidence_career.json"
const FIRST_EVENT: String = "ortakoy_night"
const FAST_CAR: String = "kestrel_vanta"
const SLOW_CAR: String = "atmaca_modified"
const RACE_MAX_S: float = 420.0
const RESULTS_SETTLE_S: float = 1.6  ## the toast is up and the cash count has run


func run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	GameState.open_profile(PROFILE)
	GameState.reset_profile()
	GameState.set_onboarded()
	MSTheme.set_phone("--phone" in args)
	await _race(FIRST_EVENT, 0.97, "results_first_win")
	if "--only=results" not in args:
		for id: String in DistrictCatalog.qualifiers(1):
			GameState.record_result(id, 70.0, 1)
		GameState.add_rep(DistrictCatalog.rep_needed(1))
		GameState.record_result(DistrictCatalog.boss_id(1), 120.0, 1)
		_hold_until_attacked()
		var map: Node = await cap.load_scene(MAP)
		await cap.wait_frames(40)
		await cap.shot("map_under_attack")
		map.queue_free()  # or it shows through the races that follow
		await cap.wait_frames(2)
		GameState.own_car(FAST_CAR)
		GameState.select_car(FAST_CAR)
		await _race(DistrictCatalog.boss_id(1), 0.99, "results_defended")
		_hold_until_attacked()
		GameState.own_car(SLOW_CAR)
		GameState.select_car(SLOW_CAR)
		await _race(DistrictCatalog.boss_id(1), 0.85, "results_lost")
	MSTheme.set_phone(false)
	for p: String in [PROFILE, PROFILE + ".bak", PROFILE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


## Career results until the crew challenges district 1 back (DistrictCatalog.DEFENCE_AFTER_RACES finished races).
func _hold_until_attacked() -> void:
	var guard: int = 0
	while not DistrictCatalog.under_attack(1) and guard < 40:
		GameState.record_result("wharf_sprint", 70.0, 1)
		guard += 1
	if not DistrictCatalog.under_attack(1):
		cap.fail("district 1 never came under attack (owned: %s)" % str(GameState.owned_districts()))


## One real race of a career event with the autopilot player; the shot is the results screen.
func _race(event_id: String, skill: float, shot_name: String) -> void:
	var cfg: RaceConfig = EventCatalog.config_for(event_id)
	cfg.autopilot = true
	cfg.autopilot_skill = skill
	var scene: RaceScene = (load(RACE) as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	tree.root.add_child(scene)
	var waited: float = 0.0
	while waited < RACE_MAX_S and (scene.race == null or scene.race.state != RaceManager.State.FINISHED):
		await cap.wait_seconds(0.25)
		waited += 0.25
	if scene.race == null or scene.race.state != RaceManager.State.FINISHED:
		cap.fail("%s: the race did not finish in %d s" % [event_id, int(RACE_MAX_S)])
	else:
		await cap.wait_seconds(RESULTS_SETTLE_S)
		await cap.shot(shot_name)
	scene.queue_free()
	await cap.wait_frames(10)
