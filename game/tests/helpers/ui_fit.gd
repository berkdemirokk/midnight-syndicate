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
