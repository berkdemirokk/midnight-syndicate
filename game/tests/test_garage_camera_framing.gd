extends "res://tests/test_case.gd"
## Garage camera framing, every catalogue car on four screens (own file: CI shards by file, and this one loads every car).
## The silhouette (all sampled mesh points, projected by the real Camera3D) must stay inside GarageHud.car_rect() with the
## safe area taken out: at the four named views (each inside its own range: overview and rear 3/4 75-85 % of the width, side
## 80-88 %, front 65-80 % of the height), at 8 orbit yaws x 3 zoom settings
## (hard min, middle, hard max) and at 10 points of the car-change transition. Containment is never loosened.

## Window sizes. The game stretches the 2D canvas (project.godot: canvas_items, 1920x1080 base, aspect expand), so the HUD and the
## camera work in canvas px: _canvas() gives that size, and the viewport below is stretched to it as the window is.
const HERO_CARS: PackedStringArray = ["bosfor_yildirim", "noctra_sable", "kestrel_vanta", "kestrel_revenant"]
const SIZES: Array[Vector2i] = [Vector2i(1334, 750), Vector2i(2556, 1179), Vector2i(2048, 1536), Vector2i(2796, 1290)]


static func _canvas(window: Vector2i) -> Vector2i:
	var k: float = minf(float(window.x) / 1920.0, float(window.y) / 1080.0)
	return Vector2i(roundi(float(window.x) / k), roundi(float(window.y) / k))


func _viewport(window: Vector2i) -> SubViewport:
	var sv := SubViewport.new()
	sv.size = window
	sv.size_2d_override = _canvas(window)
	sv.size_2d_override_stretch = true
	return sv
const PITCHES: Array[float] = [-2.0, 8.0, 20.0, 40.0]
const TOL_PX: float = 0.5
const MAX_REPORTED: int = 40

var _reported: int = 0
var _worst_fill: float = 0.0
var _axis_min: Dictionary = {}  ## view -> smallest target-axis fill over the cars that reached their range
var _axis_max: Dictionary = {}
var _limited: Dictionary = {}  ## "view" -> cars whose proportions keep the view under its range (reported, not failed)


func _note_axis(view: String, axis_fill: float, limited: bool) -> void:
	if limited:
		_limited[view] = int(_limited.get(view, 0)) + 1
		return
	_axis_min[view] = minf(float(_axis_min.get(view, 9.0)), axis_fill)
	_axis_max[view] = maxf(float(_axis_max.get(view, -9.0)), axis_fill)


## `--t=name` runs one test of this file (the runner filters by file only).
func _skip(name: String) -> bool:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--t="):
			return a.trim_prefix("--t=") != name
	return false


func _fail(msg: String) -> void:
	_reported += 1
	if _reported <= MAX_REPORTED:
		failures.append(msg)


## Bounds of the car's full point set as the real camera draws it (stand turn and entrance scale included).
func _bbox(g: Node3D, pts: PackedVector3Array) -> Rect2:
	var cam: Camera3D = g.get_camera()
	var piv: Node3D = g._pivot
	var xf: Transform3D = piv.global_transform
	var s: float = g.car.scale.x
	var base: Vector3 = piv.position
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p: Vector3 in pts:
		var sp: Vector2 = cam.unproject_position(xf * ((p - base) * s))
		lo = lo.min(sp)
		hi = hi.max(sp)
	return Rect2(lo, hi - lo)


func _free(g: Node3D, vs: Vector2) -> Rect2:
	var ins: Vector4 = MSTheme.safe_insets()
	var m: float = vs.x * 0.05  # the free rect keeps 5 % of the width from every screen edge
	var e := Vector4(maxf(ins.x, m), maxf(ins.y, m), maxf(ins.z, m), maxf(ins.w, m))
	return g.get_hud().car_rect().intersection(Rect2(e.x, e.y, vs.x - e.x - e.z, vs.y - e.y - e.w))


func _inside(r: Rect2, free: Rect2) -> bool:
	return r.position.x >= free.position.x - TOL_PX and r.position.y >= free.position.y - TOL_PX and r.end.x <= free.end.x + TOL_PX and r.end.y <= free.end.y + TOL_PX


