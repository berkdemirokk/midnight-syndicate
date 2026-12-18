extends RefCounted
## Layout probe for screens: hosts a scene in a SubViewport of a phone or desktop size and reports controls that
## leave the viewport or fall under the 44 pt touch floor. Viewport sizes are the 1080 px-high base canvas the
## stretch mode (canvas_items, expand) gives each device: 1334x750 is 16:9, 2556x1179 and 2868x1320 are about 2.17:1.

const SIZES: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(2341, 1080), Vector2i(2347, 1080)]
const TOUCH_MIN_PX: float = 124.0  ## 44 pt at the 1080 px base (MSTheme.PHONE_BUTTON_H)
const EPS: float = 1.5


## Hosts a node in a SubViewport under the test tree. Caller frees the returned viewport.
static func host(tree: SceneTree, node: Control, size: Vector2i) -> SubViewport:
	var sv := SubViewport.new()
	sv.size = size
	sv.disable_3d = true
	tree.root.add_child(sv)
	sv.add_child(node)
	return sv


## Problems found: every visible control outside a scroll area must lie inside the viewport; every visible enabled
## button must be at least TOUCH_MIN_PX tall when min_h is true. Returns strings (empty = fits).
static func problems(root: Node, size: Vector2i, min_h: bool) -> Array[String]:
	var out: Array[String] = []
	_walk(root, Rect2(Vector2.ZERO, Vector2(size)), min_h, out)
	return out


static func _walk(n: Node, vp: Rect2, min_h: bool, out: Array[String]) -> void:
	for ch: Node in n.get_children():
		if ch is ScrollContainer:
			continue
		if ch is Control and (ch as Control).is_visible_in_tree():
			var c: Control = ch as Control
			var r: Rect2 = c.get_global_rect()
			var tracked: bool = c is Button or c is Label or c is ProgressBar or c is Container
			if tracked and r.size.x > 0.0 and r.size.y > 0.0 and c.modulate.a > 0.0:
				if r.position.x < vp.position.x - EPS or r.position.y < vp.position.y - EPS or r.end.x > vp.end.x + EPS or r.end.y > vp.end.y + EPS:
					out.append("%s %s %s outside %s" % [c.get_class(), c.name, r, vp.size])
			if min_h and c is Button and r.size.y < TOUCH_MIN_PX - EPS and r.size.y > 0.0 and not (c as Button).disabled:
				out.append("%s %s is %.0f px tall, floor %.0f" % [c.get_class(), c.name, r.size.y, TOUCH_MIN_PX])
		_walk(ch, vp, min_h, out)


## Audit (directive #016): for every visible control under root,
##  - text: a Label or Button whose rendered text is wider than the control is clipped (autowrap or an ellipsis counts as fit);
##  - safe: an enabled Button outside a scroll area must lie inside `safe`;
##  - touch: an enabled Button must be at least `touch_min` px in both directions.
## Returns {"text": [...], "safe": [...], "touch": [...]} of strings.
static func audit(root: Node, safe: Rect2, touch_min: float) -> Dictionary:
	var out: Dictionary = {"text": [], "safe": [], "touch": []}
	_audit_walk(root, safe, touch_min, false, out)
	return out


static func _audit_walk(n: Node, safe: Rect2, touch_min: float, in_scroll: bool, out: Dictionary) -> void:
	for ch: Node in n.get_children():
		if ch is Control and (ch as Control).is_visible_in_tree():
			var c: Control = ch as Control
			var r: Rect2 = c.get_global_rect()
			if r.size.x > 0.0 and r.size.y > 0.0 and c.modulate.a > 0.0:
				var txt: String = ""
				var icon_w: float = 0.0
				var wraps: bool = false
				var trims: bool = false
				if c is Label:
					var l: Label = c as Label
					txt = l.text
					wraps = l.autowrap_mode != TextServer.AUTOWRAP_OFF
					trims = l.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING
				elif c is Button:
					var b: Button = c as Button
					txt = b.text
					wraps = b.autowrap_mode != TextServer.AUTOWRAP_OFF
					trims = b.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING
					if b.icon != null:
						icon_w = float(b.icon.get_width()) + float(b.get_theme_constant("h_separation"))
				if not txt.is_empty() and not wraps and not trims:
					# Explicit line breaks count even when automatic wrapping is off.
					var w: float = c.get_theme_font("font").get_multiline_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, c.get_theme_font_size("font_size")).x
					if w + icon_w > r.size.x + 1.0:
						out["text"].append("%s %s \"%s\" text %.0f+%.0f px in a %.0f px control" % [c.get_class(), c.name, txt.left(24), w, icon_w, r.size.x])
				if c is Button and not (c as Button).disabled:
					if not in_scroll and not (c.name == "Back" and false):
						if r.position.x < safe.position.x - EPS or r.position.y < safe.position.y - EPS or r.end.x > safe.end.x + EPS or r.end.y > safe.end.y + EPS:
							out["safe"].append("Button %s %s outside safe %s" % [c.name, r, safe])
					if minf(r.size.x, r.size.y) < touch_min - EPS:
						out["touch"].append("Button %s is %.0fx%.0f px, floor %.0f" % [c.name, r.size.x, r.size.y, touch_min])
		_audit_walk(ch, safe, touch_min, in_scroll or ch is ScrollContainer, out)
