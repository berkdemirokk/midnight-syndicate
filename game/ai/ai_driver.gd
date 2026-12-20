class_name AIDriver
extends Node
## Racing AI for one ArcadeCar, added as a child of the car. Pure pursuit to a look-ahead point on
## the racing line shifted by the lane offset, a speed controller on the track target speed, car
## sensing and avoidance (following, side clearance, passing with abort), stuck recovery and a bounded
## rubber band. Writes car.input every physics tick. Forward is -Z. Every tunable is an export.
## Sensing uses only Track progress and lateral offsets (no physics queries), so it is deterministic.
## Ambient traffic (set_obstacles) is sensed further ahead, by time: the lane is kept clear of it, and a traffic
## car that stops a rival does not count as a queue, so the stuck recovery still runs.

enum Mode { RACE, REVERSE }

const KMH_PER_MS: float = 3.6
const MIN_LOOK_AHEAD_SQ: float = 1.0  ## m^2, guards the pure-pursuit division
const NOISE_MAIN_WEIGHT: float = 0.6  ## the second noise frequency gets the rest of the weight
const NOISE_HARMONIC: float = 2.3  ## second noise frequency as a multiple of the first
const NOISE_PHASE_STEP: float = 1.7  ## phase of the second frequency relative to the first
const NITRO_MIN_AMOUNT: float = 0.3  ## nitro charge needed before the AI asks for nitro
const COAST_BRAKE: float = 0.5  ## brake while a car that is done racing slows down
const COAST_SPEED_KMH: float = 20.0
const NOISE_BRAKE: int = 0  ## index into the noise phases
const NOISE_STEER: int = 1
const AI_PHYSICS_PRIORITY: int = -1  ## runs before ArcadeCar (priority 0) so the car reads this tick's input
const CRAWL_COOLDOWN_RATE: float = 3.0  ## the pass cooldown runs this much faster while the car crawls (below crawl_pass_ms)
const CRAWL_LEAVING_MS: float = 3.0  ## m/s: a rival ahead this much faster than a crawling car does not block a pass side
const SIDE_NONE: int = 0  ## pass side when no pass is under way (-1 = left, +1 = right)
const SIDE_BEHIND_M: float = 8.0  ## m, a car this far behind us on the target side can still come alongside
const CORNER_BRAKE_MS: float = 1.0  ## m/s below the current speed that counts as braking into a corner
const PLAN_STEP_M: float = 10.0  ## m, spacing of the brake-point samples
const OVERSPEED_FULL_BRAKE_MS: float = 4.0  ## m/s over the target speed at which the cornering brake cut is gone
const GRAVITY_MS2: float = 9.81
const PACK_NITRO_MIN_THROTTLE: float = 0.85  ## a rival whose throttle the pack effect has cut below this share keeps its nitro for later
const CORNER_DERATE_SPAN_MS: float = 25.0  ## m/s over which the derate grows to its full value
const LOOK_FAST_FROM_MS: float = 15.0  ## m/s (54 km/h): the look-ahead time starts to grow from look_ahead_time_slow
const LOOK_FAST_SPAN_MS: float = 15.0  ## m/s over which it reaches look_ahead_time
const YAW_FB_MIN_MS: float = 8.0  ## m/s, no yaw-rate feedback below this speed
const REVERSE_GUARD_MS: float = 1.0  ## m/s, below this forward speed the racing AI sends no brake (the car would reverse)
const REVERSE_MOVING_MS: float = 1.0  ## m/s, a car slower than this while reversing is blocked, not backing out
const REVERSE_GIVE_UP_M: float = 25.0  ## m, a car that backed out this far along the line and still faces across it is teleported
const SIDE_LEAD_MAX_M: float = 15.0  ## m, most that closing speed adds to the alongside window
const REVERSE_STEER_DEG: float = 40.0  ## deg of heading error at which the reverse steering is full
const SLIDE_MIN_SPEED_MS: float = 8.0  ## m/s, body slip is measured against at least this speed (a crawl against a wall has no slip angle)
const SLIP_LIMIT_MIN_MS: float = 3.0  ## m/s, no front slip limit below this
const TRAIT_SEED_SALT: int = 7919  ## personality: a driver's own rng stream, apart from the noise phases and the launch draws
const LEADER_EASE_LIMIT: float = 0.05  ## directive #055 B: the leader ease never cuts more than this share of the target speed, whatever leader_ease_max says
const LEADER_EASE_END_MIN_M: float = 200.0  ## the last stretch without ease cannot be set shorter than this
const LEADER_EASE_RAMP_MIN_S: float = 2.0  ## nor the ramp faster than this
const COVER_MIN_DL_M: float = 0.4  ## m, a car closer than this to our lane centre has no side to cover: take the inside of the bend
const DEFENCE_RELEASE_SHARE: float = 0.5  ## share of car_length: the defence is released once the attacker is this close alongside
const PASS_INSIDE_LOOK_M: float = 60.0  ## m ahead the inside-of-the-bend pass side is read
const TRADE_MIN_CURV: float = 0.002  ## 1/m (radius 500 m): below this the road is straight and the corner-type trade does not touch the top speed

const YAW_GAIN_TAU: float = 1.5  ## s, smoothing of the learned yaw gain
const YAW_GAIN_MIN_MS: float = 12.0  ## m/s, no learning below this speed
const YAW_GAIN_MIN_RATE: float = 0.05  ## rad/s, the bicycle-model yaw rate must be this large to learn from
const CHASE_SLOW_MS: float = 14.0  ## corner speed (50 km/h) that gets a fifth of chase_far_gain
const CHASE_SPAN_MS: float = 20.0  ## above it, the speed over which the share grows to all
const CHASE_NITRO_PER_S: float = 0.15  ## extra nitro refill at full chase: the player ahead burns his own
const CHASE_NITRO_CURVATURE: float = 0.01  ## 1/m, nitro_max_curvature at full chase
const CORNER_SAMPLE_M: float = 10.0  ## m, spacing of the curvature samples ahead
const MISTAKE_MIN_MS: float = 25.0  ## m/s (90 km/h): a visible mistake needs speed
const MISTAKE_STRAIGHT_LOOK_M: float = 90.0  ## m of road that must stay straight for a lift mistake
const MISTAKE_STRAIGHT_CURV: float = 0.004  ## 1/m
const MISTAKE_RAMP_SHARE: float = 0.35  ## share of a mistake spent easing in and again out

class NearCar extends RefCounted:
	var car: Node3D = null  ## an ArcadeCar, or a TrafficCar when obstacle is set
	var obstacle: bool = false  ## ambient traffic: never recovers by itself, drives its own lane, may come toward us
	var along: float = 0.0  ## m along the line from us, positive = ahead
	var dl: float = 0.0  ## m, its lateral offset minus ours, positive = right
	var lat: float = 0.0  ## m, its lateral offset from the line
	var speed: float = 0.0  ## m/s forward
	var ttc: float = INF  ## s to contact when it is ahead and closing, else INF

