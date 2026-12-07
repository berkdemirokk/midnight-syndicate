extends "res://devtools/capture_scenario.gd"
## Maker identity proof: garage header and cards (desktop and iPhone landscape), the purchase dialog, bonnet and tail
## badge close-ups, main menu, loading card and a race frame with rivals in their maker's paint. Temporary save.

const GARAGE: String = "res://ui/garage/garage.tscn"
const MENU: String = "res://ui/menus/main_menu.tscn"
const RACE: String = "res://race/race_scene.tscn"
const TEMP_SAVE: String = "user://capture_brand_ui_save.json"
const CAR: String = "bosfor_yildirim"  ## Aerovane Valkyr
const LOCKED: String = "kestrel_revenant"
const PHONE: Vector2i = Vector2i(2796, 1290)
const SETTLE: int = 40


func run() -> void:
	var old_path: String = GameState.save_path
	var old_profile: Dictionary = GameState.profile.duplicate(true)
	GameState.open_profile(TEMP_SAVE)
	GameState.reset_profile()
	GameState.profile["cash"] = 900000
	GameState.profile["rep"] = 100000
	GameState.buy_car(CAR, 0)
	GameState.select_car(CAR)
	Settings.set_language("en")
	cap.set_size(1920, 1080)
	var g: Variant = await cap.load_scene(GARAGE)
	await cap.wait_seconds(1.0)
	g.show_car(CAR)
	await cap.wait_seconds(1.5)
	g.orbit.touch()
	await cap.shot("garage_header")
	# close-ups: aim the orbit at each decal
	await _closeup(g, "BadgeFront", 3.4, 0.0, 28.0, "badge_front_closeup")
	await _closeup(g, "BadgeRear", 3.4, 0.0, 22.0, "badge_rear_closeup")
	g.show_car(LOCKED)
	await cap.wait_seconds(1.2)
	g.get_hud().call("_open_confirm", "car", "")
	await cap.wait_frames(SETTLE)
	await cap.shot("garage_buy_dialog")
	Settings.set_language("tr")
	g = await cap.load_scene(GARAGE)
	await cap.wait_seconds(1.5)
	g.show_car(CAR)
	await cap.wait_seconds(1.2)
	await cap.shot("garage_header_tr")
	Settings.set_language("en")
	MSTheme.set_phone(true)
	cap.set_size(PHONE.x, PHONE.y)
	g = await cap.load_scene(GARAGE)
	await cap.wait_seconds(1.5)
	g.show_car(CAR)
	await cap.wait_seconds(1.5)
	await cap.shot("garage_phone")
	cap.set_size(PHONE.x, PHONE.y)
	await cap.load_scene(MENU)
	await cap.wait_seconds(3.2)
	await cap.shot("menu_phone")
	MSTheme.set_phone(false)
	cap.set_size(1920, 1080)
	await cap.load_scene(MENU)
	await cap.wait_seconds(3.2)
	await cap.shot("menu_desktop")
	var cfg: RaceConfig = EventCatalog.config_for("maslak_sprint")
	await Router.goto(LoadingScreen.SCENE, LoadingScreen.params_for("", {RaceScene.CONFIG_PARAM: cfg}, 1))
	await cap.wait_frames(SETTLE)
	(tree.current_scene as LoadingScreen).set_progress(0.6)
	await cap.wait_frames(2)
	await cap.shot("loading_desktop")
	GameState.save_path = old_path
	GameState.profile = old_profile
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(TEMP_SAVE + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_SAVE + suffix))


## Camera on the named badge decal from yaw (radians about the car) at pitch degrees and dist metres.
func _closeup(g: Variant, decal: String, dist: float, _unused: float, pitch: float, shot_name: String) -> void:
	var d: Node3D = g.car.get_node("LOD0/" + decal) as Node3D
	if d == null:
		cap.fail("no %s decal on the car" % decal)
		return
	var yaw: float = 3.14159265 if decal == "BadgeFront" else 0.0
	g.orbit.target = d.global_position
	g.orbit.min_dist = 1.0
	g.orbit.set_pose(yaw, pitch, dist)
	await cap.wait_seconds(0.8)
	g.orbit.touch()
	await cap.shot(shot_name)
	g.orbit.target = Vector3(0.0, 0.7, 0.0)
	g.orbit.min_dist = 4.6
