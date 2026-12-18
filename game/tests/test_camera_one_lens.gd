extends "res://tests/test_case.gd"
## The owner's camera rules of 2026-12-15: one lens per view at every speed (no widening, no nitro or launch kick), the chase car a
## sixth to a fifth of the picture width on the phone's 2.17:1 screen at 150-220 km/h whichever car it is, the driver view's rev
## display never under the wheel rim, and the 1 s view-name label.

const FlatWorld = preload("res://tests/helpers/flat_world.gd")
const PHONE: Vector2i = Vector2i(1704, 786)
const STORE: String = "user://test_one_lens_store.cfg"
const IDS: PackedStringArray = ["noctra_sable", "atmaca_modified", "bosfor_serce"]
const CHASE_SHARE_MIN: float = 0.16
const CHASE_SHARE_MAX: float = 0.20
const SIZE_SPREAD_MAX: float = 0.12  ## the biggest car on screen is at most this much wider than the smallest

var _nodes: Array[Node] = []


func _rig(id: String, view: String, real_model: bool) -> Array:
	var vp := SubViewport.new()
	vp.size = PHONE
	_nodes.append(add(vp))
	vp.add_child(FlatWorld.make_ground())
	var spec: CarSpec = load(CarCatalog.spec_path(id)) as CarSpec
	var car: ArcadeCar = CarFactory.create(CarCatalog.scene_path(id), spec, Color(0.6, 0.02, 0.03)) if real_model else ArcadeCar.new()
	if not real_model:
		car.spec = spec
	car.position = Vector3(0.0, 0.8, 0.0)
	vp.add_child(car)
	var cabin: Cockpit = Cockpit.attach(car) if real_model else null
	var cam := ChaseCamera.new()
	cam.target = car
	cam.view_store_path = STORE
	vp.add_child(cam)
	cam.apply_view(view)
	cam.set_mode(ChaseCamera.Mode.CHASE)
	cam.set_process(false)
	cam.make_current()
	return [car, cam, cabin]


func _free_rig() -> void:
	await cleanup(_nodes)
	_nodes.clear()


func _launch(car: ArcadeCar, kmh: float) -> void:
	car.linear_velocity = -car.global_basis.z * kmh / 3.6


## Steps the camera at 60 fps for `ticks` physics ticks, calling `each` after every camera step.
func _run(car: ArcadeCar, cam: ChaseCamera, ticks: int, each: Callable) -> void:
	for i: int in ticks:
		await tree.physics_frame
		cam._process(1.0 / 60.0)
		each.call(i)


func test_lens_is_one_lens_from_standstill_to_top_speed_and_through_nitro() -> void:
	for view: String in ["near", "far", "driver"]:
		var r: Array = _rig("noctra_sable", view, false)
		var car: ArcadeCar = r[0]
		var cam: ChaseCamera = r[1]
		var fovs: Array[float] = []
		var speeds: Array[float] = []
		await _run(car, cam, 60, func(_i: int) -> void: fovs.append(cam.fov))
		for kmh: float in [60.0, 120.0, 180.0, 240.0, 280.0]:
			_launch(car, kmh)
			car.speed_kmh = kmh
			await _run(car, cam, 45, func(_i: int) -> void:
				fovs.append(cam.fov)
				speeds.append(car.speed_kmh))
		cam.launch()
		await _run(car, cam, 60, func(_i: int) -> void: fovs.append(cam.fov))
		car.input.nitro = true
		await _run(car, cam, 90, func(_i: int) -> void: fovs.append(cam.fov))
		car.input.nitro = false
		await _run(car, cam, 90, func(_i: int) -> void: fovs.append(cam.fov))
		var lo: float = fovs.min()
		var hi: float = fovs.max()
		metric("%s_fov_min" % view, snappedf(lo, 0.01))
		metric("%s_fov_max" % view, snappedf(hi, 0.01))
		check(hi - lo <= 0.5, "%s: the lens moves %.2f deg (%.2f to %.2f) between 0 and 280 km/h and through a launch and a nitro burst, limit 0.5" % [view, hi - lo, lo, hi])
		await _free_rig()
	for p: String in ChaseCamera.PRESETS:
		check(is_equal_approx(ChaseCamera.PRESETS[p]["fov_top"], ChaseCamera.PRESETS[p]["fov_rest"]), "preset %s opens its lens with speed" % p)
	var cam2 := ChaseCamera.new()
	check(cam2.nitro_fov_kick == 0.0 and cam2.launch_fov_deg == 0.0 and cam2.nitro_punch_deg == 0.0, "a lens kick is left in nitro or launch")
	cam2.free()