@export_range(0.8, 1.0) var skill: float = 0.9  ## fraction of the track target speed this driver aims for
@export var lane_offset: float = 0.0  ## m right of the racing line, positive = right
@export var enabled: bool = true
@export var look_ahead_min: float = 8.0  ## m
@export var look_ahead_time: float = 0.7  ## s, look-ahead grows with speed. Was 0.45: the pursuit loop at 0.45 s rang at 100-200 km/h (a lane oscillation of +-5 m on a straight for low-grip RWD cars, then a spin); 0.7 cut the resets in a muscle-car test set from 19 to 6, 0.9 was worse
@export var look_ahead_time_slow: float = 0.45  ## s, look-ahead time below LOOK_FAST_FROM_MS (the original value)
@export var look_ahead_max: float = 60.0  ## m
@export var look_radius_share: float = 0.35  ## 0 = off. The look-ahead is at most this share of the bend radius ahead (curvature in the first half of the look-ahead)
@export var target_look_ahead_time: float = 0.6  ## s, the target speed is read this far ahead
@export var target_look_ahead_max: float = 40.0  ## m
@export var throttle_gain: float = 0.5  ## throttle per m/s of speed error
@export var brake_gain: float = 0.2  ## brake per m/s of speed error
@export var nitro_min_gap_ms: float = 5.0  ## m/s (18 km/h): nitro only when this far below the target speed
@export var nitro_max_curvature: float = 0.004  ## 1/m, straights only (radius above 250 m)
@export var nitro_min_start_kmh: float = 0.0  ## 0 = off. Pack-race stuck counts react chaotically to this value (tested 100/140 on 2026-11-24), so rivals keep 0; nitro starts only above this speed: it also raises the speed cap, so it pays most near the top end
@export var nitro_look_m: float = 90.0  ## m, nitro needs the road to stay straight this far ahead (keeps the charge for straights)
@export var shift_stop_curvature: float = 0.008  ## 1/m (radius 125 m): a lane pass starts and continues only while the road in the overtake zone ahead (overtake_range + side_long_range) is gentler than this
@export var crawl_pass_ms: float = 8.0  ## m/s: below this speed a pass may start in a bend (a car crawling behind slow traffic in a hairpin waited there until the traffic left); a pass that is under way holds to 1.5x this
@export var kerb_margin: float = 1.5  ## m: a pass whose target offset is this close to a kerb is refused
@export var overtake_range: float = 20.0  ## m, a slower car this close ahead in our lane is passed
@export var pass_lead_s: float = 2.5  ## s of closing time: a pass starts this early on a car we are catching, when that is further than overtake_range (needs sense_range to match)
@export var overtake_shift: float = 2.5  ## m lane shift to pass
@export var shift_rate: float = 1.5  ## m/s that the lane shift moves
@export var car_width: float = 1.9  ## m, body width: two cars overlap laterally within this plus lane_margin
@export var car_length: float = 4.6  ## m, bumper to bumper gap = centre gap minus this
@export var sense_range: float = 45.0  ## m along the line: cars this close are sensed (sensing list)
@export var lane_margin: float = 0.6  ## m, lateral overlap margin for a car ahead in our lane
@export var side_clearance_per_ms: float = 0.015  ## m of extra body gap per m/s of own speed: a car wanders ~0.5 m laterally at 200 km/h and side-by-side contacts started pile-ups
@export var side_clearance: float = 0.8  ## m, lateral clearance kept from a car alongside (body gap)
@export var side_long_range: float = 7.0  ## m, a car this close along the track counts as alongside (overlaps longitudinally)
@export var follow_decel: float = 4.0  ## m/s^2, braking that stops short of a car ahead in our lane: the brake needed for the closing speed over the bumper gap, at this deceleration = full brake
@export var ttc_brake: float = 1.5  ## s, a car ahead in our lane closer than this in time is matched in speed unless a side is free
@export var pass_timeout_s: float = 8.0  ## s, a pass that is not finished by then is aborted
@export var pass_cooldown_s: float = 3.0  ## s, after an aborted pass no new pass starts
@export var grid_hold_m: float = 150.0  ## m, cars that start behind the line keep their grid lane for this far
@export var corner_hold_curvature: float = 0.006  ## 1/m (radius 167 m): braking toward a bend this tight freezes lane changes
@export var corner_hold_m: float = 50.0  ## m, how far ahead the corner check looks
@export var edge_margin: float = 1.0  ## m, lane offsets stay this far inside the kerb line
@export var rubber_band_max: float = 0.08  ## largest change of target speed from the rubber band
@export var rubber_band_gap: float = 75.0  ## m, the gap where the rubber band starts and grows to full (150 until 2026-12-08: at the feel-pass speeds
## fields spread to 350-830 m and the band only reached full at 300 m; 75 m is about 1.5 s at race pace)
@export var chase_speed: float = 1.02  ## share of the planned speed a rival behind the leading player may reach while it catches up
@export var chase_far_gain: float = 0.0  ## added to chase_speed for a rival far behind the leading player: nothing at chase_far_from_m, all of it chase_far_span_m further back. It also takes off the corner derate and the front slip limit, as a player with nitro corners well above the profile (2026-12-15: the field was 500 m behind after 40 s)
@export var chase_far_from_m: float = 15.0
@export var chase_far_span_m: float = 60.0
@export var attack_s: float = 0.0  ## s. 0 = off. The rival right behind the leading player goes for the place this long: chase pace up to and past the bumper, and nitro
@export var attack_every_s: float = 10.0  ## s between two attacks
@export var attack_range_m: float = 30.0  ## m behind the player an attack starts from
@export var chase_free_m: float = 6.0  ## m behind the player where that help ends: it sits on the bumper, the pass itself needs a mistake or its own skill
@export var lead_ease_max: float = 0.0  ## largest cut of target speed for a rival far ahead of the player, from lead_ease_gap (0 = the plain band below). Bosses use it: a duel stays a duel
@export var lead_ease_gap: float = 25.0  ## m ahead of the player where that cut starts; full at twice this
@export var leader_ease_max: float = 0.0  ## 0 = off. Directive #055 B: a normal (non-boss) leader slows by at most this share of its own target speed, and only inside the bounds below. When on, it replaces the rubber band's slow-down of a rival that is ahead of the player and the pack effect's cut
@export var leader_ease_from_m: float = 60.0  ## m ahead of the player: the ease starts when the gap is above this
@export var leader_ease_release_m: float = 25.0  ## m ahead of the player: the ease is released when the gap falls under this (in between it keeps its state)
@export var leader_ease_ramp_s: float = 2.0  ## s the ease takes to go from nothing to its maximum, and back
@export var leader_ease_end_m: float = 200.0  ## m: no ease in the last stretch of the race (the rival's race distance left)
@export var hunt_gain: float = 0.0  ## 0 = off. Directive #055 B: a rival behind a player who is NOT leading takes this share of the chase pace (chase_speed, never above hunt_cap of the planned speed) while within hunt_range_m of the player, and the rival right behind the player gets the attack pulse too
@export var hunt_cap: float = 0.98  ## share of the planned speed a hunting rival never exceeds (skill x band x pack)
@export var hunt_from_s: float = 12.0  ## s after GO: no hunt while the grid cluster is still sorting itself out (a hunt from the line put cars into each other at 10-12 s)
@export var hunt_range_m: float = 40.0  ## m behind the player where the hunt starts (full from hunt_range_m - 10)
@export var pack_lead_slow: float = 0.03  ## 0 = off. Early race only: largest cut of target speed for a rival that is ahead of the reference car (the player) by more than pack_free_m. Small on purpose: the field stays honest (grid slot, launch variance, skills), this only trims a runaway leader
@export var pack_lead_throttle: float = 0.0  ## largest cut of throttle for the same rival (0 = off: a launch is no longer held back)
@export var pack_chase_boost: float = 0.02  ## largest gain of target speed for a rival that is behind the reference car by more than pack_free_m (it comes back at the player, so overtakes go both ways)
@export var pack_free_m: float = 20.0  ## m of race distance to the reference car that cost or gain nothing
@export var pack_span_m: float = 40.0  ## m beyond pack_free_m over which the pack effect grows to full
@export var pack_full_s: float = 6.0  ## s after GO the pack effect is at full strength
@export var pack_end_s: float = 14.0  ## s after GO it has faded to nothing (the rubber band beyond 75 m is the only catch-up left)
@export var brake_noise: float = 0.04  ## fraction of target speed: moves braking points earlier or later
@export var steer_noise: float = 0.0  ## steering input units, smooth noise so drivers differ. Was 0.03: its second frequency (1.6 rad/s) sits on the pursuit loop's natural frequency (1.4 rad/s at 28 m/s), so it excited a +-1.5 m lane weave; drivers still differ by skill and brake_noise
@export var noise_rate: float = 0.7  ## 1/s
@export var launch_react_max_s: float = 0.3  ## s, the longest reaction to GO: each driver waits a share of it (from noise_seed) before the throttle opens. 0 = off
@export var launch_grip_var: float = 0.12  ## largest throttle share a driver loses to wheelspin for launch_grip_s after the reaction (from noise_seed). 0 = off
@export var launch_grip_s: float = 2.0  ## s after the reaction in which the launch throttle cap applies
@export var noise_seed: int = 1  ## set per driver (RaceManager uses the grid slot) so the noise phases differ
@export var stuck_progress_m: float = 2.0  ## m of forward progress along the line that counts as moving
@export var stuck_time: float = 2.0  ## s without stuck_progress_m of forward progress while racing before recovery starts
@export var crawl_m: float = 6.0  ## moving less than this (straight-line, metres) in crawl_time counts as stuck even when progress jitters (a car bouncing on a barrier)
@export var crawl_time: float = 3.0
@export var reverse_time: float = 1.5  ## s of reversing before checking whether the car is free
@export var reverse_max_s: float = 3.5  ## s, a car that is still backing out (moving, steering the nose round) keeps reversing this long before the teleport; = reverse_time to teleport at the first check
@export var reset_yaw_deg: float = 40.0  ## heading error still above this after a reverse: teleport back onto the line
@export var follow_range: float = 18.0  ## m, a slower car this close ahead in our lane caps our speed
@export var follow_gap: float = 6.0  ## m, the gap at which we match the speed of the car ahead
@export var follow_time_s: float = 0.3  ## s of own speed added to follow_gap and follow_range for a rival ahead (not for traffic)
@export var follow_gain: float = 0.6  ## m/s allowed per m of gap beyond follow_gap
@export var reset_height: float = 0.47  ## car origin height used when placing it back on the line
@export var reset_advance_m: float = 4.0  ## a reset lands this far ahead of where the car was stuck
@export var reset_clear_m: float = 7.0  ## a reset spot needs this much room to every other car
@export var reset_probe_step_m: float = 8.0  ## if the spot is taken, try this much further ahead
@export var reset_probe_tries: int = 6
@export var repeat_stuck_m: float = 15.0  ## a new stuck event this close to the last one skips the reverse attempt
@export var brake_plan_decel: float = 8.0  ## m/s^2 the brake-point planning assumes the car can brake at
@export var brake_plan_max_m: float = 140.0  ## m, furthest brake point looked at
@export var brake_corner_cut: float = 0.6  ## share of the brake taken away at full cornering load (yaw rate x speed against the front grip)
@export var lane_slack_m: float = 1.0  ## m off the lane target above which the target speed starts to drop
@export var lane_slack_lag_s: float = 0.0  ## s. 0 = off. The lane error a moving lane target causes (lane speed x this lag, the steering's response time) is not counted by the lane slack cut: every pass and bend bias move of 1.5-2.5 m/s showed as a 1-2 m error and slowed the car, whatever its skill
@export var lane_slack_gain: float = 0.12  ## fraction of target speed lost per m off the lane beyond lane_slack_m
@export var corner_derate: float = 0.3  ## 0 = off. Share of the profile's lateral acceleration given up for a corner taken at corner_derate_from_ms + CORNER_DERATE_SPAN_MS or faster (linear from corner_derate_from_ms)
@export var corner_derate_from_ms: float = 30.0  ## m/s (108 km/h): corners below this keep the profile's speed
@export var side_lead_s: float = 0.8  ## s of closing speed added to side_long_range for a car that closes on us (or we on it); 0 = off
@export var yaw_fb: float = 0.6  ## 0 = off. Gain of the yaw-rate feedback on the pursuit steer (share of the yaw-rate error added to the wheel angle). Measured on 16 pack races x 2 skills: 14-22 stuck at 0, 3 at 0.6 (skill 0.97); 1.0 was worse than 0.6
@export var yaw_gain_min: float = 0.25  ## lowest learned yaw gain (the steer is divided by it, so it is also the largest steer boost for an understeering car)
@export var lane_slack_min: float = 0.6  ## lowest speed factor from the lane error (a hard cut brakes a swinging car, so a low value unloads its rear)
@export var traction_throttle: float = 1.0  ## 0 = off. The throttle is capped to what the rear tyres have left after cornering (friction circle) for cars whose drive force is near their rear grip: a RWD muscle car at full throttle in a correction spun
@export var corner_grip_ref: float = 1.5  ## 0 = off. A car whose lowest axle grip is below this takes the track's corner speeds scaled by sqrt(grip / ref): the profile assumes one car
@export var lane_rate_ms: float = 2.5 ## m/s, fastest move of the lane target the steering follows (the clamps and releases jump)
@export var pursuit_slip_comp: float = 0.0  ## 0..1. Share of the smoothed body slip angle the pure-pursuit frame turns by (0 = aim from the nose, 1 = from the velocity heading)
@export var pursuit_slip_tau_s: float = 0.6  ## s, smoothing of that slip angle
@export var pursuit_slip_k0: float = 0.002  ## 1/m: no slip compensation below this curvature (half-way to the look-ahead point). On near-straight road at 200 km/h the compensation turned every lane change into a 2-3 m overshoot (Bogaz probe G, 2026-12-11)
@export var pursuit_slip_k1: float = 0.005  ## 1/m: full compensation from this curvature
@export var front_slip_limit: float = 0.7  ## x the car's peak slip angle: the steer is cut so the front tyres are not asked for more. 0 = off
@export var slide_lift_deg: float = 5.0  ## deg of body slip angle (velocity vs the car's own heading) where the throttle starts to ease off (sliding). Tyre peak is about 8 deg: ordinary cornering and lane changes stay below it
@export var slide_cut_deg: float = 9.0  ## deg of body slip at which the throttle is fully lifted; ramps in between (no step)
@export var slide_brake_gain: float = 0.08  ## brake per deg of body slip above slide_lift_deg (full brake at about 17 deg)
@export var bend_bias_start: float = 0.006  ## 1/m: tighter bends than this start to move the lane to the inside
@export var bend_bias_full: float = 0.0075  ## 1/m: the inside bias reaches bend_bias_m at this curvature
@export var bend_bias_m: float = 1.5  ## m: inside lane bias in a tight bend, so a car that runs wide still has room to the kerb
@export var use_racing_line: bool = false  ## steer on the track's racing line (apex line, line speed profile) instead of the centre line plus bend bias. Off: measured worse than base on 2026-11-28 (contacts, side-by-side), see docs/design/AI_RIVALS_2026-11-28.md
@export var use_line_speed: bool = true  ## only with use_racing_line ON (ignored while it is OFF): target speed from the line's own curvature (true) or the centre line's profile (false)
@export var pass_held: bool = false  ## a car held to the speed of the car ahead still counts it as slower when it is below our own target speed. Off = base behaviour (rivals); the career bot's autopilot turns it on: at equal speed the follower never saw the car ahead as slower and sat behind it all race (bcn_montjuic_circuit, nisantasi_reverse)
@export var pass_commit_s: float = 0.0  ## s, a started pass is not aborted for a side filling up or a bend before this (the timeout still applies). 0 = base behaviour; 1.5 measured worse
@export var defence_shift: float = 0.0  ## m, the one lateral move toward a faster car up to 8 m behind (until it is alongside: car_length) in our lane. 0 = off (default; measured no gain)
@export var defence_hold_s: float = 3.0  ## s, a defence move is held at most this long
@export var obstacle_look_s: float = 4.0  ## s, ambient traffic ahead is sensed and steered around this long before contact
@export var obstacle_side_extra: float = 0.6  ## m added to the side clearance when steering round an ambient traffic car (a weave of +-1 m put a pass 2.4 m from a slow car)
@export var obstacle_margin: float = 0.3 ## m, lateral margin around a traffic car that counts as in our way (rivals use lane_margin)
@export var obstacle_brake_from: float = 6.0  ## m/s^2: a traffic car or fixed obstacle in our lane is braked for once stopping behind it would take this much
@export var obstacle_gap: float = 11.0  ## m, centre gap to a traffic car at which the approach is down to obstacle_creep_ms (follow_gap is for rivals, who move on)
@export var squeeze_yield_ms: float = 3.0  ## m/s under the speed of a rival that squeezes us against the road edge from alongside and ahead: we tuck in behind it. 0 = off
@export var obstacle_creep_ms: float = 5.0  ## m/s, slowest speed kept toward a traffic car in our lane (above TrafficCar.HIT_MIN_SPEED, so a touch frees it)

@export_group("Personality")
## Off = the base driver: every trait below is zero. derive_personality() reads noise_seed into the traits (a lane
## taste, corner risk, pass aggression, defence appetite, nitro patience and mistake rate), so two drivers of the
## same skill do not drive the same race. The traits average out over a grid: the field is not made slower.
@export var personality: bool = false
@export_range(0.0, 2.0) var personality_strength: float = 1.0
@export var p_lane_max: float = 1.6  ## m, largest personal lane taste (a car with +1 sits this far right of the shared line)
@export var p_bend_share: float = 0.4  ## share of the bend bias a full lane taste adds (hugs the apex) or takes away (runs wide)
@export var p_risk_max: float = 0.10  ## share of the brake-plan decel added (a cautious driver brakes earlier) or taken away (a brave one brakes later)
@export var p_aggr_range: float = 0.35  ## share of overtake_range and pass_lead_s added (aggressive) or removed (patient)
@export var p_nitro_share: float = 0.30  ## share of nitro_min_gap_ms taken away (an eager driver fires earlier) or added (a conservative one waits)
@export var p_lapse_gap_s: float = 30.0  ## s between lapses at most for a mistake-prone driver (a flawless one never lapses)
@export var p_lapse_s: float = 1.2  ## s a lapse lasts
@export var p_lapse_risk: float = 0.45  ## extra brake-plan risk during a lapse: the brake point moves late
@export var p_lapse_steer: float = 0.015  ## steering wobble during a lapse (the noise shape, brief)
@export var p_trade_share: float = 0.04  ## share of corner speed a driver trades from fast bends to slow ones (or back): two cars gain on different parts of the lap
@export var p_trade_slow_ms: float = 18.0  ## m/s: at or below this corner speed the trade is all a gain (for a positive kind)
@export var p_trade_fast_ms: float = 42.0  ## m/s: at or above it, all a loss
@export_subgroup("Mistakes")
## A visible, bounded rival error (F2, 2026-12-15): a rival that has the player 8 to 60 m behind, in a race with the hunt on (not a boss),
## runs wide in a bend (outward lane push, a little over the planned speed) or lifts on a straight, once, after mistake_from_s and never in the
## last mistake_end_m. Every push goes through _clamp_lane (kerb margin, cars alongside) and the traffic cap still applies.
@export var mistake_max: int = 1  ## per rival; 0 = off
@export var mistake_from_s: float = 15.0  ## s after GO (the pack effect is over by 14 s)
@export var mistake_end_m: float = 200.0  ## m left in the race below which there is no mistake
@export var mistake_gap_min_m: float = 8.0  ## the player is at least this far behind
@export var mistake_gap_max_m: float = 60.0  ## and not further
@export var mistake_bend_s: float = 2.2
@export var mistake_straight_s: float = 1.2
@export var mistake_wide_m: float = 2.0  ## outward lane push in a bend (the lane moves 2.5 m/s at most, so the full push needs 0.8 s)
@export var mistake_over: float = 0.05  ## share of target speed added in the bend while it lasts: 5 percent speed is 10 percent lateral acceleration
@export var mistake_lift: float = 0.85  ## share of target speed on the straight while it lasts
var mistake_ok: bool = true  ## set by RaceManager: the field has not used up its mistakes
var mistake_count: int = 0  ## mistakes this rival has made
var _mistake_t: float = 0.0
var _mistake_len: float = 1.0
var _mistake_side: int = SIDE_NONE  ## outward side of a bend mistake, SIDE_NONE for a straight one
var _mistake_wait: float = 0.0  ## s (counted from mistake_from_s) until this rival may err
@export var defence_range_m: float = 8.0  ## m behind us a faster car is defended against (the window's own lead is added)
@export var start_gap_m: float = 0.0  ## extra follow gap for the first start_gap_s seconds after GO (0 = off): room for launch variance
@export var start_gap_s: float = 3.0

