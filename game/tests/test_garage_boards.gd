extends "res://tests/test_case.gd"
## Wall boards against the HUD text (round 5 review): every sign, painted board and lettering of the garage room (group
## "wall_board") is projected through the real garage camera, in every preset view on every garage screen at 1334x750 and
## 2556x1179, and none may overlap the HUD's text blocks: the name and stats column, the top bar, the sub-screen column, the
## entry row, the collection rail. A board outside the viewport or behind the camera cannot overlap anything.

const SIZES: Array[Vector2i] = [Vector2i(1334, 750), Vector2i(2556, 1179)]
const SCREENS: Array[String] = ["garage", "modify", "upgrades", "paint", "rims", "purchase", "collection"]
const MAX_REPORTED: int = 30
const SHRINK_PX: float = 1.0  ## a hairline overlap of the boxes' corners is not text under text

var _reported: int = 0


func _fail(msg: String) -> void:
	_reported += 1
	if _reported <= MAX_REPORTED:
		failures.append(msg)


func test_wall_boards_clear_of_the_hud_text() -> void:
	var checked: int = 0
	var onscreen: int = 0
	var hidden: int = 0
	var ceil_hits: int = 0
	var hid_by: Dictionary = {}
	var hid_view: Dictionary = {}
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
				var guard_node: BoardGuard = g.find_child("*", false, false) as BoardGuard
				for c: Node in g.get_children():
					if c is BoardGuard:
						guard_node = c
				guard_node.refresh()
				var huds: Dictionary = BoardGuard.hud_rects(g.get_hud())
				# ceiling fixtures: each one's box that reaches the top bar must have the bar in its fade rects
				var bar: Rect2 = huds.get("TopBar", Rect2())
				for fx: Node in tree.get_nodes_in_group(&"ceiling_fx"):
					if not g.is_ancestor_of(fx):
						continue
					var fr: Array = fx.get_meta("fx_rects", [])
					var has_bar: bool = false
					for v: Vector4 in fr:
						if v.x <= bar.position.x + 1.0 and v.y <= bar.position.y + 1.0 and v.z >= bar.end.x - 1.0 and v.w >= bar.end.y - 1.0:
							has_bar = true
					if not has_bar:
						_fail("%s %s %s: ceiling fixture %s does not fade under the top bar %s (rects %s)" % [size, screen, view, fx.name, bar, fr])
					for r2: Rect2 in BoardGuard.node_rects(fx, g.get_camera(), Vector2(size)):
						if r2.intersects(bar):
							ceil_hits += 1
				for n: Node in tree.get_nodes_in_group(BoardGuard.GROUP):
					if not g.is_ancestor_of(n) or not (n as Node3D).is_visible_in_tree() and not n.has_meta("board_hidden"):
						continue
					for r: Rect2 in BoardGuard.node_rects(n, g.get_camera(), Vector2(size)):
						onscreen += 1
						var clash: bool = false
						for hn: String in huds:
							checked += 1
							if r.grow(-SHRINK_PX).intersects(huds[hn]):
								clash = true
						if clash:
							if bool(n.get_meta("board_hidden", false)):
								hidden += 1
								hid_by[str(n.name)] = int(hid_by.get(str(n.name), 0)) + 1
								var key: String = "%s|%s" % [n.name, view]
								hid_view[key] = int(hid_view.get(key, 0)) + 1
							else:
								_fail("%s %s %s: board %s %s overlaps the HUD and is not hidden" % [size, screen, view, n.name, r])
		sv.queue_free()
		await frames(1)
	MSTheme.set_phone(false)
	check(onscreen > 0, "some boards are on screen in some view (%d)" % onscreen)
	print("BOARDS by view: %s" % [hid_view])
	check(ceil_hits > 0, "ceiling fixtures do reach the top bar in some view, so the fade matters (%d)" % ceil_hits)
	print("CEIL hits %d" % ceil_hits)
	print("BOARDS hidden %d of %d on-screen board boxes: %s" % [hidden, onscreen, hid_by])
	check(_reported == 0, "%d board/HUD overlaps (%d pair checks, %d boards on screen)" % [_reported, checked, onscreen])
