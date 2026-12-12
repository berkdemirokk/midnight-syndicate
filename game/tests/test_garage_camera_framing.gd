extends "res://tests/test_case.gd"
## Garage camera framing, every catalogue car on four screens (own file: CI shards by file, and this one loads every car).
## The silhouette (all sampled mesh points, projected by the real Camera3D) must stay inside GarageHud.car_rect() with the
## safe area taken out: at the four named views (also at 82.5 % fill, inside 80-85 %), at 8 orbit yaws x 3 zoom settings
## (hard min, middle, hard max) and at 10 points of the car-change transition. Containment is never loosened.

## Window sizes. The game stretches the 2D canvas (project.godot: canvas_items, 1920x1080 base, aspect expand), so the HUD and the
## camera work in canvas px: _canvas() gives that size, and the viewport below is stretched to it as the window is.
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
const MIN_WIDTH_FILL: float = 0.70  ## overview, side, rear 3/4: the silhouette's width against the free rect's
const MIN_WIDTH_FILL_FRONT: float = 0.55

var _reported: int = 0
var _worst_fill: float = 0.0
var _fills: Array[float] = []
var _width_min: Dictionary = {}


func _note_width(view: String, wf: float) -> void:
	_width_min[view] = minf(float(_width_min.get(view, 9.0)), wf)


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


## The width fill the pose must reach: `floor`, or where the free rect is so wide and short that the car's own proportions
## cannot get there at the height fill (width fill is at most FILL x the car's width / height as seen from the camera, over the
## rect's width / height), 80 % of what they allow (perspective and the yaw choice move it a few %).
func _width_floor(g: Node3D, pts: PackedVector3Array, free: Rect2, floor_fill: float) -> float:
	var cam: Transform3D = g.get_camera().global_transform
	var xf: Transform3D = g._pivot.global_transform
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p: Vector3 in pts:
		var w: Vector3 = xf * ((p - g._pivot.position) * g.car.scale.x)
		var a := Vector2(w.dot(cam.basis.x), w.dot(cam.basis.y))
		lo = lo.min(a)
		hi = hi.max(a)
	var aspect: float = (hi.x - lo.x) / maxf(hi.y - lo.y, 0.01)
	var cap: float = 0.825 * aspect * free.size.y / free.size.x
	return minf(floor_fill, 0.8 * cap)


func _free(g: Node3D, vs: Vector2) -> Rect2:
	var ins: Vector4 = MSTheme.safe_insets()
	var m: float = vs.x * 0.05  # the free rect keeps 5 % of the width from every screen edge
	var e := Vector4(maxf(ins.x, m), maxf(ins.y, m), maxf(ins.z, m), maxf(ins.w, m))
	return g.get_hud().car_rect().intersection(Rect2(e.x, e.y, vs.x - e.x - e.z, vs.y - e.y - e.w))


func _inside(r: Rect2, free: Rect2) -> bool:
	return r.position.x >= free.position.x - TOL_PX and r.position.y >= free.position.y - TOL_PX and r.end.x <= free.end.x + TOL_PX and r.end.y <= free.end.y + TOL_PX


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
	await _run(["garage"])


## The same on the other six garage screens: each has its own free rect (GarageHud.car_rect follows the screen shown).
func test_every_car_stays_in_the_free_rect_of_every_garage_screen() -> void:
	await _run(["collection", "upgrades", "modify", "paint", "rims", "purchase"])


