extends SceneTree
## throwaway layout probe: out-of-bounds, tiny touch targets, clipped labels per scene and size.

const SCENES: Array[String] = [
	"res://ui/menus/main_menu.tscn", "res://ui/menus/event_select.tscn", "res://ui/menus/district_map.tscn",
	"res://ui/garage/garage.tscn", "res://ui/menus/settings_menu.tscn", "res://ui/menus/records_screen.tscn",
	"res://ui/menus/free_race_panel.tscn", "res://ui/menus/pause_menu.tscn", "res://ui/menus/onboarding.tscn",
	"res://race/pursuit/pursuit_select.tscn", "res://ui/menus/loading_screen.tscn",
]
const SIZES: Array[Vector2i] = [Vector2i(2556, 1179), Vector2i(2868, 1320), Vector2i(1334, 750), Vector2i(1920, 1080)]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var only: String = ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7)
	for lang: String in ["tr", "en"]:
		root.get_node("Settings").language = lang
		for sz: Vector2i in SIZES:
			root.content_scale_size = Vector2i(1920, 1080)
			root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
			root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
			root.size = sz
			MSTheme.set_phone(sz.x != 1920)
			for path: String in SCENES:
				if only != "" and not path.contains(only):
					continue
				var packed: PackedScene = load(path) as PackedScene
				if packed == null:
					print("NOLOAD ", path)
					continue
				var n: Node = packed.instantiate()
				if "showroom_enabled" in n:
					pass
				root.add_child(n)
				if n is PauseMenu:
					(n as PauseMenu).pause()
				for i: int in 12:
					await process_frame
				_check(n, path, sz, lang)
				n.queue_free()
				await process_frame
				await process_frame
	quit()


func _check(n: Node, path: String, sz: Vector2i, lang: String) -> void:
	var vis: Rect2 = root.get_visible_rect()
	var scale_f: float = float(sz.y) / 1080.0 if float(sz.x) / float(sz.y) > 1.7778 else float(sz.x) / 1920.0
	var tag: String = "%s %dx%d %s" % [path.get_file(), sz.x, sz.y, lang]
	var seen: int = 0
	for c: Node in n.find_children("*", "Control", true, false):
		var ctl: Control = c as Control
		if not ctl.is_visible_in_tree():
			continue
		var r: Rect2 = ctl.get_global_rect()
		if r.size.x < 1.0 or r.size.y < 1.0:
			continue
		if ctl is Button:
			var b: Button = ctl as Button
			var pt_h: float = r.size.y * scale_f * 393.0 / float(sz.y) if sz.y == 1179 else r.size.y * scale_f * (1179.0 / float(sz.y)) * 0.333
			if r.size.y * scale_f / (float(sz.y) / 393.0) < 40.0 and not (b is OptionButton and false):
				print("SMALLBTN ", tag, " ", b.get_path().get_name(b.get_path().get_name_count() - 1), " '", b.text, "' h=", r.size.y, " pt=", snappedf(r.size.y * scale_f / (float(sz.y) / 393.0), 0.1))
		if ctl is Label:
			var l: Label = ctl as Label
			if l.text != "" and l.autowrap_mode == TextServer.AUTOWRAP_OFF and l.get_minimum_size().x > r.size.x + 1.0 and l.clip_text == false and l.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING:
				pass
			if l.text != "" and l.get_combined_minimum_size().x > r.size.x + 2.0 and l.autowrap_mode == TextServer.AUTOWRAP_OFF:
				print("CLIPLABEL ", tag, " '", l.text, "' min=", l.get_combined_minimum_size().x, " w=", r.size.x)
		if (r.position.x < vis.position.x - 2.0 or r.end.x > vis.end.x + 2.0 or r.position.y < vis.position.y - 2.0 or r.end.y > vis.end.y + 2.0) and not (ctl.get_parent() is ScrollContainer) and seen < 6:
			var anc: Node = ctl.get_parent()
			var in_scroll: bool = false
			while anc != null:
				if anc is ScrollContainer:
					in_scroll = true
				anc = anc.get_parent()
			if not in_scroll:
				seen += 1
				print("OOB ", tag, " ", ctl.name, " ", ctl.get_class(), " rect=", r, " vis=", vis)
