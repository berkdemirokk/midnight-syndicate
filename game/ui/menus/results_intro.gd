class_name ResultsIntro
extends Control
## Full-screen reward sequence before the results board (lead brief 2026-12-08). One beat at a time, centred:
## the finish place huge (the board's hero face, on a light streak), then the career stars pop one by one, then the
## cash counts up and lands with a ring, then REP and XP. Same type, colours and no frames as the board: it holds,
## slides a little to the left while it fades out, and the board behind it (its hero column slides in from the left)
## becomes the second view.
## Tap anywhere skips to the end. Reduced motion "off" never builds it (the board shows at once).

signal finished

const PLACE_PX: int = 200  ## the place numeral: the largest type in the game, it is the one thing this moment says
const PLACE_SUFFIX_PX: int = 60
const SUB_PX: int = 30
const CASH_PX: int = 96
const REP_PX: int = 40
const XP_PX: int = 24
const STAR_R: float = 36.0
const STAR_GAP: float = 24.0
const DIM: float = 1.0  ## menu backdrop: opaque, nothing behind the numbers
## Over the finish orbit the numbers stand in the left part on a dark that ends before the car (RaceScene shifts the orbit
## to the right for it). An even dim over the whole frame (0.6) sat on the winner's car and killed the moment.
const SHADE_OVER_RACE: PackedFloat32Array = [0.0, 0.3, 0.44, 0.58, 0.72]  ## share of the width ...
const SHADE_ALPHA: PackedFloat32Array = [0.82, 0.74, 0.5, 0.18, 0.0]  ## ... and the darkness there
const TEXT_SPAN_OVER_RACE: float = 0.54  ## the numbers are centred in this share of the width
const PLACE_IN_S: float = 0.4
const STAR_T0: float = 0.55
const STAR_STEP_S: float = 0.32
const STAR_POP_S: float = 0.45
const CASH_COUNT_S: float = 0.9
const BURST_S: float = 0.55
const TAIL_IN_S: float = 0.3
const HOLD_S: float = 1.1
const OUT_S: float = 0.3


