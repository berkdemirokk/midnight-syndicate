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
	var sig_helpers_pending: int = 0
	var track: Node = (load(path) as PackedScene).instantiate()
	track.set("time_of_day", tod)
	var city: CityBuilder = track as CityBuilder
	if spread and city != null:
		city.spread_build = true
	add(track)
	var t0: int = Time.get_ticks_msec()
	while city != null and not city.is_built and Time.get_ticks_msec() - t0 < MAX_WAIT_MS:
		await tree.process_frame
	if spread and city != null:  # the helpers (dressing, crowd, guard wall) are done when the track says so, not after a number of frames a slow runner may not reach
		while not city.helpers_idle() and Time.get_ticks_msec() - t0 < MAX_WAIT_MS:
			await tree.process_frame
		sig_helpers_pending = city.helpers_pending + city.helper_holds
		await frames(5)  # a deferred node added by the last helper
	else:
		await frames(SETTLE_FRAMES)  # a plain build: deferred and physics-frame builders finish inside these
	var sig: Dictionary = _signature(track)
	sig["built"] = city != null and city.is_built
	sig["helpers_pending"] = sig_helpers_pending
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
		check(int(spread["helpers_pending"]) == 0, "%s: %d helpers still pending when the wait ended" % [tag, spread["helpers_pending"]])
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


## A slow runner or phone: the helpers get a tiny budget per frame, so they take many frames after `built`. The world must still
## be the same once helpers_idle() says so (it was not when the test waited a fixed 120 frames: CI, istanbul_taksim).
func test_slow_helpers_still_build_the_same_world() -> void:
	var path: String = "res://world/istanbul_taksim/istanbul_taksim.tscn"
	var plain: Dictionary = await _build(path, "night", false)
	var saved: int = CityBuilder.helper_budget_us
	CityBuilder.helper_budget_us = 1500
	var slow: Dictionary = await _build(path, "night", mode_b)
	CityBuilder.helper_budget_us = saved
	check(int(slow["helpers_pending"]) == 0, "taksim slow: %d helpers still pending" % slow["helpers_pending"])
	check(plain["classes"] == slow["classes"], "taksim slow: node counts by class differ: %s vs %s" % [str(plain["classes"]), str(slow["classes"])])
	check(plain["instances"] == slow["instances"], "taksim slow: instances %d vs %d" % [plain["instances"], slow["instances"]])
	check(plain["hash"] == slow["hash"], "taksim slow: path + position hash differs")


## The helper count: begin and end are idempotent per helper node, the track is idle only when built and nothing is pending, and
## helpers_done fires once at the moment the last helper ends after the build.
func test_helper_bookkeeping() -> void:
	var city := CityBuilder.new()  # not in the tree: no _ready, no build
	city.spread_build = true
	var a := Node.new()
	var b := Node.new()
	city.add_child(a)
	city.add_child(b)
	var fired: Array[int] = [0]
	city.helpers_done.connect(func() -> void: fired[0] += 1)
	check(not city.helpers_idle(), "not idle before the build")
	CityBuilder.helper_begin(a)
	CityBuilder.helper_begin(a)
	CityBuilder.helper_begin(b)
	check(city.helpers_pending == 2, "two helpers pending, a begun twice counts once: %d" % city.helpers_pending)
	city.is_built = true
	check(not city.helpers_idle(), "built but helpers pending")
	CityBuilder.helper_end(a)
	CityBuilder.helper_end(a)
	check(city.helpers_pending == 1 and fired[0] == 0, "a ended twice counts once, not done yet")
	city.helper_holds = 1
	CityBuilder.helper_end(b)
	check(city.helpers_pending == 0 and not city.helpers_idle() and fired[0] == 0, "a hold keeps the track busy")
	city.helper_holds = 0
	city.helper_count(1)
	city.helper_count(-1)
	check(city.helpers_idle() and fired[0] == 1, "idle and signalled once the last one ended, fired %d" % fired[0])
	var plain := CityBuilder.new()
	var c := Node.new()
	plain.add_child(c)
	CityBuilder.helper_begin(c)
	check(plain.helpers_pending == 0, "a plain build counts nothing")
	city.free()
	plain.free()
