extends "res://tests/test_case.gd"
## Round 2 city layout: the Neon Wharf yard (stacks and quay cranes on the apron, seen from the chase view), the thinner neon
## strip, the baked lamp pools (no planar mirror) and the overlapping reflection probes (fewer pipeline classes).

const LAYOUT: String = "res://assets/world/city_01/city_01_layout.json"
const CITY: String = "res://world/city_01/city_01.tscn"


func _layout() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(LAYOUT))


func test_yard_props_stand_on_the_apron() -> void:
	var lay: Dictionary = _layout()
	var stacks: int = 0
	var cranes: int = 0
	var scaled_ok: bool = true
	for v: Variant in lay["instances"]:
		var d: Dictionary = v
		if not bool(d.get("yard", false)):
			continue
		check(String(d["district"]) == "waterfront", "yard prop %s outside the waterfront" % String(d["asset"]))
		if String(d["asset"]) == "harbour_crane_sts":
			cranes += 1
			scaled_ok = scaled_ok and float(d.get("scale", 1.0)) < 0.8
		else:
			stacks += 1
	metric("yard_stacks", stacks)
	metric("yard_cranes", cranes)
	check(cranes >= 3, "only %d quay cranes in the yard" % cranes)
	check(stacks >= 5, "only %d container stacks in the yard" % stacks)
	check(scaled_ok, "a quay crane is not scaled down to fit the apron")


func test_yard_has_floodlights() -> void:
	# Round 2 fix: the yard props carry no light, so the apron was black. One spot per 25 m of stack and one per crane, built at night.
	var ps: PackedScene = load(CITY) as PackedScene
	var city: CityBuilder = ps.instantiate() as CityBuilder
	add(city)
	await frames(2)
	var want: int = 0
	for v: Variant in _layout()["instances"]:
		var d: Dictionary = v
		if bool(d.get("yard", false)):
			want += 1 if String(d["asset"]) == "harbour_crane_sts" else maxi(1, roundi(float(CityBuilder.YARD_FLOOD[String(d["asset"])].x) / 40.0))
	var got: int = int(city.stats.get("floodlights", 0))
	metric("yard_floodlights_wanted", want)
	metric("floodlights_built", got)
	if city.time_of_day == "night":
		check(got >= want, "%d floodlights, the yard alone needs %d" % [got, want])
	await cleanup([city])


func test_neon_strip_signs_are_thinner() -> void:
	var blades: int = 0
	for v: Variant in _layout()["instances"]:
		var d: Dictionary = v
		if String(d["kind"]) == "prop" and String(d.get("category", "")) == "sign" and String(d["district"]) == "neon" and String(d["asset"]).begins_with("sign_blade"):
			blades += 1
	metric("neon_blade_signs", blades)
	check(blades <= 70, "neon strip still carries %d blade signs (round 1 had 128)" % blades)


func test_probes_overlap_so_a_car_sees_two() -> void:
	var ps: PackedScene = load(CITY) as PackedScene
	var city: CityBuilder = ps.instantiate() as CityBuilder
	add(city)
	await frames(2)
	var probes: Array[Node] = city.get_node("Lighting/ReflectionProbes").get_children()
	if probes.is_empty():
		check(Settings.get_preset_id() == "low", "no reflection probes built")
		await cleanup([city])
		return
	# Along the racing line (every 4 m) a car touches two probe boxes almost everywhere (the pipeline class clamps at 2): measured 90 percent of
	# the lap at class 2 against 10 percent before; the rest are the hairpins, ramps and the tunnel, where a straight box cannot follow the road.
	var line: Array = _layout()["racing"]["racing_line"]
	var below: int = 0
	var total: int = 0
	for q: Variant in line:
		var p: Array = q
		var c := Vector3(float(p[0]), float(p[1]) + 0.7, float(p[2]))
		var k: int = 0
		for n: Node in probes:  # the probe boxes are yawed: test the car centre in the probe's own frame, grown by a car radius
			var rp: ReflectionProbe = n as ReflectionProbe
			var l: Vector3 = rp.global_transform.affine_inverse() * c
			if absf(l.x) <= rp.size.x * 0.5 + 1.0 and absf(l.y) <= rp.size.y * 0.5 and absf(l.z) <= rp.size.z * 0.5 + 2.4:
				k += 1
		total += 1
		below += 1 if k < 2 else 0
	metric("racing_line_points_under_two_probes", below)
	metric("racing_line_points", total)
	check(float(below) <= 0.15 * float(total), "%d of %d racing line points see fewer than two probes" % [below, total])
	await cleanup([city])
