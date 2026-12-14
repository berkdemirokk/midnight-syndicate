extends "res://tests/test_case.gd"
## UI system tokens (docs/ui/UI_SYSTEM.md): the type scale steps clearly, phone sizes stay above the 11 pt floor,
## spacing sits on the 4 px half-grid, and the motion helpers land on their end values.


func test_type_scale_steps_and_phone_floor() -> void:
	var scale: Array[int] = [MSTheme.TYPE_HERO, MSTheme.TYPE_DISPLAY, MSTheme.TYPE_TITLE, MSTheme.TYPE_HEADING,
		MSTheme.TYPE_BODY, MSTheme.TYPE_LABEL]
	for i: int in scale.size() - 1:
		check(float(scale[i]) / float(scale[i + 1]) >= 1.18, "type step %d -> %d is too flat" % [scale[i], scale[i + 1]])
	var was: bool = MSTheme.phone
	MSTheme.set_phone(true)
	check(MSTheme.font_px(MSTheme.px(MSTheme.TYPE_LABEL)) >= MSTheme.FONT_FLOOR_PX, "phone label under the 11 pt floor")
	MSTheme.set_phone(was)


func test_spacing_on_grid() -> void:
	for v: int in [MSTheme.SP_XS, MSTheme.SP_S, MSTheme.SP_M, MSTheme.SP_L, MSTheme.SP_XL, MSTheme.SP_2XL, MSTheme.SP_3XL]:
		check(v % 4 == 0, "spacing %d is off the 4 px grid" % v)


func test_count_up_and_enter_land_on_end_values() -> void:
	var l := Label.new()
	var p := Control.new()
	add(p)
	p.add_child(l)
	MSTheme.count_up(l, 12500, func(v: int) -> String: return "₺%d" % v)
	MSTheme.enter(p)
	await frames(roundi(maxf(MSTheme.MOTION_COUNT_S, MSTheme.MOTION_ENTER_S) * 60.0) + 6)
	check(l.text == "₺12500", "count-up ended on %s" % l.text)
	check(is_equal_approx(p.modulate.a, 1.0), "enter left alpha at %.2f" % p.modulate.a)
	check(p.position.is_equal_approx(Vector2.ZERO), "enter left the panel at %s" % str(p.position))
	await cleanup([p])


func test_press_feedback_connects_once() -> void:
	var b := Button.new()
	MSTheme.press_feedback(b)
	MSTheme.press_feedback(b)
	check(b.button_down.get_connections().size() == 1, "press feedback connected twice")
	b.free()


## The city screen wears the game's theme: without it ENTER, its one primary action, showed as the engine's grey button.
func test_city_screen_primary_is_lime() -> void:
	var screen: Control = add((load("res://ui/menus/city_select.tscn") as PackedScene).instantiate()) as Control
	await frames(2)
	var sb: StyleBoxFlat = (screen.find_child("Action", true, false) as Button).get_theme_stylebox("normal") as StyleBoxFlat
	check(sb != null and sb.bg_color.is_equal_approx(MSTheme.ACCENT), "ENTER on the city screen is not the lime primary")
	await cleanup([screen])
