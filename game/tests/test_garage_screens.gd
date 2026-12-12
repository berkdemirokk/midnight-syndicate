extends "res://tests/test_case.gd"
## The garage is separate screens (owner 2026-12-12): the root is the car with entry points and no side list; the
## collection, upgrades, visual, paint, rims and purchase screens each have BACK to their parent, and the free rect the
## camera frames the car in follows the screen shown.

const GARAGE: String = "res://ui/garage/garage.tscn"


func _hud(size: Vector2i) -> Array:
	var sv := SubViewport.new()
	sv.size = size
	tree.root.add_child(sv)
	var g: Node3D = (load(GARAGE) as PackedScene).instantiate() as Node3D
	sv.add_child(g)
	await frames(4)
	return [sv, g, g.get_hud()]


func test_root_has_no_side_panel_and_the_car_gets_the_width() -> void:
	MSTheme.set_phone(true)
	var size := Vector2i(1920, 1080)
	var h: Array = await _hud(size)
	var hud: GarageHud = h[2]
	hud.go_screen("garage")  # a fresh profile opens on the guided upgrade
	await frames(3)
	check(hud.get_screen() == "garage", "is on the garage root")
	check(not (hud.find_child("Panel", true, false) as Control).visible, "no side panel on the root")
	check((hud.find_child("Entries", true, false) as Control).visible and not (hud.find_child("Collection", true, false) as Control).visible, "entry points show on the root; the collection rail is its own screen")
	var free: Rect2 = hud.car_rect()
	check(free.size.x >= float(size.x) * 0.5, "root free rect is %.0f of %d px wide" % [free.size.x, size.x])
	check(free.size.y >= float(size.y) * 0.4, "root free rect is %.0f of %d px tall" % [free.size.y, size.y])
	for e: String in ["Entry_modify"]:
		var b: Button = hud.find_child(e, true, false) as Button
		check(b != null and b.size.y >= float(MSTheme.px(84.0)) - 1.0, "%s is a touch target" % e)
	check(hud.get_race_button().size.y >= float(MSTheme.px(84.0)) - 1.0, "RACE is tall")
	(h[0] as Node).queue_free()
	await frames(1)
	MSTheme.set_phone(false)


func test_every_screen_has_back_to_its_parent() -> void:
	MSTheme.set_phone(true)
	var h: Array = await _hud(Vector2i(1920, 1080))
	var hud: GarageHud = h[2]
	for screen: String in ["collection", "upgrades", "modify", "paint", "rims"]:
		hud.go_screen(screen)
		await frames(2)
		check(hud.get_screen() == screen, "%s opens" % screen)
		check(screen == "collection" or (hud.find_child("Panel", true, false) as Control).visible, "%s shows its list" % screen)
		hud.back_screen()
		var parent: String = str(GarageHud.SCREEN_PARENT[screen])
		check(hud.get_screen() == parent, "BACK from %s goes to %s, not %s" % [screen, parent, hud.get_screen()])
		hud.go_screen("garage")
	(h[0] as Node).queue_free()
	await frames(1)
	var alone := GarageHud.new()  # a bare HUD: the garage's own BACK handler would change scene
	tree.root.add_child(alone)
	await frames(2)
	alone.go_screen("garage")
	var closed: Array[bool] = [false]
	alone.back_pressed.connect(func() -> void: closed[0] = true)
	alone.back_screen()
	check(closed[0], "BACK on the root leaves the garage")
	alone.queue_free()
	await frames(1)
	MSTheme.set_phone(false)


func test_pages_follow_the_screen() -> void:
	var h: Array = await _hud(Vector2i(1920, 1080))
	var hud: GarageHud = h[2]
	hud.set_active_page("paint")
	check(hud.get_page_visible("paint") and not hud.get_page_visible("rims") and not hud.get_page_visible("upgrades"), "paint screen shows the paint page only")
	check(hud.get_swatch_buttons().size() > 0 and hud.get_rim_buttons().size() > 0, "paint and rim controls still exist")
	hud.set_active_page("upgrades")
	check(hud.get_page_visible("upgrades") and hud.get_buy_button("engine") != null, "upgrades screen carries the buy rows")
	hud.go_screen("garage")
	check(not hud.get_page_visible("upgrades"), "the root shows no page")
	(h[0] as Node).queue_free()
	await frames(1)


func test_free_rect_grows_when_the_list_goes() -> void:
	var h: Array = await _hud(Vector2i(1920, 1080))
	var hud: GarageHud = h[2]
	hud.go_screen("paint")
	await frames(3)
	var with_list: Rect2 = hud.car_rect()
	hud.go_screen("garage")
	await frames(3)
	var root: Rect2 = hud.car_rect()
	check(root.size.x > with_list.size.x, "the root free rect (%.0f) is wider than the paint screen's (%.0f)" % [root.size.x, with_list.size.x])
	(h[0] as Node).queue_free()
	await frames(1)


func test_select_never_overlaps_other_controls() -> void:
	for size: Vector2i in [Vector2i(1920, 1080), Vector2i(2556, 1179)]:
		MSTheme.set_phone(true)
		var h: Array = await _hud(size)
		var g: Node3D = h[1]
		var hud: GarageHud = h[2]
		hud.go_screen("garage")
		g.step_car(1)  # a car that is not the selected one: SELECT or BUY shows
		await frames(4)
		var act: Button = hud.find_child("CarAction", true, false) as Button
		check(act != null, "%s: the action exists" % size)
		if act != null and act.visible:
			var r: Rect2 = act.get_global_rect()
			var others: Array[Control] = [hud.get_race_button(), hud.find_child("Entry_modify", true, false) as Control, hud.find_child("Entry_collection", true, false) as Control, hud.find_child("CarHead", true, false) as Control]
			for o: Control in others:
				check(o != null and not r.intersects(o.get_global_rect()), "%s: SELECT %s over %s %s" % [size, r, o.name if o != null else "?", o.get_global_rect() if o != null else Rect2()])
		(h[0] as Node).queue_free()
		await frames(1)
	MSTheme.set_phone(false)