## The lens stays outside the car's own radius and above the floor.
func _lens_clear(g: Node3D, pts: PackedVector3Array, what: String) -> void:
	var cam: Vector3 = g.get_camera().global_position
	var radius: float = 0.0
	for p: Vector3 in pts:
		radius = maxf(radius, Vector2(p.x, p.z).length())
	if Vector2(cam.x, cam.z).length() < radius + 0.2 or cam.y < 0.15:
		_fail("%s: the lens at %s is inside the car (radius %.2f) or on the floor" % [what, cam, radius])


func _fill(r: Rect2, free: Rect2) -> float:
	return maxf(r.size.x / free.size.x, r.size.y / free.size.y)


func _sample(g: Node3D, pts: PackedVector3Array, free: Rect2, what: String, lo: float = 0.0, hi: float = 1.0) -> void:
	var r: Rect2 = _bbox(g, pts)
	var f: float = _fill(r, free)
	if not _inside(r, free):
		_fail("%s: car box %s leaves the free rect %s" % [what, r, free])
	elif f < lo or f > hi:
		_fail("%s: fill %.3f outside %.2f..%.2f" % [what, f, lo, hi])


func test_every_car_stays_in_the_free_rect_on_every_screen() -> void:
	if _skip("test_every_car_stays_in_the_free_rect_on_every_screen"):
		return
	await _run(["garage"])


func test_every_car_stays_in_the_free_rect_in_inspect() -> void:
	if _skip("test_every_car_stays_in_the_free_rect_in_inspect"):
		return
	await _run(["inspect"])


## The same on the other six garage screens, one test each (each has its own free rect: GarageHud.car_rect follows the screen).
func test_every_car_stays_in_the_free_rect_on_collection_screen() -> void:
	if _skip("test_every_car_stays_in_the_free_rect_on_collection_screen"):
		return
	await _run(["collection"])


func test_every_car_stays_in_the_free_rect_on_upgrades_screen() -> void:
	if _skip("test_every_car_stays_in_the_free_rect_on_upgrades_screen"):
		return
	await _run(["upgrades"])


func test_every_car_stays_in_the_free_rect_on_modify_screen() -> void:
	if _skip("test_every_car_stays_in_the_free_rect_on_modify_screen"):
		return
	await _run(["modify"])


func test_every_car_stays_in_the_free_rect_on_paint_screen() -> void:
	if _skip("test_every_car_stays_in_the_free_rect_on_paint_screen"):
		return
	await _run(["paint"])


func test_every_car_stays_in_the_free_rect_on_rims_screen() -> void:
	if _skip("test_every_car_stays_in_the_free_rect_on_rims_screen"):
		return
	await _run(["rims"])


func test_every_car_stays_in_the_free_rect_on_purchase_screen() -> void:
	if _skip("test_every_car_stays_in_the_free_rect_on_purchase_screen"):
		return
	await _run(["purchase"])


