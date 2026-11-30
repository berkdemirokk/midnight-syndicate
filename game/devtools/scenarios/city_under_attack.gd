extends "res://devtools/capture_scenario.gd"
## City map with district 1 under attack: the rival crew has challenged the owned district back (DEFENCE_AFTER_RACES
## finished career races after the conquest), so the district carries the red defence ring and the detail panel says
## the defence race is due. Built only from real GameState results on a throwaway profile. Desktop, Turkish and English.

const SCENE: String = "res://ui/menus/district_map.tscn"
const PROFILE: String = "user://capture_city_under_attack.json"
const SETTLE_FRAMES: int = 40
const DESKTOP_W: int = 1920
const DESKTOP_H: int = 1080


func run() -> void:
	GameState.open_profile(PROFILE)
	GameState.reset_profile()
	for id: String in DistrictCatalog.qualifiers(1):
		GameState.record_result(id, 70.0, 1)
	GameState.record_result(DistrictCatalog.boss_id(1), 120.0, 1)  # conquest of district 1: its defence clock starts here
	var rivals: Array[String] = DistrictCatalog.qualifiers(2)
	if rivals.is_empty():
		cap.fail("district 2 has no qualifier races to run")
		return
	for i: int in DistrictCatalog.DEFENCE_AFTER_RACES:  # finished career races elsewhere, second place each time
		GameState.record_result(rivals[i % rivals.size()], 80.0, 2)
	if not DistrictCatalog.under_attack(1):
		cap.fail("district 1 is not under attack after %d races" % DistrictCatalog.DEFENCE_AFTER_RACES)
		return
	for lang: String in ["tr", "en"]:
		Settings.set_language(lang)
		MSTheme.set_phone(false)
		cap.set_size(DESKTOP_W, DESKTOP_H)
		await cap.load_scene(SCENE)
		await cap.wait_frames(SETTLE_FRAMES)
		await cap.shot("under_attack_desktop_%dx%d_%s" % [DESKTOP_W, DESKTOP_H, lang])
	Settings.set_language("en")
	for p: String in [PROFILE, PROFILE + ".bak", PROFILE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