var _p_lane: float = 0.0  ## -1..1 lane taste (positive = right)
var _p_risk: float = 0.0  ## -1 cautious .. +1 brave
var _p_aggr: float = 0.0  ## -1 patient .. +1 aggressive
var _p_def: float = 0.0  ## 0..1 defence appetite
var _p_nitro: float = 0.0  ## -1 conservative .. +1 eager
var _p_mistake: float = 0.0  ## 0..1 how mistake-prone
var _p_kind: float = 0.0  ## -1 quick in fast bends .. +1 quick in slow ones
var _lapse_t: float = 0.0  ## s left in the current lapse of concentration
var _lapse_wait: float = 0.0  ## s until the next lapse

var _launch_react: float = 0.0  ## s this driver waits after GO (launch_react_max_s, from noise_seed)
var _launch_cap: float = 1.0  ## throttle share this driver keeps for launch_grip_s after the reaction
var _lane_f: float = NAN  ## the lane target after the rate limit (NAN = not started)
var stuck_count: int = 0  ## recovery starts so far
var reset_count: int = 0  ## teleports back onto the line so far (_reset_to_line that found a free spot)
var _corner_scale: float = 1.0  ## 1 = the car takes the track's corner speeds; below 1 its tyres are weaker (grip / corner_grip_ref)
var _yaw_gain: float = 1.0 ## smoothed ratio of the yaw rate the car makes to the bicycle-model rate for its wheel angle (1 = neutral, below 1 = understeer)

var _track: Track
var roadblock: Roadblock  ## Active pursuit obstacle shared by the rival cars, never a steering override on the player.
var _car: ArcadeCar
var _traffic: Array[ArcadeCar] = []
## Ambient traffic: TrafficSystem.cars (shared array of TrafficCar). Untyped on purpose: naming TrafficCar here makes
## every -s script that uses AIDriver compile it before the Settings autoload exists (diag_*.gd would not load).
var _obstacles: Array = []
## Fixed obstacles on the road (the Taksim tram): nodes of the track in STATIC_OBSTACLE_GROUP with the traffic car
## fields (placed, s, speed 0, dir), read at setup and sensed like ambient traffic. Empty on every other track.
const STATIC_OBSTACLE_GROUP: StringName = &"ai_static_obstacle"
var _static_obstacles: Array = []
var _racing: bool = false
var _mode: Mode = Mode.RACE
var _mode_t: float = 0.0
var _idle_t: float = 0.0  ## s since the car last gained stuck_progress_m of forward progress
var _crawl_t: float = 0.0  ## s since the car was last crawl_m away from _crawl_origin
var _crawl_origin: Vector3 = Vector3.INF
var _rolling_out: bool = false  ## a reverse recovery just ended and the car still rolls backward: the stuck clock waits for it to stop
var _anchor_s: float = -1.0  ## track progress at the last forward gain (or at recovery start)
var _reverse_start: Vector3
var _reverse_braking_s: float = 0.0  ## time spent slowing down while facing the wrong way
var _shift: float = 0.0
var _last_s: float = -1.0
var _last_stuck_s: float = -1.0e9  ## lap offset of the previous stuck event (repeat detection)
var _time: float = 0.0
var _phase: PackedFloat32Array = PackedFloat32Array([0.0, 0.0])
var _lane_limit: float = 0.0
var _span_cache: Dictionary = {}  ## int bucket of SPAN_BUCKET_M -> Vector2 lane limits inside the real road edges
const SPAN_BUCKET_M: float = 4.0
var attack_turn: bool = false  ## set by RaceManager: this rival is the one right behind the player (whatever place the player holds)
var hunt: bool = false  ## set by RaceManager: this rival is behind the player in the race order (see hunt_gain)
var _race_left_m: float = INF  ## set by RaceManager: race distance this car has left (m)
var _ease: float = 0.0  ## current leader ease, 0..leader_ease_max
var _ease_on: bool = false
var _attack_t: float = 0.0  ## s left in the running attack
var _attack_wait: float = 0.0  ## s until the next one
var _chase: float = 0.0  ## this tick: 0 = own pace .. 1 = full chase pace
var chase_leader: bool = false  ## set by RaceManager while the player leads a race: a rival that falls back comes up to the player's bumper, see get_rubber_band
var _reference_gap: float = 0.0  ## m of race distance, reference car minus this car (positive = it is ahead)
var _has_reference: bool = false
var _near: Array[NearCar] = []  ## sensing list, reused every tick; the first _near_n entries are valid
var _near_n: int = 0
var _lane_speed: float = 0.0  ## m/s, smoothed speed of the lane target (lane_slack_lag_s)
var _slip_f: float = 0.0  ## smoothed body slip angle, rad, + = moving to the right of the nose
var _slip_cut: float = 0.0  ## this tick: steer removed by _limit_front_slip (diagnostic, + = toward the right)
var _lane_cmd: float = 0.0  ## this tick: the lane offset the steering aims for (after _clamp_lane)
var _squeeze: NearCar = null  ## this tick: a rival alongside and ahead that leaves no room to the road edge or to traffic (_clamp_lane); we drop back behind it
var _lat_me: float = 0.0  ## this tick: our lateral offset from the line
var _zone_curv: float = 0.0  ## this tick: signed curvature of largest magnitude in the passing zone ahead
var _bend_stop: float = 0.008  ## this tick: the curvature at which a pass is refused or aborted (INF while crawling)
var _pass_ok: bool = false  ## this tick: a pass may start (zone not a bend, not held at the grid, not braking into a bend, no cooldown)
var _pass_side: int = SIDE_NONE
var _pass_car: Node3D = null  ## the slower car being passed
var _pass_anchor: float = 0.0  ## our lateral offset when the pass started
var _pass_t: float = 0.0  ## s since the pass started
var _cooldown_t: float = 0.0  ## s left before a new pass may start after an abort
var _go_s: float = 0.0  ## track progress at GO
var _go_lat: float = 0.0  ## lateral offset at GO (the grid lane)
var grid_throttle: bool = false  ## frozen on the grid: hold the throttle (the autopilot presses it on the last lamp for a perfect start); cleared at GO
var _grid_hold: bool = false  ## started behind the line: keep the grid lane for grid_hold_m
var _race_t: float = 0.0  ## s since GO (racing, not reversing)
var _race_m: float = 0.0  ## m along the race since GO, unwrapped (a lap is not wrapped back to zero)
var _race_s_prev: float = 0.0  ## track progress on the last tick, for _race_m
var _follow_brake: float = 0.0  ## this tick: brake (0..1) the car ahead needs from us, from the closing speed and the bumper gap
var _oncoming_ahead: float = INF  ## distance to a projected head-on, in our direction of travel
var _cap_obstacle: bool = false  ## this tick: the speed cap comes from ambient traffic, which does not recover by itself
var _held: bool = false  ## last tick: the car ahead caps our speed (a queue, not a wedge), so it is not counted as stuck
var _defend_side: int = SIDE_NONE  ## side of the defence move (-1 = left, +1 = right), SIDE_NONE when not defending
var _defend_car: Node3D = null  ## the attacker the defence move is for
var _defend_t: float = 0.0  ## s since the defence move started


func _init() -> void:
	process_physics_priority = AI_PHYSICS_PRIORITY


func setup(track: Track) -> void:
	_track = track
	roadblock = null
	_car = get_parent() as ArcadeCar
	if _track == null or _car == null:
		push_error("AIDriver needs a Track and an ArcadeCar parent")
		enabled = false
		return
	_lane_limit = maxf(0.0, track.width * 0.5 - edge_margin)
	_static_obstacles = track.get_tree().get_nodes_in_group(STATIC_OBSTACLE_GROUP).filter(func(o: Node) -> bool: return track.is_ancestor_of(o)) if track.is_inside_tree() else []
	var rng := RandomNumberGenerator.new()
	rng.seed = noise_seed
	_phase = PackedFloat32Array([rng.randf() * TAU, rng.randf() * TAU])
	_launch_react = rng.randf() * launch_react_max_s
	_launch_cap = 1.0 - rng.randf() * launch_grip_var
	_last_s = -1.0
	_span_cache.clear()
	_lane_f = NAN
	_shift = 0.0
	_mode = Mode.RACE
	_idle_t = 0.0
	_anchor_s = -1.0
	_clear_pass()
	_clear_defence()
	_cooldown_t = 0.0
	_grid_hold = false
	derive_personality()


## Reads noise_seed into the personality traits (see the Personality exports). Called from setup; call it again
## after changing personality or noise_seed. With personality off every trait is zero and the driver is the base one.
func derive_personality() -> void:
	_p_lane = 0.0
	_p_risk = 0.0
	_p_aggr = 0.0
	_p_def = 0.0
	_p_nitro = 0.0
	_p_mistake = 0.0
	_p_kind = 0.0
	_lapse_t = 0.0
	_lapse_wait = 0.0
	_mistake_wait = 0.0
	if not personality:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = noise_seed * TRAIT_SEED_SALT + 17
	_p_lane = rng.randf_range(-1.0, 1.0) * personality_strength
	_p_risk = rng.randf_range(-1.0, 1.0) * personality_strength
	_p_aggr = rng.randf_range(-1.0, 1.0) * personality_strength
	_p_def = rng.randf_range(0.0, 1.0) * personality_strength
	_p_nitro = rng.randf_range(-1.0, 1.0) * personality_strength
	_p_mistake = clampf(rng.randf_range(0.0, 1.0) * personality_strength, 0.0, 1.0)  # >1 makes the lapse gap 0
	_p_kind = rng.randf_range(-1.0, 1.0) * personality_strength
	_lapse_wait = p_lapse_gap_s * (1.0 - 0.5 * _p_mistake) * rng.randf_range(0.6, 1.0)
	_attack_wait = attack_every_s * rng.randf_range(0.3, 0.7)
	_mistake_wait = rng.randf_range(0.0, 12.0)  # the five rivals do not all err in the same second


## Cars around this one, for overtaking and side clearance.
func set_traffic(cars: Array[ArcadeCar]) -> void:
	_traffic = cars


## Ambient traffic to steer around (TrafficSystem calls this with its own car list).
func set_obstacles(cars: Array) -> void:
	_obstacles = cars


## The release line's name for the same call (RaceManager.set_ambient_traffic, PursuitMode, tests).
func set_ambient(cars: Array) -> void:
	set_obstacles(cars)


## Race distance gap to the reference car (the player) in m, from RaceManager's unwrapped distances.
## Positive = the reference is ahead. Without a call the rubber band is neutral.
func set_reference_gap(gap: float) -> void:
	_reference_gap = gap
	_has_reference = true


## Race distance this car still has to drive (m), from RaceManager. Only the leader ease reads it.
func set_race_left(m: float) -> void:
	_race_left_m = m


## While false the car is only braked gently and the stuck detector is off.
## On GO (true) the grid lane is recorded: a car that starts behind the line keeps it for grid_hold_m.
func set_racing(on: bool) -> void:
	_racing = on
	grid_throttle = false
	_mode = Mode.RACE
	_idle_t = 0.0
	_anchor_s = -1.0
	_clear_pass()
	_clear_defence()
	_cooldown_t = 0.0
	if on and _track != null and _car != null:
		var pos: Vector3 = _car.global_position
		_go_s = _track.get_progress(pos)
		_go_lat = _lateral_at(pos, _go_s)
		# Behind the painted start/finish line, not behind progress 0: on Dolapdere, Taksim and Nisantasi the line sits
		# 70+ m along, the grid read as ahead of it, nobody held a lane and six cars steered for the racing line at once.
		_grid_hold = _wrap_signed(_go_s - _track.get_finish_s()) < 0.0
		_race_m = 0.0
		_race_t = 0.0
		_race_s_prev = _go_s


