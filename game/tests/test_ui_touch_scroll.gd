extends "res://tests/test_case.gd"
## UX-02 (2026-12-14): a finger drag that starts on a row of the career, police or records list scrolls the list and
## selects nothing; a plain tap on a row still selects it. Godot 4.7 scrolls a ScrollContainer from the left mouse button
## and the mouse motion, and only while the display reports a touchscreen: a phone sends the finger as a touch plus the
## emulated mouse events (device DEVICE_ID_EMULATION), so the test turns touch emulation on and pushes both kinds
## (and the mouse events alone) through the viewport.

const SIZE: Vector2i = Vector2i(1920, 1080)
const BOTH: int = 0  ## ScreenTouch/ScreenDrag and the emulated mouse events, as a phone produces them
const MOUSE_ONLY: int = 1
const MODES: Array[int] = [BOTH, MOUSE_ONLY]


func _push(sv: SubViewport, mode: int, pos: Vector2, rel: Vector2, kind: String) -> void:
	if mode == BOTH:
		if kind == "move":
			var d := InputEventScreenDrag.new()
			d.position = pos
			d.relative = rel
			sv.push_input(d, true)
		else:
			var t := InputEventScreenTouch.new()
			t.position = pos
			t.pressed = kind == "down"
			sv.push_input(t, true)
	if kind == "move":
		var m := InputEventMouseMotion.new()
		m.device = InputEvent.DEVICE_ID_EMULATION
		m.position = pos
		m.global_position = pos
		m.relative = rel
		m.button_mask = MOUSE_BUTTON_MASK_LEFT
		sv.push_input(m, true)
	else:
		var b := InputEventMouseButton.new()
		b.device = InputEvent.DEVICE_ID_EMULATION
		b.button_index = MOUSE_BUTTON_LEFT
		b.position = pos
		b.global_position = pos
		b.pressed = kind == "down"
		b.button_mask = MOUSE_BUTTON_MASK_LEFT if kind == "down" else 0
		sv.push_input(b, true)


func _tap(sv: SubViewport, mode: int, pos: Vector2) -> void:
	_push(sv, mode, pos, Vector2.ZERO, "down")
	await frames(2)
	_push(sv, mode, pos, Vector2.ZERO, "up")
	await frames(2)


## A finger moving up by `total` px in 10 px steps (the list moves down), starting at pos.
func _swipe_up(sv: SubViewport, mode: int, pos: Vector2, total: float) -> void:
	_push(sv, mode, pos, Vector2.ZERO, "down")
	await frames(1)
	var p: Vector2 = pos
	for i: int in int(total / 10.0):
		p.y -= 10.0
		_push(sv, mode, p, Vector2(0.0, -10.0), "move")
		await frames(1)
	_push(sv, mode, p, Vector2.ZERO, "up")
	await frames(2)


func _centre(c: Control) -> Vector2:
	return c.get_global_rect().get_center()


## Rows of `list` that lie fully inside its visible rectangle, top first.
func _visible_rows(list: ScrollContainer, rows: Array) -> Array:
	var out: Array = []
	var area: Rect2 = list.get_global_rect()
	for r: Control in rows:
		if r.is_visible_in_tree() and area.encloses(r.get_global_rect()):
			out.append(r)
	return out


func test_career_list_drag_scrolls_and_tap_selects() -> void:
	MSTheme.set_phone(true)
	Input.emulate_touch_from_mouse = true
	for mode: int in MODES:
		var screen: EventSelect = (load("res://ui/menus/event_select.tscn") as PackedScene).instantiate() as EventSelect
		var sv := SubViewport.new()
		sv.size = SIZE
		sv.disable_3d = true
		tree.root.add_child(sv)
		sv.add_child(screen)
		await frames(6)
		var list: ScrollContainer = screen._list_scroll
		var rows: Array = _visible_rows(list, screen._row_btns)
		check(rows.size() >= 3, "mode %d: three career rows are on screen (%d)" % [mode, rows.size()])
		check(list.get_v_scroll_bar().max_value > list.size.y, "mode %d: the district list is longer than its window" % mode)
		var before: String = screen.get_selected_id()
		var target: Control = rows[rows.size() - 1] if rows[rows.size() - 1] != screen._row_btns[screen._sel] else rows[rows.size() - 2]
		await _swipe_up(sv, mode, _centre(target), 120.0)
		check(list.scroll_vertical > 40, "mode %d: a drag that starts on a career row scrolls the list (%d)" % [mode, list.scroll_vertical])
		check(screen.get_selected_id() == before, "mode %d: the drag selected nothing (%s -> %s)" % [mode, before, screen.get_selected_id()])
		await frames(30)  # the fling settles
		rows = _visible_rows(list, screen._row_btns)
		target = rows[rows.size() - 1] if rows[rows.size() - 1] != screen._row_btns[screen._sel] else rows[rows.size() - 2]
		var idx: int = screen._row_btns.find(target)
		await _tap(sv, mode, _centre(target))
		check(screen._sel == idx, "mode %d: a plain tap on a career row selects it (%d, wanted %d)" % [mode, screen._sel, idx])
		sv.queue_free()
		await frames(2)
	Input.emulate_touch_from_mouse = false


