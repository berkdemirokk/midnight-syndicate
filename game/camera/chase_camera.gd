class_name ChaseCamera
extends Camera3D
## Follows an ArcadeCar. The chase offsets (travel direction, distance, drift swing) are critically
## damped springs, so the camera trails the car's direction, not its position. Runs in _process and
## reads the car with get_global_transform_interpolated(); the camera has physics interpolation off.
## Wall raycasts in _physics_process pull the distance in and cap the height (ceiling) and the
## lateral swing (side walls, parapets); the spring smooths the distance pull.
## Corner look-into and roll follow the car's yaw rate. ORBIT is the grid and the finish camera.

enum Mode { CHASE, HOOD, ORBIT }

signal view_changed(view: String)  ## the player's camera button picked a new view

const CAR_CENTER_LOCAL: Vector3 = Vector3(0.0, 0.6, 0.0)  ## body centre in car space, the point the low-car guard frames
const HIT_PUSH_RISE_S: float = 0.12  ## s, the push-back after a hit eases in over about this long
const MIN_DIV: float = 0.0001  ## divisor floor, not a tunable
const HAPTIC_HIT_MIN: float = 0.1  ## hit strength (share of hit_impulse_full) below which the phone does not buzz
const MIN_BLEND_SPEED_MS: float = 0.5  ## below this speed the car's facing alone sets the direction
const MIN_DIR_LEN_SQ: float = 0.000001  ## numeric guard for a near-zero blended direction
const MIN_CAMERA_HEIGHT_M: float = 0.2  ## lowest camera height above the car origin under a ceiling
const KICK_CLOCK_IDLE_S: float = 1000.0  ## starts the nitro kick clock far past its end
const NITRO_PUNCH_S: float = 0.25  ## time constant of the nitro ignition FOV punch (was 0.18)
const LAUNCH_RISE_S: float = 0.07  ## launch push: fast time constant (the lunge builds in about a tenth of a second)
const LAUNCH_FALL_S: float = 0.45  ## slow time constant (it settles in about two seconds)
const MAX_HFOV_DEG: float = 125.0  ## horizontal FOV ceiling, whatever the aspect
const REF_ASPECT: float = 16.0 / 9.0  ## the aspect the lens is tuned at; wider screens keep its horizontal view
## Chase presets {rest distance m, top-speed distance m, height m, look height m, look-ahead m, vertical FOV at rest and at top speed (deg, at 16:9)}:
## A is the old rig, B is the owner pick (a medium lens: the car fills about 40-48 % of the frame width at cruise with the road ahead and the
## whole car in view; the 31 deg lens that reached 55-62 % cropped the tail and flattened the speed, rejected 2026-12-04), C sits closer still.
## D is the feel-first rig (owner direction 2026-12-08, after the iPhone 15/16 Pro test): lower and wider, the car
## about a fifth of the frame height (B gave about a third), the lens opening 62 -> 80 with speed. 4.25 m read 21 % at
## 3 s but closed in to ~30 % braking at 10 s (overnight round 2026-12-08): 4.75 m and a smaller braking lunge hold 22-25 %.
## Owner pick: change CAMERA_PRESET. A capture can override it with --camera=A|B|C|D after the harness "--".
const CAMERA_PRESET: String = "D"
const PRESETS: Dictionary = {
	"A": {"rest": 4.5, "top": 5.9, "height": 1.18, "look_h": 0.85, "ahead": 9.0, "fov_rest": 62.0, "fov_top": 62.0},
	"B": {"rest": 4.6, "top": 4.85, "height": 1.3, "look_h": 0.7, "ahead": 9.0, "fov_rest": 44.0, "fov_top": 44.0},
	"C": {"rest": 3.4, "top": 3.8, "height": 1.10, "look_h": 0.35, "ahead": 9.0, "fov_rest": 62.0, "fov_top": 62.0},
	"D": {"rest": 4.75, "top": 5.0, "height": 1.0, "look_h": 0.55, "ahead": 10.0, "fov_rest": 62.0, "fov_top": 62.0},
	## N is the near chase (owner feedback 2026-12-09, "we only watch the car's rear"): lower and closer, the look point further
	## ahead so the car sits in the lower third and the road fills the frame; more pull-back and lens with speed. Height 1.55 m
	## (was 0.86): from below the rear-wing line the wing cut the road ahead in every race frame (GPU capture 2026-12-09).
	## Reframed 2026-12-11 (owner: "we only stare at the back of the car", the road ahead was ~9 % of the frame): height 1.9 m clears
	## the wing line with room to spare and the aim point sits below the ground line, so the horizon rests near 38-40 % from the top
	## and the road fills the middle of the frame. The lens opens +6 deg with speed (was +22: that flattened the view at top speed).
	## Speed feel 2026-12-14 (82 and 173 km/h gave the same picture): +14 deg, opened between 45 and 230 km/h (_speed_feel) instead of
	## at the very top, while the camera sinks speed_drop_m. The distances keep the car's share of the frame at or under the old one.
	## Evening 2026-12-14 (120 and 170 km/h were still too close to each other): 80.5 deg, and the curve does most of it between 90 and
	## 180: 69 deg at 120, 71 at 130 (the first race), 78 at 170, 80 at 200, 84 with nitro. The car gets smaller in the frame for it, never larger.
	## Night 2026-12-14 (owner: "the camera angles are still seriously wrong"). Measured on the iPhone shape (2.17:1): at 60 to 120 km/h the
	## car filled 46 to 54 % of the frame height and 27 to 31 % of its width, its bumper lay on the lower edge, and the horizon moved between
	## 22 and 48 % with speed. Now the camera stands 6.2 m back and comes closer while the lens opens: the car keeps its size (about a fifth
	## of the width, whole, with road under it), the world around it stretches, and the horizon stays put ("hz_rest"/"hz_top").
	## 15 December (owner on his iPhone 16: "too fast, it tires the eyes, the sides cannot be made out"): the 58 -> 75 deg lens with the camera
	## closing in from 6.2 to 4.7 m stretched the sides to about 118 deg across the phone. Now about 85 deg across at rest and 93 at top speed
	## (vertical 46 -> 52 deg on the phone), the camera further back so the car keeps a fifth of the width, and only 0.6 m of closing in.
	## 15 December, evening (owner rule: the lens never widens for speed): N and F keep one lens at every speed and in a nitro burst; the camera
	## stands 0.4 m (N) and 0.2 m (F) further back at top speed instead, so the car keeps its share of the frame (a fifth of the width at rest, a sixth and a half at speed).
	"N": {"rest": 7.7, "top": 8.1, "height": 1.95, "look_h": -0.5, "ahead": 13.0, "fov_rest": 50.0, "fov_top": 50.0, "hz_rest": 0.42, "hz_top": 0.44},
	## F is the far chase view: further back and higher than N, the whole car and more road ahead.
	"F": {"rest": 8.7, "top": 8.9, "height": 2.5, "look_h": 1.0, "ahead": 15.0, "fov_rest": 50.0, "fov_top": 50.0, "hz_rest": 0.39, "hz_top": 0.41},
}
## Player camera views, cycled by camera_toggle (C key, pad Y, the touch camera button). near/far are CHASE rigs
## (a PRESETS key each), driver/hood/bumper are HOOD-mode mounts. The choice is kept in ViewStore.
const ViewStore = preload("res://camera/camera_view_store.gd")
const DRIVER_EYE_SHIFT: Vector3 = Vector3(0.03, -0.05, -0.10)  ## (tuned 2026-12-15 with the cabin: see Cockpit)
const VIEWS: PackedStringArray = ["near", "far", "driver", "hood", "bumper"]
const MOUNTED: PackedStringArray = ["driver", "hood", "bumper"]
const DEFAULT_VIEW: String = "near"
const VIEW_PRESET: Dictionary = {"near": "N", "far": "F"}
const ACCEL_FULL_MS2: float = 6.0  ## (9 before 2026-12-14: above 130 km/h the throttle moved the camera by a few centimetres) longitudinal acceleration that gives the full lag or lunge
const ACCEL_SMOOTH_S: float = 0.25
const BRAKE_ATTACK_S: float = 0.14
const BUMP_FULL: float = 6.0  ## wheel compression change per second (sum, 0..1 units) that gives full rumble
const SPEED_FEEL_FROM_KMH: float = 45.0  ## _speed_feel: the lens, height and distance start to change here
const SPEED_FEEL_FULL_KMH: float = 205.0  ## and are complete here (a slower car: at its own top speed)
const SHAKE_FULL_KMH: float = 215.0  ## the speed shake and road rumble are complete here (a slower car: at its own top speed)
const SHIFT_KICK_S: float = 0.16  ## time constant of the up-shift nudge
const SHIFT_KICK_MIN_KMH: float = 40.0
const LANDING_MIN_AIR_S: float = 0.15
const LANDING_DIP_S: float = 0.3
const VEHICLE_MASK: int = 2  ## race cars and traffic
const VIEW_LABEL_S: float = 1.0  ## the view's name stays this long by the camera button
const VIEW_LABEL_KEYS: Dictionary = {"near": "cam.near", "far": "cam.far", "driver": "cam.driver", "hood": "cam.hood", "bumper": "cam.bumper"}
const REF_CAR_WIDTH_M: float = 2.0  ## the starter's body shell (width, and where its tail ends behind the origin): the chase distances are tuned on it
const REF_CAR_TAIL_M: float = 2.21
const CAR_DIST_CLAMP: float = 0.12  ## a longer or wider body moves the chase camera back by at most this share (a shorter one forward)