## Width of the body shell's box on screen, as a share of the picture width.
func _share(cam: Camera3D, car: ArcadeCar) -> float:
	var body: MeshInstance3D = car.find_child("body", true, false) as MeshInstance3D
	var box: AABB = body.mesh.get_aabb()
	var lo: float = INF
	var hi: float = -INF
	for i: int in 8:
		var w: Vector3 = body.global_transform * box.get_endpoint(i)
		if cam.is_position_behind(w):
			return 0.0
		var x: float = cam.unproject_position(w).x
		lo = minf(lo, x)
		hi = maxf(hi, x)
	return (hi - lo) / float(PHONE.x)


func test_chase_car_is_a_sixth_to_a_fifth_of_the_width_for_every_car_at_speed() -> void:
	var means: Array[float] = []
	for view: String in ["near"]:
		for id: String in IDS:
			var r: Array = _rig(id, view, true)
			var car: ArcadeCar = r[0]
			var cam: ChaseCamera = r[1]
			var shares: Array[float] = []
			_launch(car, 120.0)
			await _run(car, cam, 60, func(_i: int) -> void: pass)
			for kmh: float in [150.0, 185.0, 220.0]:
				_launch(car, kmh)
				car.speed_kmh = kmh
				await _run(car, cam, 90, func(i: int) -> void:
					if i > 45:
						shares.append(_share(cam, car)))
			var lo: float = shares.min()
			var hi: float = shares.max()
			var mean: float = 0.0
			for s: float in shares:
				mean += s
			mean /= float(shares.size())
			means.append(mean)
			metric("%s_%s_share_min" % [id, view], snappedf(lo, 0.001))
			metric("%s_%s_share_max" % [id, view], snappedf(hi, 0.001))
			check(lo >= CHASE_SHARE_MIN and hi <= CHASE_SHARE_MAX, "%s %s chase: the car is %.3f to %.3f of the width at 150-220 km/h, expected %.2f to %.2f" % [id, view, lo, hi, CHASE_SHARE_MIN, CHASE_SHARE_MAX])
			await _free_rig()
	check(means.max() / means.min() <= 1.0 + SIZE_SPREAD_MAX, "the biggest car looks %.0f percent bigger than the smallest, limit %.0f" % [(means.max() / means.min() - 1.0) * 100.0, SIZE_SPREAD_MAX * 100.0])


func test_sport_keeps_the_road_visible_with_a_closer_fixed_lens() -> void:
	var previous: String = Settings.camera_style
	Settings.camera_style = "sport"
	var r: Array = _rig("kestrel_revenant", "near", true)
	var car: ArcadeCar = r[0]
	var cam: ChaseCamera = r[1]
	_launch(car, 170.0)
	await _run(car, cam, 75, func(_i: int) -> void: pass)
	var share: float = _share(cam, car)
	check(share >= 0.22 and share <= 0.32, "sport framing %.3f" % share)
	var close_m: float = cam.distance_rest_m
	cam.apply_view("far")
	check(cam.distance_rest_m > close_m and cam.fov_rest == cam.fov_top, "sport far keeps a fixed wider view")
	await _free_rig()
	Settings.camera_style = previous


func test_view_cycle_order_and_the_one_second_name() -> void:
	check(ChaseCamera.VIEWS == PackedStringArray(["near", "far", "driver", "hood", "bumper"]), "the touch cycle must run near, far, driver, then hood and bumper")
	var r: Array = _rig("noctra_sable", "near", false)
	var cam: ChaseCamera = r[1]
	var seen: Array[String] = []
	cam.view_changed.connect(func(v: String) -> void: seen.append(v))
	cam.toggle_mode()
	check(seen == ["far"], "the camera button announces the new view: %s" % str(seen))
	check(cam._view_label != null and cam._view_label.visible and cam._view_label.text == I18n.t("cam.far"), "the view's name is not on screen right after the tap")
	cam._process(0.5)
	check(cam._view_label.visible, "the view's name is gone after 0.5 s")
	cam._process(0.6)
	check(not cam._view_label.visible, "the view's name stays longer than 1.1 s")
	cam.toggle_mode()
	cam.toggle_mode()
	check(cam.view == "hood" and cam._view_label.text == I18n.t("cam.hood"), "three more taps do not reach the bonnet view")
	for lang: String in ["tr", "en", "es", "ca"]:
		for key: String in ChaseCamera.VIEW_LABEL_KEYS.values():
			check(I18n.DICT.has(key) and (I18n.DICT[key] as Dictionary).has(lang), "no %s text for %s" % [lang, key])
	await _free_rig()