func _physics_process(delta: float) -> void:
	if _track == null or _car == null:
		return
	_time += delta
	var inp: VehicleInput = _car.input
	if not enabled:
		inp.clear()
		return
	if not _racing:
		inp.clear()
		inp.throttle = 1.0 if grid_throttle else 0.0
		if _car.speed_kmh > COAST_SPEED_KMH:
			inp.brake = COAST_BRAKE
		return
	_race_t += delta
	if _mode == Mode.REVERSE:
		_tick_reverse(delta)
		return
	var pos: Vector3 = _car.global_position
	var s: float = _track.get_progress(pos, _last_s)
	_last_s = s
	if _anchor_s < 0.0:
		_anchor_s = s
	# Progress-based stuck check: no forward progress along the line for stuck_time while racing.
	# A car held behind traffic is queued, not wedged: the car ahead is what stops it, and that car is counted itself.
	# After a reverse recovery the car still rolls back a few metres before it drives off: anchored while it rolled, its
	# forward progress back to the same spot never reached stuck_progress_m and the freed car was teleported (drift_harbour).
	_rolling_out = _rolling_out and _car.forward_speed < 0.0
	if _held or _rolling_out or _wrap_signed(s - _anchor_s) >= stuck_progress_m:
		_anchor_s = s
		_idle_t = 0.0
	else:
		_idle_t += delta
	# Time since the car last got crawl_m away from a point: a car bouncing on a barrier keeps "progressing" by
	# jitter but goes nowhere. Queued cars (_held) are left alone; the car they queue behind recovers itself.
	if _crawl_origin == Vector3.INF or _held or pos.distance_to(_crawl_origin) >= crawl_m:
		_crawl_origin = pos
		_crawl_t = 0.0
	else:
		_crawl_t += delta
	if _crawl_t >= crawl_time:
		_crawl_t = 0.0
		_crawl_origin = pos
		_idle_t = stuck_time
	if _idle_t >= stuck_time:
		stuck_count += 1
		_idle_t = 0.0
		# The crawl clock restarts with the recovery: carried over, the seconds the car sat at the wall tripped a second stuck
		# event the moment the recovery ended (still within crawl_m of the old spot), and that one teleported a freed car
		# (drift_harbour: 2 stuck, 1 reset per spin in evidence/playthrough/career_bot_cloud_s21.json).
		_crawl_origin = Vector3.INF
		_crawl_t = 0.0
		# A repeat can skip reversing only if there is a safe landing. Behind a
		# roadblock a failed reset would otherwise leave the car idling in place.
		var repeated := absf(_wrap_signed(s - _last_stuck_s)) < repeat_stuck_m
		_last_stuck_s = s
		if repeated and _reset_to_line():
			_anchor_s = -1.0
			return
		_mode = Mode.REVERSE
		_reverse_start = pos
		_reverse_braking_s = 0.0
		_mode_t = 0.0
		_anchor_s = s
		_tick_reverse(delta)
		return
	var v: float = maxf(_car.forward_speed, 0.0)
	_learn_yaw_gain(v, delta)
	_tick_lapse(delta)
	_tick_chase(delta)
	tick_leader_ease(delta)
	_lat_me = _lateral_at(pos, s)
	_race_m += _wrap_signed(s - _race_s_prev)
	_race_s_prev = s
	_sense(s, v)
	_update_shift(s, v, delta)
	_tick_mistake(delta, s, v)
	var lane: float
	if _grid_hold and _race_m < grid_hold_m:
		lane = _go_lat
	else:
		lane = lane_offset + _shift + _line_base(s, v) + _p_lane * p_lane_max + float(_mistake_side) * mistake_wide_m * _mistake_weight()
	if is_instance_valid(roadblock):
		lane = _roadblock_lane(lane, s)
	lane = _clamp_lane(lane)
	# The clamps and the lane release jump by metres in one tick; a step in the target at 200 km/h saturated the steer
	# and the car overshot. The steering follows the lane at lane_rate_ms at most.
	var lane_prev: float = _lane_f
	_lane_f = lane if is_nan(_lane_f) else move_toward(_lane_f, lane, lane_rate_ms * delta)
	lane = _lane_f
	_lane_speed = lerpf(_lane_speed, 0.0 if is_nan(lane_prev) else (lane - lane_prev) / maxf(delta, 0.0001), clampf(delta / 0.3, 0.0, 1.0))
	_lane_cmd = lane
	_drive(pos, s, v, lane)


## Aim at the opening from approach to rear clearance. The usual traffic limits, steering rate
## and braking still apply. Use this car's own progress, including across the start line.
func _roadblock_lane(lane: float, s: float) -> float:
	return lane if is_inf(_gap_distance(s)) else roadblock.gap_lateral


## Time to move the actual body into the opening, even when the steering target is already clear.
func _gap_speed_cap(ahead: float, lateral_ms: float = 0.0) -> float:
	var room := maxf(0.0, (roadblock.gap_width - car_width) * 0.5 - obstacle_margin)
	var offset := _lat_me - roadblock.gap_lateral
	# Aiming at the opening does not arrest outward drift when the road widens.
	var horizon := minf(look_ahead_time, ahead / maxf(_car.forward_speed, 1.0))
	var across := absf(offset) + clampf(signf(offset) * lateral_ms * horizon, 0.0, car_width) - room
	if across <= 0.0:
		return INF
	var left := ahead - (car_length + Roadblock.BARRIER_DEPTH_M) * 0.5
	return maxf(obstacle_creep_ms, left * minf(shift_rate, lane_rate_ms) / across)


func _drive(pos: Vector3, s: float, v: float, lane: float) -> void:
	var spec: CarSpec = _car.spec
	var inp: VehicleInput = _car.input
	var top_ms: float = spec.top_speed_kmh / KMH_PER_MS
	_corner_scale = clampf(minf(spec.grip_front, spec.grip_rear) / corner_grip_ref, 0.7, 1.0) if corner_grip_ref > 0.0 else 1.0
	# Steering: pure pursuit to a look-ahead point on the lane. Positive lateral is right.
	var ahead := _gap_distance(s)
	var cap := _traffic_cap(v)
	var look := _look_ahead(v, s)
	# Reach the safe lane before meeting the oncoming car or the barrier.
	if is_finite(ahead):
		look = minf(look, maxf(ahead, maxf(look_ahead_min, v * look_ahead_time_slow)))
	if is_finite(_oncoming_ahead):
		look = minf(look, maxf(look_ahead_min, minf(_oncoming_ahead, v * look_ahead_time_slow)))
	var o: float = s + look
	var c: Vector3 = _track.get_point_at(o)
	var t: Vector3 = _track.get_tangent_at(o)
	var target: Vector3 = c + Vector3(-t.z, 0.0, t.x) * lane
	var b: Basis = _car.global_transform.basis
	var slip_now: float = atan2(_car.linear_velocity.dot(b.x), _car.forward_speed) if _car.forward_speed > SLIP_LIMIT_MIN_MS else 0.0
	_slip_f = lerpf(_slip_f, slip_now, clampf(get_physics_process_delta_time() / maxf(pursuit_slip_tau_s, 0.01), 0.0, 1.0))
	var fwd: Vector3 = Vector3(-b.z.x, 0.0, -b.z.z).normalized()
	var rgt: Vector3 = Vector3(b.x.x, 0.0, b.x.z).normalized()
	if pursuit_slip_comp > 0.0:
		# Aim from where the car is going, not where its nose points: a bend's body slip turned the nose inside the path,
		# the target read further outside than it was, and the car settled 1-2 m outside its lane. The slip is a slow
		# average (pursuit_slip_tau_s): the raw velocity heading lags the yaw and made the lane loop weave +-2.4 m.
		var k: float = absf(_track.get_curvature(s + 0.5 * (o - s)))
		var a: float = _slip_f * pursuit_slip_comp * clampf((k - pursuit_slip_k0) / maxf(pursuit_slip_k1 - pursuit_slip_k0, 1.0e-5), 0.0, 1.0)
		var f2: Vector3 = fwd * cos(a) + rgt * sin(a)
		rgt = rgt * cos(a) - fwd * sin(a)
		fwd = f2
	var d: Vector3 = target - pos
	d.y = 0.0
	var lx: float = d.dot(rgt)
	var lz: float = d.dot(fwd)
	var ld2: float = maxf(lx * lx + lz * lz, MIN_LOOK_AHEAD_SQ)
	var wheel_rad: float = atan(2.0 * spec.wheelbase * lx / ld2)
	var lock_deg: float = lerpf(spec.steer_angle_low_deg, spec.steer_angle_high_deg, clampf(v / top_ms, 0.0, 1.0))
	var steer_rad: float = wheel_rad / _yaw_gain
	if yaw_fb > 0.0 and v > YAW_FB_MIN_MS and _car.grounded_wheels >= 3:
		# Inner loop: the yaw rate the pursuit asks for against the one the car makes (the learned gain is a slow average, the
		# car's yaw lags the wheel by a few tenths of a second, and that lag is what let the heading swing +-7 deg and the lane +-3 m).
		var want_rate: float = v * tan(wheel_rad) / spec.wheelbase
		var made_rate: float = -_car.angular_velocity.y
		steer_rad += yaw_fb * (want_rate - made_rate) * spec.wheelbase / (v * _yaw_gain)
	var steer: float = clampf(steer_rad / deg_to_rad(lock_deg), -1.0, 1.0)
	var steer_wobble: float = steer_noise + (p_lapse_steer * _p_mistake if _lapse_t > 0.0 else 0.0)
	steer = clampf(steer + steer_wobble * _noise(NOISE_STEER), -1.0, 1.0)
	var steer_pre: float = steer
	steer = _limit_front_slip(steer, v, lock_deg)
	_slip_cut = steer_pre - steer
	# Speed: target speed read a little ahead, scaled by skill, rubber band and braking-point noise.
	var want: float = _planned_speed(s, v) * skill * get_rubber_band() * get_pack_factor()
	want *= 1.0 + brake_noise * _noise(NOISE_BRAKE)
	want *= _mistake_speed()
	# Off the lane by more than lane_slack_m: a car at the grip limit in a bend has nothing left to steer back with, and
	# ran on into the oncoming lane / the kerb. Slower gives the tyres room to recover.
	want *= clampf(1.0 - lane_slack_gain * (maxf(absf(_lat_me - lane) - absf(_lane_speed) * lane_slack_lag_s, 0.0) - lane_slack_m), lane_slack_min, 1.0)
	if ahead > 0.0 and is_finite(ahead):
		var tangent := _track.get_tangent_at(s)
		var lateral_ms := _car.linear_velocity.dot(Vector3(-tangent.z, 0.0, tangent.x))
		want = minf(want, _gap_speed_cap(ahead, lateral_ms))
	_held = cap < want and not _cap_obstacle
	want = minf(want, cap)
	want = minf(want, top_ms)
	var err: float = want - v
	inp.steer = steer
	inp.handbrake = false
	# Body slip, not speed across the track: a lane change or a bend crosses the track at speed while the car grips,
	# and braking in it (measured at 200 km/h) unloaded the rear and spun the car.
	# A car still rolling backward (a reverse recovery that ended free at -7 m/s) is not sliding: read as a 37 deg slide, its
	# throttle was lifted and the reverse guard took the brake, so it rolled on backward, swung round and was declared stuck
	# and teleported 2 s later (drift_harbour, career_bot_cloud_s21.json: 2 stuck, 1 reset per spin). It drives forward now.
	var slip_deg: float = 0.0 if _car.forward_speed < 0.0 else rad_to_deg(atan2(absf(_car.linear_velocity.dot(b.x)), maxf(absf(_car.forward_speed), SLIDE_MIN_SPEED_MS)))
	if err >= 0.0:
		inp.throttle = clampf(err * throttle_gain, 0.0, 1.0)
		inp.brake = 0.0
		var ease: float = clampf((slide_cut_deg - slip_deg) / maxf(slide_cut_deg - slide_lift_deg, 0.01), 0.0, 1.0)
		inp.throttle *= ease
		inp.throttle = minf(inp.throttle, _traction_cap(v))
		inp.throttle *= get_pack_throttle()
		inp.throttle *= launch_throttle()
	else:
		inp.throttle = 0.0
		inp.brake = clampf(-err * brake_gain, 0.0, 1.0)
	# Cornering uses the grip braking would need: a hard brake in a bend at 40 m/s ran the car wide into the oncoming lane.
	var corner_use: float = clampf(absf(v * _car.angular_velocity.y) / (spec.grip_front * GRAVITY_MS2), 0.0, 1.0)
	inp.brake *= 1.0 - brake_corner_cut * corner_use * clampf(1.0 + err / OVERSPEED_FULL_BRAKE_MS, 0.0, 1.0)  # no cut when well over the target speed
	# Sliding sideways: brake too, so the tyres get back the grip the lateral slide is using.
	inp.brake = maxf(inp.brake, clampf((slip_deg - slide_lift_deg) * slide_brake_gain, 0.0, 1.0))
	# Closing on the car ahead: brake for the closing speed, not only toward its speed (no throttle while doing so).
	if _follow_brake > 0.0:
		inp.brake = maxf(inp.brake, clampf(_follow_brake, 0.0, 1.0))
		inp.throttle = 0.0
	# A brake input at walking pace or below is the reverse gear (ArcadeCar: brake below reverse_engage_ms drives backward): a car
	# that waited behind traffic or a wall backed away at 30 km/h for 16 stuck events in one race. Engine brake and rolling stop it.
	if _car.forward_speed < REVERSE_GUARD_MS:
		inp.brake = 0.0
	# Start nitro above NITRO_MIN_AMOUNT, then keep it running until the charge is gone (the car ends it at 0).
	var charged: bool = _car.nitro_amount > 0.0 if _car.nitro_active else _car.nitro_amount > NITRO_MIN_AMOUNT
	# No nitro while a slower car is in follow range: it would arrive too fast to pass it cleanly.
	var fast_enough: bool = _car.nitro_active or _car.speed_kmh >= nitro_min_start_kmh
	# An eager driver asks for nitro on a smaller speed error (and a conservative one waits for a bigger gap).
	var nitro_gap: float = _nitro_gap()
	# A car ahead that is pulling away is no reason to hold nitro back: the cap behind it still leaves room (err > nitro_gap).
	# Behind the start's pace setter the stand-in sat on a full charge for 10 s (Nisantasi: 11.8 m behind 3rd at 10 s, now 1.5 m).
	var lead: int = _lead_index()
	var clear_ahead: bool = (is_inf(cap) and _follow_brake <= 0.0) or (lead >= 0 and not _near[lead].obstacle and _near[lead].speed >= v)
	inp.nitro = err > nitro_gap and charged and fast_enough and clear_ahead and get_pack_throttle() > PACK_NITRO_MIN_THROTTLE and _straight_ahead(s)


