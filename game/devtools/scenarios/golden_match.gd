extends "res://devtools/capture_scenario.gd"
## Golden match: the garage shots of 5beffe7b (2026-11-29) with the same car AND paint, for the golden pairs in
## evidence/golden/. The starter (noctra_sable, "Tenko R" since the brand pass) now opens in the maker's white; at
## 5beffe7b it opened in candy red 8E0F1E. This saves that red as the player's own paint first, then takes overview,
## front, rear34 and closeup_wheel as garage.gd did at 5beffe7b (same poses and settle times, 1920x1080, no wallet
## change, desktop layout). Temporary save: the player's profile is never written.

const GARAGE: String = "res://ui/garage/garage.tscn"
const TEMP_SAVE: String = "user://capture_golden_match_save.json"
const SETTLE_FRAMES: int = 40
const TRANSITION_S: float = 1.3
const RED: Color = Color("8e0f1e")  ## GameState.DEFAULT_PAINT, the 5beffe7b starter colour
const CLOSEUP_YAW: float = 0.5
const CLOSEUP_PITCH: float = 4.0
const CLOSEUP_DIST: float = 3.8


func run() -> void:
	var old_path: String = GameState.save_path
	var old_profile: Dictionary = GameState.profile.duplicate(true)
	GameState.open_profile(TEMP_SAVE)
	GameState.reset_profile()
	GameState.set_paint(CarCatalog.STARTER, RED)
	cap.set_size(1920, 1080)
	var g: Variant = await cap.load_scene(GARAGE)
	await cap.wait_frames(SETTLE_FRAMES)
	g.orbit.touch()
	await cap.shot("overview")
	for view: String in ["front", "rear34"]:
		g.go_view(view)
		await cap.wait_seconds(TRANSITION_S)
		g.orbit.touch()
		await cap.shot(view)
	g.go_view("overview")
	await cap.wait_seconds(TRANSITION_S)
	g.get_hud().set_active_page("paint")
	g.orbit.set_pose(CLOSEUP_YAW, CLOSEUP_PITCH, CLOSEUP_DIST)
	await cap.wait_frames(SETTLE_FRAMES)
	g.orbit.touch()
	await cap.shot("closeup_wheel")
	GameState.save_path = old_path
	GameState.profile = old_profile
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(TEMP_SAVE + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_SAVE + suffix))
