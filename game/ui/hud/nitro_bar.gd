class_name NitroBar
extends RefCounted
## Nitro tank as a broad slanted bar with a bolt in front, the whole width of the speed cluster, right under the rev bar
## (2026-12-14: the slim vertical column beside the speed could not be read at a glance). One look per state: too
## little to fire is warm grey, usable is lime, a full tank glows and pulses, firing runs white-hot. A drift that is
## filling the tank blinks the end of the fill. Painted into the HUD's own HudTris, so it costs no draw call.

const FULL_EPS: float = 0.999
const PULSE_HZ: float = 1.5
const BAR_H_PX: float = 22.0
const BOLT_W_PX: float = 34.0  ## the bolt's cell, left of the bar
const BOLT_H_PX: float = 34.0
const HALO_PX: float = 9.0
const CHARGE_HZ: float = 6.0  ## blink of the fill's end while a drift charges the tank
const CHARGE_W_PX: float = 8.0
const TRACK_COL: Color = Color(0.03, 0.035, 0.045, 0.62)  ## dark: reads on a bright street too
## The bolt in units of its height from its centre, and its four triangles (the shape is not convex).
const BOLT: Array[Vector2] = [Vector2(0.2, -0.5), Vector2(-0.34, 0.1), Vector2(-0.03, 0.1), Vector2(-0.2, 0.5), Vector2(0.34, -0.12), Vector2(0.03, -0.12)]
const BOLT_TRIS: Array[int] = [0, 5, 1, 1, 5, 2, 2, 4, 3, 2, 5, 4]

## Colour tiers of the tank (kept for the tests and the garage; the HUD itself colours by state, see state_colour).
static var TIER_COLS: Array[Color] = [MSTheme.PEARL, MSTheme.GOLD, MSTheme.ACCENT]

var size_px: Vector2 = Vector2(318.0, 34.0)  ## the whole cell, bolt included
var amount: float = 0.0
var active: bool = false
var min_to_start: float = 0.0  ## least tank that starts the nitro (CarSpec.nitro_min_to_start)
var _pulse_t: float = 0.0
var charging: bool = false  ## a drift is filling the tank


func set_state(value: float, firing: bool, t_s: float, drift_charging: bool = false, least: float = 0.0) -> void:
	amount = clampf(value, 0.0, 1.0)
	active = firing
	_pulse_t = t_s
	min_to_start = least
	charging = drift_charging and not firing and amount < FULL_EPS


## Tier of a tank at v: 0 under a third, 1 under two thirds, 2 above.
static func tier_for(v: float) -> int:
	return clampi(int(floor(clampf(v, 0.0, 1.0) * 3.0)), 0, 2)


static func tier_color(v: float) -> Color:
	return TIER_COLS[tier_for(v)]


## Fill of each block, 0..1, for a tank at value v. Blocks fill in order, the last one part-filled.
static func segment_fills(v: float, count: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var x: float = clampf(v, 0.0, 1.0) * float(count)
	for s: int in count:
		out.append(clampf(x - float(s), 0.0, 1.0))
	return out


## The fill's colour: grey under the least charge that fires, lime from there, pulsing when full, white-hot while firing.
static func state_colour(v: float, firing: bool, t_s: float, least: float = 0.0) -> Color:
	if firing:
		return MSTheme.ACCENT.lerp(Color.WHITE, 0.6)
	if v >= FULL_EPS:
		return MSTheme.ACCENT.lerp(Color.WHITE, 0.18 + 0.18 * sin(t_s * TAU * PULSE_HZ))
	return MSTheme.ACCENT if v >= least else MSTheme.TITANIUM


## The bar of a cell of size sz centred on centre: right of the bolt, centred on the cell's height.
static func bar_rect(centre: Vector2, sz: Vector2) -> Rect2:
	var left: float = centre.x - sz.x * 0.5 + BOLT_W_PX
	return Rect2(left, centre.y - BAR_H_PX * 0.5, centre.x + sz.x * 0.5 - left, BAR_H_PX)


## The nitro bolt, h tall, centred on c. The touch button draws the same one.
static func bolt(t: HudTris, c: Vector2, h: float, col: Color) -> void:
	var rim := PackedVector2Array()
	for p: Vector2 in BOLT:
		rim.append(c + p * h)
	for i: int in range(0, BOLT_TRIS.size(), 3):
		t.convex(PackedVector2Array([rim[BOLT_TRIS[i]], rim[BOLT_TRIS[i + 1]], rim[BOLT_TRIS[i + 2]]]), col)
	t.outline(rim, col, 1.5)


func paint(t: HudTris, centre: Vector2) -> void:
	var bar: Rect2 = bar_rect(centre, size_px)
	var skew: float = bar.size.y * MSTheme.SKEW_RATIO * 2.0  # leans like the rev bar's segments above it
	var col: Color = state_colour(amount, active, _pulse_t, min_to_start)
	var lit: bool = active or amount >= FULL_EPS
	var fill := Rect2(bar.position, Vector2(skew + (bar.size.x - skew) * amount, bar.size.y))
	if lit and amount > 0.0:
		t.soft(HudTris.slant_points(fill, skew), MSTheme.tint(MSTheme.ACCENT, 0.42), HALO_PX)
	t.slant(bar, skew, TRACK_COL)
	if amount > 0.0:
		t.slant(fill, skew, col)
	if charging and amount > 0.0:
		var blink: float = 0.5 + 0.5 * sin(_pulse_t * TAU * CHARGE_HZ)
		t.slant(Rect2(fill.end.x - CHARGE_W_PX - skew, fill.position.y, CHARGE_W_PX + skew, fill.size.y), skew, MSTheme.tint(Color.WHITE, 0.35 + 0.6 * blink))
	for third: int in range(1, 3):  # two cuts: a third and two thirds of a tank
		t.slant(Rect2(bar.position.x + (bar.size.x - skew) * float(third) / 3.0 - 1.5, bar.position.y, 3.0 + skew, bar.size.y), skew, Color(0.0, 0.0, 0.0, 0.6))
	t.outline(HudTris.slant_points(bar, skew), MSTheme.tint(MSTheme.PEARL, 0.55), 1.5)
	var bc := Vector2(centre.x - size_px.x * 0.5 + BOLT_W_PX * 0.5 - 4.0, centre.y)
	bolt(t, bc + Vector2(1.5, 2.0), BOLT_H_PX, Color(0.0, 0.0, 0.0, 0.55))  # a shadow: the HUD type has its outline
	bolt(t, bc, BOLT_H_PX, col)
