class_name PursuitHud
extends CanvasLayer
## Pursuit HUD: heat segments, the goal line (escape, or the survive timer), bust and escape gauges, a radar of the
## police cars, and the BUSTED / ESCAPED banner. Same visual language as the race HUD: graphite, racing red, titanium
## hairlines, tracked captions. Visuals only: the pursuit rules set the values. The radar sits on the left, under the
## lap clock; the gauges sit under the heat line. Hidden until the chase starts (heat above 0) and again once it is over
## (clear). While it is up the race HUD takes its secondary texts away: both use the top centre and the left side.

const RADAR_RANGE_M: float = 120.0  ## police beyond this range are drawn on the rim
const EDGE_RANGE_M: float = 90.0  ## a police car behind the player and closer than this puts a flashing arrow on the screen edge
const EDGE_MIN_BEHIND_M: float = 4.0  ## "behind" means at least this far back: a car alongside is on the screen
const RADAR_RADIUS_PX: float = 96.0
const RADAR_POS: Vector2 = Vector2(30.0, 360.0)  ## top-left of the radar box, pixels at 1080 p height; scaled with the screen
const BAR_W_PX: float = 170.0  ## at 1080 p height; scaled with the screen
const BAR_H_PX: float = 10.0
const SEG_W_PX: float = 34.0  ## one heat segment, a skewed bar
const SEG_H_PX: float = 10.0
const SEG_GAP_PX: float = 6.0
const SCALE_MIN: float = 0.6  ## phone landscape (about 390 px high) keeps the gauges readable and on screen
const SCALE_MAX: float = 1.25
const BANNER_Y_K: float = 0.36  ## banner height on the screen: above the road ahead and the phone speed digits, under the gauges
const HEAT_Y_PX: float = 214.0  ## heat segments, under the gauge captions (they ended at about 198 and the segments started at 200)
const HINT_Y_PX: float = 238.0  ## the route or hiding-spot hint, under the heat segments
const SKEW_PX: float = 4.0  ## segment lean: the top edge sits this far right of the bottom edge
const BUST_COLOUR: Color = MSTheme.DANGER
const ESCAPE_COLOUR: Color = MSTheme.GO
const HEAT_COLOUR: Color = MSTheme.RED
const LIGHT_RED_UI: Color = Color("#FF2A2A")
const LIGHT_BLUE_UI: Color = Color("#2A7BFF")
const POLICE_COLOUR: Color = MSTheme.DANGER
static var EMPTY_SEG_COLOUR: Color = MSTheme.GRAPHITE_3
static var RADAR_BG: Color = MSTheme.PLATE_BG
static var RADAR_RING: Color = MSTheme.tint(MSTheme.TITANIUM, 0.35)

var _heat: Label
var _goal: Label
var _banner: Label
var _hint: Label
var _panel: Control
var _heat_now: int = 0
var _heat_max: int = 5
var _bust: float = 0.0
var _escape: float = 0.0
var _dots: PackedVector2Array = PackedVector2Array()
var _nearest_m: float = INF  ## metres to the nearest police car (INF = none); read under the radar
var _flash_red: bool = true  ## light bar phase: the edge arrow for a car behind flashes with it
var _ui_scale: float = 1.0  ## screen height over 1080, clamped: the radar and gauges follow the screen
var _type_scale: float = RaceHUD.hud_scale()  ## 1.4 on a phone, like the race HUD: the heat, goal, gauge and hint texts


func _init() -> void:
	add_to_group("pursuit_hud")  # RaceHUD starts its centre popups below the heat and goal lines
	layer = 4
	_heat = Label.new()
	# Top centre, where the race HUD has its track caption outside a chase; the top-left corner holds place, lap and clock.
	_heat.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_heat.offset_top = 92.0 * _type_scale
	_heat.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_heat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_heat.add_theme_font_override("font", MSTheme.font("tracked"))
	_heat.add_theme_font_size_override("font_size", roundi(26.0 * _type_scale))
	_heat.add_theme_color_override("font_color", MSTheme.TITANIUM)
	add_child(_heat)
	_goal = Label.new()
	_goal.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_goal.offset_top = 124.0 * _type_scale
	_goal.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_goal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_goal.add_theme_font_override("font", MSTheme.font("tracked"))
	_goal.add_theme_font_size_override("font_size", roundi(22.0 * _type_scale))
	_goal.add_theme_color_override("font_color", MSTheme.STEEL)
	add_child(_goal)
	_panel = Control.new()
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.draw.connect(_draw_panel)
	add_child(_panel)
	_hint = Label.new()  # hiding spot hint: top centre under the heat segments, high above the car and its exhaust flames
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_hint.offset_top = HINT_Y_PX * _type_scale
	_hint.offset_bottom = _hint.offset_top + 30.0 * _type_scale
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_override("font", MSTheme.font("tracked"))
	_hint.add_theme_font_size_override("font_size", roundi(22.0 * _type_scale))
	_hint.add_theme_color_override("font_color", ESCAPE_COLOUR)
	# The approach distance changes quickly. Keep it legible over bright facades.
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(MSTheme.GRAPHITE.r, MSTheme.GRAPHITE.g, MSTheme.GRAPHITE.b, 0.94)
	plate.content_margin_left = 14.0 * _type_scale
	plate.content_margin_right = plate.content_margin_left
	plate.content_margin_top = 3.0 * _type_scale
	plate.content_margin_bottom = plate.content_margin_top
	_hint.add_theme_stylebox_override("normal", plate)
	_hint.visible = false
	add_child(_hint)
	_banner = Label.new()
	_banner.set_anchors_preset(Control.PRESET_CENTER)
	_banner.anchor_top = BANNER_Y_K
	_banner.anchor_bottom = BANNER_Y_K
	_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner.grow_vertical = Control.GROW_DIRECTION_BOTH
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_theme_font_override("font", MSTheme.font("display"))
	_banner.add_theme_font_size_override("font_size", 72)
	_banner.add_theme_color_override("font_color", MSTheme.PEARL)
	_banner.add_theme_color_override("font_outline_color", MSTheme.OUTLINE)
	_banner.add_theme_constant_override("outline_size", 6)
	add_child(_banner)
	for l: Label in [_heat, _goal, _hint]:  # over a pale sky, like the race HUD texts
		l.add_theme_color_override("font_outline_color", HudText.OUTLINE_COL)
		l.add_theme_constant_override("outline_size", HudText.OUTLINE_PX)