func _run(screens: Array) -> void:
	var ids: Array[String] = CarCatalog.garage_ids()
	check(ids.size() >= 30, "the catalogue has the 30 shop cars (%d)" % ids.size())
	var checks: int = 0
	var fits: Dictionary = {}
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
					var f: float = _fill(r, free)
					fits["%s %s %s" % [size, id, view]] = f
					_fills.append(f)
					if not _inside(r, free):
						_fail("%s %s: car box %s leaves the free rect %s" % [tag, view, r, free])
					elif f < 0.80 or f > 0.85:
						_fail("%s %s: fill %.3f is outside 0.80..0.85 (dist %.2f, hard limits %.1f..%.1f)" % [tag, view, f, float(p["dist"]), g.orbit.min_dist, g.orbit.max_dist])
					# the composition: air to every screen edge, the car centred in its rect, and the width not left empty
					var m: float = vs.x * 0.05 - TOL_PX
					if r.position.x < m or r.position.y < m or r.end.x > vs.x - m or r.end.y > vs.y - m:
						_fail("%s %s: car box %s is nearer than 5 %% of the width to a screen edge" % [tag, view, r])
					if (r.get_center() - free.get_center()).abs().x > free.size.x * 0.02 or (r.get_center() - free.get_center()).abs().y > free.size.y * 0.02:
						_fail("%s %s: car box centre %s is off the free rect centre %s" % [tag, view, r.get_center(), free.get_center()])
					var wf: float = r.size.x / free.size.x
					_note_width(view, wf)
					var want: float = _width_floor(g, pts, free, MIN_WIDTH_FILL_FRONT if view == "front" else MIN_WIDTH_FILL)
					if wf < want:
						_fail("%s %s: width fill %.3f is under %.3f (free rect %s)" % [tag, view, wf, want, free])
					checks += 1
				for i: int in 8:  # free orbit: any yaw, any pitch, hard-near / middle / hard-far zoom
					var yaw: float = 0.2 + TAU * float(i) / 8.0
					var pitch: float = PITCHES[i % PITCHES.size()]
					for d: float in [g.orbit.min_dist, 6.0, g.orbit.max_dist]:
						g.orbit.set_pose(yaw, pitch, d)
						g._update_camera()
						g._update_camera()
						_sample(g, pts, free, "%s orbit yaw %.2f pitch %.0f dist %.1f" % [tag, yaw, pitch, d], 0.0, 1.0)
						checks += 1
				g.orbit.set_pose(2.0, 10.0, 6.0)
				g._update_camera()
		sv.queue_free()
		await frames(2)
	MSTheme.set_phone(false)
	var lo: float = 1.0
	var hi: float = 0.0
	for f: float in _fills:
		lo = minf(lo, f)
		hi = maxf(hi, f)
	metric("camera_checks", checks)
	for v: String in _width_min:
		metric("width_fill_min_" + v, snappedf(float(_width_min[v]), 0.001))
	metric("camera_fit_fill_min", snappedf(lo, 0.001))
	metric("camera_fit_fill_max", snappedf(hi, 0.001))
	check(_reported == 0, "%d framing violations (first %d listed)" % [_reported, mini(_reported, MAX_REPORTED)])


## iPhone safe area (notch left, home bar bottom): the car box stays inside car_rect() minus those insets.
func test_car_stays_inside_the_iphone_safe_area() -> void:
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
			_sample(g, pts, free, "%s %s safe area" % [id, view], 0.80, 0.85)
	MSTheme.safe_override = Vector4.ZERO
	MSTheme.set_phone(false)
	sv.queue_free()
	await frames(2)
	check(_reported == 0, "%d safe-area violations" % _reported)


## Going from one screen to another (the free rect jumps) must not make the car shrink or grow abruptly: the pose is tweened
## (distance continuous, the look shift does the reframing) and the car stays inside the rect it has to fit at every frame.
func test_screen_switch_keeps_the_car_scale_continuous() -> void:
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
				if absf(_fill(fin, rect) - 0.825) > 0.03:
					_fail("%s %s: %s settles at fill %.3f, not near 0.825" % [window, id, screen, _fill(fin, rect)])
		sv.queue_free()
		await frames(2)
	MSTheme.set_phone(false)
	metric("screen_switch_worst_step", snappedf(worst, 0.001))
	check(_reported == 0, "%d continuity violations" % _reported)
