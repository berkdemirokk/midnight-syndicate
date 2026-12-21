class_name RaceHUD
extends CanvasLayer
## Race HUD. Reads ArcadeCar and RaceManager state and reacts to race signals; it never drives race logic.
## Race-focused, the middle of the screen left to the car. Three anchored zones inside the safe frame:
## top left the place (big number, "/ 6", a small red slanted tick) with lap, race clock, best lap and delta stacked
## under it and, while the car is slow, four standings rows; top right the round minimap; bottom right the speed
## cluster: the speed (the biggest figure) with its unit, gear, a slanted rev bar with its redline, and under it the
## broad nitro bar over the whole width. Top centre a quiet progress line with the track caption (and the drift or elimination line);
## bottom centre the transient popups (drift score, banked, wrong way, out) that slide and fade in. Type reads on soft
## dark pools behind the two corner clusters; small type (the standings, the track caption) gets a quiet dark plate,
## because it was lost over shop signs and a pale sky (2026-12-14). The player's own standings row is tinted lime.
## With touch controls the speed cluster sits above the thumb zones (gauge_centres).
## Every displayed string is cached in _shown, so a text is reshaped only when its value changes.
## get_readout() returns that cache for tests and captures.
## Draw cost: the whole HUD is painted from one canvas item (_paint). Every untextured shape (pools, ticks, rev bar,
## nitro meter, minimap lines) goes into one HudTris triangle array (one draw), then the disc dots (one batch), the
## player arrow (one draw) and the text (one batch per size, font and outline: see hud_text.gd). Budget: HUD_DRAW_BUDGET.

const DRIFT_BUZZ_MS: int = 40  ## haptic pulse when a drift starts (gap row 10)
const DRIFT_BUZZ_AMP: float = 0.5
const TRACK_LEN_FALLBACK: float = 2200.0  ## metres, for captures and tests whose track has no length
const GAP_MIN_MS: float = 8.0  ## gaps divide by at least this speed, so a stopped car does not blow them up

## Three pixel sizes: every size is one more draw call per pass. Speed and position are the one display size.
## SMALL_PX is 22 so a phone (hud_scale 1.4) draws it at 30.8 px, over the MSTheme.FONT_FLOOR_PX floor of 30.
const BIG_PX: int = 92  ## speed, position, countdown
const MID_PX: int = 40  ## lap, clock, gear, popups, position total
const SMALL_PX: int = 22  ## standings rows, captions, track line
const POS_PX: int = BIG_PX
const POS_TOTAL_PX: int = MID_PX
const PCT_PX: int = SMALL_PX
const CLOCK_PX: int = MID_PX
const ROW_PX: int = SMALL_PX
const SPEED_PX: int = BIG_PX
const GEAR_PX: int = MID_PX
const DRIFT_PX: int = MID_PX
const BANK_PX: int = MID_PX
const WRONG_PX: int = MID_PX
const FINISH_PX: int = MID_PX
const COUNTDOWN_PX: int = BIG_PX
const COUNTDOWN_BASE: float = 2.6  ## the countdown is drawn at 2.6x its pixel size ...
const COUNTDOWN_MAX_W: float = 0.4  ## ... but a word takes at most this share of the frame: "BAŞLA" ran over the standings
const COUNTDOWN_PUNCH: float = 0.82
const COUNTDOWN_PUNCH_GO: float = 0.74
const COUNTDOWN_PUNCH_S: float = 0.12
const COUNTDOWN_HOLD_S: float = 0.05  ## R8 C1: the countdown text is gone 250 ms after GO (hold + fade)
const COUNTDOWN_FADE_S: float = 0.2
## The finish banner: place and time at the line, held until the results. Place is the countdown's size drawn larger.
const FINISH_PLACE_K: float = 2.2  ## about 85% of the countdown numeral (COUNTDOWN_BASE), so the place reads as the moment
const FINISH_PUNCH: float = 1.3  ## the place lands this much larger and settles
const FINISH_PUNCH_LOW: float = 1.1  ## reduced motion "low": a quarter of the punch, still short
const FINISH_IN_S: float = 0.3
const FINISH_FADE_S: float = 0.18
const FINISH_CY_K: float = 0.34  ## banner centre, as a share of the frame height: above the car
const FINISH_GAP_PX: float = 8.0
const FINISH_RULE_W: float = 220.0

## The start-light gantry over the countdown numeral: COUNT_LIGHTS lamps on a beam, one more lit each second,
## all green at GO, over a soft dark pool (no hard panel) so the car stays visible behind it.
const COUNT_LIGHTS: int = 3
const LIGHT_R: float = 12.0
const LIGHT_GAP: float = 56.0
const LIGHT_Y: float = -112.0  ## above the numeral centre
const CD_CY_K: float = 0.2  ## R8 C1: the whole countdown sits in the sky, this share of the frame height down, clear of the car and the road
const LIGHT_HOUSING: float = 7.0
const BEAM_PAD: float = 40.0
const LIGHT_BREATH_HZ: float = 2.0
const RULE_W: float = 440.0
const RULE_H: float = 3.0
const RULE_Y: float = 96.0  ## below the numeral centre
const RULE_FILL_S: float = 0.3
const CAPTION_DY: float = 14.0  ## the caption sits right under the rule, in the sky above the grid
const CD_POOL_RX: float = 430.0
const CD_POOL_RY: float = 190.0
const CD_POOL_ALPHA: float = 0.6  ## at the centre, nothing at the rim (HudTris.pool)
const COUNT_POOL_RX: float = 240.0  ## the countdown's own backing: small and light, a 430x190 pool at 0.6 turned the sunset sky brown (V3-03)
const COUNT_POOL_RY: float = 150.0
const COUNT_POOL_ALPHA: float = 0.28
const GO_BURST_S: float = 0.25
const GO_RING_MIN: float = 80.0
const GO_RING_MAX: float = 240.0

const LB_ROWS: int = 4
const LB_ROW_H: float = 32.0
const LB_W: float = 290.0
const LB_PLATE_A: float = 0.98  ## Keep red gaps legible over shop windows.
const LB_GUTTER: float = 8.0
const LB_NAME_X: float = 40.0
const LB_NAME_CHARS: int = 12
const TL_X: float = 22.0  ## left axis of the top-left stack: the red tick sits to its left
const TICK_W: float = 5.0  ## the small red slanted tick beside the place number and beside popups
const POS_TICK_TOP_K: float = 0.24  ## tick top and bottom, as shares of the place number's line box
const POS_TICK_BOT_K: float = 0.8
const TL_PLATE_W: float = 236.0  ## the plate behind place, lap and clock, from the left axis
const TL_PLATE_PAD: float = 6.0
const STACK_UP_PX: float = 12.0  ## the lap row starts this far up inside the place number's line box
const FLASH_TRI_PX: float = 11.0  ## gained/lost marker after the place total

const STRIP_W: float = 520.0
const STRIP_H: float = 3.0
const STRIP_Y: float = 14.0
const STRIP_MARK_PX: float = 6.0
const STRIP_CHECKS: Array[float] = [0.25, 0.5, 0.75]  ## checkpoint ticks on the lap strip
const CENTRE_TOP_PX: float = 84.0  ## the persistent mode line (drift score, cars left) under the track caption
const PURSUIT_RESERVE_PX: float = 84.0  ## room for PursuitHud's heat and goal lines (group "pursuit_hud") above the mode line
static var STRIP_TRACK_COL: Color = MSTheme.tint(MSTheme.TITANIUM, 0.22)
static var STRIP_TICK_COL: Color = MSTheme.tint(MSTheme.TITANIUM, 0.45)

## Gauges (frame units, times hud_scale on a phone). The minimap sits top right; the speed cluster bottom right (on a
## phone above the thumb zones, TouchControls.thumb_top, never over them or the car).
const MM_R: float = 78.0  ## minimap radius
const MM_PAD: float = 6.0
const CL_W: float = 318.0
const CL_H: float = 172.0  ## the whole cluster: speed digits, rev bar, nitro bar
const CL_BAR_W: float = CL_W  ## rev bar width
const CL_NITRO_W: float = CL_W  ## the nitro cell: bolt and bar
const CL_NITRO_H: float = 34.0
const CL_GAP: float = 8.0  ## between the rev bar and the nitro cell
const CL_SPEED_H: float = CL_H - CL_GAP - CL_NITRO_H  ## digits and rev bar
const CL_DIGIT_DROP: float = 14.0  ## the digits' line box (empty under the baseline) runs this far into the rev bar's gap
const CL_UNIT_GAP: float = 8.0  ## between the digits and the unit on their baseline
const GAUGE_GAP: float = 28.0  ## between a gauge and the thumb zones under it
## The speed's secondary tell: the rev bar blinks at the limiter, and a gear change lights the gear red briefly.
const SHIFT_LIGHTS: int = 5
const GEAR_FLASH_DECAY: float = 4.5  ## per second: a gear change lights the gear for about a fifth of a second

const PLATE_A: float = 0.8  ## the plates behind small type; R8: near opaque, a half-clear grey patch dulled a sunset sky and let the type wash out (R4-LIG-06, R4-UI-04)
const POP_PLATE_PAD: float = 28.0  ## the plate behind a popup runs this far past its text on each side
const BAND_FADE_X: float = 110.0  ## a corner band fades out over this much toward the middle of the screen
const BAND_FADE_Y: float = 18.0
const STRIP_PLATE_PAD: float = 14.0  ## the top centre plate runs this far past the lap strip
const POOL_ALPHA: float = 0.2  ## darkest point of a pool (a radial gradient, nothing at the rim)
const BANK_FLASH_S: float = 1.2
const CALLOUT_GAP_S: float = 2.0
const NEAR_MISS_WAIT_S: float = 0.25
const RUN_IN_M: float = 300.0  ## the race calls out its last stretch, this far from the flag
const CD_TAP_SCALE: float = 1.6  ## the tap hint on the last light of a touch device: read over the car
const BANK_FLASH_BOOST: float = 1.6
const WRONG_SAMPLE_S: float = 0.25
const WRONG_SHOW_S: float = 0.5
const WRONG_MIN_KMH: float = 20.0
const WRONG_MAX_STEP: float = 0.5  ## larger progress jumps are a lap wrap, not a reversal
const WRONG_BLINK_HZ: float = 3.0
const REVERSE_MS: float = 0.5
## Secondary HUD (standings rows, track caption, completion, best lap and delta) fades out at speed and on nitro, so the
## screen is speed, nitro, place, lap and clock. Hysteresis keeps it from flickering around the threshold.
const SECONDARY_HIDE_KMH: float = 150.0
const SECONDARY_SHOW_KMH: float = 140.0
const SECONDARY_FADE_RATE: float = 6.0  ## 1/s
const CAPTION_HOLD_S: float = 4.0  ## race time the track caption and the completion stay up: after it the strip alone tells the progress, and the sky is free (was 12: the route banner sat over the road for the first drift)
const ROW_ALWAYS_A: float = 0.85  ## the rows of the car ahead, you and the car behind stay this clear at speed and on nitro (F1): the gap is the thing to read in a fight
const GAP_BEHIND_WARN_S: float = 0.8  ## a car this close behind reads in DANGER
const GAP_NAME_CHARS: int = 7  ## the name on a row that also carries AHEAD or BEHIND
const REAR_MIN_M: float = 2.5  ## attack-from-behind sign: a rival this far to 10 m behind, to a side, and not slower than the player
const REAR_NEAR_M: float = 10.0
const REAR_SIDE_M: float = 6.0
const REAR_FADE_RATE: float = 8.0  ## 1/s: about 0.4 s in and out
const REAR_TRI_PX: float = 22.0
const REAR_EDGE_PX: float = 34.0
const PLATE_PAD: float = 14.0  ## frame margin allowance (TouchControls places the pause button from it)
const PHONE_HUD_SCALE: float = 1.4  ## 22 px labels are 30.8 px on an iPhone at the 1080 px base, over the type floor
const POP_Y_K: float = 0.92  ## popups stack upward from this share of the frame height: bottom centre, under the car
const POP_GAP_PX: float = 6.0
const CALLOUT_Y_K: float = 0.215  ## under the track caption, above the road
const CALLOUT_CLEAR_Y_K: float = 0.135  ## caption has faded
const CALLOUT_SCALE: float = 0.9
const POP_IN_S: float = 0.2  ## a popup slides up and fades in over this long
const POP_SLIDE_PX: float = 16.0
const OUT_SHOW_S: float = 2.5  ## elimination: the "out" line stays this long after a car leaves the race
const ELIM_SHOW_S: float = 15.0  ## elimination: the countdown to the next car out shows inside this many seconds
const HUD_DRAW_BUDGET: int = 16  ## draw commands per HUD frame in a race (was about 33); test_hud_draws holds it