@export var target: ArcadeCar: set = set_target
@export var mode: Mode = Mode.CHASE
var view: String = DEFAULT_VIEW  ## current player view (one of VIEWS)
var view_store_path: String = ViewStore.PATH  ## tests point this at a scratch file
@export_group("Chase")
@export var distance_rest_m: float = 4.5
@export var distance_top_m: float = 5.9
@export var height_m: float = 1.18
@export var look_ahead_m: float = 9.0
@export var look_height_m: float = 0.45
@export var tail_local: Vector3 = Vector3(0.0, -0.3, 2.3)  ## rear bumper bottom in car space, kept in frame by _keep_tail_in_frame
@export var tail_max_ndc: float = 0.8  ## (0.97 before 2026-12-14: the bumper lay on the lower edge) lowest the tail point may sit, as a share of the half frame below the centre
@export var car_low_min_share: float = 0.57  ## (0.6 before 2026-12-14) the car's centre stays at least this share of the frame height from the top: nitro push-back and accel lag at 200+ km/h had lifted it to 0.54 (2026-12-12)
@export var horizon_rest: float = 0.0  ## share of the frame height, from the top, where the horizon stays at a standstill; 0 aims at look_height_m instead (the old rigs A to D)
@export var horizon_top: float = 0.0  ## the same at full speed
@export var wide_narrow: float = 0.5  ## (1.0 before 2026-12-14) share of the lens narrowing on a screen wider than 16:9: 1 keeps the horizontal view, 0 the vertical one
@export var wide_look_drop_m: float = 1.4  ## look point lowered by this x (1 - 16:9 / aspect) on a wider screen: its shorter view would crop the tail lamps (old rigs only)
@export var velocity_blend: float = 0.5  ## max weight of the travel direction against the facing
@export var velocity_full_ms: float = 25.0  ## speed at which velocity_blend is fully applied
@export var offset_smooth_s: float = 0.2  ## critically damped smoothing time of the offsets
@export var dir_smooth_s: float = 0.32  ## (0.25 before 2026-12-09: the longer lag shows the car's flank in turns and drifts) critically damped smoothing time of the travel direction: the car turns in the frame before the camera follows
@export var drift_swing_m: float = 1.6
@export var drift_swing_norm_deg: float = 30.0
@export var fallback_top_speed_kmh: float = 286.0  ## used when the car has no spec
@export var min_distance_m: float = 2.4
@export_group("Look, roll and speed feel")
@export var look_inside_m: float = 3.6  ## look point shift toward the inside of a corner, at full yaw
@export var look_smooth_s: float = 0.35  ## time constant of the look shift
@export var yaw_full_rad_s: float = 0.6  ## yaw rate at which look shift and roll reach full strength
@export var look_ahead_speed_gain: float = 0.25  ## (0.65 before 2026-12-11: it flattened the view at speed) the look point reaches this much further ahead at top speed
@export var fov_curve: float = 1.15  ## (1.35 of the top speed before 2026-12-14: the lens moved only above 200) response exponent on _speed_feel: holds the lens back a little in town
@export var max_roll_deg: float = 1.2  ## (2.5 before 2026-12-15: a rocking horizon tires the eyes) camera roll into a turn, chase mode only
@export var roll_smooth_s: float = 0.4
@export var speed_drop_m: float = 0.3  ## (0.35 with the close rig before the evening of 2026-12-14) camera lowered by this much at speed: more road rushes under the lens (0.06 did not read)
@export var speed_shake_m: float = 0.0  ## (0.018 before 2026-12-15: no shake while driving, owner "göz yoruyor") high-frequency shake amplitude at top speed (speed_shake_level 1)
@export var speed_shake_from_kmh: float = 120.0  ## (190 before the 2026-12-09 speed-feel lane) the speed shake and the road rumble start here and grow to the car's top speed
@export var speed_shake_exp: float = 1.6  ## response exponent above speed_shake_from_kmh: a faint start, most of it in the last third
@export var speed_shake_hz: float = 12.0  ## (35 before 2026-12-11: it aliased at 30-60 fps)
@export var road_rumble_m: float = 0.003  ## (0.009 before 2026-12-15) vertical road-surface rumble at top speed (three incommensurate tones, reads as tarmac texture, not as a sine)
@export var road_rumble_pitch_deg: float = 0.03  ## (0.12 before 2026-12-15) matching pitch tremor at top speed: at 4 m behind the car a rotation reads where a centimetre of travel does not
@export var steady_shake_mul: float = 0.4  ## Steady camera style: share of the speed shake, road rumble and sway
@export var accel_lag_m: float = 0.35  ## camera trails back this far under full acceleration, comes closer under braking
@export var brake_lag_share: float = 0.8  ## (0.3 before 2026-12-14: not felt) share of accel_lag_m the camera comes closer under braking
@export var brake_dip_share: float = 0.02  ## under full braking the low-car guard gives way by this share of the frame, so the nose dive shows
@export var shift_kick_m: float = 0.15  ## (0.3 before 2026-12-15) each up-shift: the camera falls back this far for a blink (the offset spring rounds it to about a third)
@export var corner_swing_m: float = 0.7  ## (1.05 before 2026-12-15) (0.7 before 2026-12-09) camera drifts to the outside of a corner at full yaw (0.4 did not read on the phone)
@export var speed_sway_m: float = 0.006  ## (0.022 before 2026-12-15) low-frequency sway at full shake speed
@export var speed_sway_hz: float = 6.0
@export var bump_rumble_m: float = 0.03  ## vertical rumble on kerbs and rough ground at full bump
@export var landing_dip_m: float = 0.1  ## camera drops this far after a full landing, eased back
@export var vertical_lag_s: float = 0.1  ## the camera follows the car's height this much later: bumps and landings move the car in the frame
@export var vertical_lag_max_m: float = 0.25  ## clamp of that lag (a long slope does not drop the camera behind)
@export var nitro_kick_back_m: float = 0.35  ## (0.7 before 2026-12-15) (1.2 with the close rig before the evening of 2026-12-14) camera pushed back on nitro ignition, eased to 0
@export var nitro_kick_back_s: float = 1.1
@export var nitro_hold_back_m: float = 0.1  ## (0.8 before 2026-12-14: with the wider lens the car got too small) camera held back this far while nitro burns (under the ignition push)
@export var steady_kick_mul: float = 0.35  ## Steady camera style: nitro FOV kick, ignition punch and launch spike at this share; no held nitro push-back
@export var steady_speed_fov_mul: float = 0.6  ## Steady camera style: share of the rest-to-top speed FOV gain
@export var nitro_release_s: float = 0.6  ## after nitro ends, the held push-back and the FOV kick ease out over this time
@export_group("Lens")
@export var fov_rest: float = 62.0
@export var fov_top: float = 62.0  ## (74 before 2026-12-15) equal to fov_rest: one lens at every speed (owner rule); the cap fov_cap_deg() stays
@export var nitro_fov_kick: float = 0.0  ## (2.5 before 2026-12-15: no lens change with nitro, owner rule) (4 before 2026-12-15) (3 before 2026-12-14; 9 before 2026-12-11: a small smoothed push, not a zoom)  (6 before 2026-12-09) +3 on nitro, eased in at nitro_kick_rate (feel pass 2026-12-08; was 7)
@export var nitro_kick_rate: float = 5.0  ## 1/s. 12 before 2026-12-14, but behind the slow fov_rate: the kick took a second. Now it goes straight to the lens
@export var fov_rate: float = 3.0  ## 1/s
@export var max_hfov_gain_deg: float = 25.0  ## increased from 20.0 for nitro+speed headroom
@export var nitro_punch_deg: float = 0.0  ## (0.4 before 2026-12-15)  (0.8 before 2026-12-15) (1.5 before 2026-12-14; 4 before 2026-12-11, 2 before 2026-12-09) small ignition punch: the +3 kick eases in rather than spiking, so the punch stays below it (was 5)
@export var nitro_punch_time: float = 0.25  ## punch duration (was NITRO_PUNCH_S 0.18)
@export_group("Corner, drift and impact")
@export var corner_lead_deg: float = 3.0  ## (4 before 2026-12-15) the aim yaws this far into a corner at full yaw rate or steering, on top of look_inside_m
@export var lead_smooth_s: float = 0.2  ## time constant of that lead (steering is read too, so it starts before the car yaws)
@export var steer_full_rad: float = 0.35  ## wheel angle that gives full steering lead
@export var drift_follow_blend: float = 0.2  ## extra weight of the travel direction at full slip (drift_swing_norm_deg): the camera trails the slide, so its angle shows
@export var hit_kick_m: float = 0.35  ## (0.6 before 2026-12-15) camera pushed back by this much by a full hit (hit_impulse_full), damped out
@export var hit_kick_s: float = 0.3  ## time constant of that kick
@export_group("Launch")
@export var launch_fov_deg: float = 0.0  ## (2.0 before 2026-12-15: no lens change at GO)  (4 before 2026-12-15) FOV spike at GO (launch()), eased in and back out; no blur, no lines
@export var launch_kick_back_m: float = 0.45  ## (0.9 before 2026-12-15) camera pushed back at GO, eased to 0, so the car seems to leap forward
@export var launch_trauma: float = 0.08  ## (0.16 before 2026-12-15) short engine-shudder shake at GO
@export_group("Shake")
@export var max_shake_m: float = 0.15  ## (0.35 before 2026-12-15: a hit threw the whole picture)
@export var shake_hz: float = 16.0
@export var trauma_decay: float = 3.0  ## (1.8 before 2026-12-15)  per second (1.2 shook a full hit for 0.7 s; the owner wants it short)
@export var nitro_trauma: float = 0.08  ## (0.18 before 2026-12-15)
@export var hit_impulse_full: float = 20000.0  ## impulse that gives the full hit push-back (no shake and no lens change from impacts since DIRECTIVE #055 D)
@export_group("Wall")
@export var wall_mask: int = 1  ## world layer
@export var wall_margin_m: float = 0.3
@export var wall_ray_height_m: float = 0.5
@export var side_probe_m: float = 2.0  ## lateral reach of the side-wall probes
@export var ceiling_probe_m: float = 2.0  ## how far above the camera the ceiling probe looks
@export_group("Hood and orbit")
@export var hood_offset: Vector3 = Vector3(0.0, 0.5, -0.6)  ## the mount HOOD mode uses now (set by apply_view)
@export var hood_look_local: Vector3 = Vector3(0.0, 0.4, -30.0)
@export var bonnet_offset: Vector3 = Vector3(0.0, 0.24, -1.0)  ## "hood" view: this far above CarSpec.bonnet_top_m, 1 m ahead of the car centre (before the night of 2026-12-14 one point for every car: it lay inside the windscreen of most of them)
@export var bonnet_look_local: Vector3 = Vector3(0.0, 0.4, -30.0)
@export var bumper_offset: Vector3 = Vector3(0.0, 0.02, -0.1)  ## "bumper" view: this far ahead of CarSpec.nose_z_m, low at the nose (tail_local mirrored), the road rushes
@export var bumper_look_local: Vector3 = Vector3(0.0, 0.1, -30.0)
@export var bumper_clear_m: Vector2 = Vector2(0.5, 1.7)  ## a car nearer ahead of the nose than y lifts the bumper lens toward the bonnet mount, all the way at x: it never looks out of a rival's boot
@export var driver_pitch_deg: float = 4.0  ## "driver" view (CarSpec.driver_eye): the look line tips down this far, so the upper half of the wheel is in the picture and the horizon rests above the middle
@export var driver_turn_deg: float = 2.0  ## the head turns this far into a corner
@export var driver_fov_rest: float = 48.0  ## vertical, the same on every screen shape
@export var driver_fov_top: float = 48.0  ## (50 before 2026-12-15) the same lens at every speed
@export var driver_fov_max: float = 48.0  ## with nitro and hits
@export var orbit_radius_m: float = 6.5
@export var orbit_height_m: float = 1.5
@export var orbit_rate_rad_s: float = 0.09
@export var orbit_look_height_m: float = 0.55
@export var orbit_fov_deg: float = 38.0  ## long lens for the grid and finish orbit
@export_group("Grid intro")
@export var intro_fov_deg: float = 52.0  ## wide lens at the start of the intro, eased to the live lens
@export var intro_arc_m: float = 2.2  ## the intro swings this far out to the car's side mid-way (a flyby, not a straight dolly)

