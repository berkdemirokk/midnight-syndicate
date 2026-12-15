extends "res://tests/test_case.gd"
## A track built spread over frames (CityBuilder.spread_build, what RaceScene does on a screen) must be the same world as
## one built in a single _ready: node count by class, MeshInstance3D + MultiMesh instances, lights, and a hash of the
## sorted node paths with their global positions to the centimetre. Run at --fixed-fps 60.

const TRACKS: Array[Array] = [
	["res://world/istanbul_taksim/istanbul_taksim.tscn", "night"],
	["res://world/istanbul_nisantasi/istanbul_nisantasi.tscn", "day"],
	["res://world/istanbul_bogaz/istanbul_bogaz.tscn", "sunset"],
	["res://world/istanbul_galata/istanbul_galata.tscn", "night"],
	["res://world/istanbul_yildirim/istanbul_yildirim.tscn", "night"],
	["res://world/istanbul_maslak/istanbul_maslak.tscn", "day"],
	["res://world/istanbul_dolapdere/istanbul_dolapdere.tscn", "night"],
]
const SETTLE_FRAMES: int = 120  ## deferred and physics-frame builders (tram, roadside, guard) finish inside these
static var _ANON: RegEx = RegEx.create_from_string("@(\\d+)(?=/|$)")  ## generated name suffix: @CollisionShape3D@15 -> @CollisionShape3D@
const MAX_WAIT_MS: int = 120000


func _signature(root: Node) -> Dictionary:
	var classes: Dictionary = {}
	var instances: int = 0
	var lights: int = 0
	var lines: PackedStringArray = PackedStringArray()
	var counts: Dictionary = {}  ## path -> MultiMesh instance_count
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		classes[n.get_class()] = int(classes.get(n.get_class(), 0)) + 1
		if n is MeshInstance3D:
			instances += 1
		elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
			instances += (n as MultiMeshInstance3D).multimesh.instance_count
			counts[_ANON.sub(str(root.get_path_to(n)), "@", true)] = (n as MultiMeshInstance3D).multimesh.instance_count
		if n is Light3D:
			lights += 1
		var line: String = "%s|%s" % [_ANON.sub(str(root.get_path_to(n)), "@", true), n.get_class()]  # @Class@N is a global counter
		if n is Node3D and (n as Node3D).is_inside_tree() and not str(n.name).contains("Ferry") and not str(root.get_path_to(n)).contains("Ferry"):  # a ferry sails with the clock
			var o: Vector3 = (n as Node3D).global_transform.origin
			line += "|%d,%d,%d" % [roundi(o.x * 100.0), roundi(o.y * 100.0), roundi(o.z * 100.0)]
		lines.append(line)
		stack.append_array(n.get_children())
	lines.sort()
	return {"counts": counts, "classes": classes, "instances": instances, "lights": lights, "hash": "\n".join(lines).hash(), "lines": lines}


func _build(path: String, tod: String, spread: bool) -> Dictionary:
	var track: Node = (load(path) as PackedScene).instantiate()
	track.set("time_of_day", tod)
	var city: CityBuilder = track as CityBuilder
	if spread and city != null:
		city.spread_build = true
	add(track)
	var t0: int = Time.get_ticks_msec()
	while city != null and not city.is_built and Time.get_ticks_msec() - t0 < MAX_WAIT_MS:
		await tree.process_frame
	await frames(SETTLE_FRAMES)
	var sig: Dictionary = _signature(track)
	sig["built"] = city != null and city.is_built
	sig["frames_seen"] = city.longest_slice_us if city != null else 0
	track.queue_free()
	await frames(5)
	return sig


var mode_b: bool = OS.get_cmdline_user_args().has("--plain-twice") == false


func test_spread_build_is_the_same_world() -> void:
	for t: Array in TRACKS:
		var path: String = t[0]
		var plain: Dictionary = await _build(path, t[1], false)
		var spread: Dictionary = await _build(path, t[1], mode_b)
		var tag: String = path.get_file()
		check(bool(plain["built"]) and bool(spread["built"]), "%s: not built (plain %s, spread %s)" % [tag, str(plain["built"]), str(spread["built"])])
		check(plain["classes"] == spread["classes"], "%s: node counts by class differ: %s vs %s" % [tag, str(plain["classes"]), str(spread["classes"])])
		check(plain["instances"] == spread["instances"], "%s: mesh + multimesh instances %d vs %d" % [tag, plain["instances"], spread["instances"]])
		check(plain["lights"] == spread["lights"], "%s: lights %d vs %d" % [tag, plain["lights"], spread["lights"]])
		if plain["instances"] != spread["instances"]:
			var pc: Dictionary = plain["counts"]
			var sc: Dictionary = spread["counts"]
			var diffs: PackedStringArray = PackedStringArray()
			for k: String in pc:
				if int(pc[k]) != int(sc.get(k, -1)):
					diffs.append("%s %d vs %d" % [k, pc[k], int(sc.get(k, -1))])
			for k: String in sc:
				if not pc.has(k):
					diffs.append("%s only spread (%d)" % [k, sc[k]])
			print("DIFF ", tag, " ", diffs.slice(0, 12))
		if plain["hash"] != spread["hash"]:
			var a: PackedStringArray = plain["lines"]
			var b: PackedStringArray = spread["lines"]
			var first: String = ""
			for i: int in mini(a.size(), b.size()):
				if a[i] != b[i]:
					first = "plain '%s' vs spread '%s'" % [a[i], b[i]]
					break
			check(false, "%s: path + position hash differs (%d vs %d nodes), first: %s" % [tag, a.size(), b.size(), first])
		metric(tag + "_nodes", (plain["lines"] as PackedStringArray).size())
		metric(tag + "_instances", plain["instances"])
		metric(tag + "_longest_slice_ms", snappedf(float(spread["frames_seen"]) / 1000.0, 0.1))