## The chase distance follows the body: a wider, longer car stands back, a narrow short one comes nearer, within 12 percent.
func test_chase_distance_follows_the_body_within_twelve_percent() -> void:
	var dist: Dictionary = {}
	for id: String in IDS:
		var r: Array = _rig(id, "near", true)
		var cam: ChaseCamera = r[1]
		dist[id] = cam._car_dist(cam.distance_rest_m)
		check(dist[id] >= cam.distance_rest_m * 0.88 - 0.001 and dist[id] <= cam.distance_rest_m * 1.12 + 0.001, "%s: chase distance %.2f is outside the 12 percent clamp" % [id, dist[id]])
		metric("%s_chase_rest_m" % id, snappedf(dist[id], 0.01))
		await _free_rig()
	check(dist["atmaca_modified"] > dist["noctra_sable"] and dist["bosfor_serce"] < dist["noctra_sable"], "the long car does not stand further back than the starter, the short one nearer")


## Driver view, every car: the rev display is built (a shader quad of 14 segments, not 14 nodes), it is at least a fifth of the width wide, and
## the steering wheel's rim is never in front of it, straight or turned.
func test_rev_display_is_readable_and_the_rim_never_covers_it() -> void:
	check(Cockpit.REV_SEGMENTS >= 12 and Cockpit.REV_SEGMENTS <= 16, "the rev display has %d segments, wanted 12 to 16" % Cockpit.REV_SEGMENTS)
	check(Cockpit.REV_BAR_M.y >= 0.0135, "the rev bar is %.4f high: it was 0.0045, wanted three times that" % Cockpit.REV_BAR_M.y)
	check(Cockpit.GAUGE_SEEN_RAD >= 0.28, "the display is %.2f rad wide in the view: it was 0.18" % Cockpit.GAUGE_SEEN_RAD)
	for id: String in IDS:
		var r: Array = _rig(id, "driver", true)
		var car: ArcadeCar = r[0]
		var cam: ChaseCamera = r[1]
		var cabin: Cockpit = r[2]
		cam.set_target(car)
		cam.apply_view("driver")
		cam.set_mode(ChaseCamera.Mode.CHASE)
		cam.snap()
		cam._process(1.0 / 60.0)
		check(cabin.is_active(), "%s: the cabin is not on in the driver view" % id)
		if cabin._gauge == null:
			metric("%s_has_display" % id, false)
			await _free_rig()
			continue
		check(cabin._rev_mat != null and (cabin._rev_mat.shader as Shader).code.contains("segments"), "%s: no segment shader on the rev bar" % id)
		var mount := cabin._gauge.get_node_or_null("DashMount") as MeshInstance3D
		check(mount != null and mount.mesh.get_aabb().size.z > 0.015 and mount.position.y < -Cockpit.GAUGE_SIZE.y * 0.5, "%s: the display needs a support below its face reaching into the dash" % id)
		if mount != null:
			var bounds: AABB = mount.transform * mount.mesh.get_aabb()
			check(bounds.end.y <= -Cockpit.GAUGE_SIZE.y * 0.5 and bounds.end.y >= -Cockpit.GAUGE_SIZE.y * 0.5 - Cockpit.GAUGE_BEZEL_M, "%s: mount must meet the bezel without crossing the glass" % id)
		var lock_covered: int = 0
		for steer: float in [0.0, 0.05, -0.05, 0.2, -0.2, 0.4, -0.4, 0.6, -0.6, 1.0, -1.0]:
			car.input.steer = steer
			for k: int in 30:
				await tree.process_frame
				cam._process(1.0 / 60.0)
			var covered: String = _rim_over_display(cam, cabin)
			if absf(steer) <= 0.05:
				check(covered.is_empty(), "%s steer %.1f: %s" % [id, steer, covered])
			elif not covered.is_empty():
				lock_covered += 1
		check(lock_covered == 0, "%s: the rim obscures the display at %d turned poses" % [id, lock_covered])
		metric("%s_turned_poses_covered_of_8" % id, lock_covered)
		var bad_angles: PackedStringArray = PackedStringArray()
		for k: int in range(-24, 25):  # every wheel angle in 0.1 rad steps, the whole lock either way
			cabin._pose(float(k) * 0.1)
			var hit: String = _rim_over_display(cam, cabin)
			if not hit.is_empty():
				bad_angles.append("%.1f" % (float(k) * 0.1))
		metric("%s_wheel_angles_covering_the_display" % id, ",".join(bad_angles))
		check(bad_angles.is_empty(), "%s: the wheel covers the display at these angles (rad): %s" % [id, ",".join(bad_angles)])
		car.input.steer = 0.0
		for k: int in 40:
			await tree.process_frame
			cam._process(1.0 / 60.0)
		var rim: Vector2 = _wheel_rows(cam, cabin)
		metric("%s_wheel_top_px" % id, snappedf(rim.x, 1.0))
		metric("%s_wheel_bottom_px" % id, snappedf(rim.y, 1.0))
		metric("%s_wheel_share_in_view" % id, snappedf((PHONE.y - rim.x) / maxf(rim.y - rim.x, 1.0), 0.01))
		await _free_rig()


