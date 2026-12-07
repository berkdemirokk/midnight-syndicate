extends "res://devtools/capture_scenario.gd"
## The world city screen with the shipped preview captures (Istanbul, Barcelona as an in-development debug preview), then
## the career screen on one Dolapdere, Taksim and Nisantasi event each so their track thumbnails show. Desktop 1920x1080,
## throwaway profile. Shots: city_istanbul, city_barcelona, career_<event id>.

const CITY_SCENE: String = "res://ui/menus/city_select.tscn"
const CAREER_SCENE: String = "res://ui/menus/event_select.tscn"
const PROFILE: String = "user://capture_ui_city_select.json"
const SETTLE_FRAMES: int = 40
const CAREER_EVENTS: PackedStringArray = ["dolapdere_sprint", "taksim_sprint", "nisantasi_sprint"]


func run() -> void:
	var old: String = GameState.save_path
	GameState.open_profile(PROFILE)
	GameState.reset_profile()
	Settings.set_language("en")
	cap.set_size(1920, 1080)
	CityCatalog.dev_override = true
	CityCatalog.reload()
	var city: CitySelect = await cap.load_scene(CITY_SCENE) as CitySelect
	await cap.wait_frames(SETTLE_FRAMES)
	city.select("istanbul")
	await cap.wait_frames(SETTLE_FRAMES)
	await cap.shot("city_istanbul")
	city.select("barcelona")
	await cap.wait_frames(SETTLE_FRAMES)
	await cap.shot("city_barcelona")
	GameState.select_city("istanbul")
	var career: EventSelect = await cap.load_scene(CAREER_SCENE) as EventSelect
	await cap.wait_frames(SETTLE_FRAMES)
	for eid: String in CAREER_EVENTS:
		career.select(EventCatalog.index_of(eid))
		await cap.wait_frames(SETTLE_FRAMES)
		await cap.shot("career_" + eid)
	CityCatalog.dev_override = false
	GameState.open_profile(old)
	for p: String in [PROFILE, PROFILE + ".bak", PROFILE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