class StarRow:
	extends Control
	var pop: Array[float] = [0.0, 0.0, 0.0]
	var earned: int = 0
	var r: float = 46.0
	var gap: float = 30.0

	func _draw() -> void:
		var w: float = 3.0 * r * 2.0 + 2.0 * gap
		var x0: float = (size.x - w) * 0.5 + r
		for i: int in 3:
			var c := Vector2(x0 + float(i) * (r * 2.0 + gap), size.y * 0.5)
			var on: bool = i < earned
			var s: float = ResultsScreen.pop_scale(pop[i]) if on else 1.0
			var col: Color = MSTheme.GOLD if on and pop[i] > 0.0 else MSTheme.tint(MSTheme.TITANIUM, 0.28)
			if s > 0.05:  # Match ResultsScreen: tiny stars can fail polygon triangulation.
				draw_colored_polygon(_star(c, r * s), col)
			if on and pop[i] > 0.0 and pop[i] < 1.0:  # the ring that spreads as each star lands
				draw_arc(c, r * (1.0 + pop[i] * 0.9), 0.0, TAU, 40, MSTheme.tint(MSTheme.GOLD, 1.0 - pop[i]), 4.0)

	static func _star(c: Vector2, rad: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for k: int in 10:
			var a: float = -PI * 0.5 + PI * float(k) / 5.0
			pts.append(c + Vector2(cos(a), sin(a)) * (rad if k % 2 == 0 else rad * 0.45))
		return pts


class Burst:
	extends Control
	var t: float = 0.0  ## 0..1

	func _draw() -> void:
		if t <= 0.0 or t >= 1.0:
			return
		var c: Vector2 = size * 0.5
		var a: float = 1.0 - t
		var rad: float = lerpf(size.y * 0.35, size.x * 0.62, t)
		draw_arc(c, rad, 0.0, TAU, 64, MSTheme.tint(MSTheme.GOLD, a * 0.9), 4.0 * a + 1.0, true)


var place_label: Label
var suffix_label: Label
var sub_label: Label
var stars: StarRow
var cash_label: Label
var rep_label: Label
var xp_label: Label
var _burst: Burst
var _centre: CenterContainer
var _streak: TextureRect  ## the light streak under the place, the board's car streak in the same colour
var _cash_box: Control
var _tw: Tween = null
var _cash: int = 0
var _rep: int = 0
var _done: bool = false
var _over_race: bool = false


## place: the player's finish position (0 = none); star_count: -1 hides the stars (not a career event).
func setup(place: int, place_suffix: String, subtitle: String, star_count: int, cash: int, rep: int, xp: String, over_race: bool) -> void:
	_cash = cash
	_rep = rep
	_over_race = over_race
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := TextureRect.new()
	dim.stretch_mode = TextureRect.STRETCH_SCALE
	dim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dim.modulate.a = DIM
	if over_race:
		var shade := Gradient.new()
		shade.offsets = SHADE_OVER_RACE
		var cols := PackedColorArray()
		for a: float in SHADE_ALPHA:
			cols.append(Color(0.012, 0.014, 0.02, a))
		shade.colors = cols
		var shade_tex := GradientTexture2D.new()
		shade_tex.gradient = shade
		shade_tex.width = 512
		shade_tex.height = 4
		dim.texture = shade_tex
	else:
		var grad := Gradient.new()
		grad.set_color(0, Color(0.075, 0.085, 0.115))
		grad.set_color(1, Color(0.008, 0.009, 0.013))
		var tex := GradientTexture2D.new()
		tex.gradient = grad
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.45)
		tex.fill_to = Vector2(1.05, 1.0)
		tex.width = 1024  # 256 banded into rings on a 2556 px screen
		tex.height = 512
		dim.texture = tex
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var accent: Color = MSTheme.GOLD if place == 1 else MSTheme.ACCENT
	var line := Gradient.new()
	line.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	line.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var line_tex := GradientTexture2D.new()
	line_tex.gradient = line
	line_tex.width = 256
	line_tex.height = 4
	_streak = TextureRect.new()
	_streak.texture = line_tex
	_streak.stretch_mode = TextureRect.STRETCH_SCALE
	_streak.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_streak.modulate = MSTheme.tint(accent, 0.0)
	_streak.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_streak)
	var centre := CenterContainer.new()
	_centre = centre
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if over_race:
		centre.anchor_right = TEXT_SPAN_OVER_RACE
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", MSTheme.px(MSTheme.SP_S))
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centre.add_child(col)

	var place_row := HBoxContainer.new()
	place_row.alignment = BoxContainer.ALIGNMENT_CENTER
	place_row.add_theme_constant_override("separation", MSTheme.px(MSTheme.SP_S))
	col.add_child(place_row)
	var gold: bool = place == 1
	place_label = _label(place_row, "slant", PLACE_PX, MSTheme.GOLD if gold else MSTheme.TEXT)
	place_label.text = str(place) if place > 0 else "-"
	suffix_label = _label(place_row, "slant", PLACE_SUFFIX_PX, MSTheme.GOLD if gold else MSTheme.TITANIUM)
	suffix_label.text = place_suffix
	suffix_label.visible = not place_suffix.is_empty()
	suffix_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	place_label.add_theme_constant_override("line_spacing", 0)
	sub_label = _label(col, "tracked", SUB_PX, MSTheme.GOLD if gold else MSTheme.TITANIUM)
	sub_label.text = subtitle

	stars = StarRow.new()
	stars.r = float(MSTheme.px(STAR_R))
	stars.gap = float(MSTheme.px(STAR_GAP))
	stars.earned = maxi(star_count, 0)
	stars.custom_minimum_size = Vector2(stars.r * 6.0 + stars.gap * 2.0 + stars.r * 2.0, stars.r * 2.6)
	stars.visible = star_count >= 0
	stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(stars)

	_cash_box = Control.new()
	_cash_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_cash_box)
	_burst = Burst.new()
	_burst.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_burst.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cash_box.add_child(_burst)
	cash_label = _label(_cash_box, "digits", CASH_PX, MSTheme.GOLD)
	cash_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cash_label.text = "+" + RaceHUD.money(cash)  # sized for the final figure in _play, once the label has its font in the tree

	var tail := BoxContainer.new()
	tail.vertical = over_race  # in the half beside the car one row of both ran off the left edge after a level-up
	tail.alignment = BoxContainer.ALIGNMENT_CENTER
	tail.add_theme_constant_override("separation", MSTheme.px(MSTheme.SP_S if over_race else MSTheme.SP_XL))
	col.add_child(tail)
	rep_label = _label(tail, "digits", REP_PX, MSTheme.TEXT)
	rep_label.text = "+%s %s" % [RaceHUD.group_int(rep), I18n.t("results.reward_rep")]
	xp_label = _label(tail, "tracked", XP_PX, MSTheme.TITANIUM)
	xp_label.text = xp
	xp_label.visible = not xp.is_empty()
	xp_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for c: CanvasItem in [place_label, suffix_label, sub_label, stars, _cash_box, tail]:
		c.modulate.a = 0.0
	_play.call_deferred(tail)