func set_heat(heat: int, max_heat: int) -> void:
	_heat.text = "" if heat <= 0 else I18n.t("pursuit.heat") % [heat, max_heat]
	_heat_now = heat
	_heat_max = max_heat
	_goal.visible = heat > 0
	_panel.visible = heat > 0
	_panel.queue_redraw()


func set_goal(text: String) -> void:
	_goal.text = text


## Empty text hides the hint.
func set_hint(text: String) -> void:
	_hint.text = text
	_hint.visible = text != "" and _heat_now > 0


## The bust banner is DANGER; every other banner (escaped, survived) is GO.
func set_banner(text: String) -> void:
	_banner.text = text
	var col: Color = MSTheme.DANGER if text == I18n.t("pursuit.busted") else MSTheme.GO
	_banner.add_theme_color_override("font_color", col)


## The chase is on the screen.
func is_on() -> bool:
	return _heat_now > 0


## The chase is over: nothing of it stays on the screen.
func clear() -> void:
	set_heat(0, _heat_max)
	set_hint("")
	set_banner("")


## bust and escape are 0..1 fills; dots are police positions in the player's frame (x right, y ahead, metres).
func set_gauges(bust: float, escape: float, dots: PackedVector2Array) -> void:
	var b: float = clampf(bust, 0.0, 1.0)
	var e: float = clampf(escape, 0.0, 1.0)
	if b == _bust and e == _escape and dots == _dots:  # called every physics step: redraw only on change
		return
	_bust = b
	_escape = e
	_dots = dots
	_panel.queue_redraw()


## Metres to the nearest police car, shown under the radar. INF or a negative value hides it. Whole metres: redraws on change only.
func set_nearest(metres: float) -> void:
	var m: float = INF if (metres < 0.0 or not is_finite(metres)) else floorf(metres)
	if m == _nearest_m:
		return
	_nearest_m = m
	_panel.queue_redraw()


## Light bar phase from PursuitMode (it flips every LIGHT_FLASH_S). Redraws only while a car is close behind: the edge arrow flashes.
func set_flash(red_on: bool) -> void:
	if red_on == _flash_red:
		return
	_flash_red = red_on
	if _edge_dot().x != INF:
		_panel.queue_redraw()


## Nearest police car that is behind the player and close enough to matter (out of the view ahead), as a radar dot; x = INF when none.
func _edge_dot() -> Vector2:
	var best := Vector2(INF, 0.0)
	var best_d: float = EDGE_RANGE_M
	for d: Vector2 in _dots:
		if d.y < -EDGE_MIN_BEHIND_M and d.length() < best_d:
			best_d = d.length()
			best = d
	return best


## The radar disc's box on a screen of size sz: it starts right of the notch or Dynamic Island, like the race HUD frame.
static func radar_rect(sz: Vector2) -> Rect2:
	var ru: float = clampf(sz.y / 1080.0, SCALE_MIN, SCALE_MAX)
	return Rect2(RADAR_POS * ru + Vector2(MSTheme.safe_insets().x, 0.0), Vector2.ONE * RADAR_RADIUS_PX * ru * 2.0)