## The single canvas item the HUD paints into.
class HudCanvas:
	extends Control
	var painter: Callable

	func _draw() -> void:
		painter.call(self)


var _car: ArcadeCar = null
var _race: RaceManager = null
var _track: Node3D = null
var _cars: Array[ArcadeCar] = []  ## every car in the race, player included
var _rivals: Array[ArcadeCar] = []
var _online_rows: Array = []  ## online race: the server's live order, rows of {car, name, place, distance}; empty offline
var _connections: Array = []  ## [Signal, Callable] pairs made by bind()
var _shown: Dictionary = {}
var _pulse_t: float = 0.0
var _frozen_clock_s: float = -1.0  ## the player's total time once the line is crossed; the clock stops there
var _sample_t: float = 0.0
var _last_progress: float = 0.0
var _wrong_t: float = 0.0
var _countdown_tw: Tween = null
var _cd_active: bool = false  ## a countdown is on screen (from its first tick to the end of the GO fade)
var _cd_total: int = 3  ## seconds of the countdown, from its first tick
var _cd_step: int = 0  ## lamps lit: one per elapsed second
var _cd_t: float = 0.0  ## time since the last tick: lamp breathing and the rule fill
var _go_t: float = -1.0  ## time since GO, -1 before it: drives the burst and the fade
var _intro: bool = false  ## countdown running, or about to: the race HUD keeps out of its way
var _gear_flash: float = 0.0  ## 1 at a gear change, decays: the gear box flashes red
var _drive_gear_seen: int = -2  ## the drive gear the flash last saw: a readout-only step does not flash
var _pos_flash: float = 0.0  ## 1 when the place changed, decays: a blade beside the position in GO (gained) or DANGER (lost)
var _pos_flash_col: Color = MSTheme.GO
var _ints: Dictionary = {}  ## last integer behind each readout; strings are built only when it changes
var _bank_tw: Tween = null
var _callout_t: float = 0.0  ## seconds until the next call-out may flash
var _gap_guidance := false
var _deferred_notice: Array = []
var _run_in: bool = false  ## the last stretch was called out
var _near_miss_t: float = 0.0  ## a near miss waits to be called out while above 0
var _strip_p: float = 0.0  ## player lap progress, 0..1, for the top strip
var _sec_a: float = 1.0  ## secondary HUD opacity, eased
var _cap_a: float = 1.0  ## opacity of the track caption: _sec_a, and gone after CAPTION_HOLD_S
var _sec_hidden: bool = false
var _rows_keep: bool = false  ## the rows next to the player's stay up while the rest of the secondary HUD is faded
var _callout_y: float = CALLOUT_Y_K
var _bank_place: bool = false  ## the call-out on screen is a place call: a new place replaces it at once
var _bank_centre: bool = true  ## the bank label is a call-out in the free band; false: a chip in the bottom stack (a banked drift)
var _rear_a: float = 0.0  ## attack-from-behind sign opacity, eased
var _rear_side: float = 1.0  ## -1 left edge, 1 right edge
var _sec_texts: Array[HudText] = []
var _me_row: int = -1  ## leaderboard row of the player this frame, -1 when not shown
var _chaser_row: int = -1
var _tris: HudTris = HudTris.new()
var _paint_draws: int = 0  ## draw commands the last _paint emitted (triangle arrays, texture batches, text batches)

var _root: Control
var _frame: HudCanvas
var _speed_fx: Control
var _minimap: MiniMap
var _map_start: float = 0.0  ## where laps start on the map loop, 0..1 (Track.get_finish_s): lap progress counts from there
var _speedo: SpeedGauge
var _nitro: NitroBar
var _texts: Array[HudText] = []  ## in HudText.sort_for_batching order, the order HudText.paint needs
var _pos_num: HudText
var _pos_total: HudText
var _lb_place: Array[HudText] = []
var _lb_name: Array[HudText] = []
var _lb_source := PackedStringArray()
var _lb_room := PackedFloat32Array()
var _lb_gap: Array[HudText] = []
var _pct: HudText
var _clock: HudText
var _lap_cap: HudText  ## "LAP" caption, empty when the mode has no laps
var _lap_val: HudText
var _track_label: HudText
var _speed_label: HudText
var _unit_label: HudText
var _gear_label: HudText
var _north: HudText
var _countdown: HudText
var _cd_caption: HudText  ## tracked caption under the countdown rule: GET READY
var _cd_texts: Array[HudText] = []  ## the countdown's own texts, in paint order: the only texts drawn during the intro
var _drift_cap: HudText  ## "DRIFT" caption on the left of the drift score
var _drift_label: HudText  ## drift score, display face slanted
var _bank_label: HudText
var _slip_label: HudText  ## slipstream sign above the speed: its text, with a filling bar under it
var _slip_fill: float = 0.0  ## 0 = no sign; 0..1 the bar (Slipstream node via RaceScene)
var _mode_label: HudText  ## drift score and chain, or cars left
var _out_label: HudText  ## elimination: the car that just went out
var _elim_label: HudText  ## elimination: seconds until the last car is out
var _out_t: float = 0.0
var _wrong_label: HudText
var _popups: Array[HudText] = []  ## the bottom-centre popups, lowest first
var _pop_in: PackedFloat32Array = PackedFloat32Array()  ## entrance progress of each popup, 0..1
var _finish_label: HudText  ## "FINISHED" caption over the place in the finish banner
var _finish_place: HudText  ## finishing place with its ordinal, drawn at FINISH_PLACE_K
var _finish_time: HudText
var _fin_on: bool = false  ## the finish banner is up: chips and the standings gap board step aside
var _fin_t: float = 0.0
var _best_label: HudText  ## best lap of the player, top right
var _delta_label: HudText  ## live delta to the best lap: green ahead, red behind


func _ready() -> void:
	_build()
	_apply_insets()
	_root.resized.connect(_apply_insets)


## 1.0 on desktop, PHONE_HUD_SCALE on a touch phone.
static func hud_scale() -> float:
	return PHONE_HUD_SCALE if MSTheme.phone else 1.0


func _build() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_speed_fx = Control.new()
	_speed_fx.name = "SpeedFx"
	_speed_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_speed_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_speed_fx)

	_frame = HudCanvas.new()
	_frame.name = "Frame"
	_frame.painter = _paint
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_frame)

	_speedo = SpeedGauge.new()
	_nitro = NitroBar.new()
	_nitro.size_px = Vector2(CL_NITRO_W, CL_NITRO_H)
	_minimap = MiniMap.new()
	_minimap.radius_px = MM_R
	_minimap.line_px = 3.5
	_minimap.arrow_px = 11.0
	_minimap.rival_radius_px = 4.5
	_build_texts()


func _text(kind: String, px: int, col: Color, initial: String) -> HudText:
	var t := HudText.new(kind, px, col, true)
	t.set_text(initial)
	_texts.append(t)
	return t


func _build_texts() -> void:
	_pos_num = _text("display", POS_PX, MSTheme.PEARL, "1")
	_pos_total = _text("display", POS_TOTAL_PX, MSTheme.TITANIUM, "/ 1")
	for i: int in LB_ROWS:
		_lb_place.append(_text("digits", ROW_PX, MSTheme.TITANIUM, ""))
		_lb_source.append("")
		_lb_room.append(-1.0)
		_lb_name.append(_text("bold", ROW_PX, MSTheme.TITANIUM, ""))
		_lb_gap.append(_text("digits", ROW_PX, MSTheme.TITANIUM, ""))
	_pct = _text("tracked", PCT_PX, MSTheme.TITANIUM, "")
	_clock = _text("digits", CLOCK_PX, MSTheme.PEARL, I18n.t("hud.no_time"))
	_lap_cap = _text("tracked", ROW_PX, MSTheme.TITANIUM, I18n.t("hud.lap"))
	_lap_val = _text("display", MID_PX, MSTheme.PEARL, "1 / 1")
	_best_label = _text("tracked", ROW_PX, MSTheme.TITANIUM, "")
	_delta_label = _text("digits", ROW_PX, MSTheme.PEARL, "")
	_track_label = _text("tracked", ROW_PX, MSTheme.PEARL, "")
	_speed_label = _text("display", SPEED_PX, MSTheme.PEARL, "0")
	_unit_label = _text("tracked", ROW_PX, MSTheme.TITANIUM, I18n.t("hud.kmh").to_upper())
	_gear_label = _text("display", GEAR_PX, MSTheme.PEARL, "N")
	_north = _text("digits", SMALL_PX, MSTheme.TITANIUM, "N")
	_drift_cap = _text("tracked", ROW_PX, MSTheme.TITANIUM, I18n.t("hud.drift"))
	_drift_label = _text("slant", DRIFT_PX, MSTheme.PEARL, "")
	_bank_label = _text("digits", BANK_PX, MSTheme.PEARL, "")
	_slip_label = _text("tracked", ROW_PX, MSTheme.PEARL, "")
	_mode_label = _text("digits", MID_PX, MSTheme.PEARL, "")
	_out_label = _text("display", FINISH_PX, MSTheme.DANGER, "")
	_elim_label = _text("display", MID_PX, MSTheme.GOLD, "")
	_wrong_label = _text("display", WRONG_PX, MSTheme.DANGER, I18n.t("hud.wrong_way"))
	_finish_label = _text("tracked", ROW_PX, MSTheme.TITANIUM, I18n.t("hud.finished"))
	_finish_place = _text("display", COUNTDOWN_PX, MSTheme.PEARL, "")
	_finish_place.scale = FINISH_PLACE_K
	_finish_time = _text("digits", MID_PX, MSTheme.PEARL, "")
	_countdown = _text("display", COUNTDOWN_PX, MSTheme.PEARL, "")
	_countdown.scale = COUNTDOWN_BASE
	_cd_caption = _text("tracked", ROW_PX, MSTheme.TITANIUM, I18n.t("hud.get_ready"))
	for t: HudText in [_drift_cap, _drift_label, _bank_label, _wrong_label, _finish_label, _finish_place, _finish_time, _mode_label, _out_label, _elim_label, _countdown, _cd_caption]:
		t.visible = false
	_popups = [_wrong_label, _out_label, _drift_label, _bank_label, _elim_label]
	_pop_in.resize(_popups.size())
	HudText.sort_for_batching(_texts)
	_cd_texts.clear()
	_cd_texts.append(_cd_caption)
	_cd_texts.append(_countdown)
	HudText.sort_for_batching(_cd_texts)


## Keeps the HUD clear of notches and rounded corners. Zero insets on desktop.
func _apply_insets() -> void:
	var k: float = hud_scale()
	_frame.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_frame.position = frame_origin()
	_frame.size = frame_size(_root.size)
	_frame.scale = Vector2(k, k)


## Margin between the screen edge and the HUD frame: plates stick out by PLATE_PAD, keep them inside the margin.
static func frame_margin() -> float:
	return MSTheme.SAFE_MARGIN_PX + PLATE_PAD * hud_scale() + (16.0 if MSTheme.phone else 0.0)


## Top-left of the HUD frame in viewport pixels.
static func frame_origin() -> Vector2:
	var ins: Vector4 = MSTheme.safe_insets()
	var m: float = frame_margin()
	return Vector2(ins.x + m, ins.y + m)


## Size of the HUD frame in its own (unscaled) units for a viewport of vp pixels.
static func frame_size(vp: Vector2) -> Vector2:
	var ins: Vector4 = MSTheme.safe_insets()
	var m: float = frame_margin()
	return (vp - Vector2(ins.x + ins.z + m * 2.0, ins.y + ins.w + m * 2.0)) / hud_scale()


