extends "res://tests/test_case.gd"
## RaceScene.rival_spec: rivals drive a private copy of their car's spec with the loose-car settings floored, so the
## AI (which never asks for a drift) does not spin the drift-tuned cars. Found by the career bot (docs/design/CAREER_PLAYTHROUGH.md).

const SPEC_DIR: String = "res://vehicles/specs/"


func test_loose_car_is_floored_on_a_copy() -> void:
	var src: CarSpec = load(SPEC_DIR + "arden_bruiser.tres") as CarSpec
	var yaw0: float = src.yaw_damping
	var slip0: float = src.drift_entry_slip_deg
	check(yaw0 < RaceScene.RIVAL_YAW_DAMPING_MIN and slip0 < RaceScene.RIVAL_DRIFT_ENTRY_SLIP_MIN_DEG, "the Bruiser is the loose car this rule exists for (yaw %.2f, slip %.1f)" % [yaw0, slip0])
	var out: CarSpec = RaceScene.rival_spec(src)
	check(out != src, "a rival gets its own copy")
	check(src.yaw_damping == yaw0 and src.drift_entry_slip_deg == slip0, "the shared spec (the player's Bruiser) is not changed")
	check(is_equal_approx(out.yaw_damping, RaceScene.RIVAL_YAW_DAMPING_MIN), "yaw damping floored, got %.2f" % out.yaw_damping)
	check(is_equal_approx(out.drift_entry_slip_deg, RaceScene.RIVAL_DRIFT_ENTRY_SLIP_MIN_DEG), "drift entry slip floored, got %.1f" % out.drift_entry_slip_deg)
	check(out.drift_entry_speed_kmh >= RaceScene.RIVAL_DRIFT_ENTRY_SPEED_MIN_KMH, "drift entry speed floored, got %.1f" % out.drift_entry_speed_kmh)
	check(is_equal_approx(out.engine_force, src.engine_force) and is_equal_approx(out.top_speed_kmh, src.top_speed_kmh) and is_equal_approx(out.grip_rear, src.grip_rear), "pace values are untouched")


func test_ordinary_car_keeps_its_values() -> void:
	var src: CarSpec = load(SPEC_DIR + "kestrel_vanta.tres") as CarSpec
	var out: CarSpec = RaceScene.rival_spec(src)
	check(is_equal_approx(out.yaw_damping, src.yaw_damping) and is_equal_approx(out.drift_entry_slip_deg, src.drift_entry_slip_deg) and is_equal_approx(out.drift_entry_speed_kmh, src.drift_entry_speed_kmh), "a car above the floors is unchanged")
