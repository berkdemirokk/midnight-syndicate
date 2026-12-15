extends "res://tests/test_case.gd"

const Rim = preload("res://vehicles/noctra_sable/kagero_rim.gd")
const Car = preload("res://vehicles/noctra_sable/noctra_sable.tscn")


func test_alloy_retains_tyres_and_per_car_colour() -> void:
	var a := Car.instantiate() as CarLod
	var b := Car.instantiate() as CarLod
	var source := (a.get_node("LOD0/wheel_FL") as MeshInstance3D).mesh as ArrayMesh
	Rim.clear_cache()
	var t := Time.get_ticks_usec()
	Rim.fit(a)
	metric("cold_fit_us", Time.get_ticks_usec() - t)
	t = Time.get_ticks_usec()
	Rim.fit(b)
	metric("warm_fit_us", Time.get_ticks_usec() - t)
	add(a)
	add(b)
	var amber := Color("df9545")
	CarMaterials.set_rim_color(a, amber)
	for level: int in 2:
		for corner: String in ["FL", "FR", "RL", "RR"]:
			var path := "LOD%d/wheel_%s" % [level, corner]
			var wheel := a.get_node(path) as MeshInstance3D
			var other := b.get_node(path) as MeshInstance3D
			check(wheel.mesh == other.mesh, "duplicate mesh at " + path)
			check(wheel.mesh.get_surface_count() == 2, "wheel draw budget at " + path)
			var mat := wheel.get_active_material(0) as StandardMaterial3D
			check(mat.resource_name == "M_Rim" and mat.albedo_color.is_equal_approx(amber), "rim paint lost at " + path)
			check(mat != other.get_active_material(0), "shared paint at " + path)
			check(wheel.get_active_material(1).resource_name == "M_Tire", "rubber lost at " + path)
	var alloy := (a.get_node("LOD0/wheel_FL") as MeshInstance3D).mesh as ArrayMesh
	check(alloy != source, "old fan blade mesh still in use")
	check(alloy.surface_get_arrays(1)[Mesh.ARRAY_VERTEX] == source.surface_get_arrays(1)[Mesh.ARRAY_VERTEX], "tyre geometry changed")
	check(alloy.surface_get_array_index_len(0) < source.surface_get_array_index_len(0), "increased front wheel complexity")
	CarWheelBatch.clear_cache()
	check(Rim._wheels.is_empty(), "alloy meshes retained on race exit")
	await cleanup([a, b])


func test_memory_warning_releases_menu_alloys() -> void:
	var car := Car.instantiate() as CarLod
	Rim.fit(car)
	check(not Rim._wheels.is_empty(), "alloy cache not populated")
	MemoryRelief.on_memory_warning(tree)
	check(Rim._wheels.is_empty(), "memory warning retained menu alloys")
	car.free()
