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


func test_inspect_opens_the_full_width_and_returns_to_previous_page() -> void:
	MSTheme.set_phone(true)
	var h := await _hud(Vector2i(1920, 1080))
	var hud: GarageHud = h[2]
	hud.go_screen("upgrades")
	await frames(3)
	var previous := hud.car_rect()
	var inspect := hud.find_child("Inspect", true, false) as Button
	inspect.pressed.emit()
	await frames(4)
	check(hud.get_screen() == "inspect" and hud.car_rect().size.x > 1700.0, "both columns cleared")
	hud.back_screen()
	await frames(4)
	check(hud.get_screen() == "upgrades" and hud.car_rect().is_equal_approx(previous), "restores the previous panels")
	await cleanup([h[0]])
	MSTheme.set_phone(false)


func test_root_has_no_side_panel_and_the_car_gets_the_width() -> void:
	MSTheme.set_phone(true)
	var size := Vector2i(1920, 1080)
	var h: Array = await _hud(size)
	var hud: GarageHud = h[2]
	check(hud.get_screen() == "garage", "normal entry starts with the car, not the upgrade list")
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


## "SATIN AL <price>" (BUY) regression: the SELECT/BUY pill and the purchase screen's BuyCta, text included, stay inside
## the viewport safe rect at the shipped sizes and in all four languages, even with a seven-digit price.
func test_buy_button_text_stays_inside_the_safe_rect() -> void:
	var old_lang: String = Settings.language
	for size: Vector2i in [Vector2i(1334, 750), Vector2i(1920, 1080), Vector2i(2556, 1179), Vector2i(2048, 1536)]:
		MSTheme.set_phone(size.x != 1920 and size.x != 2048)
		for lang: String in ["tr", "en", "es", "ca"]:
			Settings.language = lang
			var h: Array = await _hud(size)
			var hud: GarageHud = h[2]
			var ins: Vector4 = MSTheme.safe_insets()
			var safe := Rect2(Vector2(ins.x, ins.y), Vector2(size) - Vector2(ins.x + ins.z, ins.y + ins.w))
			var state: Dictionary = {"car_id": "x", "owned": false, "selected": false, "price": 12345678, "car_count": 3, "class": "street"}
			for screen: String in ["garage", "purchase"]:
				if screen == "purchase":  # the real flow: stand on a car that is not owned
					for i: int in 12:
						if not bool(hud._state.get("owned", true)):
							break
						(h[1] as Node3D).step_car(1)
						await frames(3)
				hud.go_screen(screen, false)
				if screen == "garage":
					hud._refresh_car(state)  # the longest price
				await frames(3)
				var b: Button = hud.find_child("CarAction" if screen == "garage" else "BuyCta", true, false) as Button
				var tag: String = "%s %s %s" % [size, lang, screen]
				check(b != null and b.is_visible_in_tree(), "%s: the BUY button shows" % tag)
				if b == null:
					continue
				var r: Rect2 = b.get_global_rect()
				check(safe.encloses(r), "%s: BUY %s is inside the safe rect %s" % [tag, r, safe])
				var text_w: float = b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x
				check(text_w <= r.size.x - 8.0, "%s: BUY text %.0f px fits its %.0f px plate" % [tag, text_w, r.size.x])
			(h[0] as Node).queue_free()
			await frames(1)
	Settings.language = old_lang
	MSTheme.set_phone(false)


