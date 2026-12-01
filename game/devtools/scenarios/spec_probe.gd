extends SceneTree
## Which light state makes the Mobile renderer compile a new specialisation? Adds omni, then spot lights over a box and
## reflection probes, and prints the cumulative SPECIALIZATION counter after each step (docs/design/HITCHES.md).
## Usage: godot --audio-driver Dummy --resolution 640x360 --position 20000,0 --path game -s res://devtools/scenarios/spec_probe.gd


func _spec() -> int:
	return int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION))


func _initialize() -> void:
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.position = Vector3(0, 1, 4)
	var box := MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.4, 0.5, 0.9)
	box.material_override = m
	root.add_child(box)
	await _settle()
	print("SPEC base ", _spec())
	var sun := DirectionalLight3D.new()
	root.add_child(sun)
	await _settle()
	print("SPEC +dir ", _spec())
	for i: int in 5:
		var o := OmniLight3D.new()
		o.position = Vector3(0, 2, 1)
		root.add_child(o)
		await _settle()
		print("SPEC omni x", i + 1, " ", _spec())
	for i: int in 4:
		var s := SpotLight3D.new()
		s.position = Vector3(0, 2, 2)
		root.add_child(s)
		await _settle()
		print("SPEC spot x", i + 1, " ", _spec())
	for i: int in 3:
		var p := ReflectionProbe.new()
		p.size = Vector3(20, 20, 20)
		root.add_child(p)
		await _settle()
		print("SPEC probe x", i + 1, " ", _spec())
	quit()


func _settle() -> void:
	for i: int in 6:
		await process_frame