## Launch share of the throttle (0..1): none while the driver reacts to GO, a wheelspin cap for launch_grip_s after that.
func launch_throttle() -> float:
	if _race_t < _launch_react:
		return 0.0
	if _race_t < _launch_react + launch_grip_s:
		return _launch_cap
	return 1.0


## Throttle the rear tyres can take while they also corner: friction circle on the lateral acceleration the car makes now.
## The cap is the share of rear grip left over the share the drive force needs (drive force / (mass * rear grip), at most 1),
## so a car with a small power ratio keeps its throttle until the rear is nearly used up.
func _traction_cap(v: float) -> float:
	if traction_throttle <= 0.0:
		return 1.0
	var spec: CarSpec = _car.spec
	var mu_g: float = spec.grip_rear * GRAVITY_MS2
	var power: float = spec.engine_force / (spec.mass_kg * mu_g)
	var used: float = clampf(absf(v * _car.angular_velocity.y) / mu_g, 0.0, 1.0)
	var left: float = sqrt(1.0 - used * used)
	return clampf(left / clampf(power, 0.05, 1.0), 0.0, 1.0)


## The pursuit steer assumes the bicycle model: yaw rate = v * tan(wheel angle) / wheelbase. Tyres give less at speed (a
## measured 0.3 at 150 km/h), so the line drifted 3 m wide on a gentle bend and the late correction spun the car.
## Learns the ratio from the car's own wheel angle and yaw rate while it grips (slowly, so a transient does not move it).
func _learn_yaw_gain(v: float, delta: float) -> void:
	if _car.grounded_wheels < 3 or _car.is_drifting or v < YAW_GAIN_MIN_MS:
		return
	var model: float = v * tan(_car.steer_angle_rad) / _car.spec.wheelbase
	var made: float = -_car.angular_velocity.y  # positive = turning right, like the wheel angle
	if absf(model) < YAW_GAIN_MIN_RATE or model * made <= 0.0:
		return
	_yaw_gain = lerpf(_yaw_gain, clampf(made / model, yaw_gain_min, 1.0), clampf(delta / YAW_GAIN_TAU, 0.0, 1.0))


## Counts down a lapse of concentration and schedules the next one. A lapse is bounded: it moves the brake
## point late and adds the noise shape to the wheel briefly. A flawless driver (_p_mistake 0) never lapses.
func _tick_lapse(delta: float) -> void:
	if _lapse_t > 0.0:
		_lapse_t = maxf(_lapse_t - delta, 0.0)
		return
	if _p_mistake <= 0.0:
		return
	_lapse_wait -= delta
	if _lapse_wait > 0.0:
		return
	_lapse_t = p_lapse_s * (0.5 + 0.5 * _p_mistake)
	_lapse_wait = p_lapse_gap_s * (1.0 - 0.5 * _p_mistake)


## 0..1 strength of the running mistake: eases in and out over MISTAKE_RAMP_SHARE of its length each.
func _mistake_weight() -> float:
	if _mistake_t <= 0.0:
		return 0.0
	return clampf(minf(_mistake_len - _mistake_t, _mistake_t) / maxf(_mistake_len * MISTAKE_RAMP_SHARE, 0.01), 0.0, 1.0)


## Speed factor of the running mistake: a bend takes it a little too fast, a straight takes a lift.
func _mistake_speed() -> float:
	var w: float = _mistake_weight()
	if w <= 0.0:
		return 1.0
	return 1.0 + mistake_over * w if _mistake_side != SIDE_NONE else lerpf(1.0, mistake_lift, w)


## Starts the rival's one visible error when the player is 8 to 60 m behind it (see the Mistakes exports). Not a boss (those have no hunt),
## not while it passes, defends or has a lapse, never in the last mistake_end_m, and at most RaceManager's field budget.
func _tick_mistake(delta: float, s: float, v: float) -> void:
	if _mistake_t > 0.0:
		_mistake_t = maxf(_mistake_t - delta, 0.0)
		if _mistake_t <= 0.0:
			_mistake_side = SIDE_NONE
		return
	if mistake_max <= 0 or mistake_count >= mistake_max or not mistake_ok or not personality or hunt_gain <= 0.0 or not _has_reference:
		return
	if _race_t < mistake_from_s:
		return
	_mistake_wait -= delta
	if _mistake_wait > 0.0 or _race_left_m < mistake_end_m or v < MISTAKE_MIN_MS:
		return
	if _reference_gap > -mistake_gap_min_m or _reference_gap < -mistake_gap_max_m:
		return
	if _pass_side != SIDE_NONE or _defend_side != SIDE_NONE or _lapse_t > 0.0:
		return
	var inside: int = _inside_side()
	if _corner_braking(s, v) and inside != SIDE_NONE:
		_mistake_side = -inside  # outside of the bend
		_mistake_len = mistake_bend_s
	elif absf(_strongest_curv_ahead(s, MISTAKE_STRAIGHT_LOOK_M)) < MISTAKE_STRAIGHT_CURV:
		_mistake_side = SIDE_NONE
		_mistake_len = mistake_straight_s
	else:
		return  # a bend that is no braking zone: try again next tick
	_mistake_t = _mistake_len
	mistake_count += 1


## How hard this rival chases the leading player, and its attacks on the place.
func _tick_chase(delta: float) -> void:
	_chase = 0.0
	_car.catch_up = 0.0
	var hunting: bool = _hunting()
	if not (_has_reference and (chase_leader or hunting) and _reference_gap > 0.0):
		_attack_t = 0.0
		return
	if chase_far_gain > 0.0 and chase_leader:
		_chase = clampf((_reference_gap - chase_far_from_m) / maxf(chase_far_span_m, 0.01), 0.0, 1.0)
	_attack_t = maxf(_attack_t - delta, 0.0)
	_attack_wait -= delta
	if attack_s > 0.0 and attack_turn and _attack_wait <= 0.0 and _reference_gap < attack_range_m:
		_attack_t = attack_s
		_attack_wait = attack_s + attack_every_s
		_car.nitro_amount = maxf(_car.nitro_amount, 0.6)
	if _attack_t > 0.0:
		# a hunter has no push on the bumper (a rear-end hit in a bend): its pulse fades out under two chase_free_m
		_chase = 1.0 if chase_leader else clampf((_reference_gap - chase_free_m) / maxf(chase_free_m, 0.01), 0.0, 1.0)
	_car.catch_up = _chase
	_car.nitro_amount = minf(1.0, _car.nitro_amount + CHASE_NITRO_PER_S * _chase * delta)


## Steering that the front tyres can use: the wheel stays within front_slip_limit * peak slip of where the front axle is
## heading. Beyond the peak the tyre pushes instead of turning, the pursuit asks for more, the car then snaps back:
## measured as a +-30 deg heading swing every 40 m at 100 km/h. Past the limit this also counter-steers a slide.
func _limit_front_slip(steer: float, v: float, lock_deg: float) -> float:
	if v < SLIP_LIMIT_MIN_MS or front_slip_limit <= 0.0:
		return steer
	var spec: CarSpec = _car.spec
	var b: Basis = _car.global_transform.basis
	var front_vy: float = _car.linear_velocity.dot(b.x) - spec.wheelbase * (1.0 - spec.weight_front) * _car.angular_velocity.y
	var heading: float = atan2(front_vy, maxf(_car.forward_speed, 1.0))  # where the front axle moves, + = right
	var limit: float = deg_to_rad(spec.peak_slip_deg * lerpf(front_slip_limit, maxf(front_slip_limit, 1.0), _chase))
	var lock: float = deg_to_rad(maxf(lock_deg, 0.1))
	return clampf(steer, (heading - limit) / lock, (heading + limit) / lock)


## Target speed with brake points: the speed now, and at every 10 m ahead the speed that can still be braked down to the
## track's target there at brake_plan_decel. The profile itself assumes 11 m/s^2, and the old fixed 0.6 s look-ahead (29 m at
## 48 m/s) saw a 121 km/h corner only when 76 m of braking was needed: cars arrived 15-27 km/h over it and left the road.
func _planned_speed(s: float, v: float) -> float:
	var best: float = _car_corner_speed(s)
	var decel: float = _brake_decel()
	# The current limit says nothing about a slower corner inside the stopping distance.
	var reach: float = minf(v * v / (2.0 * decel) + PLAN_STEP_M, brake_plan_max_m)
	var d: float = PLAN_STEP_M
	while d <= reach:
		var t: float = _car_corner_speed(s + d)
		best = minf(best, sqrt(t * t + 2.0 * decel * d))
		d += PLAN_STEP_M
	return best


## Brake decel the plan assumes: a brave driver brakes later (higher), a cautious one earlier, a lapse later still.
func _brake_decel() -> float:
	var risk: float = _p_risk + (p_lapse_risk if _lapse_t > 0.0 else 0.0)
	return brake_plan_decel * clampf(1.0 + p_risk_max * risk, 0.75, 1.25)


## Speed error needed before the driver asks for nitro: an eager driver needs less than a conservative one.
func _nitro_gap() -> float:
	return nitro_min_gap_ms * (1.0 - p_nitro_share * _p_nitro)


## The track's target speed, lowered to this car's corner speed when its tyres are weaker than the profile's car,
## and moved between slow and fast bends by the driver's corner-type trade.
func _car_corner_speed(offset: float) -> float:
	var t: float = _target_speed(offset)
	var out: float = t
	if _corner_scale < 1.0 or corner_derate > 0.0:
		var c: float = sqrt(_track.lateral_accel_limit * _corner_scale / maxf(absf(_track.get_curvature(offset)), Track.CURVATURE_FLOOR))
		# Above corner_derate_from_ms the cars make less lateral acceleration than their grip gives (steering lock shrinks, the
		# front slip limit and the loop lag bite): traces at 48 m/s made 4.8 m/s^2 of the 8.5 the profile asks.
		if corner_derate > 0.0:
			c *= sqrt(1.0 - corner_derate * (1.0 - _chase) * clampf((c - corner_derate_from_ms) / CORNER_DERATE_SPAN_MS, 0.0, 1.0))
		out = minf(t, c)
	# Corner-type trade: a driver is quick in slow bends or in fast ones, not both. Zero sum between them, and
	# only in a bend (on a straight the profile is the top speed and must not move).
	if _p_kind != 0.0 and absf(_track.get_curvature(offset)) > TRADE_MIN_CURV:
		var fast: float = clampf((out - p_trade_slow_ms) / maxf(p_trade_fast_ms - p_trade_slow_ms, 1.0), 0.0, 1.0)
		out *= 1.0 + p_trade_share * _p_kind * (1.0 - 2.0 * fast)
	# Chase pace: much of it in fast bends, little in a 50 km/h corner, where two rivals at 1.5 times the profile met in the
	# wall of the first Nisantasi corner and stood there for 12 s.
	return out * (1.0 + chase_far_gain * _chase * clampf((out - CHASE_SLOW_MS) / CHASE_SPAN_MS, 0.2, 1.0))