## Frame-local centres of the minimap, the speed block (digits, rev bar, unit) and the nitro cell for a frame of size sz.
## Minimap top right; speed cluster bottom right with the nitro cell under it. With touch controls (a phone, or
## a touchscreen) the cluster sits on top of the thumb zones (thumb_top, frame-local y; INF when there are none). On a
## narrow touch screen the pause and camera buttons (beside the lap strip) would reach the minimap: it drops below them.
static func gauge_centres(sz: Vector2, thumb_top: float) -> Dictionary:
	var floor_y: float = minf(sz.y, thumb_top - GAUGE_GAP)
	var mm_c := Vector2(sz.x - MM_R - MM_PAD, MM_R + MM_PAD)
	if thumb_top < INF:
		var pause_right: float = sz.x * 0.5 + STRIP_W * 0.5 + PLATE_PAD + 16.0 + 88.0  # pause button, as TouchControls places it
		if mm_c.x - MM_R - GAUGE_GAP < pause_right:
			# below the camera button, and never down into the thumb zones (a synthetic 1334 px wide viewport at the phone scale)
			mm_c.y = maxf(minf(12.0 + 88.0 + 16.0 + 88.0 + GAUGE_GAP + MM_R, thumb_top - GAUGE_GAP - MM_R), MM_R + MM_PAD)
	var tc := Vector2(sz.x - CL_W * 0.5, floor_y - CL_H + CL_SPEED_H * 0.5)
	var nc := Vector2(sz.x - CL_NITRO_W * 0.5, floor_y - CL_NITRO_H * 0.5)
	return {"minimap": mm_c, "speed": tc, "nitro": nc}


## The gauges as viewport-pixel rectangles for a viewport of vp pixels (the HUD frame as _apply_insets places it).
## The touch layer and its tests keep the thumb zones clear of these.
static func gauge_boxes(vp: Vector2, touch: bool) -> Dictionary:
	var k: float = hud_scale()
	var origin: Vector2 = frame_origin()
	var c: Dictionary = gauge_centres(frame_size(vp), _thumb_top_local(vp, touch))
	var half: Dictionary = {"minimap": Vector2.ONE * (MM_R + 2.0), "speed": Vector2(CL_W, CL_SPEED_H) * 0.5, "nitro": Vector2(CL_NITRO_W, CL_NITRO_H) * 0.5}
	var out: Dictionary = {}
	for key: String in c:
		var h: Vector2 = half[key]
		out[key] = Rect2(origin + (c[key] as Vector2 - h) * k, h * 2.0 * k)
	return out


## True when the touch layer is on screen: a phone, or any device that reports a touchscreen.
static func touch_layout() -> bool:
	return MSTheme.phone or DisplayServer.is_touchscreen_available()


## Top of the thumb zones in frame-local y when the touch layer is on screen, INF when there are no zones to sit above.
static func _thumb_top_local(vp: Vector2, touch: bool) -> float:
	if not touch or vp.x <= 0.0 or vp.y <= 0.0:
		return INF
	return (TouchControls.thumb_top(vp) - frame_origin().y) / hud_scale()


## Lays every element out and paints it. Pass order is what makes the batches: triangles, dots, arrow, text.
func _paint(c: Control) -> void:
	var sz: Vector2 = c.size
	_layout_countdown(sz)
	if _intro or (_cd_active and _go_t >= 0.0):  # Give GO its 250 ms before drawing the launch result. Controls already work.
		var tr0: HudTris = _tris
		var f0: int = tr0.flushes
		_paint_countdown(sz, tr0)
		tr0.flush(c)
		_paint_draws = tr0.flushes - f0 + HudText.paint(c, _cd_texts)
		return

	if _fin_on:  # the finish banner owns the centre: no minor popup under it
		for t: HudText in [_mode_label, _elim_label, _drift_cap, _drift_label, _out_label, _bank_label, _wrong_label]:
			t.visible = false
	_layout_finish(sz)
	var tr: HudTris = _tris
	var flushes0: int = tr.flushes
	var gc: Dictionary = gauge_centres(sz, _thumb_top_local(_root.size, touch_layout()))
	var mm_c: Vector2 = gc["minimap"]
	var tc: Vector2 = gc["speed"]
	var nc: Vector2 = gc["nitro"]

	# Soft dark pools behind the two corner clusters: the type reads on them without a plate.
	# (no pool top left: it read as a grey cloud on a bright sky; the type has its own outline)
	_paint_pool(c, Vector2(tc.x + 60.0, tc.y + 30.0), Vector2(400.0, 270.0), 1.0)
	_paint_pool(c, Vector2(sz.x * 0.5, 56.0), Vector2(340.0, 110.0), _cap_a)  # under the track caption and completion
	_paint_finish(sz, tr)

	_layout_top_left(tr)

	# The plate behind the lap strip; it grows down over the caption and shrinks back with it (at speed, in a chase).
	var plate_w: float = STRIP_W + STRIP_PLATE_PAD * 2.0
	var plate_h: float = lerpf(STRIP_Y * 2.0 + STRIP_H, STRIP_Y + STRIP_H + 18.0 + _track_label.height() + _pct.height(), _cap_a)
	tr.slant(Rect2((sz.x - plate_w) * 0.5, 0.0, plate_w, plate_h), plate_h * MSTheme.SKEW_RATIO, MSTheme.tint(MSTheme.GRAPHITE, PLATE_A * lerpf(0.75, 1.0, _cap_a)))
	# Top centre: a quiet progress line, the track caption and completion under it, the persistent mode line below.
	var strip_l: float = sz.x * 0.5 - STRIP_W * 0.5
	_track_label.pos = Vector2(sz.x * 0.5 - _track_label.width() * 0.5, STRIP_Y + STRIP_H + 12.0)
	_pct.pos = Vector2(sz.x * 0.5 - _pct.width() * 0.5, _track_label.pos.y + _track_label.height())
	var strip: Rect2 = Rect2(strip_l, STRIP_Y, STRIP_W, STRIP_H)
	tr.rect(strip, STRIP_TRACK_COL)
	if _strip_p > 0.0:
		tr.rect(Rect2(strip_l, STRIP_Y, STRIP_W * _strip_p, STRIP_H), MSTheme.tint(MSTheme.ACCENT, 0.9))
	for f: float in STRIP_CHECKS:
		tr.rect(Rect2(strip_l + STRIP_W * f - 1.0, STRIP_Y - 2.0, 2.0, STRIP_H + 4.0), STRIP_TICK_COL)
	# Checkered cap on the strip's finish end: the line the lap runs to.
	for i: int in 3:
		for j: int in 2:
			if (i + j) % 2 == 0:
				tr.rect(Rect2(strip.end.x - 4.5 + float(i) * 3.0, STRIP_Y - 1.5 + float(j) * 3.0, 3.0, 3.0), MSTheme.tint(MSTheme.PEARL, 0.7))
	for i: int in range(1, _minimap.dot_count()):
		if _minimap.dot_shown(i):
			var offset := _minimap.dot_progress(i) - _map_start
			var rp := 0.0 if is_zero_approx(offset) else fposmod(offset, 1.0)
			tr.rect(Rect2(strip_l + STRIP_W * rp - 1.5, STRIP_Y - 2.0, 3.0, STRIP_H + 4.0), MSTheme.tint(MSTheme.PEARL, 0.55))
	var cy: float = CENTRE_TOP_PX + (PURSUIT_RESERVE_PX if is_inside_tree() and get_tree().get_first_node_in_group("pursuit_hud") != null else 0.0)
	if _mode_label.visible:
		_mode_label.pos = Vector2((sz.x - _mode_label.width()) * 0.5, cy)

	_layout_popups(sz, tr, sz.y * POP_Y_K)
	_paint_rear(sz, tr)

	# Top right: the round minimap with the N marker on its rim.
	var nd: Vector2 = _minimap.north_dir()
	_north.pos = mm_c + nd * (MM_R - 16.0) - Vector2(_north.width(), _north.height()) * 0.5
	_minimap.paint_rects(tr, mm_c)
	_minimap.paint_lines(tr, mm_c)

	# Bottom right: speed with its unit and the gear, the rev bar, the nitro bar under it.
	var xr: float = tc.x + CL_W * 0.5
	var bar := Rect2(xr - CL_BAR_W, tc.y + CL_SPEED_H * 0.5 - SpeedGauge.BAR_H_PX, CL_BAR_W, SpeedGauge.BAR_H_PX)
	_band(tr, xr - CL_W + 30.0, sz.x + frame_margin() * 2.0, bar.position.y - 84.0, nc.y + CL_NITRO_H * 0.5 - 6.0, PLATE_A * 0.9)
	_speed_label.pos = Vector2(xr - _unit_label.width() - CL_UNIT_GAP - _speed_label.width(), bar.position.y + CL_DIGIT_DROP - _speed_label.height())
	_unit_label.pos = Vector2(xr - _unit_label.width(), _speed_label.pos.y + _speed_label.height() - _unit_label.height() - 24.0)
	_slip_label.visible = _slip_fill > 0.01 and not _fin_on
	if _slip_label.visible:  # calm sign over the speed digits: label, bar under it
		_set_text("slip", _slip_label, I18n.t("hud.slipstream"))
		_slip_label.pos = Vector2(xr - _slip_label.width(), _speed_label.pos.y - _slip_label.height() - 6.0)
		_slip_label.modulate.a = minf(_slip_fill * 5.0, 1.0)
		var sb := Rect2(_slip_label.pos.x, _slip_label.pos.y + _slip_label.height() + 2.0, _slip_label.width(), 4.0)
		tr.rect(sb, Color(0.0, 0.0, 0.0, 0.45 * _slip_label.modulate.a))
		tr.rect(Rect2(sb.position, Vector2(sb.size.x * _slip_fill, sb.size.y)), MSTheme.tint(MSTheme.ACCENT, _slip_label.modulate.a))
	# Keep the gear legible over bright pavement. Batch its backplate with the tachometer.
	var rule_x: float = _speed_label.pos.x - 20.0
	_gear_label.pos = Vector2(rule_x - 14.0 - _gear_label.width(), _speed_label.pos.y + _speed_label.height() - _gear_label.height() - 12.0)
	var gear_box := Rect2(_gear_label.pos, Vector2(_gear_label.width(), _gear_label.height())).grow_individual(15.0, -2.0, 15.0, -2.0)
	tr.slant(gear_box, 9.0, MSTheme.tint(MSTheme.GRAPHITE, 0.93))
	tr.slant(Rect2(gear_box.position, Vector2(13.0, gear_box.size.y)), 9.0, _gear_label.color)
	var limiter: bool = _car != null and shift_lit(_car.rpm_norm) >= SHIFT_LIGHTS
	_speedo.paint(tr, bar, 0.55 + 0.45 * absf(sin(_pulse_t * TAU * 4.0)) if limiter else 1.0)
	_nitro.paint(tr, nc)
	tr.flush(c)
	# Pass 3: disc dots (rivals on the minimap, the player on the strip: one texture, one batch), then the arrow.
	_minimap.paint_dots(c, mm_c)
	c.draw_texture_rect(MiniMap._disc_texture(), Rect2(Vector2(strip_l + STRIP_W * _strip_p, STRIP_Y + STRIP_H * 0.5) - Vector2.ONE * STRIP_MARK_PX, Vector2.ONE * STRIP_MARK_PX * 2.0), false, MSTheme.PEARL)
	_minimap.paint_arrow(tr, mm_c)
	tr.flush(c)
	# Pass 4: text, outlines first.
	_paint_draws = tr.flushes - flushes0 + 2 + HudText.paint(c, _texts)  # + the pool batch and the dots batch


