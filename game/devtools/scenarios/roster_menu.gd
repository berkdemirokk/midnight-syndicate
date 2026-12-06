extends "res://devtools/capture_scenario.gd"
## Roster variety and main menu proof: the garage on three look-alike hulls (Aerovane Valkyr, Kairova Katana, Aerovane
## Velocity), a muscle car, a hatch and a saloon, the collection strip scrolled to its end (the classic section), and the
## main menu, each at 16:9 desktop (1920x1080) and phone (2556x1179). Temporary save with every car owned.

const GARAGE: String = "res://ui/garage/garage.tscn"
const MENU: String = "res://ui/menus/main_menu.tscn"
const TEMP_SAVE: String = "user://capture_roster_menu_save.json"
const CARS: Array[String] = ["bosfor_yildirim", "noctra_sable", "kestrel_vanta", "arden_shaker", "bosfor_serce", "noctra_sovereign"]
const SIZES: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(2556, 1179)]


func run() -> void:
	var old_path: String = GameState.save_path
	var old_profile: Dictionary = GameState.profile.duplicate(true)
	GameState.open_profile(TEMP_SAVE)
	GameState.reset_profile()
	GameState.profile["cash"] = 900000
	for id: String in CarCatalog.available_ids():
		GameState.buy_car(id, 0)
	GameState.select_car("bosfor_yildirim")
	Settings.set_language("en")
	for s: Vector2i in SIZES:
		var tag: String = "phone" if s.x != 1920 else "desktop"
		MSTheme.set_phone(s.x != 1920)
		cap.set_size(s.x, s.y)
		var g: Variant = await cap.load_scene(GARAGE)
		await cap.wait_seconds(1.5)
		for id: String in CARS:
			g.show_car(id)
			await cap.wait_seconds(1.2)
			await cap.shot("garage_%s_%s" % [tag, id])
		var hud: Control = g.get_hud()
		var ids: Array = hud.get_strip_ids()
		var last: Button = hud.get_strip_button(str(ids[ids.size() - 1]))
		g.show_car(str(ids[ids.size() - 1]))  # the last heritage car: the strip scrolls to the CLASSICS section
		await cap.wait_seconds(1.2)
		var sc: ScrollContainer = hud.find_child("Cards", true, false).get_parent() as ScrollContainer
		var divider: Control = hud.find_child("ClassicsDivider", true, false) as Control
		sc.scroll_horizontal = int((divider if divider != null else last).position.x)
		await cap.wait_frames(6)
		await cap.shot("garage_%s_strip_end" % tag)
		await cap.load_scene(MENU)
		await cap.wait_seconds(3.4)
		await cap.shot("menu_%s" % tag)
	MSTheme.set_phone(false)
	cap.set_size(1920, 1080)
	GameState.save_path = old_path
	GameState.profile = old_profile
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(TEMP_SAVE + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_SAVE + suffix))