func _run(screens: Array) -> void:
	var ids: Array[String] = CarCatalog.garage_ids()
	check(CarCatalog.available_ids().size() == 12 and CarCatalog.ALL_CARS.size() == 30, "twelve shop cars plus 18 legacy cars")
	var checks: int = 0
	for size: Vector2i in SIZES:
		MSTheme.set_phone(size.x > 2500)
		var sv: SubViewport = _viewport(size)
		tree.root.add_child(sv)
		var g: Node3D = (load("res://ui/garage/garage.tscn") as PackedScene).instantiate() as Node3D
		sv.add_child(g)
		await frames(6)
		var vs := Vector2(_canvas(size))
		for screen: String in screens:
			g.get_hud().go_screen(screen, false)
			await frames(70)  # the held-inside rect glides to the screen's free rect (RECT_RATE)
			for id: String in ids:
				g.show_car(id)
				var tag: String = "%s %s %s" % [size, screen, id]
				await tree.process_frame
				await tree.process_frame
				var pts: PackedVector3Array = g.silhouette_points(false)
				var free: Rect2 = _free(g, vs)
				check(free.size.x > vs.x * 0.2 and free.size.y > vs.y * 0.2, "%s: a free rect is measured (%s)" % [tag, free])
				for i: int in 10:  # the car-change beat: stand turning, car settling, camera sweeping to the preset
					_sample(g, pts, free, "%s transition %d/10" % [tag, i])
					checks += 1
					for _j: int in 5:
						await tree.process_frame
				for _w: int in 90:
					if absf(g._select_turn) < 0.0001 and not g.orbit.is_preset_moving():
						break
					await tree.process_frame
				free = _free(g, vs)
				for view: String in GarageOrbit.PRESETS:  # the fitted pose of every named view
					var p: Dictionary = g.orbit.preset_pose(view)
					g.orbit.set_pose(float(p["yaw"]), float(p["pitch"]), float(p["dist"]), float(p["fov"]))
					g._update_camera()
					g._update_camera()
					var r: Rect2 = _bbox(g, pts)
					var spec: Dictionary = GarageFraming.VIEW_FIT[view]
					var on_w: bool = spec["axis"] == "w"
					var axis_v: float = r.size.x / free.size.x if on_w else r.size.y / free.size.y
					var other_v: float = r.size.y / free.size.y if on_w else r.size.x / free.size.x
					var limited: bool = g.view_limited(view)
					if (view == "rear34" or view == "overview") and HERO_CARS.has(id) and screen != "collection" and screen != "purchase":  # a 3/4 view, not a side view, so the buttons differ; the collection and purchase screens' short rects keeps the flat view (height cap)
						var deg: float = rad_to_deg(absf(wrapf(float(p["yaw"]) - (0.0 if view == "rear34" else PI), -PI, PI)))
						check(deg >= 24.0 and deg <= 52.0, "%s %s: %.0f deg off the car's axis, wanted 26 to 50" % [tag, view, deg])
					if not _inside(r, free):
						_fail("%s %s: car box %s leaves the free rect %s" % [tag, view, r, free])
					elif axis_v >= float(spec["lo"]) - 0.012 and axis_v <= float(spec["hi"]) + 0.012:
						_note_axis(view, axis_v, false)
					elif limited and axis_v < float(spec["lo"]) and other_v >= GarageFraming.CAP_OTHER - 0.03:
						_note_axis(view, axis_v, true)  # the car's proportions: the other axis is at its cap (reported)
					else:
						_fail("%s %s: %s fill %.3f outside %.2f..%.2f (other axis %.3f, limited %s, dist %.2f)" % [tag, view, spec["axis"], axis_v, spec["lo"], spec["hi"], other_v, str(limited), float(p["dist"])])
					# the composition: air to every screen edge, the car centred in its rect
					var m: float = vs.x * 0.05 - TOL_PX
					if r.position.x < m or r.position.y < m or r.end.x > vs.x - m or r.end.y > vs.y - m:
						_fail("%s %s: car box %s is nearer than 5 %% of the width to a screen edge" % [tag, view, r])
					if (r.get_center() - free.get_center()).abs().x > free.size.x * 0.02 or (r.get_center() - free.get_center()).abs().y > free.size.y * 0.02:
						_fail("%s %s: car box centre %s is off the free rect centre %s" % [tag, view, r.get_center(), free.get_center()])
					checks += 1
				for i: int in 8:  # free orbit: any yaw, any pitch, hard-near / middle / hard-far zoom
					var yaw: float = 0.2 + TAU * float(i) / 8.0
					var pitch: float = PITCHES[i % PITCHES.size()]
					for d: float in [g.orbit.min_dist, 6.0, g.orbit.max_dist]:
						g.orbit.set_pose(yaw, pitch, d)
						g._update_camera()
						g._update_camera()
						_sample(g, pts, free, "%s orbit yaw %.2f pitch %.0f dist %.1f" % [tag, yaw, pitch, d], 0.0, GarageFraming.FILL_NEAR + 0.012)
						_lens_clear(g, pts, "%s orbit yaw %.2f pitch %.0f dist %.1f" % [tag, yaw, pitch, d])
						checks += 1
				g.orbit.set_pose(2.0, 10.0, 6.0)
				g._update_camera()
		sv.queue_free()
		await frames(2)
	MSTheme.set_phone(false)
	metric("camera_checks", checks)
	for v: String in _axis_min:
		metric("%s_%s_min_max" % [v, GarageFraming.VIEW_FIT[v]["axis"]], [snappedf(float(_axis_min[v]), 0.001), snappedf(float(_axis_max[v]), 0.001)])
	for v: String in _limited:
		metric("limited_" + v, _limited[v])
	check(_reported == 0, "%d framing violations (first %d listed)" % [_reported, mini(_reported, MAX_REPORTED)])


