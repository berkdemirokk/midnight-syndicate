extends "res://devtools/capture_scenario.gd"
## Settings, Graphics tab at 2556x1179 and 1334x750 (phone layout): checks that the DEVICE REPORT row fits.

const SCENE: String = "res://ui/menus/settings_menu.tscn"
const SIZES: Array[Vector2i] = [Vector2i(2556, 1179), Vector2i(1334, 750)]


func run() -> void:
	MSTheme.set_phone(true)
	for sz: Vector2i in SIZES:
		cap.set_size(sz.x, sz.y)
		var menu: Node = await cap.load_scene(SCENE)
		menu.call("show_tab", 0)
		await cap.wait_frames(5)
		(menu.get("_scroll") as ScrollContainer).scroll_vertical = 100000  # the row is at the end of the tab
		await cap.wait_frames(30)
		await cap.shot("settings_report_%dx%d" % [sz.x, sz.y])
	MSTheme.set_phone(false)
