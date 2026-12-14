extends "res://tests/test_case.gd"
## One traffic car in three is a yellow cab with a lit TAKSİ box standing on its roof.


func test_a_third_of_the_traffic_is_cabs() -> void:
	var cabs: int = 0
	for i: int in 9:
		cabs += 1 if TaxiCab.is_cab(i) else 0
	check(cabs == 3, "3 cabs in 9 cars: %d" % cabs)


func test_cab_is_yellow_and_wears_its_sign_on_the_roof() -> void:
	var car := TrafficCar.new()
	add(car)
	car.build_visual(0, 0)
	TaxiCab.dress(car)
	await frames(1)
	var box: MeshInstance3D = car.find_child("TaxiSign", true, false) as MeshInstance3D
	check(box != null and box.mesh.get_surface_count() == 1, "one sign, one draw")
	var top: float = (TrafficModels.lod(1, 0)["aabb"] as AABB).size.y
	check(absf(box.position.y - top) < 0.12, "the sign stands on the roof: %.2f m, car %.2f m high" % [box.position.y, top])
	check(absf(box.position.z) < 0.9, "over the cabin, not over the boot: z %.2f" % box.position.z)
	var painted: int = 0
	for mi: Node in car.find_children("paint", "MeshInstance3D", true, false):
		var m: StandardMaterial3D = (mi as MeshInstance3D).material_override as StandardMaterial3D
		check(m.albedo_color.is_equal_approx(TaxiCab.PAINT), "cab yellow on every LOD")
		painted += 1
	check(painted >= 2, "%d painted LODs" % painted)
	await cleanup([car])