## iPhone safe area (notch left, home bar bottom): the car box stays inside car_rect() minus those insets.
func test_car_stays_inside_the_iphone_safe_area() -> void:
	if _skip("test_car_stays_inside_the_iphone_safe_area"):
		return
	MSTheme.set_phone(true)
	MSTheme.safe_override = Vector4(160.0, 0.0, 160.0, 80.0)
	var size := Vector2i(2556, 1179)
	var sv: SubViewport = _viewport(size)
	tree.root.add_child(sv)
	var g: Node3D = (load("res://ui/garage/garage.tscn") as PackedScene).instantiate() as Node3D
	sv.add_child(g)
	await frames(6)
	for id: String in CarCatalog.garage_ids().slice(0, 3):
		g.show_car(id)
		await tree.process_frame
		await tree.process_frame
		var shadow: Node3D = g.get_node("Pivot/ContactShadow")
		var hubs: Array[Node3D] = g.car.get_wheel_nodes()
		check(hubs.size() == 4, id + " wheel hubs")
		for i in hubs.size():
			var hub := shadow.to_local(hubs[i].global_position)
			var patch := shadow.get_child(i + 1) as Node3D
			check(Vector2(hub.x, hub.z).distance_to(Vector2(patch.position.x, patch.position.z)) < 0.002, "%s tyre %d hub %s patch %s" % [id, i, hub, patch.position])
		var pts: PackedVector3Array = g.silhouette_points(false)
		var free: Rect2 = _free(g, Vector2(_canvas(size)))
		check(free.position.x >= 160.0 and free.end.x <= float(_canvas(size).x) - 160.0 and free.end.y <= float(_canvas(size).y) - 80.0, "%s: the free rect keeps out of the safe-area insets (%s)" % [id, free])
		for _i: int in 12:
			_sample(g, pts, free, "%s safe area" % id)
			for _j: int in 6:
				await tree.process_frame
		for view: String in GarageOrbit.PRESETS:
			var p: Dictionary = g.orbit.preset_pose(view)
			g.orbit.set_pose(float(p["yaw"]), float(p["pitch"]), float(p["dist"]), float(p["fov"]))
			g._update_camera()
			g._update_camera()
			_sample(g, pts, free, "%s %s safe area" % [id, view])
	MSTheme.safe_override = Vector4.ZERO
	MSTheme.set_phone(false)
	sv.queue_free()
	await frames(2)
	check(_reported == 0, "%d safe-area violations" % _reported)


## Going from one screen to another (the free rect jumps) must not make the car shrink or grow abruptly: the pose is tweened
## (distance continuous, the look shift does the reframing) and the car stays inside the rect it has to fit at every frame.
func test_screen_switch_keeps_the_car_scale_continuous() -> void:
	if _skip("test_screen_switch_keeps_the_car_scale_continuous"):
		return
	const MAX_STEP: float = 0.035  ## largest frame-to-frame change of the car box height or width
	var worst: float = 0.0
	for window: Vector2i in [Vector2i(2556, 1179), Vector2i(1334, 750)]:
		MSTheme.set_phone(window.x > 2500)
		var sv: SubViewport = _viewport(window)
		tree.root.add_child(sv)
		var g: Node3D = (load("res://ui/garage/garage.tscn") as PackedScene).instantiate() as Node3D
		sv.add_child(g)
		await frames(6)
		var vs := Vector2(_canvas(window))
		var hud: GarageHud = g.get_hud()
		hud.go_screen("garage", false)
		for id: String in ["bosfor_yildirim", "noctra_sable"]:
			g.show_car(id)
			await frames(100)
			var pts: PackedVector3Array = g.silhouette_points(false)
			var last: Rect2 = _bbox(g, pts)
			for screen: String in ["upgrades", "modify", "garage", "paint", "purchase", "garage"]:
				hud.go_screen(screen, true)
				for i: int in 70:
					await tree.process_frame
					var r: Rect2 = _bbox(g, pts)
					var step: float = maxf(absf(r.size.y / last.size.y - 1.0), absf(r.size.x / last.size.x - 1.0))
					worst = maxf(worst, step)
					if step > MAX_STEP:
						_fail("%s %s -> %s frame %d: the car box jumps by %.1f %% (%s -> %s)" % [window, id, screen, i, step * 100.0, last.size, r.size])
					if i >= 60 and not _inside(r, _free(g, vs)):
						_fail("%s %s -> %s frame %d: car box %s outside the free rect %s" % [window, id, screen, i, r, _free(g, vs)])
					last = r
				var fin: Rect2 = _bbox(g, pts)
				var rect: Rect2 = _free(g, vs)
				if _fill(fin, rect) < 0.5 or _fill(fin, rect) > GarageFraming.FILL_NEAR + 0.012:
					_fail("%s %s: %s settles at fill %.3f, outside 0.5..0.92" % [window, id, screen, _fill(fin, rect)])
		sv.queue_free()
		await frames(2)
	MSTheme.set_phone(false)
	metric("screen_switch_worst_step", snappedf(worst, 0.001))
	check(_reported == 0, "%d continuity violations" % _reported)