func _draw_panel() -> void:
	if _heat_now <= 0:
		return
	var sz: Vector2 = _panel.size
	var ru: float = clampf(sz.y / 1080.0, SCALE_MIN, SCALE_MAX)  # the radar holds no text: it keeps its size on a phone, clear of the pads
	_ui_scale = ru * _type_scale
	var u: float = _ui_scale
	var cx: float = sz.x * 0.5
	# Heat: one skewed segment per heat level, lit in racing red and in DANGER at the top of the ladder.
	var seg_col: Color = BUST_COLOUR if _heat_now >= _heat_max else HEAT_COLOUR
	var seg_w: float = SEG_W_PX * u
	var seg_h: float = SEG_H_PX * u
	var lean: float = SKEW_PX * u
	var total: float = float(_heat_max) * seg_w + float(_heat_max - 1) * SEG_GAP_PX * u
	for i: int in _heat_max:
		var x0: float = cx - total * 0.5 + float(i) * (seg_w + SEG_GAP_PX * u)
		var y0: float = HEAT_Y_PX * u  # below the gauge captions
		var poly := PackedVector2Array([Vector2(x0 + lean, y0), Vector2(x0 + seg_w + lean, y0),
			Vector2(x0 + seg_w, y0 + seg_h), Vector2(x0, y0 + seg_h)])
		_panel.draw_colored_polygon(poly, seg_col if i < _heat_now else EMPTY_SEG_COLOUR)
	_bar(Vector2(cx - (12.0 + BAR_W_PX) * u, 164.0 * u), _bust, BUST_COLOUR, I18n.t("pursuit.gauge.bust"))
	_bar(Vector2(cx + 12.0 * u, 164.0 * u), _escape, ESCAPE_COLOUR, I18n.t("pursuit.gauge.escape"))
	var r: float = RADAR_RADIUS_PX * ru
	var centre: Vector2 = radar_rect(sz).get_center()
	_panel.draw_circle(centre, r, RADAR_BG)
	_panel.draw_arc(centre, r, 0.0, TAU, 48, RADAR_RING, 2.0 * ru)
	var arrow: float = ru
	_panel.draw_colored_polygon(PackedVector2Array([centre + Vector2(0.0, -10.0) * arrow, centre + Vector2(-7.0, 7.0) * arrow, centre + Vector2(7.0, 7.0) * arrow]), MSTheme.PEARL)
	var k: float = r / RADAR_RANGE_M
	for d: Vector2 in _dots:  # drawn over the player arrow: a car alongside must not hide under it
		var p: Vector2 = centre + Vector2(d.x, -d.y) * k  # d.y is ahead: negative (behind) is down the screen
		var off: Vector2 = p - centre
		if off.length() > r:
			p = centre + off.normalized() * r
		_panel.draw_circle(p, 6.0 * ru, POLICE_COLOUR)
	if _nearest_m != INF:  # distance to the nearest unit, under the radar disc
		var fs_d: int = roundi(20.0 * u)
		var at_d: Vector2 = centre + Vector2(-r, r + float(fs_d) + 4.0 * ru)
		var txt: String = "%d m" % int(_nearest_m)
		_panel.draw_string_outline(MSTheme.font("tracked"), at_d, txt, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, fs_d, HudText.OUTLINE_PX, HudText.OUTLINE_COL)
		_panel.draw_string(MSTheme.font("tracked"), at_d, txt, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, fs_d, MSTheme.PEARL)
	var edge: Vector2 = _edge_dot()
	if edge.x != INF:  # a chaser behind and out of view: a red / blue arrow on the side it comes from, stronger when closer
		var near_k: float = 1.0 - clampf(edge.length() / EDGE_RANGE_M, 0.0, 1.0)
		var col: Color = MSTheme.tint(LIGHT_RED_UI if _flash_red else LIGHT_BLUE_UI, 0.45 + 0.5 * near_k)
		var side: float = -1.0 if edge.x < 0.0 else 1.0
		var ex: float = sz.x * 0.5 + side * (sz.x * 0.5 - 28.0 * ru)
		var ey: float = sz.y * 0.55
		var a: float = 22.0 * ru
		_panel.draw_colored_polygon(PackedVector2Array([Vector2(ex + side * a * 0.6, ey), Vector2(ex - side * a * 0.6, ey - a), Vector2(ex - side * a * 0.6, ey + a)]), col)


## A gauge: graphite track, a hairline in the fill colour, the fill, and a tracked caption in the fill colour.
func _bar(pos: Vector2, ratio: float, colour: Color, caption: String) -> void:
	var w: float = BAR_W_PX * _ui_scale
	var rect := Rect2(pos, Vector2(w, BAR_H_PX * _ui_scale))
	_panel.draw_rect(rect, MSTheme.GRAPHITE_3)
	if ratio > 0.0:
		_panel.draw_rect(Rect2(pos, Vector2(w * ratio, rect.size.y)), colour)
	_panel.draw_rect(rect, MSTheme.tint(MSTheme.TITANIUM, 0.35), false, maxf(1.0, 1.5 * _ui_scale))
	var fs: int = roundi(18.0 * _ui_scale)
	var at: Vector2 = pos + Vector2(0.0, rect.size.y + fs + 2.0 * _ui_scale)
	_panel.draw_string_outline(MSTheme.font("tracked"), at, caption, HORIZONTAL_ALIGNMENT_LEFT, w, fs, HudText.OUTLINE_PX, HudText.OUTLINE_COL)
	_panel.draw_string(MSTheme.font("tracked"), at, caption, HORIZONTAL_ALIGNMENT_LEFT, w, fs, colour)