func test_police_list_drag_scrolls_and_tap_selects() -> void:
	MSTheme.set_phone(true)
	Input.emulate_touch_from_mouse = true
	for mode: int in MODES:
		var screen: PursuitSelect = (load("res://race/pursuit/pursuit_select.tscn") as PackedScene).instantiate() as PursuitSelect
		screen.nav = func(_s: String, _p: Dictionary) -> void: pass
		var sv := SubViewport.new()
		sv.size = Vector2i(1920, 520)  # a short window, so the list is longer than it
		sv.disable_3d = true
		tree.root.add_child(sv)
		sv.add_child(screen)
		await frames(8)
		var list: ScrollContainer = screen._list.get_parent() as ScrollContainer
		var cards: Array = screen._cards.values()
		var rows: Array = _visible_rows(list, cards)
		check(rows.size() >= 2, "mode %d: two police rows are on screen (%d)" % [mode, rows.size()])
		check(list.get_v_scroll_bar().max_value > list.size.y, "mode %d: the police list is longer than its window" % mode)
		var before: String = screen._selected
		var target: Control = rows[rows.size() - 1]
		await _swipe_up(sv, mode, _centre(target), 120.0)
		check(list.scroll_vertical > 40, "mode %d: a drag that starts on a police row scrolls the list (%d)" % [mode, list.scroll_vertical])
		check(screen._selected == before, "mode %d: the drag selected no run (%s -> %s)" % [mode, before, screen._selected])
		await frames(30)
		var tap_card: Control = null
		for c: Control in _visible_rows(list, cards):
			if str(c.get_meta("event_id")) != screen._selected and not (c as Button).disabled:
				tap_card = c
		check(tap_card != null, "mode %d: a second run is on screen to tap" % mode)
		if tap_card != null:
			await _tap(sv, mode, _centre(tap_card))
			check(screen._selected == str(tap_card.get_meta("event_id")), "mode %d: a plain tap on a police row selects it" % mode)
		sv.queue_free()
		await frames(2)
	Input.emulate_touch_from_mouse = false


func test_records_list_drag_scrolls() -> void:
	MSTheme.set_phone(true)
	Input.emulate_touch_from_mouse = true
	for mode: int in MODES:
		var screen: RecordsScreen = (load("res://ui/menus/records_screen.tscn") as PackedScene).instantiate() as RecordsScreen
		screen.nav = func(_s: String, _p: Dictionary) -> void: pass
		var sv := SubViewport.new()
		sv.size = SIZE
		sv.disable_3d = true
		tree.root.add_child(sv)
		sv.add_child(screen)
		await frames(8)
		var list: ScrollContainer = screen._list.get_parent() as ScrollContainer
		var rows: Array = _visible_rows(list, screen._list.get_children())
		check(rows.size() >= 2, "mode %d: two record rows are on screen (%d)" % [mode, rows.size()])
		check(list.get_v_scroll_bar().max_value > list.size.y, "mode %d: the records list is longer than its window" % mode)
		await _swipe_up(sv, mode, _centre(rows[rows.size() - 1]), 120.0)
		check(list.scroll_vertical > 40, "mode %d: a drag that starts on a record row scrolls the list (%d)" % [mode, list.scroll_vertical])
		sv.queue_free()
		await frames(2)
	Input.emulate_touch_from_mouse = false
