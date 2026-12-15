class_name RimPreview
extends RefCounted
## The rim tiles of the garage's JANT page show the shown car's own wheel (round 5 review R4-GAR-05: six copies of one white
## 5-spoke icon). One small transparent viewport draws the wheel's meshes once per colour, face on; the images are cached per car
## and size, so a visit costs nothing after the first and the garage itself opens without it (it runs when the rims page opens).
## Cost: six 160 px renders, once per car per session, on every preset; nothing per frame.

const SHOT_PX: int = 160
static var _cache: Dictionary = {}  ## "car_id:px" -> Array of ImageTexture, one per colour


static func cached(car_id: String, px: int) -> Array:
	return _cache.get("%s:%d" % [car_id, px], [])


## Renders the wheel of `car` in each colour; returns [] when the car has no rim mesh. `host` must be in the tree.
static func render(car_id: String, car: Node3D, colours: Array[Color], px: int, host: Node) -> Array:
	var key: String = "%s:%d" % [car_id, px]
	if _cache.has(key):
		return _cache[key]
	var rim: MeshInstance3D = _find_rim(car)
	if rim == null:
		return []
	var root: MeshInstance3D = rim
	var vp := SubViewport.new()
	vp.size = Vector2i(SHOT_PX, SHOT_PX)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	host.add_child(vp)  # in the tree before the camera and the light are placed by global position
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.64, 0.68)
	env.ambient_light_energy = 1.6
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var holder := Node3D.new()
	vp.add_child(holder)
	var mats: Array[StandardMaterial3D] = []
	var bounds := AABB()
	var first: bool = true
	var inv: Transform3D = root.global_transform.affine_inverse()
	for mi: MeshInstance3D in [root]:
		var copy := MeshInstance3D.new()
		copy.mesh = mi.mesh
		copy.transform = inv * mi.global_transform
		for s: int in mi.mesh.get_surface_count():
			var m: StandardMaterial3D = mi.get_active_material(s) as StandardMaterial3D
			if m != null and m.resource_name == "M_Rim":
				m = m.duplicate() as StandardMaterial3D
				mats.append(m)
			if m != null:
				copy.set_surface_override_material(s, m)
		holder.add_child(copy)
		var b: AABB = copy.transform * mi.mesh.get_aabb()
		bounds = b if first else bounds.merge(b)
		first = false
	if mats.is_empty() or first:
		vp.free()
		return []
	var sz: Vector3 = bounds.size
	var ax: int = 0  # the axle is the wheel's thinnest direction
	for i: int in 3:
		if sz[i] < sz[ax]:
			ax = i
	var axis: Vector3 = Vector3.ZERO
	axis[ax] = 1.0
	var out_dir: Vector3 = car.global_transform.basis.x * signf((root.global_position - car.global_position).dot(car.global_transform.basis.x))
	if (root.global_transform.basis * axis).dot(out_dir) < 0.0:
		axis = -axis
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var span: float = 0.0
	for i: int in 3:
		if i != ax:
			span = maxf(span, sz[i])
	cam.size = span * 1.06
	var up: Vector3 = Vector3.UP if absf(axis.dot(Vector3.UP)) < 0.9 else Vector3.FORWARD
	vp.add_child(cam)
	cam.look_at_from_position(bounds.get_center() + axis * 2.0, bounds.get_center(), up)
	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.5
	sun.light_specular = 0.5
	vp.add_child(sun)
	sun.look_at_from_position(bounds.get_center() + axis * 2.0 + up * 1.2 + cam.global_transform.basis.x * -1.0, bounds.get_center(), up)
	var out: Array = []
	for c: Color in colours:
		for m: StandardMaterial3D in mats:
			m.albedo_color = c
			m.metallic = minf(CarMaterials.rim_metallic(c), 0.5)
			m.roughness = 0.4
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		# The garage owns the viewport and can close between colour swatches.
		if not is_instance_valid(vp):
			return []
		if not vp.is_inside_tree():
			vp.queue_free()
			return []
		var img: Image = vp.get_texture().get_image()
		img.resize(px, px, Image.INTERPOLATE_LANCZOS)
		out.append(ImageTexture.create_from_image(img))
	vp.queue_free()
	_cache[key] = out
	return out


## The front-left wheel mesh (rim and tyre surfaces, axle on its thinnest axis); the garage's car keeps it hidden under the
## batched wheel rig, so visibility is not asked.
static func _find_rim(car: Node3D) -> MeshInstance3D:
	var cl := car as CarLod
	if cl == null:
		return null
	for n: Node3D in cl.get_wheel_nodes():
		var mi := n as MeshInstance3D
		if mi != null and mi.mesh != null:
			return mi
	return null