var trauma: float = 0.0  ## 0..1, shake strength is trauma squared
var nitro_kick: float = 0.0  ## 0..1, eased nitro state that drives the FOV kick
var kick_back_m: float = 0.0  ## current nitro push-back distance, eased to 0
var look_side: float = 0.0  ## smoothed corner look: +1 shifts right, -1 shifts left
var roll_rad: float = 0.0  ## smoothed roll; negative leans the camera left
var pitch_rad: float = 0.0  ## smoothed pitch; negative = nose down (brake dive)
var accel_n: float = 0.0  ## smoothed longitudinal acceleration, -1 braking .. +1 accelerating
var bump_n: float = 0.0  ## smoothed 0..1 roughness of the ground under the wheels
var landing_dip: float = 0.0  ## 0..1, decays after a landing
var impact_punch: float = 0.0  ## FOV spike (deg) from a hit, decays
var lead_side: float = 0.0  ## smoothed corner lead from yaw rate and steering: +1 right, -1 left
var hit_kick: float = 0.0  ## 0..1, decays: camera push-back after a hit
var _hit_push: float = 0.0  ## hit_kick seen through a short lag: the push-back eases in instead of jumping
var shift_kick: float = 0.0  ## 0..1, decays: the nudge of an up-shift

var _settings: Node = null
var _initialised: bool = false
var _dir: Vector3 = Vector3(0.0, 0.0, -1.0)  ## smoothed travel direction, flat
var _dir_vel: Vector3 = Vector3.ZERO
var _off: Vector3 = Vector3.ZERO  ## smoothed offsets: x = distance behind, y = lateral swing
var _off_vel: Vector3 = Vector3.ZERO
var _cockpit: Cockpit = null  ## the target's cabin parts, when it has them (the player's car)
var _bumper_lift: float = 0.0  ## 0 at the bumper mount .. 1 at the bonnet mount
var _ahead_m: float = INF  ## free road ahead of the bumper lens
var _wall_limit: float = INF  ## distance behind the car where a wall stops the camera
var _chase_fraction: float = 1.0  ## fraction of the full chase ray available before an obstacle
var _orbit_limit: float = INF  ## ORBIT radius where a wall stops the camera
var _ceiling_height_m: float = INF  ## camera height above the car origin where a ceiling stops it
var _side_limit_right_m: float = INF  ## lateral swing to the right before a wall
var _side_limit_left_m: float = INF  ## lateral swing to the left before a wall
var _fov_now: float = 62.0
var _car_w: float = REF_CAR_WIDTH_M  ## the target's body shell: width and where the tail ends (see _measure_car)
var _car_tail: float = REF_CAR_TAIL_M
var _view_label: Label = null
var _view_label_t: float = 0.0
var _prev_fwd_speed: float = 0.0
var _prev_gear: int = 1
var _sink: float = 0.0  ## _speed_feel behind the camera height, eased: a crash from 150 km/h must not jerk the camera up
var _prev_comp: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _air_s: float = 0.0
var _y_s: float = NAN  ## the car height the camera follows, vertical_lag_s behind
var _scraping: bool = false
var _shake_clock: float = 0.0
var _kick_clock: float = KICK_CLOCK_IDLE_S
var _launch_clock: float = KICK_CLOCK_IDLE_S
var _orbit_angle: float = 0.0
var _orbit_dir: float = 1.0  ## sign of the drift; the results orbit drifts away from the wall
var _ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.new()  ## reused every physics tick
var _exclude: Array[RID] = []  ## the car's RID, kept out of the wall ray
var _intro_t: float = -1.0  ## seconds into the grid intro, -1 when none runs
var _intro_s: float = 0.0
var _intro_from_pos: Vector3 = Vector3.ZERO
var _intro_from_look: Vector3 = Vector3.ZERO


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	apply_view(_start_view())
	_settings = get_node_or_null("/root/Settings")
	_fov_now = fov_rest
	fov = fov_rest
	if is_instance_valid(target):
		snap()


## Sets distance, height and look height from a PRESETS key; unknown keys leave the rig as it is.
func apply_preset(id: String) -> void:
	var p: Dictionary = PRESETS.get(id, {})
	if p.is_empty():
		return
	distance_rest_m = p["rest"]
	distance_top_m = p["top"]
	height_m = p["height"]
	look_height_m = p["look_h"]
	look_ahead_m = p["ahead"]
	fov_rest = p["fov_rest"]
	fov_top = p["fov_top"]
	horizon_rest = p.get("hz_rest", 0.0)
	horizon_top = p.get("hz_top", 0.0)


