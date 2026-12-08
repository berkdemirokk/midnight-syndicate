extends "res://tests/test_case.gd"
## Animated crowd walkers (world/crowd_anim/crowd_walkers.gd, prototype on Taksim): every walker glb carries the three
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
	var w := CrowdWalkers.new()
	track.add_child(w)
	await frames(4)
	check(w.walkers.size() == int(CrowdWalkers.COUNT[Settings.get_preset_id()]), "pool %d" % w.walkers.size())
	check(int(CrowdWalkers.COUNT["low"]) <= 8, "Low pool over 8 skinned walkers")
	var start: Array = []
	for d: Dictionary in w.walkers:
		start.append((d.node as Node3D).global_position)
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
		if not d.walking:
			check(p.distance_to(start[i]) < 0.01, "standing walker %d slid" % i)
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
