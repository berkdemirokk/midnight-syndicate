extends "res://tests/test_case.gd"
## The setup of the street rows (PhotoFronts) and of the Galata dressing, run over many frames after a spread track build,
## must build exactly what the plain setup builds: node count by class, mesh + multimesh instances and a hash of the sorted
## node paths with their global positions to the centimetre. Run at --fixed-fps 60.

const CASES: Array[Array] = [  ## track scene, time of day, dressing: "rows" (PhotoFronts as RaceScene adds it) or "galata" (GalataDistrict.dress)
	["res://world/istanbul_bogaz/istanbul_bogaz.tscn", "night", "rows"],
	["res://world/istanbul_maslak/istanbul_maslak.tscn", "day", "rows"],
	["res://world/istanbul_yildirim/istanbul_yildirim.tscn", "night", "rows"],
	["res://world/istanbul_galata/istanbul_galata.tscn", "night", "galata"],
]
static var _ANON: RegEx = RegEx.create_from_string("@(\\d+)(?=/|$)")  ## generated name suffix: @CollisionShape3D@15 -> @CollisionShape3D@
const MAX_WAIT_MS: int = 120000


func _signature(root: Node) -> Dictionary:
	var classes: Dictionary = {}
	var instances: int = 0
	var lines: PackedStringArray = PackedStringArray()
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		classes[n.get_class()] = int(classes.get(n.get_class(), 0)) + 1
		if n is MeshInstance3D:
			instances += 1
		elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
			instances += (n as MultiMeshInstance3D).multimesh.instance_count
		var path: String = _ANON.sub(str(root.get_path_to(n)), "@", true)
		var line: String = "%s|%s" % [path, n.get_class()]
		if n is Node3D and (n as Node3D).is_inside_tree() and not path.contains("Ferry"):
			var o: Vector3 = (n as Node3D).global_transform.origin
			line += "|%d,%d,%d" % [roundi(o.x * 100.0), roundi(o.y * 100.0), roundi(o.z * 100.0)]
		lines.append(line)
		stack.append_array(n.get_children())
	lines.sort()
	return {"classes": classes, "instances": instances, "hash": "\n".join(lines).hash(), "lines": lines}


## Returns the signature of the track and everything the dressing added next to it.
func _dress(c: Array, spread: bool) -> Dictionary:
	var world := Node3D.new()
	add(world)
	var track: CityBuilder = (load(String(c[0])) as PackedScene).instantiate() as CityBuilder
	track.set("time_of_day", String(c[1]))
	track.spread_build = spread
	world.add_child(track)
	var t0: int = Time.get_ticks_msec()
	while not track.is_built and Time.get_ticks_msec() - t0 < MAX_WAIT_MS:
		await tree.process_frame
	await frames(3)
	if String(c[2]) == "galata":
		await GalataDistrict.dress(world, track, String(c[1]), String(c[1]) == "night")
	else:
		var rows := PhotoFronts.new()
		rows.name = "StreetFronts"
		world.add_child(rows)
		await rows.setup(track, String(c[1]))
	await frames(60)  # the helpers that start on a physics tick
	t0 = Time.get_ticks_msec()
	while not track.helpers_idle() and Time.get_ticks_msec() - t0 < MAX_WAIT_MS:  # the spread helpers count themselves
		await tree.process_frame
	var sig: Dictionary = _signature(world)
	world.queue_free()
	await frames(5)
	return sig


func test_spread_dressing_is_the_same_world() -> void:
	for c: Array in CASES:
		var plain: Dictionary = await _dress(c, false)
		var spread: Dictionary = await _dress(c, true)
		var tag: String = "%s %s" % [String(c[0]).get_file(), String(c[2])]
		check(plain["classes"] == spread["classes"], "%s: node counts by class differ: %s vs %s" % [tag, str(plain["classes"]), str(spread["classes"])])
		check(plain["instances"] == spread["instances"], "%s: mesh + multimesh instances %d vs %d" % [tag, plain["instances"], spread["instances"]])
		if plain["hash"] != spread["hash"]:
			var a: PackedStringArray = plain["lines"]
			var b: PackedStringArray = spread["lines"]
			var first: String = ""
			for i: int in mini(a.size(), b.size()):
				if a[i] != b[i]:
					first = "plain '%s' vs spread '%s'" % [a[i], b[i]]
					break
			check(false, "%s: path + position hash differs (%d vs %d nodes), first: %s" % [tag, a.size(), b.size(), first])
		metric(tag + " nodes", (plain["lines"] as PackedStringArray).size())
		metric(tag + " instances", plain["instances"])
