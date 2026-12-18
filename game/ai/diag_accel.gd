extends SceneTree
## Diagnostic (not a test): full-throttle acceleration of a car spec on flat ground, no driver.
## Prints 0-100 and 0-200 km/h times, speeds at 3/8/10/15/20 s, top speed, and a nitro burn (from 8 s) top speed.
## Options: --spec=<name> (default noctra_sable), --set=prop=value,prop=value (spec overrides for iteration), --upg=engine:2,nitro:1
## godot --headless --fixed-fps 60 --path game -s res://ai/diag_accel.gd -- --spec=noctra_sable

const FlatWorld = preload("res://tests/helpers/flat_world.gd")
const HZ: int = 60
const SECONDS: int = 24

var _spec_name: String = "noctra_sable"
var _set: String = ""
var _upg: String = ""


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--spec="):
			_spec_name = a.trim_prefix("--spec=")
		elif a.begins_with("--set="):
			_set = a.trim_prefix("--set=")
		elif a.begins_with("--upg="):
			_upg = a.trim_prefix("--upg=")
	_run.call_deferred()


func _spec() -> CarSpec:
	var spec: CarSpec = (load("res://vehicles/specs/%s.tres" % _spec_name) as CarSpec).duplicate() as CarSpec
	for kv: String in _set.split(",", false):
		var p: PackedStringArray = kv.split("=")
		spec.set(p[0], float(p[1]))
	if _upg != "":
		var u: Dictionary = {}
		for kv: String in _upg.split(",", false):
			var p: PackedStringArray = kv.split(":")
			u[p[0]] = int(p[1])
		spec = GarageStats.tuned_spec(spec, u)
	return spec


func _burn(nitro: bool, nitro_on_s: float = 8.0) -> Dictionary:
	var ground: StaticBody3D = FlatWorld.make_ground(0.0)
	root.add_child(ground)
	var car := ArcadeCar.new()
	car.spec = _spec()
	root.add_child(car)
	car.reset_to(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.47, 0.0)))
	var out: Dictionary = {"t100": -1.0, "t200": -1.0, "top": 0.0, "at": {}}
	for tick: int in SECONDS * HZ:
		car.input.throttle = 1.0
		car.input.nitro = nitro and float(tick) / HZ >= nitro_on_s
		await physics_frame
		var t: float = float(tick + 1) / HZ
		var v: float = car.speed_kmh
		if out["t100"] < 0.0 and v >= 100.0:
			out["t100"] = snappedf(t, 0.01)
		if out["t200"] < 0.0 and v >= 200.0:
			out["t200"] = snappedf(t, 0.01)
		out["top"] = maxf(out["top"], v)
		for m: int in [1, 2, 3, 5, 8, 10, 12, 15, 20, 24]:
			if tick + 1 == m * HZ:
				out["at"][str(m)] = snappedf(v, 0.1)
	car.queue_free()
	ground.queue_free()
	await physics_frame
	return out


func _run() -> void:
	await physics_frame
	var plain: Dictionary = await _burn(false)
	var nit: Dictionary = await _burn(true)
	var late: Dictionary = await _burn(true, 18.0)
	print("DIAG_ACCEL %s set=[%s] upg=[%s]" % [_spec_name, _set, _upg])
	print("  0-100 %.2f s  0-200 %.2f s  top %.1f km/h  at(s): %s" % [plain["t100"], plain["t200"], plain["top"], JSON.stringify(plain["at"])])
	print("  nitro from 8 s: top %.1f km/h  at(s): %s" % [nit["top"], JSON.stringify(nit["at"])])
	print("  nitro from 18 s (at top speed): top %.1f km/h, at 22 s %s" % [late["top"], str(late["at"].get("20", 0.0))])
	quit(0)
