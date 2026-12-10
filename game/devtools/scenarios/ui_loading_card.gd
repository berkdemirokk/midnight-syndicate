extends "res://devtools/capture_scenario.gd"
## STREET EMPIRE Router loading card (shown inside the scene-change fade) at desktop and iPhone size. The race loading
## screen (ui/menus/loading_screen.tscn) has its own scenario, ui_loading.gd.

const CARD: String = "res://ui/menus/loading_card.gd"


func _show() -> Control:
	var root := Control.new()
	root.theme = MSTheme.build()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tree.root.add_child(root)
	var card: Control = (load(CARD) as Script).new() as Control
	card.set("tip_index", 0)  # same tip in every shot
	root.add_child(card)
	card.call("show_for", {"event": "ortakoy_night"})  # the event and a bar part-way, as a career goto shows them
	card.call("set_progress", 0.6)
	return root


func run() -> void:
	cap.set_size(1920, 1080)
	var a: Control = _show()
	await cap.wait_frames(20)
	await cap.shot("desktop_1920x1080")
	a.queue_free()
	MSTheme.set_phone(true)
	cap.set_size(2796, 1290)
	var b: Control = _show()
	await cap.wait_frames(20)
	await cap.shot("iphone_2796x1290")
	b.queue_free()
	MSTheme.set_phone(false)