func _preset_id() -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--camera="):
			return a.trim_prefix("--camera=").to_upper()
	return CAMERA_PRESET


## Chase rig of a chase view; an explicit --camera=<preset> (captures) overrides both chase views.
func _view_preset(v: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--camera="):
			return a.trim_prefix("--camera=").to_upper()
	return str(VIEW_PRESET.get(v, CAMERA_PRESET))


## --camview=<view> (captures) wins, then the saved view, then DEFAULT_VIEW.
func _start_view() -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--camview="):
			return a.trim_prefix("--camview=").to_lower()
	return ViewStore.load_view(DEFAULT_VIEW, view_store_path)


## Sets the rig for a view without changing mode (the grid and finish ORBIT keep running); unknown views fall back to DEFAULT_VIEW.
func apply_view(v: String) -> void:
	view = v if VIEWS.has(v) else DEFAULT_VIEW
	match view:
		"driver":
			hood_offset = driver_eye(_mount_spec())
			hood_look_local = hood_offset + Vector3(0.0, -tan(deg_to_rad(driver_pitch_deg)), -1.0) * 30.0
		"bumper":
			hood_offset = bumper_offset + Vector3(0.0, 0.0, _mount_spec().nose_z_m)
			hood_look_local = bumper_look_local
		"hood":
			hood_offset = _bonnet_mount()
			hood_look_local = bonnet_look_local
		_:
			apply_preset(_view_preset(view))


## Whose nose and bonnet the car-mounted views use: the target's, or the CarSpec defaults before there is one.
func _mount_spec() -> CarSpec:
	return target.spec if is_instance_valid(target) and target.spec != null else CarSpec.new()


func _bonnet_mount() -> Vector3:
	return bonnet_offset + Vector3(0.0, _mount_spec().bonnet_top_m, 0.0)


## The driver's eye in car space; a car without a measured cabin gets a seat-height point over its bonnet line. A measured eye
## sits DRIVER_EYE_SHIFT from the spec value: nearer the windscreen and a little lower, so the roof edge leaves the top of the picture
## and the cowl drops, without a wider lens (the road and the horizon had a third of the height, the roof a quarter).
static func driver_eye(spec: CarSpec) -> Vector3:
	return spec.driver_eye + DRIVER_EYE_SHIFT if spec.driver_eye != Vector3.ZERO else Vector3(0.0, spec.bonnet_top_m + 0.5, 0.0)


## True while the lens sits in the driver's seat (not during the grid flyby, the orbit or another camera's shot).
func in_driver_seat() -> bool:
	return mode == Mode.HOOD and view == "driver" and _intro_t < 0.0 and current


## Where a car-mounted lens is now. The driver's eye rides with the leaning body, so the roof and the wheel stay where they are
## around it; the bumper lens rises over the nose when a car is right ahead.
func _mount_pos(xf: Transform3D) -> Vector3:
	if view == "driver" and is_instance_valid(_cockpit):
		return _cockpit.body_xf(xf) * hood_offset
	if view == "bumper" and _bumper_lift > 0.0:
		var up: Vector3 = _bonnet_mount()
		return xf * Vector3(0.0, lerpf(hood_offset.y, up.y, sqrt(_bumper_lift)), lerpf(hood_offset.z, up.z, _bumper_lift * _bumper_lift))
	return xf * hood_offset


## CHASE or HOOD, whichever the current view drives.
func view_mode() -> Mode:
	return Mode.HOOD if MOUNTED.has(view) else Mode.CHASE


## Next view in VIEWS, saved for the next race. Returns the new view.
func cycle_view() -> String:
	apply_view(VIEWS[(VIEWS.find(view) + 1) % VIEWS.size()])
	ViewStore.save_view(view, view_store_path)
	set_mode(view_mode())
	view_changed.emit(view)
	_show_view_name()
	return view


## The chase distance for the target's body: the same share of the frame width at its tail as the starter's, clamped. A wide or long
## car (the Hotaru D) stands further back, a narrow short one (the Flux R) nearer, so no car looks bigger than another.
func _car_dist(d: float) -> float:
	return clampf(_car_tail + _car_w / REF_CAR_WIDTH_M * (d - REF_CAR_TAIL_M), d * (1.0 - CAR_DIST_CLAMP), d * (1.0 + CAR_DIST_CLAMP))


## Width and tail end of the target's body mesh (LOD0 "body"), in car space; the starter's numbers when it has none.
func _measure_car() -> void:
	_car_w = REF_CAR_WIDTH_M
	_car_tail = REF_CAR_TAIL_M
	if not is_instance_valid(target) or not target.is_inside_tree():
		return
	for n: Node in target.find_children("LOD0", "Node3D", true, false):
		var body := n.find_child("body", true, false) as MeshInstance3D
		if body != null and body.mesh != null and body.is_inside_tree():
			var box: AABB = (target.global_transform.affine_inverse() * body.global_transform) * body.mesh.get_aabb()
			if box.size.x > 1.0:
				_car_w = box.size.x
				_car_tail = box.end.z
		break


## A 1 s label with the view's name under the camera button (or top right when there is no touch pad).
func _show_view_name() -> void:
	if not is_inside_tree():
		return
	if _view_label == null:
		var layer := CanvasLayer.new()
		layer.layer = 90
		add_child(layer)
		_view_label = MSTheme.make_label("", "display", 30, MSTheme.TEXT, true)
		_view_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_view_label.custom_minimum_size = Vector2(300.0, 0.0)
		layer.add_child(_view_label)
	_view_label.text = I18n.t(str(VIEW_LABEL_KEYS.get(view, "cam.near")))
	var at := Vector2(get_viewport().get_visible_rect().size.x - 170.0, 130.0)
	for t: Node in get_tree().root.find_children("*", "TouchControls", true, false):
		var r: Rect2 = (t as TouchControls).get_camera_rect()
		at = Vector2(r.position.x + r.size.x * 0.5 - 150.0, r.end.y + 8.0)
		break
	_view_label.position = at
	_view_label.visible = true
	_view_label_t = VIEW_LABEL_S


## Moves the hit and nitro connections to the new car, so a target set at any time gets trauma.
func set_target(car: ArcadeCar) -> void:
	if is_instance_valid(target):
		if target.hit.is_connected(_on_car_hit):
			target.hit.disconnect(_on_car_hit)
		if target.nitro_started.is_connected(_on_nitro_started):
			target.nitro_started.disconnect(_on_nitro_started)
	if is_instance_valid(_cockpit):
		_cockpit.set_active(false)
	target = car
	_cockpit = Cockpit.of(target)
	_exclude.clear()
	if is_instance_valid(target):
		target.hit.connect(_on_car_hit)
		target.nitro_started.connect(_on_nitro_started)
		_exclude.append(target.get_rid())
		if view_mode() == Mode.HOOD:
			apply_view(view)  # the mounts follow the new car
	_ray.exclude = _exclude


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("camera_toggle"):
		toggle_mode()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(target):
		return
	_sample_vehicle_motion(delta)
	var xf: Transform3D = target.global_transform
	var dir: Vector3 = _goal_dir(xf)
	var right: Vector3 = dir.cross(Vector3.UP)
	var base: float = _car_dist(lerpf(distance_rest_m, distance_top_m, _speed_feel())) + kick_back_m
	var rear: Vector3 = xf.origin - dir * base
	var hit: Dictionary = _cast(xf.origin + Vector3.UP * wall_ray_height_m, rear + Vector3.UP * height_m)
	_ahead_m = INF
	if view == "bumper":
		var nose: Vector3 = xf * hood_offset
		var ahead: Dictionary = _cast(nose + xf.basis.z * 0.8, nose - xf.basis.z * bumper_clear_m.y, VEHICLE_MASK)
		if not ahead.is_empty():
			_ahead_m = (nose - (ahead["position"] as Vector3)).dot(xf.basis.z)
	_wall_limit = INF
	if not hit.is_empty():
		var hp: Vector3 = hit["position"]
		_wall_limit = maxf((hp - xf.origin).dot(-dir) - wall_margin_m, 0.0)
	_ceiling_height_m = INF
	var roof: Dictionary = _cast(rear + Vector3.UP * wall_ray_height_m, rear + Vector3.UP * (height_m + ceiling_probe_m))
	if not roof.is_empty():
		var roof_y: float = (roof["position"] as Vector3).y
		_ceiling_height_m = maxf(roof_y - xf.origin.y - wall_margin_m, MIN_CAMERA_HEIGHT_M)
	_side_limit_right_m = _side_limit(xf.origin, right)
	_side_limit_left_m = _side_limit(xf.origin, -right)
	# Probe the actual smoothed chase vector as well as the independent axes above.
	# A diagonal obstacle can miss all three axis probes.
	var chase_dir: Vector3 = _dir if _initialised else dir
	var chase_off: Vector3 = _off if _initialised else _goal_offset()
	var anchor: Vector3 = xf.origin + Vector3.UP * wall_ray_height_m
	var destination: Vector3 = _unoccluded_chase_pos(xf, chase_dir, chase_off)
	var chase_hit: Dictionary = _cast(anchor, destination)
	var fraction: float = 1.0
	var ray_length: float = anchor.distance_to(destination)
	if not chase_hit.is_empty() and ray_length > MIN_DIV:
		fraction = clampf((anchor.distance_to(chase_hit["position"]) - wall_margin_m) / ray_length, 0.0, 1.0)
	if fraction < _chase_fraction:
		_chase_fraction = fraction
	else:
		_chase_fraction = lerpf(_chase_fraction, fraction, 1.0 - exp(-delta / maxf(offset_smooth_s, MIN_DIV)))
	_orbit_limit = INF
	if mode == Mode.ORBIT:
		var ohit: Dictionary = _cast(xf.origin + Vector3.UP * wall_ray_height_m, _orbit_point(xf, orbit_radius_m))
		if not ohit.is_empty():
			var op: Vector3 = ohit["position"]
			_orbit_limit = maxf(Vector2(op.x - xf.origin.x, op.z - xf.origin.z).length() - wall_margin_m, 0.0)


func _process(delta: float) -> void:
	if _view_label_t > 0.0:
		_view_label_t -= delta
		_view_label.visible = _view_label_t > 0.0
	if not is_instance_valid(target):
		return
	var xf: Transform3D = target.get_global_transform_interpolated()
	trauma = maxf(0.0, trauma - trauma_decay * delta)
	_shake_clock += delta
	_kick_clock += delta
	_launch_clock += delta
	_orbit_angle += orbit_rate_rad_s * _orbit_dir * delta
	_update_lens(delta)
	_update_feel(delta)
	if is_instance_valid(_cockpit):
		_cockpit.set_active(in_driver_seat())
	var lift: float = 1.0 - smoothstep(bumper_clear_m.x, bumper_clear_m.y, _ahead_m)
	_bumper_lift = maxf(lift, lerpf(_bumper_lift, lift, 1.0 - exp(-4.0 * delta)))  # up at once, down slowly
	if _intro_t >= 0.0:
		_process_intro(xf, delta)
		return
	var pos: Vector3
	match mode:
		Mode.HOOD:
			pos = _mount_pos(xf)
		Mode.ORBIT:
			pos = _orbit_pos(xf)
		_:
			_step_chase(xf, delta)
			pos = _chase_pos(xf, _dir, _off) + Vector3.UP * _vertical_lag(xf.origin.y, delta)
	global_position = pos
	look_at(_look_point(xf), Vector3.UP)
	_apply_roll()
	var tremor: float = road_rumble_pitch_rad()
	if tremor != 0.0:
		rotate_object_local(Vector3.RIGHT, tremor)
	var b: Basis = global_transform.basis
	global_position = pos + _shake_offset(b) + _speed_shake_offset(b) + _rumble_offset(b)
	if mode == Mode.CHASE:
		_keep_car_low()
		_keep_tail_in_frame()


## Where the camera should be right now, without smoothing or shake.
func compute_ideal_position() -> Vector3:
	if not is_instance_valid(target):
		return global_position
	var xf: Transform3D = target.get_global_transform_interpolated()
	match mode:
		Mode.HOOD:
			return _mount_pos(xf)
		Mode.ORBIT:
			return _orbit_pos(xf)
	return _chase_pos(xf, _goal_dir(xf), _goal_offset())


## Teleports to the ideal pose and drops all smoothing state.
func snap() -> void:
	if not is_instance_valid(target):
		return
	_measure_car()
	var xf: Transform3D = target.get_global_transform_interpolated()
	_dir = _goal_dir(xf)
	_off = _goal_offset()
	_dir_vel = Vector3.ZERO
	_prev_fwd_speed = target.forward_speed  # no fake acceleration or landing after a teleport or respawn
	_prev_comp = target.wheel_compression.duplicate()
	_prev_gear = target.gear
	_sink = _speed_feel()
	shift_kick = 0.0
	accel_n = 0.0
	bump_n = 0.0
	landing_dip = 0.0
	_air_s = 0.0
	_y_s = xf.origin.y
	_scraping = false
	_off_vel = Vector3.ZERO
	lead_side = 0.0  # a teleport or respawn drops the corner lead and any hit kick too
	hit_kick = 0.0
	_hit_push = 0.0
	_initialised = true
	nitro_kick = 1.0 if target.nitro_active else 0.0
	_fov_now = orbit_fov_deg if mode == Mode.ORBIT else compute_base_fov()
	fov = _lens(_fov_now, _nitro_fov())
	global_position = compute_ideal_position()
	look_at(_look_point(xf), Vector3.UP)
	if mode == Mode.CHASE:
		_keep_car_low()
		_keep_tail_in_frame()


## CHASE means "the player's view": with a mounted view chosen it gives HOOD, so race_scene's set_mode(CHASE) at GO
## keeps the saved view. ORBIT and HOOD are taken as given.
func set_mode(new_mode: Mode) -> void:
	mode = view_mode() if new_mode == Mode.CHASE else new_mode
	snap()


## In-race camera button: the next view (near chase, far chase, driver's seat, bonnet, bumper). ORBIT is entered only through set_mode().
func toggle_mode() -> void:
	if _intro_t >= 0.0:
		return  ## the grid flyby owns the camera until GO
	cycle_view()


## Results-screen camera: a slow orbit around the car (ORBIT). Call when the race finishes.
func start_finish_orbit() -> void:
	set_mode(Mode.ORBIT)
	if not is_instance_valid(target):
		return
	# _orbit_angle ran from scene load, so the camera parked at a random angle (bollard and parapet instead of the car):
	# start in front of the car, 40 deg to the side with more open road. Ring is (cos, sin) in x,z, so +angle from
	# the forward bearing is the car's right.
	var f: Vector3 = -target.global_basis.z
	var side: float = 1.0 if _side_limit_right_m >= _side_limit_left_m else -1.0
	_orbit_angle = atan2(f.z, f.x) + side * deg_to_rad(40.0)
	_orbit_dir = side  # swings front 3/4 -> side -> rear on the open side, about 27 s before it reaches the wall side


## Grid intro: moves from from_pos (looking at from_look) to the live chase pose over duration_s, then hands
## over to CHASE. Both ends use the same smoothed chase state as CHASE mode, so the hand-over does not pop.
func start_grid_intro(from_pos: Vector3, from_look: Vector3, duration_s: float) -> void:
	if view == "driver":  # the flyby was a low shot beside the door that then cut into the cabin at GO: the driver sits in his seat from the start
		mode = view_mode()
		snap()
		return
	_intro_from_pos = from_pos
	_intro_from_look = from_look
	_intro_s = maxf(duration_s, MIN_DIV)
	mode = view_mode()
	snap()  ## resets the smoothed direction and offset, so the chase state the intro hands over to is current
	_intro_t = 0.0


func intro_active() -> bool:
	return _intro_t >= 0.0


## 0..1 through the grid intro, 1 when none runs.
func intro_progress() -> float:
	return clampf(_intro_t / _intro_s, 0.0, 1.0) if _intro_t >= 0.0 else 1.0


func _process_intro(xf: Transform3D, delta: float) -> void:
	_intro_t = minf(_intro_t + delta, _intro_s)
	_step_chase(xf, delta)
	var w: float = smoothstep(0.0, 1.0, _intro_t / _intro_s)
	var live: Vector3 = _mount_pos(xf) if mode == Mode.HOOD else _chase_pos(xf, _dir, _off) + Vector3.UP * _vertical_lag(xf.origin.y, delta)
	# Flyby: the path bows out to the car's right and back, zero at both ends, so the hand-over to the live pose does not pop.
	var side: Vector3 = xf.basis.x
	side.y = 0.0
	# It bows to the side the shot starts on, so it never swings through the grid row the start avoided.
	var out: float = -1.0 if (_intro_from_pos - xf.origin).dot(side) < 0.0 else 1.0
	var arc: Vector3 = side.normalized() * (out * sin(PI * w) * intro_arc_m * _motion_gain()) if side.length_squared() > MIN_DIR_LEN_SQ else Vector3.ZERO
	global_position = _intro_from_pos.lerp(live, w) + arc
	look_at(_intro_from_look.lerp(_look_point(xf), w), Vector3.UP)
	_apply_roll()
	fov = lerpf(_screen_fov(intro_fov_deg), _lens(_fov_now, 0.0), w)
	if _intro_t >= _intro_s:
		_intro_t = -1.0


func add_trauma(amount: float) -> void:
	trauma = clampf(trauma + amount, 0.0, 1.0)


## FOV for the current speed, before the nitro kick: fov_rest up to SPEED_FEEL_FROM_KMH, exactly fov_top at full speed.
func compute_base_fov() -> float:
	return lerpf(fov_rest, fov_rest + (fov_top - fov_rest) * _speed_fov_gain(), pow(_speed_feel(), fov_curve))


## Degrees the burning nitro adds to the lens now.
func _nitro_fov() -> float:
	return 0.0 if mode == Mode.ORBIT else nitro_fov_kick * nitro_kick * _kick_gain()


## Vertical FOV cap: horizontal FOV may grow at most max_hfov_gain_deg past the rest lens.
func fov_cap_deg() -> float:
	return _wide_fov(_fov_cap_ref_deg())


## The cap in lens terms (vertical FOV at 16:9, or at the narrower screen's own aspect).
func _fov_cap_ref_deg() -> float:
	var asp: float = minf(_view_aspect(), REF_ASPECT)
	var rest_h: float = 2.0 * atan(tan(deg_to_rad(fov_rest) * 0.5) * asp)
	var cap_h: float = minf(rest_h + deg_to_rad(max_hfov_gain_deg), deg_to_rad(MAX_HFOV_DEG))
	return rad_to_deg(2.0 * atan(tan(cap_h * 0.5) / asp))


func _view_aspect() -> float:
	var sz: Vector2 = get_viewport().get_visible_rect().size
	return sz.x / maxf(sz.y, 1.0)


## Vertical FOV for a lens given at 16:9: on a wider screen (a phone) it is narrowed so the horizontal view stays the same,
## and the car keeps its share of the frame width. Narrower screens keep the vertical FOV.
func _wide_fov(lens_deg: float) -> float:
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(lens_deg) * 0.5) * _wide_k()))


