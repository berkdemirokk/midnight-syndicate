class_name CarSpec
extends Resource
## Every tunable number of a car. Starting values are for the Noctra Sable R.
## Units: metres, kilograms, seconds, newtons. Angles in degrees unless the name says rad.
## Dimensions per CAR_01_BRIEF.md and CAR_01_BODY_SURFACE_SPEC.md

@export var display_name: String = "Noctra Sable R"

@export_group("Chassis")
@export var mass_kg: float = 1320.0
@export var wheelbase: float = 2.66
@export var track_front: float = 1.66
@export var track_rear: float = 1.64
@export var wheel_radius_front: float = 0.335
@export var wheel_radius_rear: float = 0.35
@export var center_of_mass_height: float = 0.32  ## metres above ground at rest
@export var weight_front: float = 0.44  ## static front axle share (mid-engine)

@export_group("Suspension")
@export var suspension_rest: float = 0.32  ## unloaded mount-to-ground ray length in m
@export var suspension_travel: float = 0.16  ## compression and droop limit in m
@export var spring_stiffness: float = 62000.0  ## N/m per wheel
@export var spring_damping: float = 5200.0  ## N*s/m per wheel
@export var anti_roll: float = 9000.0  ## N/m per axle
@export var bump_stop_stiffness: float = 250000.0  ## extra N/m beyond full compression
@export var max_spring_force: float = 24000.0  ## N per wheel, clamp

@export_group("Engine")
@export var top_speed_kmh: float = 286.0
@export var engine_force: float = 13500.0  ## peak drive force in N (arcade, not real torque)
@export var engine_force_curve: Curve  ## x = speed/top_speed 0..1, y = force multiplier
@export var reverse_speed_kmh: float = 45.0
@export var reverse_force_share: float = 0.5  ## reverse drive as a fraction of engine_force
@export var nitro_force_mult: float = 1.55
@export var nitro_top_speed_mult: float = 1.16
@export var nitro_capacity_s: float = 3.2
@export var nitro_refill_passive: float = 0.035  ## fraction per second
@export var nitro_refill_drift: float = 0.16  ## fraction per second while drifting
@export var nitro_min_to_start: float = 0.15

@export_group("Arcade assists")
@export var airborne_gravity_mult: float = 1.6  ## gravity multiplier while no wheel touches
@export var air_control_torque: float = 1500.0  ## N*m yaw torque per unit steer while airborne
@export var upright_stiffness: float = 15000.0  ## N*m per rad of tilt
@export var upright_damping: float = 3000.0  ## N*m*s per rad/s of tilt rate
@export var air_pitch_align: float = 0.0  ## N*m per rad: nose follows the flight path while airborne
@export var air_ang_damp: float = 0.0  ## N*m*s per rad/s of spin while airborne
@export var hit_min_impulse: float = 1500.0  ## contact impulse (N*s per tick) that emits hit
@export var max_contacts_reported: int = 8  ## body contacts read per tick for the hit signal

## Default engine torque curve (x = rpm / redline), used by the gearbox when a spec has none.
static func make_default_torque_curve() -> Curve:
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.4))
	curve.add_point(Vector2(0.13, 0.45))
	curve.add_point(Vector2(0.35, 0.8))
	curve.add_point(Vector2(0.55, 1.0))
	curve.add_point(Vector2(0.75, 0.95))
	curve.add_point(Vector2(0.88, 0.82))
	curve.add_point(Vector2(1.0, 0.66))
	return curve


## Default engine force curve, used when a spec has none. Keep in step with specs/noctra_sable.tres
## (test_vehicle checks that they match).
static func make_default_force_curve() -> Curve:
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 1.0))
	curve.add_point(Vector2(0.2, 0.92))
	curve.add_point(Vector2(0.4, 0.75))
	curve.add_point(Vector2(0.6, 0.5))
	curve.add_point(Vector2(0.8, 0.33))
	curve.add_point(Vector2(1.0, 0.21))
	return curve