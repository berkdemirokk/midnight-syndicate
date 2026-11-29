extends "res://devtools/capture_scenario.gd"
## City map at desktop and iPhone-landscape sizes, Turkish and English, on a throwaway profile: district 1 conquered
## through real results (every chapter 1 race won, then its boss), district 2 contested with two races on the podium.

const SCENE: String = "res://ui/menus/district_map.tscn"
const PROFILE: String = "user://capture_district_map.json"
const SETTLE_FRAMES: int = 40
const DESKTOP_W: int = 1920
const DESKTOP_H: int = 1080
const PHONE_W: int = 2532
const PHONE_H: int = 1170


func run() -> void:
	GameState.open_profile(PROFILE)
	GameState.reset_profile()
	for id: String in DistrictCatalog.qualifiers(1):
		GameState.record_result(id, 70.0, 1)
	GameState.record_result(DistrictCatalog.boss_id(1), 120.0, 1)
	GameState.record_result("harbour_run", 190.0, 2)
	GameState.record_result("syndicate_final", 195.0, 3)
	for lang: String in ["tr", "en"]:
		Settings.set_language(lang)
		for phone: bool in [false, true]:
			MSTheme.set_phone(phone)
			var w: int = PHONE_W if phone else DESKTOP_W
			var h: int = PHONE_H if phone else DESKTOP_H
			cap.set_size(w, h)
			await cap.load_scene(SCENE)
			await cap.wait_frames(SETTLE_FRAMES)
			var tag: String = "iphone_%dx%d" % [w, h] if phone else "desktop_%dx%d" % [w, h]
			await cap.shot("%s_%s" % [tag, lang])
	MSTheme.set_phone(false)
	for p: String in [PROFILE, PROFILE + ".bak", PROFILE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
