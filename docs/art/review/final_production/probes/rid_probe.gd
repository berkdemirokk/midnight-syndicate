extends SceneTree
## Shutdown probe for the warning `N RIDs of type "Texture" were leaked.`: builds one small scene per --case, draws 60 frames, quits.
## Cases: base | refl | refl_always | decal | subvp | lights | glow | particles | msaa | scale | all
var _n: int = 0
var _case: String = "base"


func _build() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--case="):
			_case = a.trim_prefix("--case=")
	var all: bool = _case == "all"
	var world := Node3D.new()
	root.add_child(world)
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.5, 4), Vector3.ZERO)
	cam.make_current()
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.shadow_enabled = true
	world.add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	if _case == "glow" or all:
		env.glow_enabled = true
		env.fog_enabled = true
		env.adjustment_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var floor_mi := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(20, 20)
	floor_mi.mesh = plane
	world.add_child(floor_mi)
	var box := MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	box.position = Vector3(0, 0.5, 0)
	world.add_child(box)
	if _case == "refl" or _case == "refl_always" or all:
		var rp := ReflectionProbe.new()
		rp.size = Vector3(20, 10, 20)
		rp.update_mode = ReflectionProbe.UPDATE_ALWAYS if _case == "refl_always" else ReflectionProbe.UPDATE_ONCE
		world.add_child(rp)
	if _case == "decal" or all:
		var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		img.fill(Color(1, 0.4, 0.1, 1))
		var d := Decal.new()
		d.texture_albedo = ImageTexture.create_from_image(img)
		d.size = Vector3(2, 2, 2)
		world.add_child(d)
	if _case == "subvp" or all:
		var vp := SubViewport.new()
		vp.size = Vector2i(512, 288)
		vp.own_world_3d = false
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(vp)
		var c2 := Camera3D.new()
		vp.add_child(c2)
		c2.look_at_from_position(Vector3(3, 2, 3), Vector3.ZERO)
		var tr := TextureRect.new()
		tr.texture = vp.get_texture()
		root.add_child(tr)
	if _case == "lights" or all:
		var omni := OmniLight3D.new()
		omni.position = Vector3(1, 2, 1)
		omni.shadow_enabled = true
		world.add_child(omni)
		var spot := SpotLight3D.new()
		spot.position = Vector3(-1, 3, 1)
		spot.rotation_degrees = Vector3(-70, 0, 0)
		spot.shadow_enabled = true
		world.add_child(spot)
	if _case == "particles" or all:
		var p := GPUParticles3D.new()
		p.process_material = ParticleProcessMaterial.new()
		p.draw_pass_1 = QuadMesh.new()
		p.amount = 64
		world.add_child(p)
	if _case == "msaa" or all:
		root.msaa_3d = Viewport.MSAA_2X
		root.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	if _case == "scale" or all:
		root.scaling_3d_scale = 0.8


func _process(_delta: float) -> bool:
	_n += 1
	if _n == 2:
		_build()  # the tree is running by now, so the camera becomes current and the 3D scene is drawn
	if _n == 60:
		print("ridprobe: case %s drew %d frames, draw calls %d, primitives %d" % [_case, _n, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))])
	return _n > 60