## 1 at 16:9 and narrower, down toward 16:9 over the aspect on a wider screen (wide_narrow of the way): how much shorter the vertical view gets.
func _wide_k() -> float:
	return lerpf(1.0, minf(REF_ASPECT / maxf(_view_aspect(), MIN_DIV), 1.0), wide_narrow)


## The lens on screen: the driver's seat has its own, near a real eye's, instead of the wide chase lens.
func _lens(lens_deg: float, kick_deg: float) -> float:
	if mode == Mode.HOOD and view == "driver":
		return minf(lerpf(driver_fov_rest, driver_fov_top, _sink) + kick_deg, driver_fov_max)
	return _screen_fov(lens_deg + kick_deg)


func _screen_fov(lens_deg: float) -> float:
	return _wide_fov(minf(lens_deg, _fov_cap_ref_deg()))


func _on_car_hit(impulse: float, _world_pos: Vector3) -> void:
	var k: float = impulse / maxf(hit_impulse_full, MIN_DIV)
	hit_kick = maxf(hit_kick, minf(k, 1.0))
	if k >= HAPTIC_HIT_MIN:
		Settings.buzz(int(lerpf(20.0, 60.0, clampf(k, 0.0, 1.0))), 0.5, true)  # impact: skips the 250 ms gap (gap row 10)


