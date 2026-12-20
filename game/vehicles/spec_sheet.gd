class_name SpecSheet
extends RefCounted
## Real-unit facts about a car for the garage: peak power from the spec's own drive force curve, weight, the engine
## type the audio plays, and the measured 0-100 km/h time (spec_sheet.json, checked by tests/test_spec_sheet.gd).

const PATH: String = "res://vehicles/spec_sheet.json"
const WATT_PER_HP: float = 745.7
const ENGINE_KEYS: PackedStringArray = ["spec.engine_i4", "spec.engine_v6", "spec.engine_v8", "spec.engine_hy"]

static var _data: Dictionary = {}


## {car id: {"t100": seconds}} from the shipped file ({} when it is missing).
static func data() -> Dictionary:
	if _data.is_empty() and FileAccess.file_exists(PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if parsed is Dictionary:
			_data = parsed
	return _data


## Peak shaft power (torque × angular velocity), or wheel power for legacy force-curve cars.
static func peak_hp(spec: CarSpec) -> int:
	var top: float = spec.top_speed_kmh / 3.6
	var best: float = 0.0
	for i: int in 41:
		var u: float = float(i) / 40.0
		if not spec.gear_ratios.is_empty() and spec.torque_curve != null:
			best = maxf(best, spec.peak_torque_nm * spec.torque_curve.sample(u) * u * spec.redline_rpm * TAU / 60.0)
			continue
		var share: float = spec.engine_force_curve.sample_baked(u) if spec.engine_force_curve != null else 1.0
		best = maxf(best, spec.engine_force * ArcadeCar.ARCADE_DRIVE_MULT * share * top * u)  # the drive the car really gets
	return int(roundf(best / WATT_PER_HP / 5.0)) * 5


## One line for the garage header: "620 HP  ·  0-100 3.3 s  ·  1560 kg  ·  V8". The 0-100 part is left out for a
## car the file does not know.
static func line(id: String, spec: CarSpec) -> String:
	var parts: PackedStringArray = ["%d HP" % peak_hp(spec)]
	var row: Dictionary = data().get(id, {})
	if not row.is_empty():
		parts.append("0-100 %.1f s" % float(row["t100"]))
	parts.append("%d kg" % int(spec.mass_kg))
	parts.append(I18n.t(ENGINE_KEYS[clampi(EngineLayers.engine_for_spec(spec), 0, ENGINE_KEYS.size() - 1)]))
	parts.append(spec.drivetrain())
	return "  ·  ".join(parts)
