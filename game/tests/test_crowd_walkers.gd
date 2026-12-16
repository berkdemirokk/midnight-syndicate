extends "res://tests/test_case.gd"
## Animated crowd walkers (world/crowd_anim/crowd_walkers.gd, production): every walker glb carries the three
## looping clips on the trimmed UAL skeleton and stays within the triangle budget; the pool keeps its preset count,
## everybody stands off the road, walkers move and stand people do not, and the Low pool is small.

const TRACK: String = "res://world/istanbul_taksim/istanbul_taksim.tscn"
const MAX_BONES: int = 24  ## UAL skeleton with the fingers dropped: 23
const MAX_TRIS: int = 1200


func test_walker_kits() -> void:
	for fig: String in CrowdWalkers.FIGURES:
		var root: Node = (load(CrowdWalkers.WALKER_DIR % fig) as PackedScene).instantiate()
		var skel: Skeleton3D = root.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var anim: AnimationPlayer = root.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		var mi: MeshInstance3D = root.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		check(skel.get_bone_count() <= MAX_BONES, "%s: %d bones" % [fig, skel.get_bone_count()])
		for clip: String in ["walk", "idle", "talk"]:
			check(anim.has_animation(clip), "%s: no %s clip" % [fig, clip])
		var tris: int = 0
		for i: int in mi.mesh.get_surface_count():
			var idx: PackedInt32Array = mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX]
			tris += idx.size() / 3
		check(tris <= MAX_TRIS, "%s: %d tris" % [fig, tris])
		var box: AABB = mi.get_aabb()
		check(box.size.y > 1.6 and box.size.y < 2.0, "%s: %.2f m tall" % [fig, box.size.y])
		root.free()


func test_pool_off_the_road_and_moving() -> void:
	var track: Track = (load(TRACK) as PackedScene).instantiate() as Track
	add(track)
	var cam := Camera3D.new()
	add(cam)
	var s0: float = 200.0
	cam.global_position = track.get_point_at(s0) + Vector3.UP * 1.5
	cam.make_current()
	var w := track.get_node("CrowdWalkers") as CrowdWalkers
	await frames(4)
	check(w.walkers.size() == int(CrowdWalkers.COUNT[Settings.get_preset_id()]), "pool %d" % w.walkers.size())
	check(int(CrowdWalkers.COUNT["low"]) <= 8, "Low pool over 8 skinned walkers")
	var start: Array = []
	var initially_walking: Array[bool] = []
	var stopped: Array[int] = []
	for d: Dictionary in w.walkers:
		start.append((d.node as Node3D).global_position)
		initially_walking.append(d.walking)
	await frames(30)
	var half: float = track.width * 0.5
	var moved: int = 0
	for i: int in w.walkers.size():
		var d: Dictionary = w.walkers[i]
		var p: Vector3 = (d.node as Node3D).global_position
		if not (d.node as Node3D).visible:
			continue
		var gap: float = absf(track.get_lateral_offset(p, track.get_progress(p))) - half
		check(gap >= 0.5, "walker %d is %.2f m from the road edge" % [i, gap])
		check(not w._near_car(float(d.s), float(d.side)), "walker %d stands in a parked car at s=%.1f" % [i, d.s])
		if d.walking and p.distance_to(start[i]) > 0.1:
			moved += 1
		if not initially_walking[i]:
			check(p.distance_to(start[i]) < 0.01, "standing walker %d slid" % i)
		# A walker can reach a blocked segment. Once stopped it must stay put too.
		if not d.walking:
			stopped.append(i)
			start[i] = p
	await frames(3)
	for i: int in stopped:
		var d: Dictionary = w.walkers[i]
		if not d.walking and (d.node as Node3D).visible:
			check((d.node as Node3D).global_position.distance_to(start[i]) < 0.01, "stopped walker %d slid" % i)
	metric("crowd_walkers_moving", moved)
	metric("crowd_walkers_parked_cars_seen", w.cars.size())
	## Istiklal has no parked cars since Lane C e4a2ba35 (pedestrian street), so cars may be 0 here; the per-walker
	## _near_car check above still holds whenever cars exist.
	check(moved >= 1, "no walker moved in 30 frames")
	var c: Dictionary = w.cost()
	metric("crowd_walkers_tris", c["tris"])
	check(int(c["draws"]) <= w.walkers.size(), "draws %d" % c["draws"])
	await cleanup([track, cam])


func test_near_car_keeps_clear_of_a_synthetic_parked_car() -> void:
	## Istiklal has no parked cars since e4a2ba35, so the avoidance is checked on its own: one car at s 100 on the +1 side
	## of a 1000 m lap, and one at s 999 to check the wrap past the start line.
	var tr := Track.new()
	tr.length = 1000.0
	var w := CrowdWalkers.new()
	w.set("_track", tr)
	w.cars = [Vector2(100.0, 1.0), Vector2(999.0, -1.0)]
	var clear: float = CrowdWalkers.CAR_CLEAR_M
	check(w._near_car(100.0, 1.0), "walker on the car is not blocked")
	check(w._near_car(100.0 + clear - 0.1, 1.0), "walker just inside the clear distance is not blocked")
	check(not w._near_car(100.0 + clear + 0.1, 1.0), "walker past the clear distance is blocked")
	check(not w._near_car(100.0, -1.0), "walker across the road from the car is blocked")
	check(w._near_car(1.0, -1.0), "car at s 999 does not block s 1 (lap wrap)")
	check(not w._near_car(500.0, 1.0), "walker far from every car is blocked")
	w.free()
	tr.free()


