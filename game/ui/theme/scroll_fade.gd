class_name ScrollFade
extends Control
## Fade along the bottom edge of a ScrollContainer while more content sits below it: a row cut by the edge reads as
## "more below" instead of a broken layout (D1 2026-12-07: settings, city map card, career card). Hidden at the end of
## the list. A top-level child, so the ScrollContainer does not lay it out as content; it follows the scroll's rect.

const H_PX: float = 64.0

var _scroll: ScrollContainer
var _tex: GradientTexture2D


## Adds a fade to scroll, blending into col (the surface under the list).
static func attach(scroll: ScrollContainer, col: Color = MSTheme.GRAPHITE) -> ScrollFade:
	var f := ScrollFade.new()
	f.name = "ScrollFade"
	f._scroll = scroll
	f.top_level = true
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.focus_mode = Control.FOCUS_NONE
	var g := Gradient.new()
	g.set_color(0, Color(col, 0.0))
	g.set_color(1, Color(col, 1.0))  # opaque at the edge: a row cut by it vanishes instead of showing half a line
	g.add_point(0.55, Color(col, 0.7))
	f._tex = GradientTexture2D.new()
	f._tex.gradient = g
	f._tex.fill_from = Vector2(0.5, 0.0)
	f._tex.fill_to = Vector2(0.5, 1.0)
	scroll.add_child(f)
	return f


## True while the list continues below the visible part.
func more_below() -> bool:
	var bar: VScrollBar = _scroll.get_v_scroll_bar()
	return bar.max_value - bar.page - bar.value > 1.0


func _process(_delta: float) -> void:
	var r: Rect2 = _scroll.get_global_rect()
	var h: float = minf(float(MSTheme.px(H_PX)), r.size.y * 0.4)
	global_position = Vector2(r.position.x, r.end.y - h)
	size = Vector2(r.size.x, h)
	visible = more_below()


func _draw() -> void:
	draw_texture_rect(_tex, Rect2(Vector2.ZERO, size), false)