## GO: a short push (the camera drops back and the lens opens a few degrees, both eased out over about two seconds) so the launch has a moment.
## Scaled by the reduced-motion level like the nitro kick.
func launch() -> void:
	_launch_clock = 0.0
	add_trauma(launch_trauma * _motion_gain())


## 0..1 envelope of the launch push: a fast rise and a slow fall (difference of two exponentials, peak scaled to 1).
func launch_envelope() -> float:
	if _launch_clock >= LAUNCH_FALL_S * 8.0:
		return 0.0
	var peak_t: float = log(LAUNCH_FALL_S / LAUNCH_RISE_S) * LAUNCH_FALL_S * LAUNCH_RISE_S / (LAUNCH_FALL_S - LAUNCH_RISE_S)
	var peak: float = exp(-peak_t / LAUNCH_FALL_S) - exp(-peak_t / LAUNCH_RISE_S)
	return (exp(-_launch_clock / LAUNCH_FALL_S) - exp(-_launch_clock / LAUNCH_RISE_S)) / peak


func _on_nitro_started() -> void:
	add_trauma(nitro_trauma)
	_kick_clock = 0.0
	Settings.buzz(120, 0.7, true)  # skips the gap: a gear tick just before swallowed it (30 ms at 0.5 until 2026-12-14); CarAudio carries the rumble


## One physics-state ray from from to to; the result dictionary is empty on no hit.
func _cast(from: Vector3, to: Vector3, mask: int = wall_mask) -> Dictionary:
	_ray.from = from
	_ray.to = to
	_ray.collision_mask = mask
	return get_world_3d().direct_space_state.intersect_ray(_ray)


## How far the camera may swing along side (a unit vector) before a wall, in metres from the car.
func _side_limit(origin: Vector3, side: Vector3) -> float:
	var hit: Dictionary = _cast(origin + Vector3.UP * wall_ray_height_m, origin + Vector3.UP * height_m + side * side_probe_m)
	if hit.is_empty():
		return INF
	var hp: Vector3 = hit["position"]
	return maxf((hp - origin).dot(side) - wall_margin_m, 0.0)


## Smoothed look shift, roll and nitro push-back, all frame-rate independent.
func _update_feel(delta: float) -> void:
	var kick_t: float = clampf(_kick_clock / maxf(nitro_kick_back_s, MIN_DIV), 0.0, 1.0)
	var ignition_m: float = nitro_kick_back_m * (1.0 - smoothstep(0.0, 1.0, kick_t))
	hit_kick *= exp(-delta / maxf(hit_kick_s, MIN_DIV))
	_hit_push = lerpf(_hit_push, hit_kick, 1.0 - exp(-delta / HIT_PUSH_RISE_S))  # one smooth move back and out, never closer, no overshoot
	shift_kick *= exp(-delta / SHIFT_KICK_S)
	_sink = lerpf(_sink, _speed_feel(), 1.0 - exp(-delta * fov_rate))
	kick_back_m = (maxf(ignition_m, nitro_hold_back_m * nitro_kick * (0.0 if _steady() else 1.0)) + launch_kick_back_m * launch_envelope()) * _motion_gain() + hit_kick_m * _hit_push * _new_motion_gain()
	var yaw_norm: float = clampf(target.angular_velocity.y / maxf(yaw_full_rad_s, MIN_DIV), -1.0, 1.0)
	# Positive yaw turns left, so the inside of the corner is -right.
	look_side = lerpf(look_side, -yaw_norm, 1.0 - exp(-delta / maxf(look_smooth_s, MIN_DIV)))
	# Steering (positive = right) is read with the yaw rate, so the lead starts before the car has turned.
	var steer_n: float = clampf(target.steer_angle_rad / maxf(steer_full_rad, MIN_DIV), -1.0, 1.0)
	lead_side = lerpf(lead_side, clampf(-yaw_norm + 0.5 * steer_n, -1.0, 1.0), 1.0 - exp(-delta / maxf(lead_smooth_s, MIN_DIV)))
	
	# G-force lean: centripetal acceleration (yaw rate x forward speed) adds sustained roll beyond yaw roll.
	var lat_accel: float = 0.0
	if is_instance_valid(target):
		## ~1.0 at 12 m/s^2; positive yaw turns left and leans the camera left (negative roll), like yaw_roll
		lat_accel = -clampf(target.angular_velocity.y * target.forward_speed / 12.0, -1.0, 1.0)
	
	var roll_goal: float = 0.0
	if mode == Mode.CHASE:
		var yaw_roll: float = -yaw_norm * deg_to_rad(max_roll_deg)
		var g_roll: float = lat_accel * deg_to_rad(0.6)  ## extra 0.6 deg from sustained G (1.5 before 2026-12-15)
		# Clamp combined roll to max_roll_deg
		var combined: float = yaw_roll + g_roll
		var max_rad: float = deg_to_rad(max_roll_deg)
		roll_goal = clampf(combined, -max_rad, max_rad)
	roll_rad = lerpf(roll_rad, roll_goal, 1.0 - exp(-delta / maxf(roll_smooth_s, MIN_DIV)))
	
	# Weight transfer: braking dives the view (Basis(x, +a) looks up, so dive is negative). No squat tilt on
	# throttle: looking up pushes the car past the 12 deg framing limit (test_chase_camera_behind_car_after_five_seconds).
	var pitch_goal: float = minf(accel_n, 0.0) * deg_to_rad(1.8)
	pitch_rad = lerpf(pitch_rad, pitch_goal, 1.0 - exp(-delta / 0.15))  ## fast pitch response


