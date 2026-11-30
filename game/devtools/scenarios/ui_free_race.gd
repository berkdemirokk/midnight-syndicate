extends "res://devtools/capture_scenario.gd"
## FREE RACE setup panel over the career screen, desktop and iPhone landscape, English and Turkish, on a throwaway
## profile with two events done (Neon Wharf and the Ortakoy coast are open, Maslak is still closed).

const SCENE: String = "res://ui/menus/event_select.tscn"
const PROFILE: String = "user://capture_free_race.json"
const SETTLE_FRAMES: int = 40
const DESKTOP_W: int = 1920
const DESKTOP_H: int = 1080
const PHONE_W: int = 2796
const PHONE_H: int = 1290


func run() -> void:
	GameState.open_profile(PROFILE)
	GameState.reset_profile()
	GameState.record_result("wharf_sprint", 66.4, 1)
	for phone: bool in [false, true]:
		MSTheme.set_phone(phone)
		var w: int = PHONE_W if phone else DESKTOP_W
		var h: int = PHONE_H if phone else DESKTOP_H
		cap.set_size(w, h)
		for lang: String in ["en", "tr"]:
			Settings.set_language(lang)
			var screen: EventSelect = await cap.load_scene(SCENE) as EventSelect
			await cap.wait_frames(SETTLE_FRAMES)
			if lang == "en":
				await cap.shot("%s_career_%dx%d" % ["iphone" if phone else "desktop", w, h])
			var panel: Object = screen.open_free_race()
			panel.call("step", 3, 1)
			panel.call("step", 1, -1)
			await cap.wait_frames(SETTLE_FRAMES)
			await cap.shot("%s_panel_%s_%dx%d" % ["iphone" if phone else "desktop", lang, w, h])
	Settings.set_language("en")
	MSTheme.set_phone(false)
	for p: String in [PROFILE, PROFILE + ".bak", PROFILE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
