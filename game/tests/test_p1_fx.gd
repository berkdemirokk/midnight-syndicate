extends "res://tests/test_case.gd"
## Last-day car effect fixes (red team L2, CAR-07, MISSED-2): the glow pool depth pull, the soft air ribbon, soft flames,
## and the tail lamp glow on the lamp ends.


func test_glow_pool_pulls_toward_the_eye() -> void:
	var sh := load("res://shaders/glow_pool.gdshader") as Shader
	var pull: float = -1.0
	for u: Dictionary in sh.get_shader_uniform_list():
		if u["name"] == "depth_pull_m":
			pull = 1.0
	check(pull > 0.0, "glow_pool has no depth_pull_m uniform")
	check(sh.code.contains("normalize(v)"), "glow_pool vertex() does not move the vertices along the view ray")


func test_air_ribbon_is_soft_and_faint() -> void:
	var t := AirTrail.new()
	t.corners = PackedVector3Array([Vector3.ZERO])
	add(t)
	await frames(1)
	t._fade = 1.0
	t._active = true
	for k: int in AirTrail.SAMPLES:
		t._hist.append(PackedVector3Array([Vector3(0.0, 0.0, 0.5 * k)]))
	t._build(true)
	var cols: PackedColorArray = t._im.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var top: float = 0.0
	var zero: int = 0
	for c: Color in cols:
		top = maxf(top, c.a)
		if c.a == 0.0:
			zero += 1
	check(top <= 0.26, "ribbon alpha %.2f, expected at most 0.25" % top)
	check(zero >= cols.size() / 3, "only %d of %d ribbon vertices are transparent (edges, root and end)" % [zero, cols.size()])
	check(AirTrail.WIDTH_M <= 0.07, "ribbon half width %.2f m" % AirTrail.WIDTH_M)
	await cleanup([t])


## The jet has no outline: its profile is clear on the whole border, soft from texel to texel, and faint at the pipe.
func test_flame_profile_has_no_edge_and_a_faint_root() -> void:
	var img: Image = NitroFlame.flame_profile().get_image()
	var w: int = img.get_width()
	var h: int = img.get_height()
	var border: float = 0.0
	var root_max: float = 0.0
	var step: float = 0.0
	var top := Color.BLACK
	for y: int in h:
		for x: int in w:
			var c: Color = img.get_pixel(x, y)
			top = Color(maxf(top.r, c.r), maxf(top.g, c.g), 0.0)
			if x == 0 or x == w - 1 or y == h - 1:
				border = maxf(border, maxf(c.r, c.g))
			if y == 0:
				root_max = maxf(root_max, maxf(c.r, c.g))
			if x > 0:
				var l: Color = img.get_pixel(x - 1, y)
				step = maxf(step, maxf(absf(c.r - l.r), absf(c.g - l.g)))
	check(top.r > 0.8 and top.g > 0.5, "flame core %.2f and envelope %.2f are too weak" % [top.r, top.g])
	check(border <= 0.001, "flame border %.3f: the strip's outline shows" % border)
	check(root_max <= 0.05, "flame root %.2f: a bright base shows as a disc" % root_max)
	check(step <= 0.3, "flame profile jumps by %.2f between two texels: a hard edge" % step)


func test_nitro_light_leaves_the_car_body_alone() -> void:
	var body: int = (1 << 19) | CarLod.DETAIL_LAYER_BIT
	for low: bool in [false, true]:  # Low: the body stays on the world's layer
		var f := NitroFlame.new()
		add(f)
		f.set_mesh_layers(body | 1 if low else body)
		f.set_active(true)
		await frames(1)
		check(f._light.visible == not low, "nitro light on a body that shares the world's layer (low=%s)" % low)
		check(low or (f._light.light_cull_mask & body == 0 and f._light.light_cull_mask & 1 == 1), "nitro light mask %d hits the car or misses the road" % f._light.light_cull_mask)
		await cleanup([f])


func test_rear_lamp_glow_sits_on_the_lamp_ends_not_the_bar() -> void:
	# a bar across the whole width plus a hooked lamp end at 0.70 to 0.82 m
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for xs: Array in [[-0.82, -0.70], [-0.7, -0.2], [-0.2, 0.2], [0.2, 0.7], [0.70, 0.82]]:
		var x0: float = xs[0]
		var x1: float = xs[1]
		for p: Vector3 in [Vector3(x0, 0.0, 2.0), Vector3(x1, 0.0, 2.0), Vector3(x1, 0.1, 2.0)]:
			st.add_vertex(p)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	add(mi)
	var c: PackedVector3Array = LampGlow.lamp_centres(mi, Transform3D.IDENTITY, false)
	check(c.size() == 2, "expected 2 rear lamp centres, got %d" % c.size())
	for p: Vector3 in c:
		check(absf(p.x) >= 0.68, "rear glow at x %.2f sits on the bar, lamps are at 0.70 to 0.82" % p.x)
	await cleanup([mi])