## Velocity and suspension samples change on physics ticks. Sampling them on
## render frames alternates repeated values and spikes, especially above 60 Hz.
func _sample_vehicle_motion(delta: float) -> void:
	var dt: float = maxf(delta, MIN_DIV)
	var accel: float = (target.forward_speed - _prev_fwd_speed) / dt
	_prev_fwd_speed = target.forward_speed
	var accel_goal: float = clampf(accel / ACCEL_FULL_MS2, -1.0, 1.0)
	var response_s: float = BRAKE_ATTACK_S if accel_goal < 0.0 and accel_goal < accel_n else ACCEL_SMOOTH_S
	accel_n = lerpf(accel_n, accel_goal, 1.0 - exp(-delta / response_s))
	if target.gear > _prev_gear and target.speed_kmh > SHIFT_KICK_MIN_KMH:
		shift_kick = 1.0
	_prev_gear = target.gear
	var rough: float = 0.0
	for i: int in 4:
		rough += absf(target.wheel_compression[i] - _prev_comp[i])
		_prev_comp[i] = target.wheel_compression[i]
	var kmh_gate: float = clampf(target.speed_kmh / 60.0 - 0.5, 0.0, 1.0)
	bump_n = lerpf(bump_n, clampf(rough / dt / BUMP_FULL, 0.0, 1.0) * kmh_gate, 1.0 - exp(-delta / 0.08))
	if target.is_grounded:
		if _air_s > LANDING_MIN_AIR_S:
			var k: float = clampf(_air_s / 0.6, 0.2, 1.0)
			landing_dip = maxf(landing_dip, k)
		_air_s = 0.0
	else:
		_air_s += delta
	landing_dip = maxf(0.0, landing_dip - delta / LANDING_DIP_S)
	# Wall scrape: a haptic tap when the guard contact starts. No shake, no rumble, no lens change (DIRECTIVE #055 D).
	var scraping: bool = target.wall_contact_s() > 0.0 and target.speed_kmh > 30.0
	if scraping and not _scraping:
		Settings.buzz(15, 0.3)  # gap row 10: a tap under the thumb when the wall contact starts (15 ms, amp 0.3)
	_scraping = scraping


func _apply_roll() -> void:
	if absf(roll_rad) < MIN_DIV * MIN_DIV and absf(pitch_rad) < MIN_DIV * MIN_DIV:
		return
	var t: Transform3D = global_transform
	# Apply pitch first (around X axis), then roll (around Z axis)
	if absf(pitch_rad) >= MIN_DIV * MIN_DIV:
		t.basis = Basis(t.basis.x, pitch_rad) * t.basis
	if absf(roll_rad) >= MIN_DIV * MIN_DIV:
		t.basis = Basis(-t.basis.z, roll_rad) * t.basis
	global_transform = t


## Offset that makes the camera follow the car's height vertical_lag_s late, clamped to vertical_lag_max_m.
func _vertical_lag(y: float, delta: float) -> float:
	if is_nan(_y_s) or vertical_lag_s <= 0.0:
		_y_s = y
		return 0.0
	_y_s = lerpf(_y_s, y, 1.0 - exp(-delta / vertical_lag_s))
	_y_s = clampf(_y_s, y - vertical_lag_max_m, y + vertical_lag_max_m)
	return (_y_s - y) * _motion_gain()


## Critically damped spring on the offsets (Unity SmoothDamp form with the exact exponential).
func _step_chase(xf: Transform3D, delta: float) -> void:
	var goal_dir: Vector3 = _goal_dir(xf)
	var goal_off: Vector3 = _goal_offset()
	if not _initialised:
		snap()
		return
	var wd: float = 2.0 / maxf(dir_smooth_s, MIN_DIV)
	var ed: float = exp(-wd * delta)
	var d0: Vector3 = _dir - goal_dir
	var t0: Vector3 = (_dir_vel + d0 * wd) * delta
	_dir_vel = (_dir_vel - t0 * wd) * ed
	var nd: Vector3 = goal_dir + (d0 + t0) * ed
	var w: float = 2.0 / maxf(offset_smooth_s, MIN_DIV)
	var e: float = exp(-w * delta)
	nd.y = 0.0
	_dir = nd.normalized() if nd.length_squared() > MIN_DIR_LEN_SQ else goal_dir
	var d1: Vector3 = _off - goal_off
	var t1: Vector3 = (_off_vel + d1 * w) * delta
	_off_vel = (_off_vel - t1 * w) * e
	_off = goal_off + (d1 + t1) * e


## Travel direction: the car's facing, blended toward its velocity with speed. Flat (no pitch).
func _goal_dir(xf: Transform3D) -> Vector3:
	var facing: Vector3 = -xf.basis.z
	facing.y = 0.0
	facing = facing.normalized()
	var v: Vector3 = target.linear_velocity
	v.y = 0.0
	var speed: float = v.length()
	if speed < MIN_BLEND_SPEED_MS:
		return facing
	var slip_n: float = clampf(absf(target.drift_angle_deg) / maxf(drift_swing_norm_deg, MIN_DIV), 0.0, 1.0)
	var w: float = (velocity_blend + drift_follow_blend * slip_n * _new_motion_gain()) * clampf(speed / maxf(velocity_full_ms, MIN_DIV), 0.0, 1.0)
	var mixed: Vector3 = facing.lerp(v / speed, w)
	if mixed.length_squared() < MIN_DIR_LEN_SQ:
		return facing
	return mixed.normalized()


func _goal_offset() -> Vector3:
	var lag: float = accel_lag_m * accel_n * (brake_lag_share if accel_n < 0.0 else 1.0)
	var dist: float = _car_dist(lerpf(distance_rest_m, distance_top_m, _speed_feel())) + kick_back_m + lag * _motion_gain() + shift_kick_m * shift_kick * _new_motion_gain()
	# The preferred minimum is subordinate to a real obstacle: otherwise a wall
	# closer than min_distance_m leaves the camera on the wrong side of it.
	dist = minf(maxf(dist, min_distance_m), _wall_limit)
	var slip: float = target.drift_angle_deg
	var swing: float = -clampf(slip / maxf(drift_swing_norm_deg, MIN_DIV), -1.0, 1.0) * drift_swing_m
	swing -= look_side * corner_swing_m * _motion_gain()  # outside of the corner
	swing = minf(swing, _side_limit_right_m)
	swing = maxf(swing, -_side_limit_left_m)
	return Vector3(dist, swing, 0.0)


## Camera height at this speed: speed_drop_m lower at full speed (less on the gentle styles), never above the ceiling limit.
func _chase_height() -> float:
	return minf(height_m - speed_drop_m * _sink * _speed_fov_gain() - landing_dip_m * landing_dip, _ceiling_height_m)


func _chase_pos(xf: Transform3D, dir: Vector3, off: Vector3) -> Vector3:
	var anchor: Vector3 = xf.origin + Vector3.UP * wall_ray_height_m
	return anchor.lerp(_unoccluded_chase_pos(xf, dir, off), _chase_fraction)


func _unoccluded_chase_pos(xf: Transform3D, dir: Vector3, off: Vector3) -> Vector3:
	var right: Vector3 = dir.cross(Vector3.UP)
	# Pull in immediately when an obstacle appears; the spring still eases out
	# after it clears. Smoothing the pull-in itself lets the lens cross walls.
	var safe_distance: float = minf(off.x, _wall_limit)
	var safe_swing: float = clampf(off.y, -_side_limit_left_m, _side_limit_right_m)
	return xf.origin - dir * safe_distance + Vector3.UP * _chase_height() + right * safe_swing


func _look_point(xf: Transform3D) -> Vector3:
	match mode:
		Mode.HOOD:
			if view == "driver":
				return xf * (hood_look_local + Vector3(30.0 * tan(deg_to_rad(driver_turn_deg) * lead_side * _new_motion_gain()), 0.0, 0.0))
			return xf * hood_look_local
		Mode.ORBIT:
			return xf.origin + Vector3.UP * orbit_look_height_m
	var right: Vector3 = _dir.cross(Vector3.UP)
	var ahead_m: float = look_ahead_m * (1.0 + look_ahead_speed_gain * _speed_feel())
	var aim_m: float = look_height_m - wide_look_drop_m * (1.0 - _wide_k())
	if horizon_rest > 0.0:
		# The pitch that puts the horizon at its share of the frame, whatever the speed, lens or distance.
		var rig: Vector3 = _chase_pos(xf, _dir, _off) - xf.origin
		aim_m = rig.y - (1.0 - 2.0 * lerpf(horizon_rest, horizon_top, _sink)) * tan(deg_to_rad(fov) * 0.5) * (ahead_m - rig.dot(_dir))
	var lead_m: float = ahead_m * tan(deg_to_rad(corner_lead_deg)) * lead_side * _new_motion_gain()
	return xf.origin + _dir * ahead_m + Vector3.UP * aim_m + right * (look_side * look_inside_m + lead_m)


