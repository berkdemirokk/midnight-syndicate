class_name BoardGuard
extends Node
## Keeps the garage room's wall boards out from under the HUD text (round 5 review). Every sign, painted board and
## lettering of the room is in group "wall_board"; each is projected through the garage camera and, when its screen box
## comes within MARGIN_PX of a HUD text block (the name and stats column, the top bar, the sub-screen column, the entry row,
## the collection rail), it fades out; it fades back when it is clear. Boards stay where the room design puts them: only the
## views where a board cannot fit lose it. The target state is the node meta "board_hidden" (tests read it).

const GROUP: StringName = &"wall_board"
const MARGIN_PX: float = 6.0
const PERIOD_S: float = 0.1
const FADE_RATE: float = 6.0  ## 1/s

var _nodes: Array[Node] = []
var _fade: Dictionary = {}  ## node -> 0 (shown) .. 1 (hidden)
var _clock: float = 0.0
var _cached: bool = false


func _process(delta: float) -> void:
	_clock += delta
	if _clock >= PERIOD_S:
		_clock = 0.0
		refresh()
	for n: Node in _nodes:
		var want: float = 1.0 if bool(n.get_meta("board_hidden", false)) else 0.0
		var f: float = move_toward(float(_fade.get(n, 0.0)), want, FADE_RATE * delta)
		_fade[n] = f
		_apply(n, f)


## Recomputes which boards are hidden for the camera and HUD as they are now.
func refresh() -> void:
	var host: Node = get_parent()
	var cam: Camera3D = get_viewport().get_camera_3d()
	var hud: GarageHud = host.get_hud() if host != null and host.has_method("get_hud") else null
	if cam == null or hud == null:
		return
	if not _cached:
		_nodes = host.get_tree().get_nodes_in_group(GROUP).filter(func(n: Node) -> bool: return host.is_ancestor_of(n))
		_cached = true
	var vs: Vector2 = get_viewport().get_visible_rect().size
	var huds: Dictionary = hud_rects(hud)
	_set_fx_rects(host, huds)
	for n: Node in _nodes:
		var hide: bool = false
		for r: Rect2 in node_rects(n, cam, vs):
			for k: String in huds:
				if r.grow(MARGIN_PX).intersects(huds[k]):
					hide = true
		n.set_meta("board_hidden", hide)


static func _apply(n: Node, f: float) -> void:
	if n is Label3D:
		(n as Label3D).modulate.a = 1.0 - f
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).transparency = f
	(n as Node3D).visible = f < 0.98


## Screen rects (viewport px) of one board node: one per box for merged boards, else the node's own box.
static func node_rects(n: Node, cam: Camera3D, vs: Vector2) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var boxes: Array = n.get_meta("board_aabbs") if n.has_meta("board_aabbs") else [(n as GeometryInstance3D).get_aabb()]
	for b: AABB in boxes:
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		var seen: int = 0
		for i: int in 8:
			var w: Vector3 = (n as Node3D).global_transform * b.get_endpoint(i)
			if cam.is_position_behind(w):
				continue
			seen += 1
			var sp: Vector2 = cam.unproject_position(w)
			lo = lo.min(sp)
			hi = hi.max(sp)
		if seen == 0:
			continue
		var r := Rect2(lo, hi - lo).abs().intersection(Rect2(Vector2.ZERO, vs))
		if r.has_area():
			out.append(r)
	return out


## The HUD's text blocks as viewport rects, by name (only the ones showing).
static func hud_rects(hud: GarageHud) -> Dictionary:
	var out: Dictionary = {}
	for nm: String in ["TopBar", "Collection"]:
		var c: Control = hud.find_child(nm, false, false) as Control
		if c != null and c.is_visible_in_tree():
			out[nm] = c.get_global_rect()
	for pair: Array in [["Head", hud._head], ["Panel", hud._panel], ["Entries", hud._entries]]:
		var c2: Control = pair[1] as Control
		if c2 != null and c2.is_visible_in_tree():
			out[pair[0]] = c2.get_global_rect()
	return out


## Ceiling fixtures: the four biggest HUD text blocks go into the fade shader, in viewport pixels of the 3D render.
func _set_fx_rects(host: Node, huds: Dictionary) -> void:
	var vp: Viewport = get_viewport()
	var px: Vector2 = Vector2((vp as SubViewport).size) if vp is SubViewport else Vector2((vp as Window).size)
	var k: Vector2 = px / vp.get_visible_rect().size
	var names: Array = ["TopBar", "Head", "Panel", "Collection" if huds.has("Collection") else "Entries"]
	var rects: Array[Vector4] = []
	for nm: Variant in names:
		var r: Rect2 = huds.get(nm, Rect2())
		rects.append(Vector4(r.position.x * k.x, r.position.y * k.y, r.end.x * k.x, r.end.y * k.y) if r.has_area() else Vector4())
	for n: Node in host.get_tree().get_nodes_in_group(&"ceiling_fx"):
		if host.is_ancestor_of(n):
			var m: ShaderMaterial = (n as MeshInstance3D).material_override as ShaderMaterial
			for i: int in 4:
				m.set_shader_parameter("r%d" % i, rects[i])
			n.set_meta("fx_rects", rects)