## "" when no wheel vertex lies over the display's box on screen (and the box is inside the picture), else what is wrong.
func _rim_over_display(cam: Camera3D, cabin: Cockpit) -> String:
	var half: Vector2 = (Cockpit.GAUGE_SIZE + Vector2.ONE * 2.0 * Cockpit.GAUGE_BEZEL_M) * 0.5
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var w: Vector3 = cabin._gauge.global_transform * Vector3(c.x * half.x, c.y * half.y, 0.0)
		if cam.is_position_behind(w):
			return "the display is behind the lens"
		var p: Vector2 = cam.unproject_position(w)
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	if lo.x < 0.0 or hi.x > PHONE.x or lo.y < 0.0 or hi.y > PHONE.y:
		return "the display box %s..%s is not inside the %s picture" % [str(lo), str(hi), str(PHONE)]
	if (hi.x - lo.x) < 0.15 * PHONE.x:
		return "the display is %.0f px wide, under 15 percent of the picture" % (hi.x - lo.x)
	var near_limit: float = cam.global_position.distance_to(cabin._gauge.global_position) - 0.005  ## only what stands nearer the eye than the display can cover it
	for mi: Node in cabin._pivot.get_children():
		var m := mi as MeshInstance3D
		if m == null or m.mesh == null:
			continue
		for si: int in m.mesh.get_surface_count():
			var arrays: Array = m.mesh.surface_get_arrays(si)
			var pts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var used: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]  # the cut keeps every vertex of the cabin mesh, only these are the wheel's
			for i: int in range(0, used.size(), 2):
				var w: Vector3 = m.global_transform * pts[used[i]]
				if cam.is_position_behind(w) or cam.global_position.distance_to(w) > near_limit:
					continue
				var p: Vector2 = cam.unproject_position(w)
				if p.x >= lo.x and p.x <= hi.x and p.y >= lo.y and p.y <= hi.y:
					return "a wheel vertex lies over the display at %s (box %s..%s)" % [str(p), str(lo), str(hi)]
	return ""


## Highest and lowest screen row of the wheel's parts (what the turning pivot holds), in pixels.
func _wheel_rows(cam: Camera3D, cabin: Cockpit) -> Vector2:
	var top: float = INF
	var bottom: float = -INF
	for mi: Node in cabin._pivot.get_children():
		var m := mi as MeshInstance3D
		if m == null or m.mesh == null:
			continue
		for si: int in m.mesh.get_surface_count():
			var arrays: Array = m.mesh.surface_get_arrays(si)
			var pts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var used: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			for i: int in range(0, used.size(), 2):
				var w: Vector3 = m.global_transform * pts[used[i]]
				if cam.is_position_behind(w):
					continue
				var y: float = cam.unproject_position(w).y
				top = minf(top, y)
				bottom = maxf(bottom, y)
	return Vector2(top, bottom)