## Top left: the place (tick, big number, "/ total", a gained or lost marker), then lap, clock, best lap with its delta
## and the standings rows stacked under it. Returns the top of the standings rows. Secondary rows collapse with _sec_a.
func _layout_top_left(tr: HudTris) -> float:
	var ph: float = _pos_num.height()
	var solo: bool = int(_ints.get("car_count", 2)) <= 1  # time trial, drift session: "1 / 1" and a one-row table say nothing
	_pos_num.visible = not solo
	_pos_total.visible = not solo
	_pos_num.pos = Vector2(TL_X, 0.0)
	_pos_total.pos = Vector2(TL_X + _pos_num.width() + 10.0, ph - _pos_total.height() - 16.0)
	if _pos_flash > 0.0 and not solo:  # the place changed: a small triangle after the total, green up when gained, red down when lost
		var gained: bool = _pos_flash_col == MSTheme.GO
		var fc := Vector2(_pos_total.pos.x + _pos_total.width() + 20.0, _pos_total.pos.y + _pos_total.height() * 0.55)
		var s: float = FLASH_TRI_PX
		var dir: float = -1.0 if gained else 1.0
		tr.convex(PackedVector2Array([fc + Vector2(0.0, dir * s), fc + Vector2(-s, -dir * s * 0.7), fc + Vector2(s, -dir * s * 0.7)]), MSTheme.tint(_pos_flash_col, minf(_pos_flash * 2.0, 1.0)))
	var y: float = 0.0 if solo else ph - STACK_UP_PX
	if _lap_val.text != "":
		_lap_val.pos = Vector2(TL_X + _lap_cap.width() + 12.0, y)
		_lap_cap.pos = Vector2(TL_X, y + _lap_val.height() - _lap_cap.height() - 7.0)
		y += _lap_val.height()
	_clock.pos = Vector2(TL_X, y)
	y += _clock.height()
	_best_label.pos = Vector2(TL_X, y)
	_delta_label.pos = Vector2(TL_X + _best_label.width() + 14.0, y)
	if _best_label.text != "":
		y += _best_label.height() * _sec_a
	var lb_top: float = y + 10.0 * _sec_a
	var rows: int = 0
	for t: HudText in _lb_place:
		rows += int(t.visible)
	var from_x: float = -frame_margin() * 2.0  # the band runs in from the screen's edge
	# Behind place, lap and clock: the same slanted plate as the lap strip. Without one the type drowned in the shop signs of a
	# day street; the soft band it once had read as a grey cloud on a bright sky.
	var plate_h: float = y + TL_PLATE_PAD
	tr.slant(Rect2(from_x, -frame_margin(), TL_X + TL_PLATE_W - from_x, plate_h + frame_margin()), (plate_h + frame_margin()) * MSTheme.SKEW_RATIO, MSTheme.tint(MSTheme.GRAPHITE, PLATE_A))
	if not solo:
		_tick(tr, TL_X - 16.0, ph * POS_TICK_TOP_K, ph * (POS_TICK_BOT_K - POS_TICK_TOP_K), MSTheme.ACCENT)
	if rows > 0:  # the standings: a darker band, and the player's own row in lime on it
		var xs := PackedFloat32Array([from_x, TL_X + LB_W, TL_X + LB_W + 46.0])
		var ax := PackedFloat32Array([1.0, 1.0, 0.0])
		var flat := PackedFloat32Array([1.0, 1.0])
		# Cross-fading two dark layers let bright windows shine through retained rows.
		for i in rows:
			var kept := _rows_keep and absi(i - _me_row) <= 1
			var opacity := 1.0 if kept else _sec_a
			if opacity <= 0.02:
				continue
			var ry := lb_top + LB_ROW_H * float(i)
			var ys := PackedFloat32Array([ry, ry + LB_ROW_H])
			tr.shade(xs, ax, ys, flat, MSTheme.tint(MSTheme.GRAPHITE, LB_PLATE_A * opacity))
			if i == _me_row:
				tr.shade(xs, ax, ys, flat, MSTheme.tint(MSTheme.ACCENT, 0.14 * opacity))
			elif i == _chaser_row:
				# A rising triangle in the gutter keeps the warning distinct without relying on red.
				var mark := Vector2(TL_X - 11.0, ry + LB_ROW_H * 0.5)
				tr.convex(PackedVector2Array([
					mark + Vector2(0, -7), mark + Vector2(7, 5), mark + Vector2(-7, 5),
				]), MSTheme.tint(MSTheme.DANGER, opacity))
	for i: int in LB_ROWS:
		var ty: float = lb_top + float(i) * LB_ROW_H + (LB_ROW_H - _lb_place[i].height()) * 0.5
		_lb_place[i].pos = Vector2(TL_X, ty)
		_lb_name[i].pos = Vector2(TL_X + LB_NAME_X, ty)
		_lb_gap[i].pos = Vector2(TL_X + LB_W - _lb_gap[i].width(), ty)
	if _me_row >= 0:  # the player's row: a solid lime edge on the left
		tr.rect(Rect2(TL_X - 16.0, lb_top + float(_me_row) * LB_ROW_H, 6.0, LB_ROW_H), MSTheme.tint(MSTheme.ACCENT, 1.0 if _rows_keep else _sec_a))
	return lb_top


## Bottom centre: the transient popups, stacked upward from base_y, each with a small slanted tick, sliding up and
## fading in over POP_IN_S. The drift popup is a caption and its score as one group.
func _layout_popups(sz: Vector2, tr: HudTris, base_y: float) -> void:
	var y: float = base_y
	var pad: float = float(MSTheme.GRID_PX)
	for i: int in _popups.size():
		var t: HudText = _popups[i]
		if not t.visible:
			continue
		var e: float = 1.0 - pow(1.0 - _pop_in[i], 3.0)
		var h: float = t.height()
		y -= h
		if t == _bank_label:
			t.scale = 1.0
		if t == _bank_label and _bank_centre and not _chase_on():  # Leave the route hint clear during a pursuit.
			var by: float = sz.y * _callout_y - h * 0.5 + (1.0 - e) * POP_SLIDE_PX
			var bw: float = t.width()
			t.pos = Vector2((sz.x - bw) * 0.5, by)
			t.scale = CALLOUT_SCALE
			tr.slant(Rect2((sz.x - bw * CALLOUT_SCALE) * 0.5 - POP_PLATE_PAD, by + h * 0.5 - h * 0.5 * CALLOUT_SCALE, bw * CALLOUT_SCALE + POP_PLATE_PAD * 2.0, h * CALLOUT_SCALE), h * CALLOUT_SCALE * MSTheme.SKEW_RATIO, MSTheme.tint(MSTheme.GRAPHITE, PLATE_A * t.modulate.a))
			t.pivot = t.pos + Vector2(bw, h) * 0.5
			_tick(tr, (sz.x - bw * CALLOUT_SCALE) * 0.5 - 24.0, by + h * 0.5 - h * 0.3 * CALLOUT_SCALE, h * 0.6 * CALLOUT_SCALE, MSTheme.tint(MSTheme.ACCENT, t.modulate.a), TICK_W)
			y += h
			continue
		var py: float = y + (1.0 - e) * POP_SLIDE_PX
		var tick: Color = MSTheme.ACCENT
		if t == _out_label or t == _wrong_label:
			tick = MSTheme.DANGER
		elif t == _elim_label or (t == _drift_label and t.color == MSTheme.GOLD):
			tick = MSTheme.GOLD
		var x0: float
		var span_w: float = t.width()
		if t == _drift_label:
			var group_w: float = _drift_cap.width() + pad + t.width()
			x0 = (sz.x - group_w) * 0.5
			span_w = group_w
			_drift_cap.pos = Vector2(x0, py + (h - _drift_cap.height()) * 0.5 + 2.0)
			t.pos = Vector2(x0 + _drift_cap.width() + pad, py)
		else:
			x0 = (sz.x - t.width()) * 0.5
			t.pos = Vector2(x0, py)
		tr.slant(Rect2(x0 - POP_PLATE_PAD, py, span_w + POP_PLATE_PAD * 2.0, h), h * MSTheme.SKEW_RATIO, MSTheme.tint(MSTheme.GRAPHITE, PLATE_A * t.modulate.a))
		_tick(tr, x0 - 22.0, py + h * 0.2, h * 0.6, MSTheme.tint(tick, t.modulate.a), TICK_W - 1.0)
		y -= POP_GAP_PX


## The dark band behind a corner cluster, from x0 to x1 between y0 and y1. It runs off the screen on its outer side and
## fades toward the middle and at both long edges, so no box shows.
func _band(tr: HudTris, x0: float, x1: float, y0: float, y1: float, a: float, top_fade: float = BAND_FADE_Y) -> void:
	var left: bool = x0 < 0.0
	var xs := PackedFloat32Array([x0, x1, x1 + BAND_FADE_X] if left else [x0 - BAND_FADE_X, x0, x1])
	var ax := PackedFloat32Array([1.0, 1.0, 0.0] if left else [0.0, 1.0, 1.0])
	tr.shade(xs, ax, PackedFloat32Array([y0 - top_fade, y0, y1, y1 + BAND_FADE_Y]), PackedFloat32Array([0.0, 1.0, 1.0, 0.0]), MSTheme.tint(MSTheme.GRAPHITE, a))


## The slanted tick of the type: a parallelogram leaning like the display face.
func _tick(tr: HudTris, x: float, y: float, h: float, col: Color, w: float = TICK_W) -> void:
	var sk: float = h * MSTheme.SKEW_RATIO
	tr.convex(PackedVector2Array([Vector2(x + sk, y), Vector2(x + sk + w, y), Vector2(x + w, y + h), Vector2(x, y + h)]), col)


## A soft dark pool: one radial-gradient texture (smooth, no bands) drawn under everything else. The three pools share
## the texture, so they are one batch.
func _paint_pool(c: Control, centre: Vector2, radii: Vector2, strength: float) -> void:
	if strength < 0.02:
		return
	c.draw_texture_rect(_pool_texture(), Rect2(centre - radii, radii * 2.0), false, Color(1.0, 1.0, 1.0, strength))


static var _pool_tex: GradientTexture2D = null


static func _pool_texture() -> GradientTexture2D:
	if _pool_tex != null:
		return _pool_tex
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.3, 0.6, 1.0])
	g.colors = PackedColorArray([Color(0.0, 0.0, 0.0, POOL_ALPHA), Color(0.0, 0.0, 0.0, POOL_ALPHA * 0.72),
		Color(0.0, 0.0, 0.0, POOL_ALPHA * 0.28), Color(0.0, 0.0, 0.0, 0.0)])
	_pool_tex = GradientTexture2D.new()
	_pool_tex.gradient = g
	_pool_tex.fill = GradientTexture2D.FILL_RADIAL
	_pool_tex.fill_from = Vector2(0.5, 0.5)
	_pool_tex.fill_to = Vector2(1.0, 0.5)
	_pool_tex.width = 128
	_pool_tex.height = 128
	return _pool_tex


## Places the countdown's pieces in frame space for a numeral of num_size: the numeral box centred, the lamp row,
## the rule and the caption's top. Painting and the layout test read the same numbers.
static func countdown_layout(sz: Vector2, num_size: Vector2) -> Dictionary:
	var centre := Vector2(sz.x * 0.5, sz.y * CD_CY_K)
	var span: float = float(COUNT_LIGHTS - 1) * LIGHT_GAP * 0.5 + LIGHT_R + BEAM_PAD
	var beam_y: float = centre.y + LIGHT_Y
	var rule := Rect2(centre.x - RULE_W * 0.5, centre.y + RULE_Y, RULE_W, RULE_H)
	return {
		"centre": centre,
		"num_pos": centre - num_size * 0.5,
		"beam": Rect2(centre.x - span, beam_y - 1.0, span * 2.0, 2.0),
		"rule": rule,
		"caption_y": rule.end.y + CAPTION_DY,
	}


## Stacks the finish banner (caption, place, time) about FINISH_CY_K of the frame height. The place is scaled about
## its own centre, so its box is laid out at the scaled height.
func _layout_finish(sz: Vector2) -> void:
	if not _fin_on:
		return
	var place_h: float = _finish_place.height() * FINISH_PLACE_K
	var total: float = _finish_label.height() + FINISH_GAP_PX + place_h + FINISH_GAP_PX * 2.0 + _finish_time.height()
	var y: float = sz.y * FINISH_CY_K - total * 0.5
	_finish_label.pos = Vector2((sz.x - _finish_label.width()) * 0.5, y)
	y += _finish_label.height() + FINISH_GAP_PX
	_finish_place.pos = Vector2((sz.x - _finish_place.width()) * 0.5, y + (place_h - _finish_place.height()) * 0.5)
	_finish_place.pivot = _finish_place.pos + Vector2(_finish_place.width(), _finish_place.height()) * 0.5
	y += place_h + FINISH_GAP_PX * 2.0
	_finish_time.pos = Vector2((sz.x - _finish_time.width()) * 0.5, y)


## A soft dark pool behind the banner (no hard panel, like the countdown's) and a red rule between place and time.
func _paint_finish(sz: Vector2, tr: HudTris) -> void:
	if not _fin_on or _finish_label.modulate.a <= 0.001:
		return
	var a: float = _finish_label.modulate.a
	var centre := Vector2(sz.x * 0.5, sz.y * FINISH_CY_K)
	tr.pool(centre, Vector2(CD_POOL_RX, CD_POOL_RY), Color(0.0, 0.0, 0.0, CD_POOL_ALPHA * a))
	var rule_y: float = _finish_time.pos.y - FINISH_GAP_PX * 1.2
	tr.rect(Rect2(centre.x - FINISH_RULE_W * 0.5, rule_y, FINISH_RULE_W, 3.0), MSTheme.tint(MSTheme.ACCENT, a))


