extends "res://devtools/capture_scenario.gd"
## Results screens of two district defence races on a throwaway profile, both from real GameState.record_result calls:
## "defended" (district 1 held: the defence boss race won) and "lost" (the next defence race finished second, district 1
## goes to the rival crew). Each screen shows the matching district line under the title. Desktop, Turkish and English.

const Mock = preload("res://devtools/scenarios/ui_results_mock.gd")
const MockRace = preload("res://devtools/scenarios/ui_mock_race.gd")
const SCENE: String = "res://ui/menus/results_screen.tscn"
const SETTLE_FRAMES: int = 30
const COUNT_FRAMES: int = 90
const DESKTOP_W: int = 1920
const DESKTOP_H: int = 1080
const PROFILE: String = "user://capture_results_defence.json"


func run() -> void:
	GameState.open_profile(PROFILE)
	GameState.reset_profile()
	var boss: String = DistrictCatalog.boss_id(1)
	var rivals: Array[String] = DistrictCatalog.qualifiers(2)
	if rivals.is_empty():
		cap.fail("district 2 has no qualifier races to run")
		return
	# Conquest of district 1, then DEFENCE_AFTER_RACES career races so the crew challenges it.
	for id: String in DistrictCatalog.qualifiers(1):
		GameState.record_result(id, 70.0, 1)
	GameState.record_result(boss, 120.0, 1)
	_run_races(rivals)
	var defended: Dictionary = GameState.record_result(boss, 118.0, 1)  # the defence race won
	if int(defended.get("defended", 0)) != 1:
		cap.fail("defence race was not recorded as defended: %s" % str(defended))
		return
	_run_races(rivals)
	var lost: Dictionary = GameState.record_result(boss, 124.0, 2)  # the next defence race lost
	if int(lost.get("lost", 0)) != 1:
		cap.fail("defence race was not recorded as lost: %s" % str(lost))
		return
	var backdrop: CanvasLayer = MockRace.make_backdrop()
	tree.root.add_child(backdrop)
	for lang: String in ["tr", "en"]:
		Settings.set_language(lang)
		MSTheme.set_phone(false)
		cap.set_size(DESKTOP_W, DESKTOP_H)
		await _show(defended, "defended", lang, 1)
		await _show(lost, "lost", lang, 2)
	Settings.set_language("en")
	for p: String in [PROFILE, PROFILE + ".bak", PROFILE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


## Finished career races elsewhere, second place each time, so the district's defence count reaches its limit.
func _run_races(rivals: Array[String]) -> void:
	for i: int in DistrictCatalog.DEFENCE_AFTER_RACES:
		GameState.record_result(rivals[i % rivals.size()], 80.0, 2)


func _show(rewards: Dictionary, tag: String, lang: String, player_pos: int) -> void:
	var screen: ResultsScreen = await cap.load_scene(SCENE) as ResultsScreen
	screen.set_event_id(DistrictCatalog.boss_id(1))
	screen.show_results(_results(player_pos), rewards)
	await cap.wait_frames(COUNT_FRAMES)
	await cap.shot("%s_%dx%d_%s" % [tag, DESKTOP_W, DESKTOP_H, lang])


func _results(player_pos: int) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	for i: int in Mock.NAMES.size():
		results.append({
			"name": Mock.NAMES[i], "position": i + 1,
			"total_time": Mock.BASE_TIME_S + float(i) * Mock.GAP_STEP_S,
			"best_lap": Mock.BEST_BASE_S + float(i) * Mock.BEST_STEP_S,
			"paint": Mock.PAINTS[i],
			"is_player": i + 1 == player_pos})
	return results
