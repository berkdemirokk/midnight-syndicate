class_name NitroBar
extends RefCounted
## Nitro tank as a vertical bar of SEGMENTS blocks that fill bottom to top, a lightning mark on top. A column reads its
## level at a glance where the earlier small ring did not (UI_AUDIT 2026-12-08 #3). The fill colour steps through the
## tank tiers, glows while nitro is firing and pulses when the tank is full. Painted into the HUD's own canvas: the
## plate and blocks in the rect pass, the bolt in the line pass.

const FULL_EPS: float = 0.999
const PULSE_HZ: float = 4.0
const DISC_BG: Color = Color(0.039, 0.043, 0.051, 0.9)  ## the tachometer plate is 0.84: this smaller plate sat on bright signage and a lit facade at 0.74
const SEGMENTS: int = 10  ## blocks in the column
const SEG_GAP_PX: float = 4.0  ## gap between two blocks
const PAD_PX: float = 6.0  ## plate margin around the column
const VIOLET: Color = MSTheme.RED  ## the HUD accent (name kept from the release; STREET EMPIRE racing red)
const TRACK_RING_COL: Color = Color(0.17, 0.18, 0.2)  ## empty block: titanium 20 % over graphite, pre-blended
const GLOW_RING_COL: Color = Color(0.42, 0.13, 0.10)  ## red glow while firing, pre-blended
const BOLT_UNITS: Array[Vector2] = [Vector2(0.18, -0.55), Vector2(-0.22, 0.08), Vector2(0.04, 0.08),
	Vector2(-0.18, 0.55), Vector2(0.24, -0.06), Vector2(-0.02, -0.06)]  ## in units of the bolt size, from its centre

## Colour tiers of the tank, read at a glance from the fill colour: a third is a short burst, two thirds a long one,
## full is a whole tank (pulsing, red bolt). House palette, cool to hot.
const TIER_COLS: Array[Color] = [MSTheme.PEARL, MSTheme.GOLD, MSTheme.RED]
const CHARGE_HZ: float = 6.0  ## blink of the block being filled while a drift charges the tank
const CHARGE_COL: Color = MSTheme.PEARL

var size_px: Vector2 = Vector2(30.0, 180.0)  ## the whole plate, bolt included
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


## Block s (0 = bottom) of a plate of size sz centred on centre: the column sits under a square bolt cell.
static func block_rect(centre: Vector2, sz: Vector2, s: int) -> Rect2:
	var inner_w: float = sz.x - PAD_PX * 2.0
	var top: float = centre.y - sz.y * 0.5 + PAD_PX + inner_w + SEG_GAP_PX  # the bolt takes a square cell on top
	var bottom: float = centre.y + sz.y * 0.5 - PAD_PX
	var h: float = (bottom - top - SEG_GAP_PX * float(SEGMENTS - 1)) / float(SEGMENTS)
	var y: float = bottom - h * float(s + 1) - SEG_GAP_PX * float(s)
	return Rect2(centre.x - inner_w * 0.5, y, inner_w, h)


func paint_rects(t: HudTris, centre: Vector2) -> void:
	t.rect(Rect2(centre - size_px * 0.5, size_px), DISC_BG)
	var fills: PackedFloat32Array = segment_fills(amount, SEGMENTS)
	var col: Color = tier_color(amount).lightened(0.35) if active else tier_color(amount)
	if amount >= FULL_EPS:
		col = MSTheme.tint(col, 0.6 + 0.4 * sin(_pulse_t * TAU * PULSE_HZ))
	var lead: int = mini(int(floor(amount * float(SEGMENTS))), SEGMENTS - 1)
	if active and amount > 0.0:  # firing: one halo frame around the filled span, in the plate margin, so the blocks keep their gaps
		var b0: Rect2 = block_rect(centre, size_px, 0)
		var top: int = lead if fills[lead] > 0.0 else maxi(lead - 1, 0)  # the highest block with any fill
		var lit: Rect2 = block_rect(centre, size_px, top)
		var span := Rect2(b0.position.x, lit.end.y - lit.size.y * fills[top], b0.size.x, 0.0)
		span.end.y = b0.end.y
		var g: float = PAD_PX + 2.0
		t.rect(Rect2(span.position.x - g, span.position.y - g, span.size.x + g * 2.0, g), GLOW_RING_COL)
		t.rect(Rect2(span.position.x - g, span.end.y, span.size.x + g * 2.0, g), GLOW_RING_COL)
		t.rect(Rect2(span.position.x - g, span.position.y, g, span.size.y), GLOW_RING_COL)
		t.rect(Rect2(span.end.x, span.position.y, g, span.size.y), GLOW_RING_COL)
	for s: int in SEGMENTS:
		var r: Rect2 = block_rect(centre, size_px, s)
		t.rect(r, TRACK_RING_COL)
		if fills[s] > 0.0:
			var f := Rect2(r.position.x, r.end.y - r.size.y * fills[s], r.size.x, r.size.y * fills[s])
			t.rect(f, col)
		if charging and s == lead:  # the block being filled blinks pearl: the drift is paying into the tank
			var blink: float = 0.5 + 0.5 * sin(_pulse_t * TAU * CHARGE_HZ)
			t.rect(r, MSTheme.tint(CHARGE_COL, 0.35 + 0.5 * blink))


func paint_lines(t: HudTris, centre: Vector2) -> void:
	var inner_w: float = size_px.x - PAD_PX * 2.0
	var bc: Vector2 = Vector2(centre.x, centre.y - size_px.y * 0.5 + PAD_PX + inner_w * 0.5)
	var bolt_col: Color = MSTheme.RED if amount >= FULL_EPS and not active else (MSTheme.TEXT if amount > 0.0 else MSTheme.tint(MSTheme.TEXT, 0.35))  # red bolt: tank full, ready to fire
	var bolt := PackedVector2Array()
	for i: int in range(1, BOLT_UNITS.size()):
		bolt.append(bc + BOLT_UNITS[i - 1] * inner_w)
		bolt.append(bc + BOLT_UNITS[i] * inner_w)
	t.multiline(bolt, bolt_col, 3.0, true)