## Places the countdown numeral and its caption. The numeral is centred on the frame and scaled about that centre.
func _layout_countdown(sz: Vector2) -> void:
	var lay: Dictionary = countdown_layout(sz, Vector2(_countdown.width(), _countdown.height()))
	_countdown.pos = lay["num_pos"]
	_countdown.pivot = lay["centre"]
	_cd_caption.pos = Vector2((sz.x - _cd_caption.width()) * 0.5, lay["caption_y"])
	_cd_caption.pivot = _cd_caption.pos + Vector2(_cd_caption.width() * 0.5, 0.0)  # grows down and sideways, away from the rule


## Fill of the countdown rule, 0..1: a third per second, growing over RULE_FILL_S after each tick, full at GO.
func _rule_fill() -> float:
	if _go_t >= 0.0:
		return 1.0
	if _cd_total <= 0:
		return 0.0
	var grow: float = clampf(_cd_t / RULE_FILL_S, 0.0, 1.0)
	return clampf((float(maxi(_cd_step - 1, 0)) + grow) / float(_cd_total), 0.0, 1.0)


## The countdown as a start gantry: a soft dark pool (no panel edge), COUNT_LIGHTS lamps that fill one per second,
## a rule that fills with them, and at GO a green burst (ring plus two speed sweeps) while the whole thing fades.
## Every shape joins the HUD's one triangle array, so the moment costs no extra draw call.
func _paint_countdown(sz: Vector2, tr: HudTris) -> void:
	if not _cd_active:
		return
	var a: float = _countdown.modulate.a
	if a <= 0.001:
		return
	var go: bool = _go_t >= 0.0
	var go_u: float = clampf(_go_t / GO_BURST_S, 0.0, 1.0) if go else 0.0
	var burst: float = 1.0 - pow(1.0 - go_u, 3.0)
	var accent: Color = MSTheme.GO if go else MSTheme.RED
	var lay: Dictionary = countdown_layout(sz, Vector2(_countdown.width(), _countdown.height()))
	var centre: Vector2 = lay["centre"]
	tr.pool(centre, Vector2(COUNT_POOL_RX, COUNT_POOL_RY), Color(0.0, 0.0, 0.0, COUNT_POOL_ALPHA * a))
	var beam: Rect2 = lay["beam"]
	var beam_y: float = beam.position.y + beam.size.y * 0.5
	tr.rect(beam, MSTheme.tint(MSTheme.TITANIUM, 0.22 * a))
	for i: int in COUNT_LIGHTS:
		var p := Vector2(centre.x + (float(i) - float(COUNT_LIGHTS - 1) * 0.5) * LIGHT_GAP, beam_y)
		tr.circle(p, LIGHT_R + LIGHT_HOUSING, Color(0.016, 0.02, 0.025, 0.94 * a))
		tr.multiline(SpeedGauge.ring_segments(p, LIGHT_R + LIGHT_HOUSING, 0.0, TAU, 40), MSTheme.tint(MSTheme.TITANIUM, 0.38 * a), 1.5, true)
		if go or i < _cd_step:
			var breathe: float = 0.72 + 0.28 * sin(_cd_t * TAU * LIGHT_BREATH_HZ + float(i) * 0.6)
			tr.circle(p, LIGHT_R + 12.0, Color(accent.r, accent.g, accent.b, 0.10 * a * breathe))
			tr.circle(p, LIGHT_R, Color(accent.r, accent.g, accent.b, 0.95 * a * breathe))
			tr.circle(p, LIGHT_R * 0.5, Color(1.0, 0.95, 0.9, 0.55 * a * breathe))
	if _cd_caption.visible:  # a plate under the words: GET READY and the tap hint read on any sky (R4-UI-03)
		var cw: float = _cd_caption.width() * _cd_caption.scale
		var ch: float = _cd_caption.height() * _cd_caption.scale
		var cap_pad: float = float(MSTheme.GRID_PX) * 2.0
		tr.slant(Rect2(centre.x - cw * 0.5 - cap_pad * 1.5, _cd_caption.pos.y - cap_pad * 0.5, cw + cap_pad * 3.0, ch + cap_pad), (ch + cap_pad) * MSTheme.SKEW_RATIO, MSTheme.tint(MSTheme.GRAPHITE, 0.78 * a))
	var fill: float = _rule_fill()
	var rule: Rect2 = lay["rule"]
	var rule_x: float = rule.position.x
	var rule_y: float = rule.position.y
	tr.rect(Rect2(rule_x, rule_y, RULE_W, 1.5), MSTheme.tint(MSTheme.TITANIUM, 0.28 * a))
	tr.rect(Rect2(rule_x, rule_y, RULE_W * fill, RULE_H), Color(accent.r, accent.g, accent.b, 0.92 * a))
	tr.rect(Rect2(rule_x + RULE_W * fill - 2.5, rule_y - 3.5, 5.0, RULE_H + 7.0), Color(accent.r, accent.g, accent.b, a))
	if go and go_u < 1.0:
		var rad: float = lerpf(GO_RING_MIN, GO_RING_MAX, burst)
		var fade: float = 1.0 - go_u
		tr.multiline(SpeedGauge.ring_segments(centre, rad, 0.0, TAU, 72), Color(MSTheme.GO.r, MSTheme.GO.g, MSTheme.GO.b, 0.75 * fade), 2.5, true)
		tr.multiline(SpeedGauge.ring_segments(centre, rad * 0.7, 0.0, TAU, 64), Color(MSTheme.PEARL.r, MSTheme.PEARL.g, MSTheme.PEARL.b, 0.35 * fade), 1.5, true)
		var reach: float = lerpf(140.0, sz.x * 0.5, burst)
		var sweep := Color(MSTheme.GO.r, MSTheme.GO.g, MSTheme.GO.b, 0.55 * fade)
		tr.rect(Rect2(centre.x - reach, centre.y - 6.0, reach - 60.0, 2.0), sweep)
		tr.rect(Rect2(centre.x + 60.0, centre.y - 6.0, reach - 60.0, 2.0), sweep)


## Lamps lit for a given rev share: every lamp past a fifth lights one more, the first lit by a third. SHIFT_LIGHTS of
## them is the limiter: the rev bar blinks.
static func shift_lit(rpm: float) -> int:
	return clampi(floori(clampf(rpm, 0.0, 1.0) * float(SHIFT_LIGHTS) + 0.35), 0, SHIFT_LIGHTS)


## Connects to one car and one race. Earlier bindings are dropped first.
func bind(car: ArcadeCar, race: RaceManager, track: Node3D = null) -> void:
	_unbind()
	_online_rows.clear()
	_car = car
	_race = race
	_track = track
	_pulse_t = 0.0
	_frozen_clock_s = -1.0
	_fin_on = false  # the HUD is reused on retry
	for t: HudText in [_finish_label, _finish_place, _finish_time]:
		t.visible = false
	_shown.erase("finished_visible")
	_set_touch_over(false)
	_sample_t = 0.0
	_wrong_t = 0.0
	_last_progress = 0.0
	_run_in = false
	_reset_countdown()
	_clear_notices()
	_slip_fill = 0.0
	if car != null:
		_connect(car.drift_started, _on_drift_started)
		_connect(car.drift_ended, _on_drift_ended)
		_connect(car.launch_rated, _on_launch_rated)
	if race != null:
		_connect(race.countdown_tick, _on_countdown_tick)
		_connect(race.race_started, _on_race_started)
		_connect(race.position_changed, _on_position_changed)
		_connect(race.player_crossed, _on_player_crossed)
		_connect(race.race_finished, _on_race_finished)
		_connect(race.car_eliminated, _on_car_eliminated)
	_cars = _all_cars()
	_rivals.clear()
	for c: ArcadeCar in _cars:
		if c != car:
			_rivals.append(c)
	_setup_minimap()


## The beat between the loading screen and the first lamp: the gauges came up for half a second there and went again.
func wait_for_countdown() -> void:
	_intro = true
	_set_touch_grid(true)


func get_readout() -> Dictionary:
	return _shown.duplicate()


## Draw commands the HUD's last frame emitted, plus one per other visible canvas item under the HUD layer
## (speed lines, touch controls). The headless stand-in for the GPU draw count: test_hud_draws holds it under budget.
func draw_count() -> int:
	return _paint_draws + _visible_items(self, _frame)


static func _visible_items(n: Node, skip: Node) -> int:
	var out: int = 0
	for ch: Node in n.get_children():
		if ch == skip:
			continue
		if ch is CanvasItem and not (ch as CanvasItem).visible:
			continue
		if ch is CanvasLayer and not (ch as CanvasLayer).visible:
			continue
		if ch is ColorRect or ch is TextureRect or ch is Label or ch is Panel or ch is Button or (ch is CanvasItem and ch.has_method("_draw")):
			out += 1
		out += _visible_items(ch, skip)
	return out


func _connect(sig: Signal, cb: Callable) -> void:
	if not sig.is_connected(cb):
		sig.connect(cb)
		_connections.append([sig, cb])


func _unbind() -> void:
	for pair: Array in _connections:
		var sig: Signal = pair[0]
		var cb: Callable = pair[1]
		# retry() frees the old world (cars, race) before the HUD rebinds: a freed emitter took its connections with it
		if is_instance_valid(sig.get_object()) and sig.is_connected(cb):
			sig.disconnect(cb)
	_connections.clear()


## Every car of the race: from the race standings when the race is set up, else from get_cars(), plus the player.
func _all_cars() -> Array[ArcadeCar]:
	var out: Array[ArcadeCar] = []
	if _race == null:
		return out
	if _race.has_method("get_standings"):
		for row: Variant in _race.call("get_standings"):
			if row is Dictionary and row["car"] is ArcadeCar:
				out.append(row["car"])
	if out.is_empty() and _race.has_method("get_cars"):
		for c: Variant in _race.call("get_cars"):
			if c is ArcadeCar:
				out.append(c as ArcadeCar)
	if _car != null and not out.has(_car):
		out.append(_car)
	return out


func _setup_minimap() -> void:
	if _track != null and _track.has_method("get_minimap_points"):
		_minimap.set_track(_points_from(_track.call("get_minimap_points")))
	_map_start = (_track as Track).get_finish_s() / (_track as Track).length if _track is Track and (_track as Track).length > 0.0 else 0.0
	_minimap.set_dot_count(1 + _rivals.size())
	var track_title: String = I18n.t("hud.track_name")
	var custom: Variant = _track.get("track_name") if _track != null else null
	if custom is String and custom != "":
		track_title = custom
	_set_text("track", _track_label, I18n.t("hud.track_info") % [track_title, I18n.decimal(_track_length() / 1000.0, 1)])


## Lap length in metres from the track, or the fallback when the track has none.
func _track_length() -> float:
	var v: Variant = _track.get("length") if _track != null else null
	if v is float and float(v) > 0.0:
		return float(v)
	return TRACK_LEN_FALLBACK


## Race standings in place order. Without a set-up race, the cars ordered by lap progress.
func _standings() -> Array:
	if not _online_rows.is_empty():
		return _online_rows
	var rows: Array = []
	if _race == null:
		return rows
	if _race.has_method("get_standings"):
		rows = _race.call("get_standings")
	if rows.is_empty():
		var len: float = _track_length()
		for i: int in _cars.size():
			var c: ArcadeCar = _cars[i]
			var label: String = I18n.t("hud.you") if c == _car else "%s %d" % [I18n.t("hud.rival"), i]
			rows.append({"car": c, "name": label, "place": 0, "distance": _race.get_lap_progress(c) * len})
		rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["distance"] > b["distance"])
		for i: int in rows.size():
			rows[i]["place"] = i + 1
	return rows


func _points_from(v: Variant) -> PackedVector2Array:
	var out := PackedVector2Array()
	if v is PackedVector2Array:
		return v
	if v is PackedVector3Array:
		var pv: PackedVector3Array = v
		for p: Vector3 in pv:
			out.append(Vector2(p.x, p.z))
		return out
	if v is Array:
		var arr: Array = v
		for p: Variant in arr:
			if p is Vector2:
				out.append(p)
			elif p is Vector3:
				out.append(Vector2(p.x, p.z))
	return out