func _look_ahead(v: float, s: float = -1.0) -> float:
	# The longer time only above LOOK_FAST_FROM_MS: it calms the loop at 100-200 km/h, but in a hairpin it ran the car 6.8 m wide.
	var t: float = lerpf(look_ahead_time_slow, look_ahead_time, clampf((v - LOOK_FAST_FROM_MS) / LOOK_FAST_SPAN_MS, 0.0, 1.0))
	var look: float = clampf(look_ahead_min + t * v, look_ahead_min, look_ahead_max)
	# A tight bend turns in late from a far look-ahead point (it cuts the chord and runs wide): no further than a share of the radius.
	if s >= 0.0 and look_radius_share > 0.0:
		var k: float = absf(_strongest_curv_ahead(s, look * 0.5))
		if k > 1.0e-4:
			look = clampf(minf(look, look_radius_share / k), look_ahead_min, look_ahead_max)
	# At walking pace a distant steering target reaches the bumper before the passing lane.
	if _pass_side != SIDE_NONE and v < LOOK_FAST_FROM_MS:
		look = lerpf(car_length, look, smoothstep(0.0, LOOK_FAST_FROM_MS, v))
	return look


## Lane base from the track: the racing line at the look-ahead point, or the bend bias when the line is off.
## A driver's lane taste also tints how hard it takes the apex: a right-tasting driver hugs the inside more,
## a left-tasting one runs wider.
func _line_base(s: float, v: float) -> float:
	if use_racing_line:
		return _track.get_line_offset(s + _look_ahead(v))
	return _bend_bias(s) * (1.0 + p_bend_share * _p_lane)


## Target speed along the racing line, or along the centre profile when the line is off.
func _target_speed(offset: float) -> float:
	return _track.get_line_speed(offset) if use_racing_line and use_line_speed else _track.get_target_speed(offset)


func _tick_reverse(delta: float) -> void:
	_mode_t += delta
	var inp: VehicleInput = _car.input
	inp.throttle = 0.0
	inp.brake = 1.0
	# Back out turning the nose toward the line (a reversing car turns the other way round), so the car faces along it
	# when it is free and the check below does not end in a teleport.
	var line_s: float = _track.get_progress(_car.global_position, _last_s)
	# Brake first slows forward motion. Reverse the steering only as the car starts backing out.
	var direction := 1.0 if _car.forward_speed > REVERSE_MOVING_MS else -1.0
	var heading := _heading_signed_deg(line_s)
	inp.steer = direction * clampf(heading / REVERSE_STEER_DEG, -1.0, 1.0)
	inp.handbrake = false
	inp.nitro = false
	# A wrong-way car can cover the entire backing distance while braking in
	# forward gear. Measure its manoeuvre from there, keeping the overall deadline.
	if _car.forward_speed > REVERSE_MOVING_MS and absf(heading) > 90.0:
		_reverse_braking_s = _mode_t
		_reverse_start = _car.global_position
		_anchor_s = line_s
	if _mode_t < reverse_time:
		return
	var s := line_s
	# Backing off a rail can move the car across the road without changing lap progress.
	var moved := _car.global_position - _reverse_start
	var clear := absf(_wrap_signed(s - _anchor_s)) >= stuck_progress_m
	if not clear and Vector2(moved.x, moved.z).length() >= stuck_progress_m:
		clear = _reset_exit_free(s)
	var free: bool = clear and absf(heading) <= reset_yaw_deg
	# Still swinging the nose round while it backs out (moving, steering toward the line): give it until reverse_max_s before the teleport.
	var engaging := _mode_t - _reverse_braking_s < reverse_time
	var moving := absf(_car.forward_speed) > REVERSE_MOVING_MS
	if not free and _mode_t < reverse_max_s and (engaging or moving) and absf(_wrap_signed(s - _anchor_s)) < REVERSE_GIVE_UP_M:
		return
	if not free:
		_reset_to_line()  # last resort: teleport back onto the line
	_mode = Mode.RACE
	_crawl_origin = Vector3.INF
	_crawl_t = 0.0
	_rolling_out = free
	_lane_f = NAN
	_idle_t = 0.0
	_anchor_s = -1.0


## Heading of the car against the line in degrees, + = nose to the left of the line's direction.
func _heading_signed_deg(s: float) -> float:
	var b: Basis = _car.global_transform.basis
	var fwd: Vector3 = Vector3(-b.z.x, 0.0, -b.z.z).normalized()
	var t: Vector3 = _track.get_tangent_at(s).normalized()
	return rad_to_deg(atan2(fwd.x * t.z - fwd.z * t.x, fwd.dot(t)))


func _reset_to_line() -> bool:
	# Search near the last known progress: parts of the lap pass close to each other.
	var hint: float = _last_s if _last_s >= 0.0 else _anchor_s
	var s0: float = _track.get_progress(_car.global_position, hint) if hint >= 0.0 else _track.get_progress(_car.global_position)
	# Check every candidate, including the last one (previously it could be used unchecked).
	var s: float = s0 + reset_advance_m
	var block_ahead := _gap_distance(s0)
	var found: bool = false
	for k: int in range(maxi(reset_probe_tries, 0) + 1):
		# A free landing and exit can both be on the far side of an active barrier.
		if block_ahead >= 0.0 and s - s0 >= block_ahead:
			break
		if _reset_exit_free(s):
			found = true
			break
		s += reset_probe_step_m
	if not found:
		# Stay put instead of teleporting into another car. Normal recovery can retry later.
		_clear_pass()
		_shift = 0.0
		_car.input.clear()
		return false
	var c: Vector3 = _track.get_point_at(s)
	var t: Vector3 = _track.get_tangent_at(s)
	var rgt: Vector3 = Vector3(-t.z, 0.0, t.x)
	_clear_pass()
	_shift = 0.0
	_car.reset_to(Transform3D(Basis(rgt, Vector3.UP, -t), c + Vector3.UP * reset_height))
	reset_count += 1
	_last_s = s
	_lane_f = NAN
	return true


func _reset_exit_free(s: float) -> bool:
	for offset: float in [0.0, reset_clear_m]:
		var at_s := s + offset
		var edges := _lane_limits(fposmod(at_s, _track.length))
		if edges.x > 0.0 or edges.y < 0.0 or not _spot_free(_track.get_point_at(at_s)):
			return false
		if is_instance_valid(roadblock) and absf(_wrap_signed(roadblock.progress - at_s)) < reset_clear_m:
			return false
	return true


func _spot_free(p: Vector3) -> bool:
	for other: ArcadeCar in _traffic:
		if other == _car or not is_instance_valid(other):
			continue
		var d: Vector3 = other.global_position - p
		d.y = 0.0
		if d.length() < reset_clear_m:
			return false
	for list: Array in [_obstacles, _static_obstacles]:
		for o: Variant in list:
			if is_instance_valid(o) and o.placed and Vector2(o.global_position.x - p.x, o.global_position.z - p.z).length() < reset_clear_m:
				return false
	return true


## Sensing: every car within sense_range along the line, with its offset from us, its speed and time to
## contact. Fills _near (reused entries, no allocation after the first ticks). Track queries only.
func _sense(s: float, v: float) -> void:
	_near_n = 0
	for other: ArcadeCar in _traffic:
		if other == _car or not is_instance_valid(other):
			continue
		var op: Vector3 = other.global_position
		var so: float = _track.get_progress(op, s)
		var along: float = _wrap_signed(so - s)
		if absf(along) > sense_range:
			continue
		_note(other, false, along, _lateral_at(op, so), maxf(other.forward_speed, 0.0), v)
	for list: Array in [_obstacles, _static_obstacles]:
		for o: Variant in list:
			if not is_instance_valid(o) or not o.placed:
				continue
			var along: float = _wrap_signed(o.s - s)
			var speed: float = o.speed * float(o.dir)  # along the race direction: negative for oncoming cars
			if along < -sense_range or along > sense_range + obstacle_look_s * maxf(v - speed, 0.0):
				continue
			_note(o, true, along, _track.get_lateral_offset(o.global_position, o.s), speed, v)


func _note(car: Node3D, obstacle: bool, along: float, lat: float, speed: float, v: float) -> void:
	if _near_n == _near.size():
		_near.append(NearCar.new())
	var n: NearCar = _near[_near_n]
	_near_n += 1
	n.car = car
	n.obstacle = obstacle
	n.along = along
	n.lat = lat
	n.dl = lat - _lat_me
	n.speed = speed
	var closing: float = v - speed
	n.ttc = maxf(along - car_length, 0.0) / closing if (along > 0.0 and closing > 0.05) else INF


## Index in _near of the nearest car ahead in our lane band, or -1.
func _lead_index() -> int:
	var best: int = -1
	var best_along: float = INF
	var band: float = car_width + lane_margin
	for i: int in _near_n:
		var n: NearCar = _near[i]
		if n.along > 0.0 and absf(n.dl) < band and n.along < best_along:
			best = i
			best_along = n.along
	return best


## Speed cap from the cars ahead in our lane. Gap rule: match the car ahead at follow_gap, more gap allows more speed.
## Time rule: a car ahead closer than ttc_brake in time is matched in speed, unless a pass to a free side is possible.
func _traffic_cap(v: float) -> float:
	_oncoming_ahead = INF
	_follow_brake = 0.0
	_cap_obstacle = false
	var passing: bool = _pass_side != SIDE_NONE
	var limit: float = INF
	var band: float = car_width + lane_margin
	var gap_distance := _gap_distance(_last_s)
	var merging := gap_distance > 0.0 and is_finite(gap_distance)
	for i: int in _near_n:
		var n: NearCar = _near[i]
		# At a single opening, a slower car in the other lane is already our lead.
		var joining := merging and not n.obstacle and n.along > 0.0 and n.along <= gap_distance + Roadblock.CAR_BEHIND_M
		var pass_target := passing and n.car == _pass_car and n.speed >= 0.0 and not joining
		if pass_target and (absf(n.dl) >= car_width or _can_clear_before_contact(n)):
			continue
		if not joining and n == _squeeze and squeeze_yield_ms > 0.0:
			if n.speed - squeeze_yield_ms < limit:
				limit = maxf(n.speed - squeeze_yield_ms, 0.0)
				_cap_obstacle = false
			continue
		var band_n: float = band
		var head_on := false
		if n.obstacle:
			band_n = car_width + obstacle_margin
			# Traffic the steering already takes us clear of (_clamp_lane) does not slow us: braking for a car one
			# lane over gets a rival rear-ended. It does once it is close and still in front of us.
			# A clear target lane does not mean the car has cleared a wide fixed obstacle yet.
			if n.car in _static_obstacles and n.ttc < ttc_brake:
				band_n += obstacle_side_extra
			else:
				if n.speed < 0.0 and n.ttc < look_ahead_time and absf(n.dl) < band_n:
					# The lane command can be clear while the body is still on a collision course.
					var t := _track.get_tangent_at(_last_s)
					var lateral_ms := _car.linear_velocity.dot(Vector3(-t.z, 0.0, t.x))
					head_on = (n.dl - lateral_ms * n.ttc) * signf(n.dl) < band_n
					if head_on and (n.lat - _lane_cmd) * signf(n.dl) >= band_n:
						_oncoming_ahead = minf(_oncoming_ahead, v * n.ttc)
				if not head_on and n.along > follow_range and absf(n.lat - _lane_cmd) >= band_n:
					continue
		if n.along <= 0.0 or (not joining and absf(n.dl) >= band_n):
			continue
		var passable := not joining and not head_on and not passing and _pass_ok and _can_clear_before_contact(n) and _pick_side(n.car, n.dl) != SIDE_NONE
		var cap: float = INF
		var headway: float = 0.0 if n.obstacle else follow_time_s * v  # a gap that is 0.03 s at 200 km/h touches on any speed wobble
		# Launch room: for a few seconds after GO keep a longer gap to a rival ahead, so the launch variance
		# (reaction time, wheelspin) does not put a faster starter into the bumper of the car in front.
		var launch_room: float = start_gap_m if (not n.obstacle and _race_t < start_gap_s) else 0.0
		if n.along <= follow_range + headway + launch_room:
			cap = maxf(n.speed, 0.0) + follow_gain * (n.along - (obstacle_gap if n.obstacle else follow_gap + headway + launch_room))
		if n.ttc < ttc_brake and not passable:
			cap = minf(cap, maxf(n.speed, 0.0))
		# Never a full stop for traffic: it stops for us too (TrafficSystem), and two stopped cars nose to nose
		# never part. Rolling on lets the steering take us round it, or shoves it aside at walking pace.
		if n.obstacle:
			cap = maxf(cap, obstacle_creep_ms)
		# Keep steering past the lead if it brakes. Apply closing-speed braking below
		# without trying to recover a full queue gap midway through the lane change.
		if not pass_target and cap < limit:
			limit = cap
			_cap_obstacle = n.obstacle
		var closing: float = v - n.speed
		# A committed pass needs rolling speed to steer around a stopped car.
		if closing > 0.0 and not passable and not ((n.obstacle or pass_target) and v <= obstacle_creep_ms):
			var stop_decel: float = closing * closing / (2.0 * maxf(n.along - car_length, 0.05))
			# Traffic far ahead is steered round, not braked for: any brake here also shuts the throttle, so a car sensed 100 m before
			# the Taksim tram crawled up to it at 18 km/h and the field queued behind (2026-12-15: 8 s lost by three of six cars).
			if n.obstacle and stop_decel < obstacle_brake_from:
				continue
			_follow_brake = maxf(_follow_brake, stop_decel / follow_decel)
	return limit