## The upgrade rows' "SATIN AL" pill and price (final RC, 1334x750 TR: both clipped at the panel's right edge): every row's
## price and pill, text included, stays inside its card and the viewport safe rect, at the shipped sizes in all four languages.
func test_upgrade_buy_pills_stay_inside_the_card_and_safe_rect() -> void:
	var old_lang: String = Settings.language
	for size: Vector2i in [Vector2i(1334, 750), Vector2i(1920, 1080), Vector2i(2556, 1179), Vector2i(2048, 1536)]:
		MSTheme.set_phone(size.x != 1920 and size.x != 2048)
		for lang: String in ["tr", "en", "es", "ca"]:
			Settings.language = lang
			var h: Array = await _hud(size)
			var hud: GarageHud = h[2]
			var ins: Vector4 = MSTheme.safe_insets()
			var safe := Rect2(Vector2(ins.x, ins.y), Vector2(size) - Vector2(ins.x + ins.z, ins.y + ins.w))
			hud.go_screen("upgrades", false)
			await frames(4)
			for part: String in hud._rows:
				var row: Dictionary = hud._rows[part]
				var card: Control = row["buy"]
				for k: String in ["price", "cta"]:
					var l: Label = row[k]
					var tag: String = "%s %s %s %s" % [size, lang, part, k]
					if not l.is_visible_in_tree() or l.text.is_empty():
						continue
					var r: Rect2 = l.get_global_rect()
					var c: Rect2 = card.get_global_rect()  # the list scrolls vertically: only the horizontal extent is asserted
					check(r.position.x >= safe.position.x and r.end.x <= safe.end.x, "%s: %s is inside the safe rect %s" % [tag, r, safe])
					check(r.position.x >= c.position.x - 1.0 and r.end.x <= c.end.x + 1.0, "%s: %s is inside its card %s" % [tag, r, c])
					var text_w: float = l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
					check(text_w <= r.size.x + 1.0, "%s: text %.0f px fits its %.0f px label" % [tag, text_w, r.size.x])
			(h[0] as Node).queue_free()
			await frames(1)
	Settings.language = old_lang
	MSTheme.set_phone(false)


## UI audit 2026-12-14: the paint screen's FINISH row (GLOSS / METALLIC / MATTE) was cut and faded by the bottom of the
## page area. On the phone every finish button is inside the viewport and inside the visible part of the page scroll.
func test_paint_finish_row_is_fully_visible_on_the_phone() -> void:
	for size: Vector2i in [Vector2i(1920, 1080), Vector2i(2556, 1179)]:
		MSTheme.set_phone(true)
		var h: Array = await _hud(size)
		var hud: GarageHud = h[2]
		hud.go_screen("paint", false)
		await frames(4)
		var sc: ScrollContainer = hud.find_child("PageScroll", true, false) as ScrollContainer
		check(sc != null, "%s: the phone page scroll exists" % size)
		for f: String in CarMaterials.FINISHES:
			var b: Button = hud.find_child("Finish_" + f, true, false) as Button
			check(b != null and b.is_visible_in_tree(), "%s: finish %s shows" % [size, f])
			if b == null or sc == null:
				continue
			var r: Rect2 = b.get_global_rect()
			check(Rect2(Vector2.ZERO, Vector2(size)).encloses(r), "%s: finish %s %s is inside the viewport" % [size, f, r])
			check(sc.get_global_rect().grow(1.0).encloses(r), "%s: finish %s %s is not cut by the page area %s" % [size, f, r, sc.get_global_rect()])
		(h[0] as Node).queue_free()
		await frames(1)
	MSTheme.set_phone(false)


## The upgrade rows' part names (NEUMÁTICOS, PNEUMÀTICS) shrink to their row instead of ending in an ellipsis, and the
## selected row's marker is an Acid Lime bar left of the name (it was a pearl "\" beside the price).
func test_upgrade_part_names_fit_and_the_marker_is_lime() -> void:
	var old_lang: String = Settings.language
	MSTheme.set_phone(true)
	for lang: String in ["es", "ca", "tr"]:
		Settings.language = lang
		var h: Array = await _hud(Vector2i(1920, 1080))
		var hud: GarageHud = h[2]
		hud.go_screen("upgrades", false)
		await frames(4)
		for part: String in GarageHud.PARTS:
			var row: Dictionary = (hud.get("_rows") as Dictionary)[part]
			var lab: Label = row["name"]
			var w: float = lab.get_theme_font("font").get_string_size(lab.text, HORIZONTAL_ALIGNMENT_LEFT, -1, lab.get_theme_font_size("font_size")).x
			check(w <= lab.size.x + 1.0, "%s %s: the part name %s (%.0f px) fits its %.0f px" % [lang, part, lab.text, w, lab.size.x])
			var badge: Control = row["badge"]
			var sb: StyleBoxFlat = badge.get_theme_stylebox("panel") as StyleBoxFlat
			check(sb != null and sb.bg_color.is_equal_approx(MSTheme.ACCENT) and sb.skew == Vector2.ZERO, "%s %s: the marker is an upright Acid Lime bar" % [lang, part])
			check(badge.get_global_rect().end.x <= lab.get_global_rect().position.x + 1.0, "%s %s: the marker sits left of the name" % [lang, part])
		(h[0] as Node).queue_free()
		await frames(1)
	Settings.language = old_lang
	MSTheme.set_phone(false)
