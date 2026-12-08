class_name NitroBar
extends RefCounted
## Round nitro button: a ring of SEGMENTS blocks that fill clockwise with the tank, a lightning mark in the middle.
## Each block fills on its own, so the tank reads at a glance. The fill glows while nitro is firing and pulses when the
## tank is full. Painted into the HUD's own canvas: the disc in the rect pass, the ring, glow and mark in the line pass.

const FULL_EPS: float = 0.999
const PULSE_HZ: float = 4.0
const DISC_BG: Color = Color(0.039, 0.043, 0.051, 0.9)  ## the tachometer plate is 0.84: this smaller disc sat on bright signage and a lit facade at 0.74
const SEGMENTS: int = 10  ## blocks around the ring
const SEG_GAP_RAD: float = 0.12  ## gap between two blocks, radians
const STEPS_PER_SEG: int = 6  ## chords per block
const VIOLET: Color = MSTheme.RED  ## the HUD accent (name kept from the release; STREET EMPIRE racing red)
const TRACK_RING_COL: Color = Color(0.17, 0.18, 0.2)  ## empty block: titanium 20 % over graphite, pre-blended
const GLOW_RING_COL: Color = Color(0.42, 0.13, 0.10)  ## red glow while firing, pre-blended
const BOLT_UNITS: Array[Vector2] = [Vector2(0.18, -0.55), Vector2(-0.22, 0.08), Vector2(0.04, 0.08),
	Vector2(-0.18, 0.55), Vector2(0.24, -0.06), Vector2(-0.02, -0.06)]  ## in units of the radius, from the centre

## Colour tiers of the tank, read at a glance from the fill colour: a third is a short burst, two thirds a long one,
## full is a whole tank (pulsing, red bolt). House palette, cool to hot.
const TIER_COLS: Array[Color] = [MSTheme.PEARL, MSTheme.GOLD, MSTheme.RED]
const CHARGE_HZ: float = 6.0  ## blink of the block being filled while a drift charges the tank
const CHARGE_COL: Color = MSTheme.PEARL

var radius_px: float = 50.0
var ring_px: float = 8.0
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


func paint_rects(t: HudTris, centre: Vector2) -> void:
	t.circle(centre, radius_px + ring_px, DISC_BG)


## Each layer is one multiline: empty blocks, the fill, the glow, the bolt (see SpeedGauge.ring_segments).
func paint_lines(t: HudTris, centre: Vector2) -> void:
	var a0: float = -PI * 0.5
	var span: float = TAU / float(SEGMENTS)
	var fills: PackedFloat32Array = segment_fills(amount, SEGMENTS)
	var track := PackedVector2Array()
	var fill := PackedVector2Array()
	for s: int in SEGMENTS:
		var a_from: float = a0 + span * float(s) + SEG_GAP_RAD * 0.5
		var a_to: float = a0 + span * float(s + 1) - SEG_GAP_RAD * 0.5
		track.append_array(SpeedGauge.ring_segments(centre, radius_px, a_from, a_to, STEPS_PER_SEG))
		if fills[s] > 0.0:
			fill.append_array(SpeedGauge.ring_segments(centre, radius_px, a_from, lerpf(a_from, a_to, fills[s]),
				STEPS_PER_SEG))
	t.multiline(track, TRACK_RING_COL, ring_px, true)
	var col: Color = tier_color(amount).lightened(0.35) if active else tier_color(amount)
	if amount >= FULL_EPS:
		col = MSTheme.tint(col, 0.6 + 0.4 * sin(_pulse_t * TAU * PULSE_HZ))
	if not fill.is_empty():
		if active:
			t.multiline(fill, GLOW_RING_COL, ring_px + 8.0, true)
		t.multiline(fill, col, ring_px, true)
	if charging:  # the block being filled blinks pearl: the drift is paying into the tank
		var lead: int = mini(int(floor(amount * float(SEGMENTS))), SEGMENTS - 1)
		var a_from: float = a0 + span * float(lead) + SEG_GAP_RAD * 0.5
		var a_to: float = a0 + span * float(lead + 1) - SEG_GAP_RAD * 0.5
		var blink: float = 0.5 + 0.5 * sin(_pulse_t * TAU * CHARGE_HZ)
		t.multiline(SpeedGauge.ring_segments(centre, radius_px, a_from, a_to, STEPS_PER_SEG), MSTheme.tint(CHARGE_COL, 0.35 + 0.5 * blink), ring_px, true)
	var bolt_col: Color = MSTheme.RED if amount >= FULL_EPS and not active else (MSTheme.TEXT if amount > 0.0 else MSTheme.tint(MSTheme.TEXT, 0.35))  # red bolt: tank full, ready to fire
	var bolt := PackedVector2Array()
	for i: int in range(1, BOLT_UNITS.size()):
		bolt.append(centre + BOLT_UNITS[i - 1] * radius_px * 0.8)
		bolt.append(centre + BOLT_UNITS[i] * radius_px * 0.8)
	t.multiline(bolt, bolt_col, 4.0, true)
