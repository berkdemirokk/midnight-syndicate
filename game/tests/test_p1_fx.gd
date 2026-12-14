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


func test_flame_cone_has_a_faint_outer_shell_and_root() -> void:
	var f := NitroFlame.new()
	var m: ArrayMesh = f._cone_mesh(NitroFlame.CORE_RADIUS, true)
	var arr: Array = m.surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var outer_max: float = 0.0
	var root_max: float = 0.0
	for i: int in verts.size():
		var r: float = Vector2(verts[i].x, verts[i].z).length()
		if is_equal_approx(r, NitroFlame.CORE_RADIUS * (1.0 - verts[i].y)) and verts[i].y > 0.3 and verts[i].y < 0.6:
			outer_max = maxf(outer_max, cols[i].a)
		if verts[i].y == 0.0:
			root_max = maxf(root_max, cols[i].a)
	check(outer_max > 0.0 and outer_max <= 0.4, "outermost flame shell alpha %.2f, expected a faint 0.4 at most" % outer_max)
	check(root_max <= 0.5, "flame root alpha %.2f: a bright base ring shows as a disc" % root_max)
	f.free()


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
