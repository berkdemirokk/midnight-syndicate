extends "res://tests/test_case.gd"
## Garage V3: signs, painted boards and lettering (group "wall_board") and the ceiling fixtures (group "ceiling_fx") are laid
## out where the HUD is not, by position alone (nothing fades or hides with the camera). Every preset view on every garage
## screen at 1334x750, 1920x1080 and 2556x1179 is projected through the real garage camera:
## - a board box may not overlap the HUD's text blocks (name and stats column, top bar, sub-screen column, entry row, rail);
## - no ceiling-fixture triangle may cross the top bar.
## Both are asserted on the ASSERT_SCREENS (the garage root and the collection, the two screens the director named);
## the other screens are counted and printed (BOARDS / CEIL lines) so the remaining overlaps are reported, not hidden.

const SIZES: Array[Vector2i] = [Vector2i(1334, 750), Vector2i(1920, 1080), Vector2i(2556, 1179)]
const SCREENS: Array[String] = ["garage", "modify", "upgrades", "paint", "rims", "purchase", "collection"]
const ASSERT_SCREENS: Array[String] = ["garage", "collection"]
const MAX_REPORTED: int = 30
const SHRINK_PX: float = 1.0


func _hud_rects(hud: GarageHud) -> Dictionary:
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


func _node_rects(n: Node, cam: Camera3D, vs: Vector2) -> Array[Rect2]:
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


## Triangles of a ceiling mesh that cross the bar on screen (all three corners in front of the camera).
func _tri_hits(mi: MeshInstance3D, cam: Camera3D, bar: Rect2) -> int:
	var arr: Array = mi.mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	var xf: Transform3D = mi.global_transform
	var n: int = idx.size() if not idx.is_empty() else vs.size()
	var hits: int = 0
	var i: int = 0
	while i + 2 < n:
		var pts: Array[Vector3] = []
		var ok: bool = true
		for k: int in 3:
			var w: Vector3 = xf * vs[idx[i + k] if not idx.is_empty() else i + k]
			if cam.is_position_behind(w):
				ok = false
				break
			pts.append(w)
		if ok:
			var a: Vector2 = cam.unproject_position(pts[0])
			var b: Vector2 = cam.unproject_position(pts[1])
			var c: Vector2 = cam.unproject_position(pts[2])
			var lo: Vector2 = a.min(b).min(c)
			var hi: Vector2 = a.max(b).max(c)
			if bar.intersects(Rect2(lo, hi - lo)):
				hits += 1
		i += 3
	return hits


func test_boards_and_ceiling_clear_of_the_hud() -> void:
	var failed: int = 0
	var board_by: Dictionary = {}
	var ceil_by: Dictionary = {}
	for size: Vector2i in SIZES:
		MSTheme.set_phone(size.x > 2500)
		var sv := SubViewport.new()
		sv.size = size
		tree.root.add_child(sv)
		var g: Node3D = (load("res://ui/garage/garage.tscn") as PackedScene).instantiate() as Node3D
		sv.add_child(g)
		await frames(6)
		for screen: String in SCREENS:
			g.get_hud().go_screen(screen, false)
			await frames(12)
			for view: String in GarageOrbit.PRESETS:
				g.go_view(view)
				var guard: int = 0
				while g.orbit.is_preset_moving() and guard < 400:
					await tree.process_frame
					guard += 1
				await frames(4)
				var huds: Dictionary = _hud_rects(g.get_hud())
				var cam: Camera3D = g.get_camera()
				for n: Node in tree.get_nodes_in_group(&"wall_board"):
					if not g.is_ancestor_of(n) or not (n as Node3D).is_visible_in_tree():
						continue
					for r: Rect2 in _node_rects(n, cam, Vector2(size)):
						for hn: String in huds:
							if r.grow(-SHRINK_PX).intersects(huds[hn]):
								board_by[screen] = int(board_by.get(screen, 0)) + 1
								if screen in ASSERT_SCREENS:
									failed += 1
									if failed <= MAX_REPORTED:
										failures.append("%s %s %s: board %s %s overlaps HUD %s %s" % [size, screen, view, n.name, r, hn, huds[hn]])
				if screen in ASSERT_SCREENS or screen == "modify":
					var bar: Rect2 = huds.get("TopBar", Rect2())
					for fx: Node in tree.get_nodes_in_group(&"ceiling_fx"):
						if g.is_ancestor_of(fx) and fx is MeshInstance3D:
							var h: int = _tri_hits(fx as MeshInstance3D, cam, bar)
							if h > 0:
								ceil_by[screen] = int(ceil_by.get(screen, 0)) + 1
								if screen in ASSERT_SCREENS:
									failed += 1
									if failed <= MAX_REPORTED:
										failures.append("%s %s %s: ceiling fixture %s crosses the top bar (%d triangles)" % [size, screen, view, fx.name, h])
		sv.queue_free()
		await frames(1)
	MSTheme.set_phone(false)
	print("BOARDS overlaps by screen: %s" % [board_by])
	print("CEIL fixtures crossing the top bar by screen: %s" % [ceil_by])
	check(failed == 0, "%d board/ceiling overlaps on the asserted screens %s" % [failed, ASSERT_SCREENS])