func _label(parent: Node, kind: String, px: int, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", MSTheme.font(kind))
	l.add_theme_font_size_override("font_size", MSTheme.font_px(MSTheme.px(float(px))))
	l.add_theme_color_override("font_color", col)
	# A shadow reuses the glyph atlas. Outlines allocated a second atlas per size at the flag.
	l.add_theme_constant_override("outline_size", 0)
	if _over_race:
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
		l.add_theme_constant_override("shadow_offset_x", 0)
		l.add_theme_constant_override("shadow_offset_y", MSTheme.px(3.0))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _play(tail: Control) -> void:
	_cash_box.custom_minimum_size = cash_label.get_minimum_size() + Vector2(MSTheme.px(80.0), 0.0)
	cash_label.text = "+" + RaceHUD.money(0)
	await get_tree().process_frame  # the column re-lays out around the cash box before the pivots are read
	if _done or not is_inside_tree():
		return
	place_label.pivot_offset = place_label.size * 0.5
	var pr: Rect2 = place_label.get_global_rect()
	var span: float = size.x * (TEXT_SPAN_OVER_RACE if _over_race else 1.0)
	_streak.position = Vector2(span * 0.16, pr.position.y + pr.size.y * 0.86)
	_streak.size = Vector2(span * 0.68, maxf(float(MSTheme.px(4.0)), 4.0))
	_cash_box.pivot_offset = _cash_box.size * 0.5
	_tw = create_tween().set_parallel(true)
	# 1. the place lands: fades in from a little larger
	_tw.tween_property(place_label, "modulate:a", 1.0, PLACE_IN_S * 0.6)
	_tw.tween_property(place_label, "scale", Vector2.ONE, PLACE_IN_S).from(Vector2(1.35, 1.35)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw.tween_property(_streak, "modulate:a", 0.9, PLACE_IN_S).set_delay(PLACE_IN_S * 0.3)
	_tw.tween_property(suffix_label, "modulate:a", 1.0, 0.2).set_delay(PLACE_IN_S * 0.7)
	_tw.tween_property(sub_label, "modulate:a", 1.0, 0.25).set_delay(PLACE_IN_S * 0.8)
	# 2. stars one by one
	var t: float = STAR_T0
	if stars.visible:
		_tw.tween_property(stars, "modulate:a", 1.0, 0.15).set_delay(t)
		for i: int in mini(stars.earned, 3):
			_tw.tween_method(_set_star.bind(i), 0.0, 1.0, STAR_POP_S).set_delay(t + STAR_STEP_S * float(i))
		t += STAR_STEP_S * float(maxi(mini(stars.earned, 3), 1)) + 0.25
	# 3. cash counts up, then lands with a burst
	_tw.tween_property(_cash_box, "modulate:a", 1.0, 0.15).set_delay(t)
	_tw.tween_method(_set_cash, 0.0, float(_cash), CASH_COUNT_S).set_delay(t).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_tw.tween_callback(func() -> void: if _cash > 0: UiSounds.cash()).set_delay(t)
	t += CASH_COUNT_S
	_tw.tween_property(_cash_box, "scale", Vector2.ONE, 0.3).from(Vector2(1.22, 1.22)).set_delay(t).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw.tween_method(_set_burst, 0.0, 1.0, BURST_S).set_delay(t)
	# 4. REP and XP
	t += 0.2
	_tw.tween_property(tail, "modulate:a", 1.0, TAIL_IN_S).set_delay(t)
	t += TAIL_IN_S + HOLD_S
	_tw.tween_callback(finish).set_delay(t)


func _set_star(v: float, i: int) -> void:
	stars.pop[i] = v
	stars.queue_redraw()


func _set_cash(v: float) -> void:
	cash_label.text = "+" + RaceHUD.money(int(v))


func _set_burst(v: float) -> void:
	_burst.t = v
	_burst.queue_redraw()


## Settles every beat at its end value (skip, captures), then fades out and frees itself.
func finish() -> void:
	if _done:
		return
	_done = true
	if _tw != null and _tw.is_valid():
		_tw.kill()
	finished.emit()
	var out: Tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	out.tween_property(self, "modulate:a", 0.0, OUT_S)
	if not MSTheme._still():
		out.tween_property(_centre, "position:x", -MSTheme.MOTION_SLIDE_PX * 2.0, OUT_S)  # leaves the way the board's hero column arrives
	out.chain().tween_callback(queue_free)


## Every beat at its final value, the sequence stopped: the moment the player sees just before the fade.
func settle() -> void:
	if _tw != null and _tw.is_valid():
		_tw.kill()
	for c: CanvasItem in [place_label, suffix_label, sub_label, stars, _cash_box, rep_label.get_parent()]:
		c.modulate.a = 1.0
	_streak.modulate.a = 0.9
	place_label.scale = Vector2.ONE
	_cash_box.scale = Vector2.ONE
	for i: int in 3:
		stars.pop[i] = 1.0
	stars.queue_redraw()
	_set_cash(float(_cash))
	_set_burst(0.0)


func _gui_input(e: InputEvent) -> void:
	if (e is InputEventMouseButton and (e as InputEventMouseButton).pressed) or (e is InputEventScreenTouch and (e as InputEventScreenTouch).pressed):
		accept_event()
		finish()