func _process(delta: float) -> void:
	if _frame != null:
		_frame.queue_redraw()  # timers and the rpm arc change every frame, so one redraw per frame is the floor
	_tick_countdown_fx(delta)
	_tick_finish_fx(delta)
	_gear_flash = maxf(_gear_flash - delta * GEAR_FLASH_DECAY, 0.0)
	_pos_flash = maxf(_pos_flash - delta * 2.0, 0.0)
	_callout_t = maxf(_callout_t - delta, 0.0)
	if _near_miss_t > 0.0:
		_near_miss_t -= delta
		if _near_miss_t <= 0.0:
			_call_out(I18n.t("hud.near_miss"))
	_tick_popups(delta)
	if _car == null:
		return
	_pulse_t += delta
	_refresh_speed()
	_nitro.set_state(_car.nitro_amount, _car.nitro_active, _pulse_t, _car.is_drifting, _car.spec.nitro_min_to_start if _car.spec != null else 0.0)
	_refresh_secondary(delta)
	_refresh_rear(delta)
	_refresh_drift()
	_refresh_mode(delta)
	if _race != null:
		_refresh_race()
		_refresh_minimap()
		_refresh_wrong_way(delta)


## Advances every popup's entrance (slide and fade over POP_IN_S; instant with reduced motion off). The wrong-way and
## banked lines drive their own alpha (blink, fade out), so only their slide is animated here.
func _tick_popups(delta: float) -> void:
	var still: bool = Settings.reduced_motion == "off"
	for i: int in _popups.size():
		var t: HudText = _popups[i]
		_pop_in[i] = (1.0 if still else minf(_pop_in[i] + delta / POP_IN_S, 1.0)) if t.visible else 0.0
		if t == _wrong_label or t == _bank_label:
			continue
		t.modulate.a = 1.0 - pow(1.0 - _pop_in[i], 3.0)
		if t == _drift_label:
			_drift_cap.modulate.a = t.modulate.a


## Fades the secondary HUD out above SECONDARY_HIDE_KMH, on nitro and during a police chase, back in below SECONDARY_SHOW_KMH.
func _refresh_secondary(delta: float) -> void:
	var chase: bool = _chase_on()
	_sec_hidden = _fin_on or chase or _car.nitro_active or _car.speed_kmh > (SECONDARY_SHOW_KMH if _sec_hidden else SECONDARY_HIDE_KMH)
	_sec_a = lerpf(_sec_a, 0.0 if _sec_hidden else 1.0, 1.0 - exp(-SECONDARY_FADE_RATE * delta))
	for t: HudText in _secondary_texts():
		t.modulate.a = _sec_a
	_rows_keep = _race != null and not _fin_on and not chase and _me_row >= 0
	if _rows_keep:  # F1: the car ahead, you and the car behind stay readable at speed and on nitro
		for i: int in LB_ROWS:
			if absi(i - _me_row) <= 1:
				var a: float = maxf(_sec_a, ROW_ALWAYS_A)
				_lb_place[i].modulate.a = a
				_lb_name[i].modulate.a = a
				_lb_gap[i].modulate.a = a
	var over: float = _race.race_time - CAPTION_HOLD_S if _race != null else 0.0
	_cap_a = _sec_a * (1.0 - clampf(over * SECONDARY_FADE_RATE * 0.25, 0.0, 1.0))
	_track_label.modulate.a = _cap_a
	_pct.modulate.a = _cap_a


## A police chase is on the screen: its heat, goal and gauges use the top centre, its radar the place of the standings.
func _chase_on() -> bool:
	var chase: PursuitHud = get_tree().get_first_node_in_group("pursuit_hud") as PursuitHud
	return chase != null and chase.is_on()


func _secondary_texts() -> Array[HudText]:
	if _sec_texts.is_empty():  # built once, after _build_texts
		_sec_texts = [_track_label, _pct, _best_label, _delta_label]
		_sec_texts.append_array(_lb_place)
		_sec_texts.append_array(_lb_name)
		_sec_texts.append_array(_lb_gap)
	return _sec_texts


## True when the integer behind a readout changed. Keeps per-frame string building out of the HUD.
func _int_changed(key: String, v: int) -> bool:
	if _ints.has(key) and int(_ints[key]) == v:
		return false
	_ints[key] = v
	return true


## Centiseconds, the resolution of the race clock. Floor, same as fmt_time.
static func _centis(seconds: float) -> int:
	return int(maxf(seconds, 0.0) * 100.0)


func _refresh_speed() -> void:
	var kmh: int = maxi(roundi(_car.speed_kmh), 0)
	if _int_changed("speed", kmh):
		_set_text("speed", _speed_label, str(kmh))
	# At the redline the speed reads red, like the shift lamps above it.
	_speed_label.color = MSTheme.RED if _car.rpm_norm >= _speedo.redline_norm else MSTheme.PEARL
	_gear_label.color = MSTheme.RED if _gear_flash > 0.35 else MSTheme.ACCENT
	var gkey: int = _shown_gear() if _car.gear > 0 else (-1 if _car.forward_speed < -REVERSE_MS else 0)
	if _int_changed("gear", gkey):
		_set_text("gear", _gear_label, _gear_text())
	if _car.gear != _drive_gear_seen:
		_gear_flash = 1.0  # the box flashes red on a real shift of the drive gear, not on a readout-only step
		_drive_gear_seen = _car.gear
	_speedo.set_rpm(_car.rpm_norm)


## The gear the readout shows: the drive gear, raised while the forward speed is above that gear's upshift speed.
## Forward speed is the quantity the gearbox shifts on (ArcadeCar.forward_speed), so the readout and the shift agree.
func _shown_gear() -> int:
	return shown_gear(_car.gear, _car.forward_speed * 3.6, _car.spec)


static func shown_gear(drive_gear: int, kmh: float, spec: CarSpec) -> int:
	var g: int = drive_gear
	if g < 1 or spec == null or spec.gear_ratios.is_empty():
		return g
	while g < spec.gear_ratios.size() and kmh > _upshift_kmh(spec, g):
		g += 1
	return g


## Speed at which the gearbox upshifts out of gear g (1-based): the forward speed at upshift_rpm_norm of the redline.
static func _upshift_kmh(spec: CarSpec, g: int) -> float:
	var rad_s: float = spec.upshift_rpm_norm * spec.redline_rpm * TAU / 60.0
	return rad_s * spec.drive_radius() / (spec.gear_ratios[g - 1] * spec.final_drive) * 3.6


func _gear_text() -> String:
	if _car.gear > 0:
		return str(_shown_gear())
	if _car.forward_speed < -REVERSE_MS:
		return I18n.t("hud.gear_reverse")
	return I18n.t("hud.gear_neutral")


func _refresh_race() -> void:
	var lap: int = _race.get_lap(_car)
	var laps_total: int = maxi(_race.total_laps, 1)
	var lap_p: float = _race.get_lap_progress(_car)
	# Crossing the last gate wraps the track coordinate while the race waits for the other cars.
	var crossed: bool = _frozen_clock_s >= 0.0 and _race.mode == RaceConfig.MODE_RACE
	_strip_p = 1.0 if crossed else fposmod(lap_p, 1.0)
	var timed: bool = _race.mode == RaceConfig.MODE_DRIFT
	var lap_changed: bool = _int_changed("lap", lap)
	var laps_changed: bool = _int_changed("laps_total", laps_total)
	if lap_changed or laps_changed:
		# A timed drift session has no laps: its clock and percent count the time limit instead.
		_set_text("lap", _lap_val, "" if timed else I18n.t("hud.lap_of") % [lap, laps_total])
		_set_text("lap_cap", _lap_cap, "" if timed else I18n.t("hud.lap"))
		if lap_changed and lap == laps_total and lap > 1 and not timed and _call_out(I18n.t("hud.last_lap")):
			UiSounds.confirm()
	if not _run_in and not timed and lap == laps_total and _race.state == RaceManager.State.RACING and _track != null:
		_run_in = (1.0 - _strip_p) * float(_track.get("length")) <= RUN_IN_M and _call_out(I18n.t("hud.run_in") % int(RUN_IN_M))
	var pct: int = 100 if crossed else clampi(roundi((float(lap - 1) + lap_p) / float(laps_total) * 100.0), 0, 100)
	var clock_s: float = _race.race_time
	if _frozen_clock_s >= 0.0:
		clock_s = _frozen_clock_s
	elif timed:
		clock_s = maxf(_race.time_limit_s - _race.race_time, 0.0)
	if timed:
		pct = clampi(roundi(_race.race_time / maxf(_race.time_limit_s, 0.1) * 100.0), 0, 100)
	if _int_changed("pct", pct):
		# Captioned: a bare "% 6" under the clock read as nothing (race share done; the drift session's time used)
		_set_text("pct", _pct, "%s  %s" % [I18n.t("hud.time" if timed else "hud.progress"), I18n.t("hud.percent") % pct])
	if _int_changed("time", _centis(clock_s)):
		_set_text("time", _clock, fmt_time(clock_s))
	var total: int = _online_rows.size() if not _online_rows.is_empty() else _race.get_car_count()
	if _int_changed("car_count", total):
		_set_text("position_total", _pos_total, I18n.t("hud.of") % total)
	_refresh_lap_delta(timed)
	_refresh_position()
	_refresh_leaderboard()


## Best lap, and the live delta to it: elapsed time minus the best lap's time at the same progress. Green is ahead.
func _refresh_lap_delta(timed: bool) -> void:
	var best: float = _race.get_best_lap_time(_car)
	var elapsed: float = _race.get_current_lap_time(_car)
	var best_text: String = ""
	if not timed and best > 0.0:  # no row before the first lap is done: "EN İYİ --:--.--" read as "-:-.-", a broken value
		best_text = "%s  %s" % [I18n.t("hud.best_lap"), fmt_time(best)]
	_set_text("best", _best_label, best_text)
	var delta_text: String = ""
	var delta_col: Color = MSTheme.TEXT
	if not timed and best > 0.0 and elapsed > 0.0:
		var d: float = lap_delta(elapsed, best, _race.get_lap_progress(_car))  # already clamped 0..1: no wrap at the line
		delta_text = fmt_delta(d)
		delta_col = MSTheme.GOOD if d < 0.0 else MSTheme.DANGER
	_delta_label.color = delta_col
	_set_text("delta", _delta_label, delta_text)


## Seconds ahead (negative) or behind (positive) the best lap at this lap progress (0..1 within the lap).
static func lap_delta(elapsed_s: float, best_s: float, lap_progress: float) -> float:
	return elapsed_s - best_s * clampf(lap_progress, 0.0, 1.0)


## Signed, two decimals: "-0.18", "+0.42".
static func fmt_delta(d: float) -> String:
	return ("-" if d < 0.0 else "+") + I18n.decimal(absf(d), 2)


func _refresh_position() -> void:
	var pos: int = _online_place() if not _online_rows.is_empty() else _race.get_position(_car)
	var had: bool = _ints.has("position")
	var old: int = int(_ints.get("position", pos))
	if _int_changed("position", pos):
		_set_text("position", _pos_num, str(pos))
		_pos_num.color = MSTheme.GOLD if pos == 1 else MSTheme.PEARL  # leading reads gold, the rest pearl
		if had and pos != old:
			_pos_flash = 1.0
			_pos_flash_col = MSTheme.GO if pos < old else MSTheme.DANGER
			if _race.state == RaceManager.State.RACING:
				if pos < old:
					_near_miss_t = 0.0  # the new place says it better than the near miss of the same car
					if _call_out(I18n.t("hud.leading") if pos == 1 else I18n.t("hud.place_up") % pos, true):
						UiSounds.confirm()
				else:  # F3: a lost place is called out with the name of the car that took it
					_call_out(I18n.t("hud.place_lost") % _passer_name(pos), true, MSTheme.DANGER)


## The car that now holds the place right ahead of the player (the one that passed), upper case.
func _passer_name(pos: int) -> String:
	var rows: Array = _standings()
	if pos >= 2 and pos - 2 < rows.size():
		return _compact_name(str(rows[pos - 2]["name"]), LB_NAME_CHARS).to_upper()
	return I18n.t("hud.rival").to_upper()


static func _compact_name(full: String, limit: int) -> String:
	if full.length() <= limit:
		return full
	var first := full.get_slice(" ", 0)
	return first if first.length() <= limit else first.left(limit - 1) + "…"


## A close pass (RaceScene). The words wait NEAR_MISS_WAIT_S: passing a rival this close mostly wins a place too.
func show_near_miss() -> void:
	_near_miss_t = NEAR_MISS_WAIT_S


