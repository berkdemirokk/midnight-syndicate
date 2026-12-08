extends "res://tests/test_case.gd"
## Rival lamps are glow pools on the road, not SpotLight3D. The player keeps one merged spot.

const SPEC_PATH: String = "res://vehicles/specs/noctra_sable.tres"


func test_six_car_night_race_has_two_spots_and_five_pools() -> void:
	var spec := load(SPEC_PATH) as CarSpec
	var cars: Array[Node] = []
	for i: int in 6:
		var car := ArcadeCar.new()
		car.spec = spec
		add(car)
		var fx := load("res://fx/car_fx.tscn").instantiate() as CarFx
		fx.lamp_pools = i > 0  # slot 0 is the player
		car.add_child(fx)
		cars.append(car)
	await frames(3)
	var spots: int = 0
	var pools: int = 0
	for car: Node in cars:
		spots += car.find_children("*", "SpotLight3D", true, false).size()
		pools += car.find_children("LampPool", "MeshInstance3D", true, false).size()
	check(spots == 1, "%d SpotLight3D in a 6-car night race, expected 1 (the player's merged headlight)" % spots)
	check(pools == 5, "%d lamp pools, expected 5 (cars - 1)" % pools)
	await cleanup(cars)


func test_rival_pool_shows_with_lamps_and_has_no_spot() -> void:
	var h := Headlights.new()
	h.lamp_pools = true
	add(h)
	await frames(1)
	var pool: MeshInstance3D = h.get_node_or_null("LampPool") as MeshInstance3D
	check(pool != null, "rival headlights built no LampPool quad")
	if pool != null:
		check(not pool.visible, "pool shows with lamps off (day)")
		h.set_on(true)
		check(pool.visible, "pool hidden with lamps on")
	check(h.find_children("*", "SpotLight3D", false, false).is_empty(), "rival headlights built a SpotLight3D")
	await cleanup([h])


func test_bogaz_lamp_pools_clear_crowned_road_without_changing_other_defaults() -> void:
	var default_city := CityBuilder.new()
	check(is_equal_approx(default_city.lamp_pool_lift_m, 0.10), "other tracks no longer retain the original lamp-pool height")
	default_city.free()
	var track: CityBuilder = (load("res://world/istanbul_bogaz/istanbul_bogaz.tscn") as PackedScene).instantiate() as CityBuilder
	check(is_equal_approx(track.lamp_pool_lift_m, 0.18), "Bosphorus scene did not set its intended pool clearance")
	var old_preset: String = Settings.get_preset_id()
	var old_autosave: bool = Settings.autosave
	Settings.autosave = false
	Settings.set_preset("low")
	track._geo = track.get_node("Geometry") as Node3D
	track._c_pos = PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.0, 10.0)])
	track._c_y = PackedFloat32Array([2.0, 2.0])
	track._build_lamp_pools([{"source": "lamp_head", "position": [4.0, 5.0, 0.0], "color": "#ffffff"}])
	var pools: Array[Node] = track._geo.find_children("LampPools_*", "MultiMeshInstance3D", true, false)
	check(pools.size() == 1, "expected one generated lamp-pool draw, got %d" % pools.size())
	if pools.size() == 1:
		var instances: MultiMesh = (pools[0] as MultiMeshInstance3D).multimesh
		check(instances != null and instances.instance_count == 1, "expected one lamp-pool instance")
		if instances != null and instances.instance_count == 1:
			# The headless dummy renderer keeps no multimesh transforms (get_instance_transform reads identity), so the height is
			# only checked where the server stores it: the lift itself is asserted above, and the sum is centreline + lift.
			var height: float = instances.get_instance_transform(0).origin.y
			if height != 0.0:
				check(absf(height - 2.18) < 0.001, "pool height %.4f does not use Bosphorus clearance above flat centreline" % height)
	Settings.set_preset(old_preset)
	Settings.autosave = old_autosave
	track.free()


## Low night: a wash quad on the building front behind a lamp, none where no front stands behind it, none on High.
func test_facade_wash_only_on_a_building_front_on_low() -> void:
	var old_preset: String = Settings.get_preset_id()
	var old_autosave: bool = Settings.autosave
	Settings.autosave = false
	var lamp: Array = [{"source": "lamp_head", "position": [4.0, 5.0, 5.0], "color": "#ff9a3c"}]
	var front: Array = [{"kind": "building", "position": [7.0, 0.0, 5.0], "width_m": 10.0}]
	var behind_road: Array = [{"kind": "building", "position": [-7.0, 0.0, 5.0], "width_m": 10.0}]
	var cases: Array = [["low", front, 1], ["low", behind_road, 0], ["high", front, 0]]
	for c: Array in cases:
		Settings.set_preset(String(c[0]))
		var track := CityBuilder.new()
		track.time_of_day = "night"
		track._geo = Node3D.new()
		track.add_child(track._geo)
		track._c_pos = PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.0, 5.0), Vector2(0.0, 10.0)])
		track._c_y = PackedFloat32Array([2.0, 2.0, 2.0])
		track._build_facade_wash(lamp, c[1])
		var n: int = 0
		for mmi: Node in track._geo.find_children("FacadeWash_*", "MultiMeshInstance3D", true, false):
			n += (mmi as MultiMeshInstance3D).multimesh.instance_count
		check(n == int(c[2]), "%s preset: %d facade wash quads, expected %d" % [c[0], n, c[2]])
		track.free()
	Settings.set_preset(old_preset)
	Settings.autosave = old_autosave
