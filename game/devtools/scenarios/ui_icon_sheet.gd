extends "res://devtools/capture_scenario.gd"
## Every icon of ui_icon.gd on graphite at 24, 40 and 64 px, to judge the set as one family.

const KINDS: PackedStringArray = ["speed", "accel", "grip", "nitro", "bottle", "brush", "rim", "upgrade", "engine", "tires", "weight", "flag", "wallet", "gear", "check", "back", "close", "career", "quick", "garage", "police", "globe", "pin", "trophy", "star", "lock", "coin", "rep", "play", "next", "profile", "power", "slashes"]


func run() -> void:
	cap.set_size(1280, 720)
	var root := ColorRect.new()
	root.color = MSTheme.GRAPHITE
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var grid := GridContainer.new()
	grid.columns = 11
	grid.position = Vector2(40, 40)
	grid.add_theme_constant_override("h_separation", 40)
	grid.add_theme_constant_override("v_separation", 24)
	root.add_child(grid)
	var ui_icon: Script = load("res://ui/theme/ui_icon.gd")
	for k: String in KINDS:
		var box := VBoxContainer.new()
		for s: float in [24.0, 40.0, 64.0]:
			box.add_child(ui_icon.new(k, s, MSTheme.PEARL if s != 40.0 else MSTheme.RED))
		var l := MSTheme.make_label(k, "tracked", 12, MSTheme.STEEL)
		box.add_child(l)
		grid.add_child(box)
	tree.root.add_child(root)
	await cap.wait_frames(10)
	await cap.shot("icon_sheet")
