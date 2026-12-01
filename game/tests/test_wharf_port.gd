extends "res://tests/test_case.gd"
## Neon Wharf container terminal (world/city_01/wharf_port.gd): builds without errors on High and Low, Low draws fewer props than
## High, and no instance stands on the road (every prop is at least 15 m from the centre line, on the sea side).

const MIN_ROAD_CLEARANCE_M: float = 15.0


func _build(preset: String) -> Node3D:
	Settings.set_preset(preset)
	var port: Node3D = WharfPort.new()
	add(port)
	return port


func _instances(port: Node3D) -> int:
	var n: int = 0
	for c: Node in port.get_children():
		if c is MultiMeshInstance3D:
			n += (c as MultiMeshInstance3D).multimesh.instance_count
	return n


func test_port_builds_and_low_is_lighter() -> void:
	var old: String = Settings.get_preset_id()
	var high: Node3D = _build("high")
	await frames(2)
	var low: Node3D = _build("low")
	await frames(2)
	Settings.set_preset(old)
	var nh: int = _instances(high)
	var nl: int = _instances(low)
	metric("port_instances_high", nh)
	metric("port_instances_low", nl)
	check(int(high.stats.get("containers", 0)) > 100, "High built only %d containers" % int(high.stats.get("containers", 0)))
	check(int(high.stats.get("slab_segments", 0)) > 20, "no slab")
	check(nl < nh, "Low has %d instances, High %d" % [nl, nh])
	await cleanup([high, low])


func test_yard_shows_on_the_first_frame_the_camera_is_near() -> void:
	# The warm-up moves the camera one route step per frame; the yard (and its mast spots) must follow it frame by frame.
	var port: Node3D = _build("high")
	var cam := Camera3D.new()
	add(cam)
	cam.make_current()
	cam.global_position = Vector3(1.0e5, 0.0, 0.0)
	await frames(2)
	check(not port.visible, "yard visible with the camera 100 km away")
	cam.global_position = port.get("_centre_pt") as Vector3
	await frames(1)
	check(port.visible, "yard still hidden one frame after the camera reached its middle")
	cam.global_position = Vector3(1.0e5, 0.0, 0.0)
	await frames(1)
	check(not port.visible, "yard still shown one frame after the camera left")
	await cleanup([port, cam])


func test_nothing_is_placed_on_the_road_side() -> void:
	# MultiMesh transforms cannot be read back on the headless renderer, so the builder records the highest lateral it used
	# (negative = sea side of the centre line; the slab's landward edge is the closest placement, LAT_IN = -17 m).
	var old: String = Settings.get_preset_id()
	var port: Node3D = _build("high")
	await frames(2)
	Settings.set_preset(old)
	var lat: float = float(port.stats.get("max_lateral_m", 0.0))
	metric("port_max_lateral_m", lat)
	check(lat <= -MIN_ROAD_CLEARANCE_M, "port placement at lateral %.1f m, closer than %.0f m to the road" % [lat, MIN_ROAD_CLEARANCE_M])
	await cleanup([port])
