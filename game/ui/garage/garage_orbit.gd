class_name GarageOrbit
extends RefCounted
## Orbit camera state for the garage: yaw, pitch and distance around a target. Drags and zoom set targets,
## which are smoothed and carry a little inertia. Preset views ease from the current pose to a fixed one.
## No nodes here: garage.gd reads camera_position() and looks at target. Limits come from garage_layout.json.

const PRESETS: Dictionary = {
	"rear": {"yaw": 0.0, "pitch": 5.0, "dist": 6.3},
	"top": {"yaw": 1.5707963, "pitch": 80.0, "dist": 7.2},
	"front": {"yaw": 3.14159265, "pitch": 7.0, "dist": 6.3},
	"side": {"yaw": 1.5707963, "pitch": 8.0, "dist": 7.2},
	"rear34": {"yaw": 0.45, "pitch": 8.0, "dist": 6.6},
	"overview": {"yaw": -2.45, "pitch": 3.5, "dist": 5.0},  ## STREET EMPIRE studio, 38 deg lens: the fit (garage.gd) sets the distance: the car fills ~55 % of the width
}
const DEFAULT_FOV: float = 46.0
const PRESET_SECONDS: float = 0.9
const DRAG_RAD_PER_PX: float = 0.008
const DRAG_DEG_PER_PX: float = 0.12
const INERTIA_DECAY: float = 4.0  ## 1/s, how fast a flick slows down
const SMOOTH_RATE: float = 10.0  ## 1/s, how fast the current pose follows the target
const IDLE_START_S: float = 4.0  ## seconds without input before the turntable starts to turn
const FIT_MARGIN: float = 1.0  ## air left and right of the car inside the free band (1.06 let the near end of a 5 m car, larger in perspective, reach the stat numbers)

## Fit of the preset views to the car and the screen (set by garage.gd; band_per_m 0 = no fit, the preset distances
## as written). car_size: body width and length in metres. band_per_m: width of the free band between the stat
## column and the right panel, in metres per metre of camera distance.
var car_size: Vector2 = Vector2.ZERO
var band_per_m: float = 0.0
const PHONE_PRESET_K: float = 0.94  ## phone: the free band is wide enough for a closer car (55-60 % of the frame)
## Fitted preset distances by view name (garage.gd measures the car's screen box against the HUD's free rect); they
## replace the band model above when set.
var view_dist: Dictionary = {}
## Fitted yaw, pitch (deg) and fov (deg) by view name where garage.gd's fit chose them for the screen (view -> Dictionary); a
## view without an entry keeps PRESETS.
var view_pose: Dictionary = {}

var target: Vector3 = Vector3(0.0, 0.7, 0.0)
var min_dist: float = 3.2
var max_dist: float = 5.4
var min_pitch: float = -2.0
var max_pitch: float = 82.0
var fov: float = DEFAULT_FOV  ## vertical, degrees: front and rear use a longer lens (smaller fov) so the car fills more of the width
var yaw: float = -2.5
var pitch: float = 12.0
var dist: float = 4.6

var _yaw_t: float = -2.5
var _pitch_t: float = 12.0
var _dist_t: float = 4.6
var _from_fov: float = DEFAULT_FOV
var _to_fov: float = DEFAULT_FOV
## Idle cinematic drift on top of the pose (x yaw rad, y pitch deg, z dist fraction): fades in after IDLE_START_S with no input,
## out at once on a touch, and never moves while a preset eases. garage.gd adds it to the camera, not to the fitted pose.
const SWAY_YAW_RAD: float = 0.05
const SWAY_PITCH_DEG: float = 0.9
const SWAY_DIST: float = 0.018
const SWAY_PERIOD_S: float = 19.0
var sway: Vector3 = Vector3.ZERO
var _sway_t: float = 0.0
var _sway_gain: float = 0.0
var _yaw_vel: float = 0.0
var _pitch_vel: float = 0.0
var _idle: float = 0.0
var _preset_active: bool = false
var is_free: bool = false  ## the user has orbited or zoomed since the last preset or jump
var _preset_t: float = 0.0
var _from: Vector3 = Vector3.ZERO
var _to: Vector3 = Vector3.ZERO


## Reads camera_orbit from garage_layout.json (already parsed). Missing keys keep the defaults above.
func configure(layout: Dictionary) -> void:
	var o: Dictionary = layout.get("camera_orbit", {})
	if o.has("target"):
		var t: Array = o["target"]
		target = Vector3(float(t[0]), float(t[1]), float(t[2]))
	min_dist = float(o.get("min_distance_m", min_dist))
	max_dist = float(o.get("max_distance_m", max_dist))
	min_pitch = float(o.get("min_pitch_deg", min_pitch))
	max_pitch = float(o.get("max_pitch_deg", max_pitch))
	set_pose(yaw, pitch, dist)


static func clamp_pitch(p: float, lo: float, hi: float) -> float:
	return clampf(p, lo, hi)


static func clamp_dist(d: float, lo: float, hi: float) -> float:
	return clampf(d, lo, hi)


## Jumps to a pose at once (clamped). Cancels any preset transition.
func set_pose(y: float, p: float, d: float, f: float = -1.0) -> void:
	if f > 0.0:
		fov = f
	yaw = y
	pitch = clamp_pitch(p, min_pitch, max_pitch)
	dist = clamp_dist(d, min_dist, max_dist)
	_yaw_t = yaw
	_pitch_t = pitch
	_dist_t = dist
	_yaw_vel = 0.0
	_pitch_vel = 0.0
	_preset_active = false
	is_free = false