func test_galata_reversed_pool() -> void:
	var track := (load("res://world/istanbul_galata/istanbul_galata.tscn") as PackedScene).instantiate() as Track
	add(track)
	track.set_reversed(true)
	var cam := Camera3D.new()
	add(cam)
	cam.global_position = track.get_point_at(200.0) + Vector3.UP * 1.5
	cam.make_current()
	var w := track.get_node("CrowdWalkers") as CrowdWalkers
	track.add_child(CrowdWalkers.new())
	await frames(12)
	check(track.find_children("*", "CrowdWalkers", false, false).size() == 1, "only one production pool")
	var seen := 0
	var spots: Array[Vector3] = []
	for d: Dictionary in w.walkers:
		if not (d.node as Node3D).visible:
			continue
		var pos := (d.node as Node3D).global_position
		var s := track.get_progress(pos)
		var lat := track.get_lateral_offset(pos, s)
		var span := track.get_kerb_span(s)
		check(lat < span.x - 0.5 or lat > span.y + 0.5, "reversed walker clears kerb")
		for other: Vector3 in spots:
			check(pos.distance_to(other) > 0.65, "no overlapping walkers")
		spots.append(pos)
		seen += 1
	metric("galata_reverse_visible", seen)
	check(seen > 0, "reversed Galata has a visible pool")
	await cleanup([track, cam])


func test_each_istanbul_track_uses_one_shared_walker_pool() -> void:
	for district: String in ["galata", "taksim", "nisantasi", "yildirim", "bogaz", "maslak", "dolapdere"]:
		var path := "res://world/istanbul_%s/istanbul_%s.tscn" % [district, district]
		var track := (load(path) as PackedScene).instantiate() as Track
		var pool := track.get_node_or_null("CrowdWalkers") as CrowdWalkers
		check(pool != null and track.find_children("*", "CrowdWalkers", false, false).size() == 1, district + " has one animated walker pool")
		check(track.has_node("PavementCrowd") or track.has_node("Crowd") or track.has_node("Boulevard"), district + " supplies a spectator source")
		track.free()
	check(CrowdWalkers.COUNT["low"] == 2 and CrowdWalkers.COUNT["medium"] == 6 and CrowdWalkers.COUNT["high"] == 10, "unchanged walker budgets")


func test_spectator_atlas_separates_poses() -> void:
	var order := PavementCrowd.SPECTATORS
	for id in 16:
		check(order.count(id) == 1, "every outfit appears once in each cycle")
	for camera in [0, 3, 6, 9, 15]:
		var i := order.find(camera)
		for gap in [1, 2]:
			check(order[(i + gap) % order.size()] not in [0, 3, 6, 9, 15], "avoid several identical phone poses in a trio")


func test_galata_spectators_clear_parked_cars() -> void:
	# Recreate the Galata
	# bend overlap in car space, then rotate the sedan across the world axes.
	var crowd := PavementCrowd.new()
	var car := Transform3D(Basis(Vector3.UP, 0.72), Vector3(99.045, -0.016, -273.934))
	var sedan := AABB(Vector3(-0.95, 0.0, -2.342), Vector3(1.9, 1.45, 4.682))
	var clear := car * Vector3(1.5, 0.16, 0.0)
	crowd.people = [
		{"pos": car * Vector3(-0.522, 0.166, 1.379)},
		{"pos": car * Vector3(1.37, 0.16, 0.0)},
		{"pos": car * Vector3(0.0, 0.16, -2.6)},
		{"pos": clear},
	]
	crowd._filter_parked([car.affine_inverse()], sedan)
	check(crowd.people.size() == 1 and crowd.people[0].pos == clear, "only the spectator beside the rotated parking bay should remain")
	crowd.free()


func test_galata_parked_footprints_survive_headless_build() -> void:
	var track := (load("res://world/istanbul_galata/istanbul_galata.tscn") as PackedScene).instantiate() as CityBuilder
	add(track)
	await frames(12)
	var crowd := track.get_node("PavementCrowd") as PavementCrowd
	check(track.parked_inverse.size() > 0 and crowd.people.size() > 100, "Galata has parked vehicles and a live crowd")
	var overlaps := 0
	check(track.parked_inverse.size() == 8, "all eight quay vehicles have a clear bay")
	for inv in track.parked_inverse:
		var origin: Vector3 = track.to_local(inv.affine_inverse().origin)
		var index := track._c_index(track.get_progress(origin))
		var lateral := (Vector2(origin.x, origin.z) - track._c_pos[index]).dot(track._c_right[index])
		var edge := track._c_water[index] if lateral < 0.0 else track._c_land[index]
		check(edge - absf(lateral) - track.parked_bounds.size.x * 0.5 >= 1.8, "free walking path past parked cars")
		check(absf(origin.y + track.parked_bounds.position.y - track._c_y[index] - 0.15) < 0.03, "tyres touch raised paving")
	var box := track.parked_bounds.grow(0.46)
	for person: Dictionary in crowd.people:
		for inv in track.parked_inverse:
			if box.has_point(inv * (person.pos + Vector3.UP * 0.6)):
				overlaps += 1
	var staggered := 0
	for i in range(1, crowd.people.size()):
		var delta: Vector3 = crowd.people[i].pos - crowd.people[i - 1].pos
		var gap := Vector2(delta.x, delta.z).length()
		if gap > 0.8 and gap < 1.1:
			staggered += 1
	metric("staggered_pairs", staggered)
	check(staggered > 20, "spectator groups spread across the pavement where space allows")
	metric("parked_overlaps", overlaps)
	metric("spectators", crowd.people.size())
	check(overlaps == 0, "spectators clear real parking bays")
	await cleanup([track])