## A point at or behind the lens plane is an invalid pose, not a clamped depth: the box is flagged, and both solvers pull the
## camera back out of the car instead of trusting it.
func test_points_behind_the_camera_force_the_camera_back() -> void:
	if _skip("test_points_behind_the_camera_force_the_camera_back"):
		return
	var f := GarageFraming.new()
	var pts := PackedVector3Array()
	for x: float in [-1.0, 1.0]:
		for y: float in [0.1, 1.3]:
			for z: float in [-2.3, 2.3]:
				pts.append(Vector3(x, y, z))
	f.configure(pts, Vector2(1920.0, 1080.0), 46.0, Vector3(0.0, 0.7, 0.0), 0.0, Rect2(300.0, 100.0, 1300.0, 800.0))
	f.screen_rect(0.0, 5.0, 1.0, Vector2.ZERO)
	check(f.behind, "a lens 1 m from the target is inside this 4.6 m car: points are behind it")
	f.screen_rect(0.0, 5.0, 7.0, Vector2.ZERO)
	check(not f.behind, "7 m out nothing is behind the lens")
	check(f.near_dist >= 2.3 + GarageFraming.NEAR_AIR_M - 0.01, "near_dist comes from the car's own radius (%.2f)" % f.near_dist)
	var g: Vector3 = f.govern(0.0, 5.0, 0.5, Vector2.ZERO)
	f.screen_rect(0.0, 5.0, g.x, Vector2(g.y, g.z))
	check(g.x >= f.near_dist and not f.behind, "govern from inside the car ends outside it (%.2f)" % g.x)
	var s: Vector3 = f.solve(0.0, 5.0, "w", 0.8, 0.5)
	f.screen_rect(0.0, 5.0, s.x, Vector2(s.y, s.z))
	check(s.x >= f.near_dist and not f.behind, "solve from inside the car ends outside it (%.2f)" % s.x)