## Slipstream sign (Slipstream via RaceScene): fill 0 hides it, 0..1 fills the bar.
func set_slipstream(fill: float) -> void:
	_slip_fill = clampf(fill, 0.0, 1.0)


## A rare race moment (knockdown, slipstream): shown at once, over a waiting near miss and the call-out gap.
func show_moment(text: String) -> void:
	if _drift_label.visible or _fin_on:
		return
	_near_miss_t = 0.0
	_flash_bank(text, MSTheme.PEARL, false, true, true)


## Flashes a race moment on the banked-drift line. Never over a running drift score or within CALLOUT_GAP_S of the last flash.
func _call_out(text: String, place: bool = false, col: Color = MSTheme.PEARL) -> bool:
	var replace: bool = place and _bank_place  # a place call just shown: the newer place takes its text and timer (two passes in a second end on the right number)
	if (_callout_t > 0.0 and not replace) or _drift_label.visible or _fin_on:
		return false
	_flash_bank(text, col, place)
	return true


## F3: a rival 2.5 to 10 m behind, to one side and not slower, shows a small red triangle on that screen edge (0.4 s fade).
## Off in a drift, on nitro and at the finish. Reads the five rivals once per frame, no allocation.
func _refresh_rear(delta: float) -> void:
	var want: float = 0.0
	if _race != null and _race.state == RaceManager.State.RACING and not _fin_on and not _car.is_drifting and not _car.nitro_active and _car.is_inside_tree() \
			and not _chase_on():  # a police chase has its own warnings
		var inv: Transform3D = _car.global_transform.affine_inverse()
		var best: float = REAR_NEAR_M
		var online := not _online_rows.is_empty()
		for i: int in (_online_rows.size() if online else _rivals.size()):
			var candidate: Variant = _online_rows[i]["car"] if online else _rivals[i]
			if not is_instance_valid(candidate) or candidate == _car:
				continue
			var r := candidate as ArcadeCar
			if not r.is_inside_tree() or (not online and _race.is_eliminated(r)):
				continue
			var l: Vector3 = inv * r.global_position  # the car looks down -Z: positive z is behind it
			if l.z > REAR_MIN_M and l.z < best and absf(l.x) < REAR_SIDE_M and r.speed_kmh > _car.speed_kmh - 3.0:
				best = l.z
				want = 1.0
				_rear_side = -1.0 if l.x < 0.0 else 1.0
	_rear_a = lerpf(_rear_a, want, 1.0 - exp(-REAR_FADE_RATE * delta))


func _paint_rear(sz: Vector2, tr: HudTris) -> void:
	if _rear_a < 0.03:
		return
	var s: float = REAR_TRI_PX
	var x: float = REAR_EDGE_PX if _rear_side < 0.0 else sz.x - REAR_EDGE_PX
	var dir: float = 1.0 if _rear_side < 0.0 else -1.0  # the tip points in toward the road
	var c := Vector2(x, sz.y * 0.5)
	# At phone scale fourth place sits at mid-height, right under the arrow.
	if _rear_side < 0.0:
		for row in _lb_place:
			if row.visible and row.modulate.a > 0.02:
				c.y = maxf(c.y, row.pos.y + (row.height() + LB_ROW_H) * 0.5 + LB_GUTTER + s)
	var pulse: float = 0.7 + 0.3 * sin(_pulse_t * TAU * 4.0)
	tr.convex(PackedVector2Array([c + Vector2(dir * s, 0.0), c + Vector2(-dir * s * 0.5, -s), c + Vector2(-dir * s * 0.5, s)]), MSTheme.tint(MSTheme.DANGER, _rear_a * pulse))


## Place of the player in the online order (the race only knows the local car online).
func _online_place() -> int:
	for row: Dictionary in _online_rows:
		if row["car"] == _car:
			return int(row["place"])
	return _race.get_position(_car)


## Online race: the server's live order replaces the race's own standings, which hold only the local car.
func set_online_rows(rows: Array) -> void:
	if rows.is_empty():
		_online_rows.clear()
		_minimap.set_dot_count(1 + _rivals.size())
		return
	# Grid packets follow peer insertion order. Keep the last complete snapshot
	# if filtering a malformed packet removed the local player.
	for row: Dictionary in rows:
		if row["car"] == _car and _car != null:
			_online_rows = rows.duplicate()
			_online_rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["place"]) < int(b["place"]))
			# The local race only simulates our car. Remote distances are unwrapped
			# metres from the finish line, including negative grid offsets.
			_minimap.set_dot_count(_online_rows.size())
			var length_m := _track_length()
			var dot := 1
			for other: Dictionary in _online_rows:
				if other["car"] != _car:
					_minimap.set_dot(dot, _map_start + float(other["distance"]) / length_m, false)
					dot += 1
			return


func remove_online_car(car: ArcadeCar) -> void:
	for i: int in _online_rows.size():
		if _online_rows[i]["car"] == car:
			_online_rows.remove_at(i)
			set_online_rows(_online_rows)
			return


## Four rows around the player: the window starts one place above the player, or at the top of the order.
func _refresh_leaderboard() -> void:
	var rows: Array = _standings()
	var n: int = rows.size()
	_me_row = -1
	_chaser_row = -1
	if n <= 1:  # alone on the road: no table
		for t: HudText in _lb_place + _lb_name + _lb_gap:
			t.visible = false
		return
	var me: int = 0
	for i: int in n:
		if rows[i]["car"] == _car:
			me = i
	var start: int = clampi(me - 1, 0, maxi(n - LB_ROWS, 0))
	var my_d: float = float(rows[me]["distance"])
	var v: float = maxf(_car.speed_kmh / 3.6, GAP_MIN_MS)
	for i: int in LB_ROWS:
		var show: bool = start + i < n
		_lb_place[i].visible = show
		_lb_name[i].visible = show
		_lb_gap[i].visible = show
		if not show:
			continue
		var row: Dictionary = rows[start + i]
		var mine: bool = start + i == me
		if mine:
			_me_row = i
		var shown_name: String = I18n.t("hud.you") if mine else str(row["name"])
		_lb_place[i].set_text(str(int(row["place"])))
		var out: bool = _online_rows.is_empty() and _race != null and _race.is_eliminated(row["car"] as ArcadeCar)
		var diff: float = float(row["distance"]) - my_d
		# M1: a rival row says AHEAD or BEHIND in words, not only by the sign of its gap.
		var tagged: bool = not mine and not out and absf(diff) / v >= 0.005
		var gap_s: String = _gap_text(diff, v) if tagged else I18n.decimal(0.0, 2)
		if tagged:
			gap_s = "%s %s" % [I18n.t("hud.gap_ahead") if diff > 0.0 else I18n.t("hud.gap_behind"), gap_s.substr(1)]
		_lb_gap[i].set_text(I18n.t("hud.out_tag") if out else gap_s)
		# Seven wide letters can cover a two-digit gap. Refit only when the
		# name or available width changes, not every timer update.
		var source := _compact_name(shown_name, GAP_NAME_CHARS if tagged else LB_NAME_CHARS)
		var room := LB_W - LB_NAME_X - LB_GUTTER - _lb_gap[i].width()
		if _lb_source[i] != source or _lb_room[i] != room:
			_lb_source[i] = source
			_lb_room[i] = room
			_lb_name[i].set_text(source)
			var limit := source.length()
			while limit > 1 and _lb_name[i].width() > room:
				limit -= 1
				_lb_name[i].set_text(_compact_name(source, limit))
		# Only the nearest chaser gets the gap warning when the pack is tight.
		var row_col: Color = MSTheme.ACCENT if mine else MSTheme.PEARL
		_lb_place[i].color = row_col
		_lb_name[i].color = row_col
		var close_behind: bool = tagged and start + i == me + 1 and diff < 0.0 and absf(diff) / v < GAP_BEHIND_WARN_S
		if close_behind:
			_chaser_row = i
		_lb_gap[i].color = MSTheme.DANGER if out or close_behind else row_col


## Gap in seconds from the player. A row ahead (more distance) reads "-", a row behind reads "+".
static func _gap_text(ahead_m: float, speed_ms: float) -> String:
	var t: float = minf(absf(ahead_m) / speed_ms, 99.99)
	return ("-" if ahead_m > 0.0 else "+") + I18n.decimal(t, 2)


## Heading up minimap: the player's forward direction on the map plane, and every rival's lap progress.
func _refresh_minimap() -> void:
	var fwd: Vector3 = -(_car.global_transform.basis.z if _car.is_inside_tree() else _car.transform.basis.z)
	_minimap.speed_kmh = _car.speed_kmh
	_minimap.set_forward(Vector2(fwd.x, fwd.z))
	_minimap.set_dot(0, _map_start + _race.get_lap_progress(_car), true)
	if not _online_rows.is_empty():
		return  # remote dots were updated with the server order
	for i: int in _rivals.size():
		# An eliminated car is frozen on the track: hide its dot rather than leave it stuck there.
		var out: bool = _race.is_eliminated(_rivals[i])
		_minimap.set_dot(i + 1, _map_start + _race.get_lap_progress(_rivals[i]), false, not out)


## Drift: the banked score and the running chain. Elimination: cars left, and the car that just went out.
func _refresh_mode(delta: float) -> void:
	var mode: String = _race.mode if _race != null else RaceConfig.MODE_RACE
	if mode == RaceConfig.MODE_DRIFT:
		var text: String = "%s  %s" % [I18n.t("mode.drift"), group_int(int(_race.drift_score_now()))]
		if _car.is_drifting:
			text += "  ·  %s +%s" % [I18n.t("hud.chain"), group_int(int(_car.drift_score))]
		_set_text("mode", _mode_label, text)
		_mode_label.visible = true
	elif mode == RaceConfig.MODE_ELIMINATION:
		_set_text("mode", _mode_label, I18n.t("hud.cars_left") % [_race.active_count(), _race.get_car_count()])
		_mode_label.visible = true
		_refresh_elim_eta()
	else:
		_mode_label.visible = false
		_elim_label.visible = false
	_out_t = maxf(_out_t - delta, 0.0)
	_out_label.visible = _out_t > 0.0


## Elimination: the last car across its line is out. Estimate of seconds until that: the trailing car's distance to
## the next line over its speed. Hidden when more than ELIM_SHOW_S away or when one car is left.
func _refresh_elim_eta() -> void:
	var eta: float = -1.0
	if _race.active_count() > 1:
		var trailing: Dictionary = {}
		for row: Dictionary in _race.get_standings():
			if _race.is_eliminated(row["car"]):
				continue
			if trailing.is_empty() or float(row["distance"]) < float(trailing["distance"]):
				trailing = row
		if not trailing.is_empty():
			var out_count: int = _race.get_car_count() - _race.active_count()
			eta = elim_eta_s(float(trailing["distance"]), _track_length(), out_count, (trailing["car"] as ArcadeCar).forward_speed)
	var show: bool = eta >= 0.0 and eta <= ELIM_SHOW_S
	if show:
		_set_text("elim", _elim_label, I18n.t("hud.elim_in") % ceili(eta))
	_elim_label.visible = show


## Seconds until the trailing car reaches line (out_count + 1) * lap_m, at speed_ms (floored at GAP_MIN_MS).
static func elim_eta_s(trailing_m: float, lap_m: float, out_count: int, speed_ms: float) -> float:
	var remaining: float = float(out_count + 1) * lap_m - trailing_m
	return maxf(remaining, 0.0) / maxf(speed_ms, GAP_MIN_MS)


func _on_car_eliminated(_car_out: ArcadeCar, place: int) -> void:
	_set_text("out", _out_label, I18n.t("hud.out") % ("%d%s" % [place, I18n.ordinal(place)]))
	_out_t = OUT_SHOW_S


## Shows or hides the drift popup: its caption and its score move together.
func _show_drift(on: bool) -> void:
	_drift_label.visible = on
	_drift_cap.visible = on
	_shown["drift_visible"] = on


func _refresh_drift() -> void:
	# A timed drift session shows the chain in the mode readout instead of a second popup.
	var drifting: bool = _car.is_drifting and (_race == null or _race.mode != RaceConfig.MODE_DRIFT)
	_show_drift(drifting)
	if drifting and _int_changed("drift", int(_car.drift_score)):
		_set_text("drift", _drift_label, group_int(int(_car.drift_score)))
	# Sweet spot: the score turns gold and the caption names it, so the angle that fills nitro fastest reads at a glance.
	var sweet: bool = drifting and _car.in_drift_sweet_spot()
	_drift_label.color = MSTheme.GOLD if sweet else MSTheme.PEARL
	_set_text("drift_cap", _drift_cap, I18n.t("hud.drift_sweet") if sweet else I18n.t("hud.drift"))