## A free lane only helps if the car can move into it before the bumpers meet.
func _can_clear_before_contact(n: NearCar) -> bool:
	return n.car not in _static_obstacles and absf(n.dl) + minf(shift_rate * n.ttc, overtake_shift) >= car_width + lane_margin


## Lane shift state: starts a pass of a slower car ahead, holds the pass, aborts it, or returns to the lane.
func _update_shift(s: float, v: float, delta: float) -> void:
	_cooldown_t = maxf(_cooldown_t - delta * (CRAWL_COOLDOWN_RATE if v < crawl_pass_ms else 1.0), 0.0)
	_zone_curv = _strongest_curv_ahead(s, overtake_range + side_long_range)
	var frozen: bool = (_grid_hold and _race_m < grid_hold_m) or _corner_braking(s, v)
	# Passes start and continue only where the road ahead is not a tight bend (radius above 125 m), unless the car crawls.
	_bend_stop = INF if v < crawl_pass_ms * (1.5 if _pass_side != SIDE_NONE else 1.0) else shift_stop_curvature
	_pass_ok = not frozen and absf(_zone_curv) < _bend_stop and _cooldown_t <= 0.0
	if frozen:
		return  # no lane change at the grid or while braking into a tight bend: the shift holds
	var want: float = 0.0
	if _pass_side != SIDE_NONE:
		want = _continue_pass(s, delta)
	elif _pass_ok:
		var lead: int = _lead_index()
		if lead >= 0:
			var n: NearCar = _near[lead]
			# Traffic is slower than the lap wants, not only slower than we are now: without this a rival that has
			# slowed down to a traffic car's speed (or stopped behind it) would never pull out.
			var slower: bool = n.speed < (_target_speed(s) * skill if n.obstacle or (pass_held and _held) else v) - 1.0
			# An aggressive driver pulls out for a car further ahead or at a smaller closing speed; a patient one waits.
			var pass_range: float = overtake_range * (1.0 + p_aggr_range * _p_aggr)
			var pass_lead: float = pass_lead_s * (1.0 + p_aggr_range * _p_aggr)
			if n.along < maxf(pass_range, pass_lead * maxf(v - n.speed, 0.0)) and slower and _can_clear_before_contact(n):
				var side: int = _pick_side(n.car, n.dl)
				if side != SIDE_NONE:
					_clear_defence()  # a pass ends the cover move: left set, the cover read as held (and blocked a re-cover) for the whole pass
					_pass_side = side
					_pass_car = n.car
					_pass_anchor = _lat_me
					_pass_t = 0.0
					want = float(side) * overtake_shift
	if _pass_side == SIDE_NONE and defence_shift > 0.0:  # off by default: the base path does no defence work
		want = _defence_shift(v, delta)
	# Moving out of the lane is damped by the bend curvature (none here: the pass is refused above);
	# returning to the lane is always at full rate, so a shift is never held into a bend.
	_shift = move_toward(_shift, want, shift_rate * delta)


## One tick of a pass in progress. Returns the wanted shift. Ends the pass when the car is behind us,
## aborts it (back behind the car) when the target side fills or the pass runs too long.
func _continue_pass(s: float, delta: float) -> float:
	_pass_t += delta
	if not is_instance_valid(_pass_car):
		_clear_pass()
		return 0.0
	var along_b: float = _wrap_signed(_track.get_progress(_pass_car.global_position, s) - s)
	if along_b < -side_long_range:
		_clear_pass()  # passed: back to the lane
		return 0.0
	var bend: bool = absf(_zone_curv) >= _bend_stop
	if _pass_t >= pass_timeout_s or (_pass_t >= pass_commit_s and (bend or not _side_free(_pass_side, _pass_anchor, _pass_car))):
		_clear_pass()
		_cooldown_t = pass_cooldown_s  # abort: fall back behind
		return 0.0
	return float(_pass_side) * overtake_shift


## Defence: a faster car behind in our lane, not yet alongside, gets one lateral move toward the side it will
## use: its own side when it is offset, else the inside of the bend ahead. It starts while the attacker is still
## outside the alongside window, so the lane clamp does not cancel the move before it is made, and is held until
## the attacker is nearly alongside (then released, no blocking into contact) or the hold time is up. A driver's
## defence appetite lengthens the window and the hold.
func _defence_shift(v: float, delta: float) -> float:
	if _defend_side != SIDE_NONE:
		_defend_t += delta
		var held: NearCar = _near_car(_defend_car) if is_instance_valid(_defend_car) else null
		if held == null or held.along > -car_length * DEFENCE_RELEASE_SHARE or _defend_t >= defence_hold_s * (1.0 + 0.3 * _p_def) or absf(_zone_curv) >= corner_hold_curvature:
			_clear_defence()
			return 0.0
		return float(_defend_side) * defence_shift
	# Same bend gate as the release above: a start the next tick would release flickers the cover.
	if absf(_zone_curv) >= minf(shift_stop_curvature, corner_hold_curvature):
		return 0.0
	var band: float = car_width + lane_margin
	for i: int in _near_n:
		var n: NearCar = _near[i]
		var reach: float = defence_range_m + 4.0 * _p_def + minf(side_lead_s * maxf(n.speed - v, 0.0), SIDE_LEAD_MAX_M)
		if n.along > -car_length or n.along <= -reach or n.speed <= v + 0.5 or absf(n.dl) >= band:
			continue
		var side: int = 1 if n.dl > 0.0 else -1
		if absf(n.dl) < COVER_MIN_DL_M:
			side = _inside_side()
			if side == SIDE_NONE or not _side_passable(side, _lat_me, n.car):
				continue  # centred attacker on a straight: no line to cover, and a blind sidestep is a shunt
		if not _side_passable(side, _lat_me, n.car):
			continue
		_defend_car = n.car
		_defend_side = side
		_defend_t = 0.0
		return float(side) * defence_shift
	return 0.0


## Lateral shift currently commanded by the defence move (metres, positive = right); 0 when not defending.
func get_defence_shift() -> float:
	return _shift if _defend_side != SIDE_NONE else 0.0


func _near_car(car: Node3D) -> NearCar:
	for i: int in _near_n:
		if _near[i].car == car:
			return _near[i]
	return null


func _clear_defence() -> void:
	_defend_side = SIDE_NONE
	_defend_car = null
	_defend_t = 0.0


func _clear_pass() -> void:
	_pass_side = SIDE_NONE
	_pass_car = null
	_pass_t = 0.0


## Side for passing the car at lateral offset dl (relative to us): the side away from it first. SIDE_NONE if neither is passable.
## An aggressive personality goes for the inside of the bend ahead when both sides are free (a real dive, not
## only the polite side away from the blocker); everyone else keeps the base choice.
func _pick_side(blocker: Node3D, dl: float) -> int:
	var prefer: int = -1 if dl >= 0.0 else 1
	if personality and _p_aggr > 0.15:
		var inside: int = _inside_side()
		if inside != SIDE_NONE and _side_passable(inside, _lat_me, blocker):
			return inside
	if _side_passable(prefer, _lat_me, blocker):
		return prefer
	if _side_passable(-prefer, _lat_me, blocker):
		return -prefer
	return SIDE_NONE


## Side of the inside of the bend ahead (positive curvature turns right, so the inside is +lateral), or SIDE_NONE
## when the road ahead is straight.
func _inside_side() -> int:
	var s: float = _last_s if _last_s >= 0.0 else 0.0
	var k: float = _strongest_curv_ahead(s, PASS_INSIDE_LOOK_M)
	if absf(k) < bend_bias_start * 0.5:
		return SIDE_NONE
	return 1 if k > 0.0 else -1


## A pass to this side may start: the target offset keeps kerb_margin from the kerb, and the side is free for
## the whole manoeuvre. (The bend check is in _update_shift: no pass while the zone ahead is a bend at shift_stop_curvature or tighter.)
func _side_passable(side: int, anchor: float, blocker: Node3D) -> bool:
	var target := anchor + float(side) * overtake_shift
	if absf(target) > _track.width * 0.5 - kerb_margin:
		return false
	if _last_s >= 0.0 and _car.forward_speed < crawl_pass_ms:
		var exit := _track.get_kerb_span(_last_s + side_long_range)
		if target < exit.x + kerb_margin or target > exit.y - kerb_margin:
			return false
	return _side_free(side, anchor, blocker)


## True when no sensed car other than `exclude` is on the target side: its centre would be closer than
## car_width + side_clearance to the target offset, within the manoeuvre window (behind to ahead).
func _side_free(side: int, anchor: float, exclude: Node3D) -> bool:
	var target: float = anchor + float(side) * overtake_shift
	var need: float = car_width + _clearance()
	var crawling: bool = _car.forward_speed < crawl_pass_ms
	for i: int in _near_n:
		var n: NearCar = _near[i]
		if n.car == exclude:
			continue
		# Traffic that reaches us within obstacle_look_s is in the window however far ahead it is: an oncoming car closes at both
		# speeds (the 27 m window is 0.5 s at 140 + 45 km/h), and a pass that had pulled out toward it left the rival ahead unbraked for.
		if n.along < -(side_long_range + SIDE_BEHIND_M) or (n.along > overtake_range + side_long_range and not (n.obstacle and n.ttc < obstacle_look_s)):
			continue
		if crawling and n.along > 0.0 and not n.obstacle and n.speed > _car.forward_speed + CRAWL_LEAVING_MS:
			continue  # a rival pulling away from a crawling car is gone before the pass reaches its place
		if absf(n.lat - target) < need:
			return false
	return true


## Lane target kept clear of cars alongside: never steer toward a car that overlaps longitudinally, and keep
## side_clearance from it. Then the kerb limit (edge_margin inside the kerb line).
func _clearance() -> float:
	return side_clearance + side_clearance_per_ms * maxf(_car.forward_speed, 0.0)


func _gap_distance(s: float) -> float:
	if not is_instance_valid(roadblock):
		return INF
	var ahead := _wrap_signed(roadblock.progress - s)
	if ahead < -(Roadblock.CAR_BEHIND_M + 5.0) or ahead > Roadblock.AHEAD_M[-1]:
		return INF
	return ahead