## The silhouette caches are bounded (LRU), emptied on garage exit, and a changed geometry is sampled again.
func test_silhouette_cache_is_bounded_and_follows_geometry() -> void:
	if _skip("test_silhouette_cache_is_bounded_and_follows_geometry"):
		return
	GarageFraming.clear_cache()
	var cap_was: int = GarageFraming.cache_cars
	GarageFraming.cache_cars = 8  # a small cap, so the test needs few cars to pass it
	var root := Node3D.new()
	add(root)
	var ids: Array[String] = []
	for entry: Dictionary in CarCatalog.ALL_CARS:
		ids.append(str(entry["id"]))
	var last: Node3D = null
	for i: int in GarageFraming.cache_cars + 3:
		var car: Node3D = (load(CarCatalog.scene_path(ids[i])) as PackedScene).instantiate() as Node3D
		root.add_child(car)
		GarageFraming.cached(ids[i], car, Transform3D(), CarLod.MIRROR_LAYER_BIT)
		last = car
	check(GarageFraming._full_cache.size() <= GarageFraming.cache_cars, "at most %d cars cached (%d)" % [GarageFraming.cache_cars, GarageFraming._full_cache.size()])
	check(not GarageFraming._full_cache.has(ids[0]) and GarageFraming._full_cache.has(ids[GarageFraming.cache_cars + 2]), "the least recently used car went first")
	var id: String = ids[GarageFraming.cache_cars + 2]
	var before: int = GarageFraming.cached(id, last, Transform3D(), CarLod.MIRROR_LAYER_BIT, false).size()
	var sig: int = GarageFraming.signature(last, CarLod.MIRROR_LAYER_BIT)
	last.scale = Vector3(0.88, 0.88, 0.88)
	check(GarageFraming.signature(last, CarLod.MIRROR_LAYER_BIT) == sig, "the entrance scale does not change the signature")
	last.scale = Vector3.ONE
	for n: Node in last.find_children("*", "MeshInstance3D", true, false):  # a kit hides a part
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi.is_visible_in_tree() and not String(mi.name).begins_with("col") and (mi.layers & CarLod.MIRROR_LAYER_BIT) == 0:
			mi.visible = false
			break
	check(GarageFraming.signature(last, CarLod.MIRROR_LAYER_BIT) != sig, "a hidden part changes the signature")
	var after: int = GarageFraming.cached(id, last, Transform3D(), CarLod.MIRROR_LAYER_BIT, false).size()
	check(after != before, "the changed car is sampled again (%d -> %d points)" % [before, after])
	GarageFraming.clear_cache()
	GarageFraming.cache_cars = cap_was
	check(GarageFraming._full_cache.is_empty() and GarageFraming._lru.is_empty(), "clear_cache empties both")
	root.queue_free()
	await frames(1)


## First-load CPU cost per car (headless, this PC): voxel sampling of the meshes and the 512-direction reduction.
func test_first_load_cost_per_car() -> void:
	if _skip("test_first_load_cost_per_car"):
		return
	var sv: SubViewport = _viewport(Vector2i(1334, 750))
	tree.root.add_child(sv)
	var g: Node3D = (load("res://ui/garage/garage.tscn") as PackedScene).instantiate() as Node3D
	sv.add_child(g)
	await frames(6)
	var collect_ms: Array[float] = []
	var reduce_ms: Array[float] = []
	for id: String in CarCatalog.garage_ids():
		g.show_car(id)
		await frames(2)
		var base := Transform3D(Basis(Vector3.UP, g.CAR_TURN), g._pivot.position)
		var t0: int = Time.get_ticks_usec()
		var full: PackedVector3Array = GarageFraming.collect(g.car, base, CarLod.MIRROR_LAYER_BIT)
		var t1: int = Time.get_ticks_usec()
		var hull: PackedVector3Array = GarageFraming.reduce(full)
		var t2: int = Time.get_ticks_usec()
		collect_ms.append(float(t1 - t0) / 1000.0)
		reduce_ms.append(float(t2 - t1) / 1000.0)
		check(hull.size() > 30 and hull.size() <= GarageFraming.SUPPORT_DIRS, "%s: %d hull points" % [id, hull.size()])
	var cs: float = 0.0
	var rs: float = 0.0
	for v: float in collect_ms:
		cs += v
	for v: float in reduce_ms:
		rs += v
	metric("collect_ms_mean_max", [snappedf(cs / collect_ms.size(), 0.1), snappedf(collect_ms.max(), 0.1)])
	metric("reduce_ms_mean_max", [snappedf(rs / reduce_ms.size(), 0.1), snappedf(reduce_ms.max(), 0.1)])
	sv.queue_free()
	await frames(2)


func test_inspect_top_preset_holds() -> void:
	var orbit := GarageOrbit.new()
	check(orbit.go_preset("top"), "top preset exists")
	orbit.step(GarageOrbit.PRESET_SECONDS + 0.1)
	orbit.step(1.0)
	check(orbit.pitch >= 75.0, "top remains near vertical after transition")
	check(orbit.go_preset("front"), "front preset exists")
	orbit.step(GarageOrbit.PRESET_SECONDS + 0.1)
	check(orbit.pitch <= orbit.max_pitch, "front retains its normal pitch")