## Starts an eased transition to a named preset. Returns false for an unknown name.
func go_preset(name: String) -> bool:
	if not PRESETS.has(name):
		return false
	var p: Dictionary = preset_pose(name)
	_from = Vector3(yaw, pitch, dist)
	_to = Vector3(float(p["yaw"]), float(p["pitch"]), float(p["dist"]))
	_from_fov = fov
	_to_fov = float(p["fov"])
	_preset_t = 0.0
	_preset_active = true
	is_free = false
	_yaw_vel = 0.0
	_pitch_vel = 0.0
	touch()
	return true


func is_preset_moving() -> bool:
	return _preset_active


## Pose a named preset ends at, after clamping. Empty dictionary for an unknown name.
func preset_pose(name: String) -> Dictionary:
	if not PRESETS.has(name):
		return {}
	var p: Dictionary = PRESETS[name]
	var v: Dictionary = view_pose.get(name, {})
	var yaw_v: float = float(v.get("yaw", p["yaw"]))
	var pitch_v: float = float(v.get("pitch", p["pitch"]))
	return {
		"yaw": yaw_v,
		"pitch": clamp_pitch(pitch_v, min_pitch, max_pitch),
		"fov": float(v.get("fov", DEFAULT_FOV)),
		"dist": clamp_dist(float(view_dist[name]) if view_dist.has(name) else maxf(float(p["dist"]) * (PHONE_PRESET_K if MSTheme.phone else 1.0), fit_dist(yaw_v)), min_dist, max_dist),
	}


## Camera distance at which the car, seen from yaw y, is as wide as the free band (0 when no fit is set). A 5.4 m
## saloon at the 4 m coupe's distance ran under the right panel and over the stat numbers.
func fit_dist(y: float) -> float:
	if band_per_m <= 0.0:
		return 0.0
	return (car_size.y * absf(sin(y)) + car_size.x * absf(cos(y))) * FIT_MARGIN / band_per_m


## One drag step in screen pixels (positive x moves the content right). Cancels a preset transition.
func drag(px: Vector2) -> void:
	_preset_active = false
	is_free = true
	var dy: float = -px.x * DRAG_RAD_PER_PX
	var dp: float = px.y * DRAG_DEG_PER_PX
	_yaw_t += dy
	_pitch_t = clamp_pitch(_pitch_t + dp, min_pitch, max_pitch)
	_yaw_vel = dy * 60.0
	_pitch_vel = dp * 60.0
	touch()


## Keyboard and pad orbit: moves the yaw and pitch targets directly (radians and degrees). Cancels a preset.
func nudge(dyaw: float, dpitch_deg: float) -> void:
	_preset_active = false
	is_free = true
	_yaw_t += dyaw
	_pitch_t = clamp_pitch(_pitch_t + dpitch_deg, min_pitch, max_pitch)
	touch()


## Multiplies the distance target. factor below 1 zooms in. Cancels a preset transition.
func zoom(factor: float) -> void:
	_preset_active = false
	is_free = true
	_dist_t = clamp_dist(_dist_t * factor, min_dist, max_dist)
	touch()


## The framing check (garage.gd) moved the camera: current distance and its target both jump to d, so a pinch or wheel
## past a limit does not wind up, and a preset in flight keeps its pose.
func set_dist_now(d: float) -> void:
	dist = d
	_dist_t = d


func touch() -> void:
	_idle = 0.0


func idle_seconds() -> float:
	return _idle


func is_idle_spinning() -> bool:
	return _idle >= IDLE_START_S


func step(delta: float) -> void:
	_idle += delta
	var calm: bool = is_idle_spinning() and not _preset_active and Settings.reduced_motion != "off"
	_sway_gain = lerpf(_sway_gain, 1.0 if calm else 0.0, 1.0 - exp(-(0.5 if calm else 6.0) * delta))
	_sway_t += delta
	var ph: float = TAU * _sway_t / SWAY_PERIOD_S
	sway = Vector3(sin(ph) * SWAY_YAW_RAD, sin(ph * 0.7 + 1.1) * SWAY_PITCH_DEG, sin(ph * 0.5 + 0.4) * SWAY_DIST) * _sway_gain
	if _preset_active:
		_preset_t = minf(_preset_t + delta / PRESET_SECONDS, 1.0)
		var e: float = smoothstep(0.0, 1.0, _preset_t)
		yaw = lerpf(_from.x, _to.x, e)
		pitch = lerpf(_from.y, _to.y, e)
		dist = lerpf(_from.z, _to.z, e)
		fov = lerpf(_from_fov, _to_fov, e)
		if _preset_t >= 1.0:
			_preset_active = false
			set_pose(_to.x, _to.y, _to.z, _to_fov)
		return
	var decay: float = exp(-INERTIA_DECAY * delta)
	_yaw_t += _yaw_vel * delta
	_pitch_t = clamp_pitch(_pitch_t + _pitch_vel * delta, min_pitch, max_pitch)
	_yaw_vel *= decay
	_pitch_vel *= decay
	var k: float = 1.0 - exp(-SMOOTH_RATE * delta)
	yaw = lerp_angle(yaw, _yaw_t, k)
	pitch = lerpf(pitch, _pitch_t, k)
	dist = lerpf(dist, _dist_t, k)


## Camera position in world space for the current pose.
func camera_position() -> Vector3:
	var p: float = deg_to_rad(pitch)
	var cp: float = cos(p)
	return target + Vector3(sin(yaw) * cp, sin(p), cos(yaw) * cp) * dist
