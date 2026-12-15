class_name GarageStats
extends RefCounted
## Four 0..1 stat bars from the CarSpec and the upgrade levels, plus the same stats in real units. Pure functions, so
## tests can check them. Upgrade effects (per level): engine +6 km/h top speed and +6% drive force, tyres +5% grip,
## nitro +10% capacity, weight -2% mass. Each bar maps a real value from the slowest stock car to past the fastest
## maxed one (RANGE), so the bars rank the roster the way the cars really drive (round 3 score: they all looked alike).
## Acceleration is the measured average 0-100 km/h acceleration (spec_sheet.json t100) times the tuning gain; nitro is
## the speed a full tank adds in km/h: that acceleration times the nitro's extra drive times the tank length, scaled to
## the measured burn (NITRO_KMH). The number beside each bar is the same value the bar shows.

## Directive #056 (2026-12-15): each level is a step the player can feel (was +4 km/h, +5% force, +4% grip). Level 5 of the engine
## is +30 km/h and +30% force: the starter's 0-100 falls from 4.8 s to about 3.8 s. District bosses use the same constants at their tune level.
const ENGINE_KMH: float = 6.0
const ENGINE_FORCE: float = 0.06
const TYRE_GRIP: float = 0.05
const NITRO_CAP: float = 0.1
const WEIGHT_MASS: float = 0.02
const KMH_100: float = 100.0 / 3.6  ## 100 km/h in m/s
## km/h per m/s of drag-free nitro push: the Sable gains +48 km/h 3 s into a burn (ArcadeCar.NITRO_EXTRA_MULT), about
## half the drag-free 3.6 km/h per m/s, because drag and the nitro speed cap eat the rest.
const NITRO_KMH: float = 1.8
## Real value at an empty and at a full bar: km/h, m/s^2 (average 0-100), grip (average peak), km/h (full nitro tank).
## Full is past the best maxed car (Revenant all 5: 382 km/h, 16.9 m/s^2, 145 km/h of nitro; Sable 1.98 grip), so every
## upgrade moves its bar.
const RANGE: Dictionary = {"speed": Vector2(150.0, 390.0), "accel": Vector2(4.0, 17.5), "handling": Vector2(1.0, 2.0), "nitro": Vector2(20.0, 150.0)}


## Returns {speed, accel, handling, nitro} in 0..1. upgrades maps part name to level (0..5).
static func compute(spec: CarSpec, upgrades: Dictionary) -> Dictionary:
	var v: Dictionary = _measures(spec, upgrades)
	var out: Dictionary = {}
	for s: String in RANGE:
		var r: Vector2 = RANGE[s]
		out[s] = clampf((float(v[s]) - r.x) / (r.y - r.x), 0.0, 1.0)
	return out


## The numbers beside the bars, unclamped: km/h, m/s^2 (average 0-100 km/h), grip (average peak grip), nitro km/h.
static func values(spec: CarSpec, upgrades: Dictionary) -> Dictionary:
	return _measures(spec, upgrades)


## What the bars measure, in real units. The 0-100 time is the car's own measurement; a car the sheet does not know (or a
## test spec with no file) uses its drive force per kg instead, the same order of magnitude.
static func _measures(spec: CarSpec, upgrades: Dictionary) -> Dictionary:
	var tuned: CarSpec = tuned_spec(spec, upgrades)
	var gain: float = (_drive_force(tuned) / maxf(tuned.mass_kg, 1.0)) / maxf(_drive_force(spec) / maxf(spec.mass_kg, 1.0), 0.001)
	var row: Dictionary = SpecSheet.data().get(spec.resource_path.get_file().get_basename(), {}) if spec.resource_path != "" else {}
	var base_accel: float = KMH_100 / float(row["t100"]) if row.has("t100") and float(row["t100"]) > 0.0 else _drive_force(spec) / maxf(spec.mass_kg, 1.0)
	var accel: float = base_accel * gain
	return {
		"speed": tuned.top_speed_kmh,
		"accel": accel,
		"handling": (tuned.grip_front + tuned.grip_rear) * 0.5,
		"nitro": accel * (tuned.nitro_force_mult - 1.0) * ArcadeCar.NITRO_EXTRA_MULT * tuned.nitro_capacity_s * NITRO_KMH,
	}


## One class rating (0..1000) from the speed, acceleration and handling bars: the number on every garage card and in the
## buy line ("RATING 412 -> 488"). Weights 0.4 / 0.4 / 0.2; the nitro bar is left out (it follows the acceleration). {} gives 0.
static func rating(bars: Dictionary) -> int:
	return roundi(1000.0 * (0.4 * float(bars.get("speed", 0.0)) + 0.4 * float(bars.get("accel", 0.0)) + 0.2 * float(bars.get("handling", 0.0))))


## Stats after one more level of part, for the upgrade preview. A maxed part returns the current stats.
static func preview_next(spec: CarSpec, upgrades: Dictionary, part: String) -> Dictionary:
	return compute(spec, next_levels(upgrades, part))


## The upgrade levels with one more level of part (capped at the maximum); upgrades itself is not changed.
static func next_levels(upgrades: Dictionary, part: String) -> Dictionary:
	var next: Dictionary = upgrades.duplicate()
	next[part] = mini(int(upgrades.get(part, 0)) + 1, GameState.MAX_UPGRADE_LEVEL)
	return next


## A private copy for the player. Never edit the shared CarSpec loaded by rivals or the resource cache.
static func tuned_spec(spec: CarSpec, upgrades: Dictionary) -> CarSpec:
	var out: CarSpec = spec.duplicate() as CarSpec
	var eng: float = clampf(float(upgrades.get("engine", 0)), 0.0, 5.0)
	var tyr: float = clampf(float(upgrades.get("tires", 0)), 0.0, 5.0)
	var nit: float = clampf(float(upgrades.get("nitro", 0)), 0.0, 5.0)
	var wgt: float = clampf(float(upgrades.get("weight", 0)), 0.0, 5.0)
	out.top_speed_kmh += ENGINE_KMH * eng
	out.engine_force *= 1.0 + ENGINE_FORCE * eng
	out.peak_torque_nm *= 1.0 + ENGINE_FORCE * eng
	out.drive_force_limit_n *= 1.0 + ENGINE_FORCE * eng  # the traction-control cap grows with the engine, or an engine upgrade would add nothing in the low gears
	out.grip_front *= 1.0 + TYRE_GRIP * tyr
	out.grip_rear *= 1.0 + TYRE_GRIP * tyr
	out.nitro_capacity_s *= 1.0 + NITRO_CAP * nit
	out.mass_kg *= 1.0 - WEIGHT_MASS * wgt
	return out


## Forward force the car can really put down: the traction-control cap when the spec has one (the geared starter), else engine_force.
static func _drive_force(s: CarSpec) -> float:
	return minf(s.engine_force, s.drive_force_limit_n) if s.drive_force_limit_n > 0.0 else s.engine_force