## Samples lap progress a few times a second. Steady backward progress at speed shows the warning.
func _refresh_wrong_way(delta: float) -> void:
	_sample_t += delta
	if _sample_t >= WRONG_SAMPLE_S:
		_sample_t = 0.0
		var p: float = _race.get_lap_progress(_car)
		var step: float = p - _last_progress
		_last_progress = p
		if absf(step) <= WRONG_MAX_STEP and step < 0.0 and _car.speed_kmh >= WRONG_MIN_KMH:
			_wrong_t += WRONG_SAMPLE_S
		else:
			_wrong_t = 0.0
	var showing: bool = _wrong_t >= WRONG_SHOW_S
	_wrong_label.visible = showing
	_shown["wrong_way"] = showing
	if showing:
		_wrong_label.modulate.a = 0.5 + 0.5 * sin(_pulse_t * TAU * WRONG_BLINK_HZ)


func _on_drift_started() -> void:
	_show_drift(true)
	Settings.buzz(DRIFT_BUZZ_MS, DRIFT_BUZZ_AMP, true)  # gap row 10: the drift catching, felt as well as seen


func _on_drift_ended(score: float) -> void:
	_flash_bank("%s  +%s" % [I18n.t("hud.banked"), group_int(int(score))], MSTheme.PEARL, false, false)  # a chip in the bottom stack, not the big centre strip
	if score > 0.0:
		UiSounds.play(&"cash_tick", -6.0, 1.2)


## A perfect start flashes on the same plate as a banked drift (nothing else uses it in the first seconds).
func _on_launch_rated(perfect: bool) -> void:
	_shown["perfect_start"] = perfect
	if perfect:
		_flash_bank(I18n.t("hud.perfect_start"))


func set_gap_guidance(active: bool) -> void:
	_gap_guidance = active
	if active and _bank_label.visible:
		if _bank_tw != null and _bank_tw.is_valid():
			_bank_tw.kill()
		_hide_notice()
		_callout_t = 0.0
	elif not active and not _deferred_notice.is_empty():
		var notice := _deferred_notice
		_deferred_notice = []
		if not _drift_label.visible:
			_flash_bank.callv(notice)


func _flash_bank(text: String, col: Color = MSTheme.PEARL, place: bool = false, centre: bool = true, moment: bool = false) -> void:
	if _fin_on:
		return
	if _gap_guidance:
		# Only the latest place is meaningful after the gap.
		_deferred_notice = [text, col, place, centre, moment]
		return
	_callout_t = CALLOUT_GAP_S
	# Pick once so a pass notice never jumps as the track caption fades.
	_callout_y = CALLOUT_Y_K
	if _mode_label.visible:
		_callout_y = 0.29
	elif (place or moment) and _cap_a <= 0.0:
		_callout_y = CALLOUT_CLEAR_Y_K
	_bank_place = place
	_bank_centre = centre
	_bank_label.color = col
	_set_text("bank", _bank_label, text)
	_bank_label.visible = true
	_shown["bank_visible"] = true
	_bank_label.modulate = Color(BANK_FLASH_BOOST, BANK_FLASH_BOOST, BANK_FLASH_BOOST, 1.0)
	if _bank_tw != null and _bank_tw.is_valid():
		_bank_tw.kill()
	_bank_tw = create_tween()
	# Keep the backing plate opaque long enough to read over bright skies.
	_bank_tw.tween_property(_bank_label, "modulate", Color.WHITE, BANK_FLASH_S * 0.15)
	_bank_tw.tween_interval(BANK_FLASH_S * 0.60)
	_bank_tw.tween_property(_bank_label, "modulate:a", 0.0, BANK_FLASH_S * 0.25)
	_bank_tw.tween_callback(_hide_notice)


func _hide_notice() -> void:
	_bank_label.visible = false
	_shown["bank_visible"] = false
	_bank_place = false


func _clear_notices() -> void:
	_gap_guidance = false
	_deferred_notice.clear()
	if _bank_tw != null and _bank_tw.is_valid():
		_bank_tw.kill()
	_bank_tw = null
	_near_miss_t = 0.0
	_callout_t = 0.0
	_hide_notice()


func _on_countdown_tick(seconds_left: int) -> void:
	var go: bool = seconds_left <= 0
	if not _cd_active:
		_cd_active = true
		_cd_total = maxi(seconds_left, 1)
	_cd_t = 0.0
	_cd_step = 0 if go else clampi(_cd_total - seconds_left + 1, 1, _cd_total)
	_intro = not go  # input switches at GO, independent of the visual fade
	_set_touch_grid(not go)
	var text: String = I18n.t("hud.go") if go else str(seconds_left)
	# GO in green, the last second in racing red, the lights before it in pearl.
	var col: Color = MSTheme.GO if go else (MSTheme.RED if seconds_left == 1 else MSTheme.PEARL)
	_countdown.color = col
	_countdown.set_text(text)
	_shown["countdown"] = text
	_countdown.visible = true
	_shown["countdown_visible"] = true
	_countdown.modulate.a = 1.0
	# On the red lamp the caption says when to press: throttle down now is a perfect start (ArcadeCar.LAUNCH_WINDOW_S).
	# A touch device has no throttle: any pad counts as the press there (2026-12-14, it read "throttle now").
	var tap: bool = seconds_left == 1 and touch_layout()
	_cd_caption.set_text(I18n.t("hud.launch_hint_touch" if tap else "hud.launch_hint") if seconds_left == 1 else I18n.t("hud.get_ready"))
	_cd_caption.color = MSTheme.PEARL
	_cd_caption.scale = CD_TAP_SCALE if tap else 1.0
	_cd_caption.visible = not go
	if go:
		_go_t = 0.0
	var base: float = _countdown_base()
	_countdown.scale = base * (COUNTDOWN_PUNCH_GO if go else COUNTDOWN_PUNCH)
	if _countdown_tw != null and _countdown_tw.is_valid():
		_countdown_tw.kill()
	_countdown_tw = create_tween()
	_countdown_tw.tween_property(_countdown, "scale", base, COUNTDOWN_PUNCH_S) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Size the countdown settles at: COUNTDOWN_BASE for the digits and GO, less for a long word.
func _countdown_base() -> float:
	return minf(COUNTDOWN_BASE, _frame.size.x * COUNTDOWN_MAX_W / maxf(_countdown.width(), 1.0))


## Advances the countdown's clocks: lamp breathing, the GO burst, and the fade that follows it. The fade is driven
## here rather than by a tween so lights, rule and numeral share one alpha.
func _tick_countdown_fx(delta: float) -> void:
	if not _cd_active:
		return
	_cd_t += delta
	if _go_t < 0.0:
		return
	_go_t += delta
	_countdown.modulate.a = clampf(1.0 - (_go_t - COUNTDOWN_HOLD_S) / COUNTDOWN_FADE_S, 0.0, 1.0)
	if _go_t >= COUNTDOWN_HOLD_S + COUNTDOWN_FADE_S:
		_cd_active = false
		_hide_countdown()


func _hide_countdown() -> void:
	if _countdown != null:
		_countdown.visible = false
	if _cd_caption != null:
		_cd_caption.visible = false
	_shown["countdown_visible"] = false


## A fresh binding (the first race, a retry) starts the countdown from nothing: no lamps, no GO burst.
func _reset_countdown() -> void:
	if _countdown_tw != null and _countdown_tw.is_valid():
		_countdown_tw.kill()
	_cd_active = false
	_cd_total = 3
	_cd_step = 0
	_cd_t = 0.0
	_go_t = -1.0
	_intro = false
	_set_touch_grid(false)
	_gear_flash = 0.0
	_pos_flash = 0.0
	_ints.clear()  # a retry must not compare against the last race's place or lap
	if _countdown != null:
		_countdown.scale = COUNTDOWN_BASE
		_countdown.modulate.a = 1.0
	_hide_countdown()


func _on_race_started() -> void:
	_shown["race_started"] = true
	_intro = false  # safety: the HUD comes back even if GO's tick never arrived
	_set_touch_grid(false)


func _on_position_changed(_car_changed: ArcadeCar, _pos: int) -> void:
	if _race != null and _car != null:
		_refresh_position()


func _on_player_crossed(total_time: float) -> void:
	_frozen_clock_s = total_time
	_show_finish(_player_place(), total_time)
	_set_touch_over(true)  # nothing steers after the line, and the results come up under the pads


func _on_race_finished(results: Array[Dictionary]) -> void:
	var place: int = _player_place()
	var time_s: float = maxf(_frozen_clock_s, 0.0)
	for r: Dictionary in results:
		if bool(r.get("is_player", false)):
			place = int(r.get("position", place))
			time_s = float(r.get("total_time", time_s))
	_show_finish(place, time_s)
	_set_touch_over(true)


func _player_place() -> int:
	if _race == null or _car == null:
		return 0
	return _online_place() if not _online_rows.is_empty() else _race.get_position(_car)


## Raises the finish banner (the line crossing) or, when it is already up, only corrects its place to the final one.
func _show_finish(place: int, total_time: float) -> void:
	if not _fin_on:
		_clear_notices()
		_fin_t = 0.0
		_set_text("finish_time", _finish_time, fmt_time(total_time))
	_fin_on = true
	_set_text("finish_place", _finish_place, ("%d%s" % [place, I18n.ordinal(place)]) if place > 0 else "")
	_finish_place.color = MSTheme.GOLD if place == 1 else MSTheme.PEARL
	for t: HudText in [_finish_label, _finish_place, _finish_time]:
		t.visible = true
	_shown["finished_visible"] = true


## Banner entrance: fade in and a short settle from FINISH_PUNCH. Reduced motion "off" shows it still, "low" settles less.
func _tick_finish_fx(delta: float) -> void:
	if not _fin_on:
		return
	_fin_t += delta
	var level: String = Settings.reduced_motion
	var still: bool = level == "off"
	var u: float = 1.0 if still else clampf(_fin_t / FINISH_IN_S, 0.0, 1.0)
	var punch: float = FINISH_PUNCH if level == "high" else (1.0 if still else FINISH_PUNCH_LOW)
	_finish_place.scale = FINISH_PLACE_K * (1.0 + (punch - 1.0) * pow(1.0 - u, 3.0))
	var a: float = 1.0 if still else clampf(_fin_t / FINISH_FADE_S, 0.0, 1.0)
	for t: HudText in [_finish_label, _finish_place, _finish_time]:
		t.modulate.a = a


## Hides the touch pads and the pause button once the race is over, shows them again on a fresh binding.
func _set_touch_grid(on: bool) -> void:
	for ch: Node in get_children():
		if ch is TouchControls:
			(ch as TouchControls).set_grid(on)


func _set_touch_over(over: bool) -> void:
	for ch: Node in get_children():
		if ch is TouchControls:
			(ch as TouchControls).set_race_over(over)


func _set_text(key: String, label: HudText, text: String) -> void:
	if _shown.has(key) and _shown[key] == text:  # has(): a first "" must still clear the label's initial text
		return
	_shown[key] = text
	label.set_text(text)


## mm:ss.cc, the layout the race clock uses.
static func fmt_time(seconds: float) -> String:
	var t: float = maxf(seconds, 0.0)
	var m: int = int(t / 60.0)
	var s: int = int(t) % 60
	var c: int = int(t * 100.0) % 100
	return "%02d:%02d.%02d" % [m, s, c]


## Thousands grouped with a space: 1240 -> "1 240"; Turkish groups with a dot, "1.240", for REP, XP and cash alike (UX-10:
## the wallet showed REP as "1 339" next to cash as "262.232").
static func group_int(v: int) -> String:
	var digits: String = str(absi(v))
	var out: String = ""
	var sep: String = "." if Settings.language == "tr" else " "
	var n: int = digits.length()
	for i: int in n:
		if i > 0 and (n - i) % 3 == 0:
			out += sep
		out += digits[i]
	return ("-" if v < 0 else "") + out


## Cash as "$12 345" (English) or "₺12.345" (Turkish): the garage.money key holds the mark, Turkish groups with a dot.
## Display only, the amount is the same number in every language.
static func money(v: int) -> String:
	return I18n.t("garage.money").replace("%d", group_int(v))
