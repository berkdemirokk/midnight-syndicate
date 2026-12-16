extends "res://tests/test_case.gd"
## AAA garage: the idle camera drift is calm and bounded, and Kagero's roof is its own dark satin surface.

const ROOF: Script = preload("res://ui/showroom/car_roof.gd")


func test_idle_sway_is_bounded_and_only_when_idle() -> void:
	var o := GarageOrbit.new()
	for _i: int in 60:
		o.step(1.0 / 60.0)
	check(o.sway == Vector3.ZERO, "no drift in the first second")
	var peak := Vector3.ZERO
	for _i: int in 60 * 40:
		o.step(1.0 / 60.0)
		peak = peak.max(o.sway.abs())
	check(peak.x > 0.01 and peak.x <= GarageOrbit.SWAY_YAW_RAD + 0.0001, "yaw drift moves, within %.2f rad (%.3f)" % [GarageOrbit.SWAY_YAW_RAD, peak.x])
	check(peak.y <= GarageOrbit.SWAY_PITCH_DEG + 0.0001 and peak.z <= GarageOrbit.SWAY_DIST + 0.0001, "pitch and dolly drift stay small")
	o.touch()
	for _i: int in 60:
		o.step(1.0 / 60.0)
	check(o.sway.length() < 0.01, "a touch ends the drift at once")


func test_kagero_roof_is_a_separate_dark_satin_surface() -> void:
	var car: Node3D = (load(CarCatalog.scene_path("noctra_sable")) as PackedScene).instantiate() as Node3D
	add(car)
	ROOF.apply(car, "noctra_sable")
	var body: MeshInstance3D = car.get_node("LOD0").find_child("body", true, false) as MeshInstance3D
	check(body.mesh.get_surface_count() == 2, "body split into paint and roof")
	var m: StandardMaterial3D = body.get_surface_override_material(1) as StandardMaterial3D
	check(m != null and m.clearcoat <= 0.15 and m.roughness >= 0.6, "roof: low clear coat, rough satin")
	check(m.albedo_color.v < 0.35, "roof albedo is dark")
	# The split follows triangle edges: a zone that runs past the rear header cuts the C-pillars into a row of teeth.
	var arr: Array = body.mesh.surface_get_arrays(1)
	var rear: float = 0.0
	for i: int in arr[Mesh.ARRAY_INDEX]:
		rear = minf(rear, (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array)[i].z)
	# The coupe body's roof panel ends at the rear screen's header (z -1.166), its sides are cut edges (2026-12-14).
	check(rear > -1.17, "the roof panel runs down the C-pillars: rearmost roof vertex z %.3f" % rear)
	car.queue_free()
	await frames(2)


## Framing hook: the governor jumps the distance and its target together (no wind-up past a limit), and only a user move
## marks the orbit free (a refit eases a car still resting in a preset).
func test_orbit_distance_jump_and_free_flag() -> void:
	var o := GarageOrbit.new()
	o.min_dist = 2.2
	o.max_dist = 10.5
	check(not o.is_free, "a new orbit rests in its preset")
	o.zoom(0.5)
	check(o.is_free, "a zoom frees the orbit")
	o.set_dist_now(7.0)
	for _i: int in 120:
		o.step(1.0 / 60.0)
	check(absf(o.dist - 7.0) < 0.01, "the target moved with the distance (%.3f)" % o.dist)
	check(o.go_preset("side") and not o.is_free, "a preset re-seats the orbit")
	o.nudge(0.1, 0.0)
	check(o.is_free, "an orbit nudge frees it")


func test_showroom_copies_are_shared_only_while_car_is_alive() -> void:
	var car := Node3D.new()
	var glass := StandardMaterial3D.new()
	glass.resource_name = "M_Glass"
	for i in 2:
		var panel := MeshInstance3D.new()
		panel.mesh = BoxMesh.new()
		panel.set_surface_override_material(0, glass)
		car.add_child(panel)
	ROOF._tune_surfaces(car)
	var copy: WeakRef = weakref(car.get_child(0).get_surface_override_material(0))
	check(copy.get_ref() != glass and copy.get_ref() == car.get_child(1).get_surface_override_material(0), "same car shares one showroom copy")
	car.free()
	check(copy.get_ref() == null, "removed car must release its tuned material")
