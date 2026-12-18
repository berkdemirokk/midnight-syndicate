class_name SpeedGauge
extends RefCounted
## Rev bar: a row of slanted segments (the display face leans the same way) that light left to right with the revs,
## warm white up to the redline and racing red past it. The last REDLINE share is always drawn, dim, so the limit is
## known before it is reached. It paints into the HUD's own HudTris (RaceHUD._paint), so it costs no draw call.
## ring_segments() stays here: the minimap rim and the countdown lamps use it.

const SEGMENTS: int = 26
const SEG_GAP_PX: float = 3.0
const BAR_H_PX: float = 12.0
const SLANT_PX: float = 5.0  ## the top edge of a segment is shifted right by this
const JOIN_PX: float = 0.6  ## ring segments overlap by this much so no seam shows (needs opaque colours: alpha beads)
## Opaque pre-blends for the rings: titanium at 18 percent over graphite, racing red at 45 percent over graphite.
static var TRACK_COL: Color = MSTheme.GRAPHITE_3.lerp(MSTheme.TITANIUM, 0.18)
static var REDLINE_COL: Color = MSTheme.GRAPHITE_3.lerp(MSTheme.RED, 0.45)
static var UNLIT_COL: Color = Color(0.03, 0.035, 0.045, 0.5)  ## dark: reads on a bright street too
static var UNLIT_RED_COL: Color = MSTheme.tint(MSTheme.RED_DEEP, 0.75)

var redline_norm: float = 0.85
var rpm_norm: float = 0.0


func set_rpm(v: float) -> void:
	rpm_norm = clampf(v, 0.0, 1.0)


## Segments lit for a rev share (a partly reached segment counts once its centre is passed).
func lit_count() -> int:
	return clampi(roundi(rpm_norm * float(SEGMENTS)), 0, SEGMENTS)


## The bar inside r (left to right). blink 0..1 dims the red segments in the limiter flash (1 is steady).
func paint(t: HudTris, r: Rect2, blink: float = 1.0) -> void:
	var pitch: float = (r.size.x - SLANT_PX) / float(SEGMENTS)
	var w: float = pitch - SEG_GAP_PX
	var lit: int = lit_count()
	var red_from: int = floori(redline_norm * float(SEGMENTS))
	for i: int in SEGMENTS:
		var x: float = r.position.x + pitch * float(i)
		var is_red: bool = i >= red_from
		var col: Color = UNLIT_RED_COL if is_red else UNLIT_COL
		if i < lit:
			col = MSTheme.tint(MSTheme.RED, blink) if is_red else MSTheme.PEARL
		var y0: float = r.position.y
		var y1: float = r.end.y
		t.convex(PackedVector2Array([Vector2(x + SLANT_PX, y0), Vector2(x + SLANT_PX + w, y0), Vector2(x + w, y1), Vector2(x, y1)]), col)


## Chord pairs along an arc, overlapping by JOIN_PX so no seam shows. One draw_multiline is one draw call;
## draw_arc and one draw_line per segment each cost a draw call of their own.
static func ring_segments(centre: Vector2, radius: float, a_from: float, a_to: float, steps: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var prev: Vector2 = centre + Vector2(cos(a_from), sin(a_from)) * radius
	for i: int in range(1, steps + 1):
		var a: float = a_from + (a_to - a_from) * float(i) / float(steps)
		var p: Vector2 = centre + Vector2(cos(a), sin(a)) * radius
		var chord: Vector2 = (p - prev).normalized() * JOIN_PX
		out.append(prev - chord)
		out.append(p + chord)
		prev = p
	return out
