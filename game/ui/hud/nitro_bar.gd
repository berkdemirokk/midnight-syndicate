class_name NitroBar
extends RefCounted
## Nitro tank as a slim vertical meter under a small bolt, at the right edge of the speed cluster. One colour per
## state, read at a glance: idle is warm grey, a full tank is racing red (pulsing: ready to fire), firing is bright
## red-white with a soft halo. A drift that is filling the tank blinks the top of the fill. Painted into the HUD's own
## HudTris: the column in the rect pass, the bolt in the line pass.

const FULL_EPS: float = 0.999
const PULSE_HZ: float = 3.0
const COL_W_PX: float = 12.0  ## the meter column
const BOLT_PX: float = 24.0  ## the bolt cell on top
const BOLT_GAP_PX: float = 8.0
const HALO_PX: float = 6.0
const CHARGE_HZ: float = 6.0  ## blink of the fill's top while a drift charges the tank
const TRACK_COL: Color = Color(0.03, 0.035, 0.045, 0.5)  ## dark: reads on a bright street too
const BOLT_UNITS: Array[Vector2] = [Vector2(0.18, -0.55), Vector2(-0.22, 0.08), Vector2(0.04, 0.08),
	Vector2(-0.18, 0.55), Vector2(0.24, -0.06), Vector2(-0.02, -0.06)]  ## in units of the bolt size, from its centre

## Colour tiers of the tank (kept for the tests and the garage; the HUD itself colours by state, see state_colour).
static var TIER_COLS: Array[Color] = [MSTheme.PEARL, MSTheme.GOLD, MSTheme.ACCENT]

var size_px: Vector2 = Vector2(40.0, 150.0)  ## the whole cell, bolt included
var amount: float = 0.0
var active: bool = false
var _pulse_t: float = 0.0
var charging: bool = false  ## a drift is filling the tank


func set_state(value: float, firing: bool, t_s: float, drift_charging: bool = false) -> void:
	amount = clampf(value, 0.0, 1.0)
	active = firing
	_pulse_t = t_s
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


## The meter's colour: warm grey while it fills, red when the tank is full, bright while firing.
static func state_colour(v: float, firing: bool, t_s: float) -> Color:
	if firing:
		return Color(1.0, 0.4, 0.28)  # hot: a brighter, warmer red than the accent
	if v >= FULL_EPS:
		return MSTheme.tint(MSTheme.ACCENT, 0.78 + 0.22 * sin(t_s * TAU * PULSE_HZ))
	return MSTheme.tint(MSTheme.TITANIUM, 0.85)


## The column of a cell of size sz centred on centre: under the bolt, centred on the cell.
static func column_rect(centre: Vector2, sz: Vector2) -> Rect2:
	var top: float = centre.y - sz.y * 0.5 + BOLT_PX + BOLT_GAP_PX
	return Rect2(centre.x - COL_W_PX * 0.5, top, COL_W_PX, centre.y + sz.y * 0.5 - top)


func paint_rects(t: HudTris, centre: Vector2) -> void:
	var col: Rect2 = column_rect(centre, size_px)
	var fill_h: float = col.size.y * amount
	var fill := Rect2(col.position.x, col.end.y - fill_h, col.size.x, fill_h)
	if active and amount > 0.0:  # soft halo: two wider, fainter rects round the fill
		for i: int in 2:
			var g: float = HALO_PX * float(2 - i)
			t.rect(Rect2(fill.position.x - g, fill.position.y - g, fill.size.x + g * 2.0, fill.size.y + g * 2.0), MSTheme.tint(MSTheme.ACCENT, 0.16))
	t.rect(col, TRACK_COL)
	if amount > 0.0:
		t.rect(fill, state_colour(amount, active, _pulse_t))
		if active:  # a white-hot core line down the fill
			t.rect(Rect2(fill.position.x + fill.size.x * 0.5 - 1.0, fill.position.y, 2.0, fill.size.y), MSTheme.tint(MSTheme.PEARL, 0.8))
	if charging and amount > 0.0:
		var blink: float = 0.5 + 0.5 * sin(_pulse_t * TAU * CHARGE_HZ)
		t.rect(Rect2(fill.position.x, fill.position.y, fill.size.x, minf(4.0, fill_h)), MSTheme.tint(MSTheme.PEARL, 0.35 + 0.6 * blink))
	for third: int in range(1, 3):  # two notches: a third and two thirds of a tank
		t.rect(Rect2(col.position.x, col.end.y - col.size.y * float(third) / 3.0 - 1.0, col.size.x, 2.0), Color(0.0, 0.0, 0.0, 0.5))


func paint_lines(t: HudTris, centre: Vector2) -> void:
	var bc := Vector2(centre.x, centre.y - size_px.y * 0.5 + BOLT_PX * 0.5)
	var bolt_col: Color = state_colour(amount, active, _pulse_t) if amount > 0.0 else MSTheme.tint(MSTheme.TITANIUM, 0.5)
	var bolt := PackedVector2Array()
	for i: int in range(1, BOLT_UNITS.size()):
		bolt.append(bc + BOLT_UNITS[i - 1] * BOLT_PX)
		bolt.append(bc + BOLT_UNITS[i] * BOLT_PX)
	t.multiline(bolt, bolt_col, 3.0, true)