## Pitches the camera down just enough that the tail point (tail_local) sits no lower than tail_max_ndc of the half
## frame below the centre. Slow, the camera is closer and the lens narrower: Galata at 106 km/h cut the plate at the
## bottom edge while Bogaz at 189 km/h framed the whole car (owner, 2026-12-07). Runs on the final pose (after the
## push-backs and shake), so at that speed and above it does nothing.
## Pitches the lens up when the car's centre has risen above car_low_min_share of the frame (the camera far back, looking
## well ahead): the car stays in the lower part of the frame. The tail guard runs after it and wins.
func _keep_car_low() -> void:
	var v: Vector3 = global_transform.affine_inverse() * (target.get_global_transform_interpolated() * CAR_CENTER_LOCAL)
	if v.z > -MIN_DIV:
		return
	var below: float = atan2(-v.y, -v.z)
	var share: float = car_low_min_share - brake_dip_share * maxf(-accel_n, 0.0) * _new_motion_gain()
	var min_below: float = atan((share * 2.0 - 1.0) * tan(deg_to_rad(fov) * 0.5))
	if below < min_below:
		rotate_object_local(Vector3.RIGHT, min_below - below)


func _keep_tail_in_frame() -> void:
	# The car is drawn at its interpolated transform (physics interpolation on, the car keeps the inherited mode), the same
	# one the rig follows. global_transform is the last physics tick: up to a tick ahead, so the pitch nudge jittered
	# whenever frames and ticks did not line up one to one (iPhone build 22 diagnosis, 2026-12-08).
	var v: Vector3 = global_transform.affine_inverse() * (target.get_global_transform_interpolated() * tail_local)
	if v.z > -MIN_DIV:
		return
	var below: float = atan2(-v.y, -v.z)
	var max_off: float = atan(tail_max_ndc * tan(deg_to_rad(fov) * 0.5))
	if below > max_off:
		rotate_object_local(Vector3.RIGHT, -(below - max_off))


func _orbit_pos(xf: Transform3D) -> Vector3:
	return _orbit_point(xf, minf(maxf(orbit_radius_m, min_distance_m), _orbit_limit))


func _orbit_point(xf: Transform3D, radius: float) -> Vector3:
	var ring: Vector3 = Vector3(cos(_orbit_angle), 0.0, sin(_orbit_angle)) * radius
	return xf.origin + ring + Vector3.UP * orbit_height_m


func _update_lens(delta: float) -> void:
	var nitro_goal: float = 1.0 if target.nitro_active else 0.0
	# Fast attack, slower release: 3 time constants (95 %) in nitro_release_s.
	var rate: float = nitro_kick_rate if nitro_goal > nitro_kick else 3.0 / maxf(nitro_release_s, MIN_DIV)
	nitro_kick = lerpf(nitro_kick, nitro_goal, 1.0 - exp(-rate * delta))
	var goal: float = orbit_fov_deg if mode == Mode.ORBIT else compute_base_fov()
	_fov_now = lerpf(_fov_now, goal, 1.0 - exp(-fov_rate * delta))
	# The nitro kick and the ignition punch are added after smoothing, so they come at once instead of being filtered away.
	impact_punch *= exp(-delta / nitro_punch_time)
	fov = _lens(_fov_now, _nitro_fov() + nitro_punch_deg * _kick_gain() * exp(-_kick_clock / nitro_punch_time) + impact_punch + launch_fov_deg * launch_envelope() * _kick_gain())


## Two sines per axis, about 16 Hz, scaled by trauma squared and the camera_shake option.
func _shake_offset(b: Basis) -> Vector3:
	var amp: float = max_shake_m * trauma * trauma * _shake_scale()
	if amp <= 0.0:
		return Vector3.ZERO
	var ph: float = _shake_clock * TAU * shake_hz
	var sx: float = sin(ph) + 0.5 * sin(ph * 1.31 + 1.7)
	var sy: float = sin(ph * 0.87 + 0.6) + 0.5 * sin(ph * 1.73 + 2.9)
	return (b.x * sx + b.y * sy) * amp


## 0..1 speed shake level: 0 up to from_kmh, 1 at top_kmh, pow(t, exponent) between. Separate from the nitro and hit trauma.
static func speed_shake_level(kmh: float, top_kmh: float, from_kmh: float = 120.0, exponent: float = 1.6) -> float:
	var t: float = clampf((kmh - from_kmh) / maxf(top_kmh - from_kmh, MIN_DIV), 0.0, 1.0)
	return pow(t, exponent)


## The speed shake level of the target now (its spec top speed, else fallback_top_speed_kmh).
func speed_shake_now() -> float:
	if not is_instance_valid(target):
		return 0.0
	var top: float = target.spec.top_speed_kmh if target.spec != null else fallback_top_speed_kmh
	return speed_shake_level(target.speed_kmh, minf(top, SHAKE_FULL_KMH), speed_shake_from_kmh, speed_shake_exp)


## Gain of every speed-driven shake term: the camera_shake option, the reduced-motion level and the Steady style.
func _speed_shake_gain() -> float:
	return _shake_scale() * _motion_gain() * (steady_shake_mul if _steady() else 1.0)


## Very small high-frequency shake from speed_shake_from_kmh up to top speed (speed_shake_now), scaled by _speed_shake_gain.
func _speed_shake_offset(b: Basis) -> Vector3:
	var amp: float = speed_shake_m * speed_shake_now() * _speed_shake_gain()
	if amp <= 0.0:
		return Vector3.ZERO
	var ph: float = _shake_clock * TAU * speed_shake_hz
	return (b.x * sin(ph) + b.y * 0.5 * sin(ph * 1.37 + 0.8)) * amp


## Low-frequency sway and the road-surface rumble with speed, plus kerb and rough-ground rumble; scaled by camera_shake and
## reduced motion (the speed terms by the Steady style too).
func _rumble_offset(b: Basis) -> Vector3:
	var k: float = speed_shake_now() * _speed_shake_gain()
	var sp: float = _shake_clock * TAU * speed_sway_hz
	var out: Vector3 = (b.x * sin(sp * 0.71 + 1.1) + b.y * sin(sp)) * (speed_sway_m * k)
	out += b.y * (road_rumble_wave(_shake_clock) * road_rumble_m * k)
	var amp: float = bump_rumble_m * bump_n * _shake_scale() * _motion_gain()
	return out + b.y * (sin(_shake_clock * TAU * 23.0) + 0.6 * sin(_shake_clock * TAU * 37.0 + 1.9)) * amp


## Road texture: three incommensurate tones (11.3, 17.9, 28.7 Hz), peak about 1, so the rumble never reads as one sine.
static func road_rumble_wave(t: float) -> float:
	return (sin(t * TAU * 11.3) + 0.6 * sin(t * TAU * 17.9 + 1.3) + 0.35 * sin(t * TAU * 28.7 + 2.6)) / 1.95


## Pitch tremor (radians) of the road rumble now; _process adds it after the roll.
func road_rumble_pitch_rad() -> float:
	if mode != Mode.CHASE:
		return 0.0
	return deg_to_rad(road_rumble_pitch_deg) * road_rumble_wave(_shake_clock + 0.37) * speed_shake_now() * _speed_shake_gain()


func _shake_scale() -> float:
	if _settings == null:
		return 1.0
	var v: Variant = _settings.get("camera_shake")
	if v == null:
		return 1.0
	return clampf(float(v), 0.0, 1.0)


## Gain of the speed shake and nitro FOV kick for a reduced_motion level: off 0, low half, high full.
static func motion_gain(level: String) -> float:
	if level == "off":
		return 0.0
	return 0.5 if level == "low" else 1.0


## Lens kicks (nitro FOV, ignition punch, launch spike): the reduced-motion gain, smaller again on the Steady style.
func _kick_gain() -> float:
	return _motion_gain() * (steady_kick_mul if _steady() else 1.0)


## Share of the speed lens and of the sinking: smaller on the Steady style and with reduced motion off.
func _speed_fov_gain() -> float:
	return steady_speed_fov_mul if _steady() or _motion_gain() == 0.0 else 1.0


## Gain of the corner lead, drift follow and hit kick: reduced motion, and the Steady style turns them off.
func _new_motion_gain() -> float:
	return 0.0 if _steady() else _motion_gain()


func _steady() -> bool:
	return _settings != null and str(_settings.get("camera_style")) == "steady"


func _motion_gain() -> float:
	if _settings == null:
		return 1.0
	var v: Variant = _settings.get("reduced_motion")
	return motion_gain(str(v)) if v != null else 1.0


## 0..1 state of the speed-driven rig (lens, height, distance, look-ahead): an S curve over real km/h, steepest near 140,
## where most of a race is driven, so 80 and 170 km/h do not look the same.
func _speed_feel() -> float:
	if not is_instance_valid(target):
		return 0.0
	var top: float = target.spec.top_speed_kmh if target.spec != null else fallback_top_speed_kmh
	return smoothstep(SPEED_FEEL_FROM_KMH, minf(SPEED_FEEL_FULL_KMH, top), target.speed_kmh)