func _clamp_lane(lane: float) -> float:
	var gap_distance := _gap_distance(_last_s)
	var need: float = car_width + _clearance()
	var need_o: float = need + obstacle_side_extra  # a traffic car does not move over for us: the pass keeps more room
	var l: Vector2 = _lane_limits(_last_s)
	if is_finite(gap_distance) and gap_distance > car_length and (lane < l.x or lane > l.y):
		# Inside braking distance a rail strike leaves no time to realign with a wider opening.
		var speed := maxf(_car.forward_speed, 0.0)
		if speed * speed >= 2.0 * _brake_decel() * gap_distance:
			lane = move_toward(clampf(lane, l.x, l.y), (l.x + l.y) * 0.5, maxf(kerb_margin - edge_margin, 0.0))
	var lo: float = -INF  # limits from the rivals alongside
	var hi: float = INF
	var lo_car: NearCar = null
	var hi_car: NearCar = null
	var lo_o: float = -INF  # limits from traffic: it does not move over, so these stand whatever the rivals do
	var hi_o: float = INF
	var lo_n: NearCar = null
	var hi_n: NearCar = null
	for i: int in _near_n:
		var n: NearCar = _near[i]
		# A car that closes on us (or that we close on) is alongside sooner: at 200 km/h a 29 m/s gap closes the 7 m window in 0.24 s,
		# too late for a 2.5 m/s lane move, and the steer toward each other ended side by side (1.9 m apart).
		var window: float = side_long_range
		# Queue at the single opening. Keep side separation, but do not steer around a future overlap.
		if not n.obstacle and gap_distance <= Roadblock.APPROACH_CLEARANCE_M:
			window = minf(window, car_length)
		elif not n.obstacle and side_lead_s > 0.0 and absf(n.dl) >= car_width * 0.5:  # in line: the follow and pass logic answers, not a hard sidestep
			window += minf(side_lead_s * maxf((n.speed - _car.forward_speed) if n.along < 0.0 else (_car.forward_speed - n.speed), 0.0), SIDE_LEAD_MAX_M)
		var ahead: bool = absf(n.along) >= window
		if ahead:
			if not n.obstacle or (n.ttc >= obstacle_look_s and (n.along < 0.0 or n.along > sense_range or n.speed != 0.0)):  # something standing still is cleared by distance too: a slow car has time, but the lane must be open when it gets there
				continue
		elif n.obstacle and n.along > 0.0 and absf(n.dl) < car_width:
			# Traffic in front of our nose is a car ahead however close it is. Read as a car alongside, it told us to stay on our
			# side of its centre: nose to nose with an oncoming car by the left rail that side is the rail, and the car never came
			# out (pursuit_wharf_survive: 16 km/h beside the guard rail until the stuck rule; pursuit_harbour_chase the same).
			ahead = true
		if ahead:
			# A pass beyond the exit must not steer us into the barrier. Braking still sees all traffic.
			if n.along > gap_distance + Roadblock.APPROACH_CLEARANCE_M:
				var arrival := maxf(gap_distance, 0.0) / maxf(_car.forward_speed, Roadblock.MIN_APPROACH_MS)
				# In the braking window require the full car to clear the exit before opposing traffic arrives.
				var margin := Roadblock.exit_margin(n.speed)
				if n.speed < 0.0 and arrival <= Roadblock.BRAKING_S:
					margin = Roadblock.APPROACH_CLEARANCE_M + car_length
				if n.along - gap_distance + n.speed * arrival > margin:
					continue
			# Traffic ahead: go by on the side that has road (its lane is by the kerb), whichever side of it we are on.
			var left_ok: bool = n.lat - need_o >= l.x
			var right_ok: bool = n.lat + need_o <= l.y
			var go_left: bool = n.dl >= 0.0  # no road on either side: stay on the side we are on
			if left_ok != right_ok:
				go_left = left_ok
			var clearance := need_o
			if n.speed < 0.0 and n.ttc < ttc_brake and _track != null:
				# On a bend the body can still be sliding into traffic while the target is clear.
				var t := _track.get_tangent_at(_last_s)
				var lateral_ms := _car.linear_velocity.dot(Vector3(-t.z, 0.0, t.x))
				var closing_ms := lateral_ms if go_left else -lateral_ms
				clearance += clampf(closing_ms * look_ahead_time, 0.0, car_width)
			if go_left and n.lat - clearance < hi_o:
				hi_o = n.lat - clearance
				hi_n = n
			elif not go_left and n.lat + clearance > lo_o:
				lo_o = n.lat + clearance
				lo_n = n
			continue
		if n.obstacle:
			if n.dl >= 0.0:
				if _lat_me + n.dl - need < hi_o:
					hi_o = _lat_me + n.dl - need
					hi_n = n
			elif _lat_me + n.dl + need > lo_o:
				lo_o = _lat_me + n.dl + need
				lo_n = n
			continue
		if n.dl >= 0.0:
			if _lat_me + n.dl - need < hi:
				hi = _lat_me + n.dl - need
				hi_car = n
		else:
			if _lat_me + n.dl + need > lo:
				lo = _lat_me + n.dl + need
				lo_car = n
	# Traffic on both sides with less room between than both clearances ask for (two lanes of traffic on a 10 m street, where
	# the clearances overlap above 13 m/s): the oncoming car keeps its clearance and the other one is the car we may end up
	# behind (_traffic_cap follows it); two of a kind share the shortfall. The old answer was to hold the current offset, which
	# is no target at all: the car kept whatever sideways drift it had, and on the long right-hand bend of the Bosphorus street
	# that took it into the oncoming lane at full throttle (pursuit_harbour_chase: head-on at 119 and 135 km/h, spun, stuck).
	if lo_o > hi_o:
		var mid: float = (lo_o + hi_o) * 0.5
		if (lo_n.speed < 0.0) != (hi_n.speed < 0.0):
			mid = lo_o if lo_n.speed < 0.0 else hi_o
		lo_o = mid
		hi_o = mid
	var out: float = lane
	if lo > hi:
		out = _lat_me  # rivals on both sides: hold the current offset
	else:
		out = clampf(out, lo, hi)
	# Where a rival's clearance and a traffic car's cannot both be kept, the traffic limit stands: a rival moves over or
	# is given the place (below), a traffic car does neither.
	out = clampf(out, lo_o, hi_o)
	# A rival alongside and ahead whose clearance would put us beyond the road edge, or into the room a traffic car needs: we
	# cannot keep it, so we drop back behind it (_traffic_cap). Held there, Bogaz "Mert" rode the kerb 11 s beside "Selim", who
	# ran 1.5 m wide of its own lane (probe r10).
	_squeeze = null
	if lo <= hi:
		if hi_car != null and hi < maxf(l.x, lo_o) and hi_car.along > 0.0:
			_squeeze = hi_car
		elif lo_car != null and lo > minf(l.y, hi_o) and lo_car.along > 0.0:
			_squeeze = lo_car
	return clampf(out, l.x, l.y)


## Lane limits: edge_margin inside the real road edges (Track.get_road_span) where the road is narrower than track.width.
## The flat +-(width/2 - margin) put the target 0.6 m inside the left wall on 10 m Bosphorus streets (wall rub, then a
## nose-to-nose stop with oncoming traffic; day reel 2026-12-11). Cached per SPAN_BUCKET_M: CityBuilder scans the centreline.
func _lane_limits(s: float) -> Vector2:
	if _track == null or s < 0.0:
		return Vector2(-_lane_limit, _lane_limit)
	var k: int = int(s / SPAN_BUCKET_M)
	if not _span_cache.has(k):
		var sp := Vector2(-INF, INF)
		for f: float in [0.0, 0.5, 1.0]:  # the tightest of start, middle and end: a narrowing inside the bucket is not missed
			var q: Vector2 = _track.get_road_span((float(k) + f) * SPAN_BUCKET_M)
			sp = Vector2(maxf(sp.x, q.x), minf(sp.y, q.y))
		var lo: float = maxf(-_lane_limit, sp.x + edge_margin)
		var hi: float = minf(_lane_limit, sp.y - edge_margin)
		# On the inside, lane offset subtracts from the corner radius. Reserve steering
		# lock before turn-in so a squeezed car yields instead of crossing the apex.
		if _car != null and _car.spec != null:
			var radius := _car.spec.wheelbase / maxf(0.001, tan(deg_to_rad(_car.spec.steer_angle_low_deg))) + 0.5 * car_width
			for i in ceili(2.0 * look_ahead_min / SPAN_BUCKET_M) + 1:
				var bend := _track.get_curvature(float(k + i) * SPAN_BUCKET_M)
				if absf(bend) * (radius + _lane_limit) <= 1.0:
					continue
				var room := maxf(0.0, 1.0 / absf(bend) - radius)
				if bend > 0.0:
					hi = minf(hi, maxf(lo, room))
				else:
					lo = maxf(lo, minf(hi, -room))
		_span_cache[k] = Vector2(lo, hi) if lo <= hi else Vector2.ONE * (sp.x + sp.y) * 0.5
	return _span_cache[k]


## True while the road ahead brakes hard into a bend: target speed at corner_hold_m ahead is below our speed and
## the curvature in that stretch reaches corner_hold_curvature. Lane changes are frozen then (rule e).
func _corner_braking(s: float, v: float) -> bool:
	if _track.get_target_speed(s + corner_hold_m) > v - CORNER_BRAKE_MS:
		return false
	return absf(_strongest_curv_ahead(s, corner_hold_m)) >= corner_hold_curvature


## Signed curvature of largest magnitude from s to s + dist, sampled every CORNER_SAMPLE_M.
func _strongest_curv_ahead(s: float, dist: float) -> float:
	var best: float = 0.0
	var d: float = 0.0
	while d <= dist:
		var k: float = _track.get_curvature(s + d)
		if absf(k) > absf(best):
			best = k
		d += CORNER_SAMPLE_M
	return best


## Target speed factor: up to +rubber_band_max when the reference car is far ahead of us, down to
## -rubber_band_max when we are far ahead. Uses race distance, so laps count. Never raises the top speed (checked in _drive).
## Early-race pack effect on the target speed (1 = none). A rival well ahead of the reference car is held back, one well
## behind it is helped, both fading out between pack_full_s and pack_end_s after GO. Speed only: no car is ever moved.
func get_pack_factor() -> float:
	var amount: float = _pack_amount()
	if amount <= 0.0:
		return 1.0
	if _reference_gap < 0.0:
		return 1.0 if leader_ease_max > 0.0 else 1.0 - pack_lead_slow * amount  # the bounded leader ease is the only cut of a leader
	return 1.0 + pack_chase_boost * amount


## Throttle scale (1 = none) of a rival that is well ahead of the player in the early race. The launch and the first straights
## are power-limited, so the target speed alone does not hold a quicker car back: its throttle is eased instead.
func get_pack_throttle() -> float:
	if _reference_gap >= 0.0 or pack_lead_throttle <= 0.0:
		return 1.0
	return 1.0 - pack_lead_throttle * _pack_amount()


## 0..1 strength of the early-race pack effect: how far the reference car is beyond pack_free_m, faded out by time since GO.
func _pack_amount() -> float:
	if not _has_reference or _race_t >= pack_end_s or (pack_lead_slow <= 0.0 and pack_chase_boost <= 0.0):
		return 0.0
	var fade: float = 1.0 - clampf((_race_t - pack_full_s) / maxf(pack_end_s - pack_full_s, 0.01), 0.0, 1.0)
	return clampf((absf(_reference_gap) - pack_free_m) / maxf(pack_span_m, 0.01), 0.0, 1.0) * fade


## A rival behind a player who is not leading is hunting when the hunt is on (hunt_gain) and RaceManager flagged it.
func _hunting() -> bool:
	return hunt_gain > 0.0 and hunt and not chase_leader and _race_t >= hunt_from_s


## Directive #055 B: the leader ease. Call once per physics tick. It switches on above leader_ease_from_m ahead of the player, off
## below leader_ease_release_m, never in the last leader_ease_end_m of the race, and moves by leader_ease_max / leader_ease_ramp_s
## per second (so a full ease takes at least leader_ease_ramp_s to build and to go).
func tick_leader_ease(delta: float) -> void:
	var cap: float = minf(leader_ease_max, LEADER_EASE_LIMIT)
	if cap <= 0.0:
		_ease = 0.0
		return
	var ahead: float = -_reference_gap if _has_reference else 0.0
	if ahead > leader_ease_from_m:
		_ease_on = true
	elif ahead < leader_ease_release_m:
		_ease_on = false
	var target: float = cap if (_ease_on and _race_left_m > maxf(leader_ease_end_m, LEADER_EASE_END_MIN_M)) else 0.0
	_ease = move_toward(_ease, target, cap / maxf(leader_ease_ramp_s, LEADER_EASE_RAMP_MIN_S) * delta)


func get_rubber_band() -> float:
	if not _has_reference or rubber_band_gap <= 0.0:
		return 1.0
	if chase_leader and _reference_gap > 0.0:
		var help: float = 1.0 if _attack_t > 0.0 else clampf((_reference_gap - chase_free_m) / maxf(chase_free_m, 0.01), 0.0, 1.0)
		return 1.0 + maxf(chase_speed / maxf(skill, 0.01) - 1.0, 0.0) * help
	if lead_ease_max > 0.0 and _reference_gap < 0.0:
		return 1.0 - lead_ease_max * clampf((-_reference_gap - lead_ease_gap) / maxf(lead_ease_gap, 0.01), 0.0, 1.0)
	if leader_ease_max > 0.0 and _reference_gap < 0.0:
		return 1.0 - _ease
	var amount: float = clampf((absf(_reference_gap) - rubber_band_gap) / rubber_band_gap, 0.0, 1.0)
	var band: float = 1.0 - rubber_band_max * amount
	if _reference_gap > 0.0:
		band = 1.0 + rubber_band_max * amount
		if _hunting() and _reference_gap < hunt_range_m:
			var help: float = clampf((hunt_range_m - _reference_gap) / 10.0, 0.0, 1.0) * clampf((_reference_gap - chase_free_m) / maxf(chase_free_m, 0.01), 0.0, 1.0)
			band = maxf(band, 1.0 + minf(hunt_gain, 1.0) * maxf(minf(chase_speed, minf(hunt_cap, 1.0)) / maxf(skill, 0.01) - 1.0, 0.0) * help)
	return band


## Lane bias toward the inside of a tight bend (curvature positive = right turn, so the inside is +lateral).
func _bend_bias(s: float) -> float:
	var k: float = _track.get_curvature(s)
	var amount: float = clampf((absf(k) - bend_bias_start) / (bend_bias_full - bend_bias_start), 0.0, 1.0)
	return signf(k) * amount * bend_bias_m


## True when the road stays under nitro_max_curvature for nitro_look_m ahead of s (sampled every 10 m).
func _straight_ahead(s: float) -> bool:
	var d: float = 0.0
	var limit: float = lerpf(nitro_max_curvature, maxf(nitro_max_curvature, CHASE_NITRO_CURVATURE), _chase)
	while d <= nitro_look_m:
		if absf(_track.get_curvature(s + d)) >= limit:
			return false
		d += 10.0
	return true


func _lateral_at(world: Vector3, s: float) -> float:
	var c: Vector3 = _track.get_point_at(s)
	var t: Vector3 = _track.get_tangent_at(s)
	return Vector3(world.x - c.x, 0.0, world.z - c.z).dot(Vector3(-t.z, 0.0, t.x))


## Signed distance along the loop, wrapped into half a lap either way.
func _wrap_signed(d: float) -> float:
	var half: float = _track.length * 0.5
	return fposmod(d + half, _track.length) - half


## Smooth noise in -1..1 from two sines with a per-driver phase.
func _noise(index: int) -> float:
	var p: float = _phase[index]
	var w: float = noise_rate * _time
	return NOISE_MAIN_WEIGHT * sin(w + p) + (1.0 - NOISE_MAIN_WEIGHT) * sin(NOISE_HARMONIC * w + NOISE_PHASE_STEP * p)


