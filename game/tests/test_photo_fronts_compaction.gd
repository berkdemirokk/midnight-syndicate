extends "res://tests/test_case.gd"
## Exact behaviour of PhotoFronts._hide_instances (hide by compaction) on hand-built MultiMeshes, and a source guard that
## no street_fronts script writes a zero scale into a transform again. A built track reads back identity headless, so the
## buffers are set here by hand.

const FRONTS_DIR: String = "res://world/street_fronts/"
const N: int = 8

## A headless MultiMesh (dummy renderer) keeps only its counts: set_instance_* reads back identity. So the helper is
## tested in two halves on the same input: the real _hide_instances on a hand-built MultiMesh for visible_instance_count,
## and its pure move plan (_compaction_moves, the only thing the helper applies to the buffers) on plain arrays that hold
## a known transform, colour and custom data per instance.


func _mmi() -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.instance_count = N
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	return mmi


## The buffers of instance i: its own transform, colour and custom data, all derived from i.
func _buffers() -> Array:
	var out: Array = []
	for i: int in N:
		out.append([Transform3D(Basis.from_scale(Vector3.ONE * (1.0 + i)), Vector3(i * 10.0, i, -i)), Color(i / 10.0, 0.5, 0.25, 1.0), Color(0.0, i / 10.0, 0.75, 0.125)])
	return out


## One pass on both halves; `buf` is updated in place, the MultiMesh count is read back.
func _pass(mmi: MultiMeshInstance3D, buf: Array, visible_before: int, indices: Array) -> int:
	for move: Vector2i in PhotoFronts._compaction_moves(visible_before, indices):
		buf[move.x] = buf[move.y]
	var pf := PhotoFronts.new()
	pf._hide_instances(mmi, indices)
	pf.free()
	return mmi.multimesh.visible_instance_count


## The visible prefix holds exactly the ids in `kept` (any order), each with its own transform, colour and custom data.
func _expect_kept(buf: Array, visible: int, kept: Array, what: String) -> void:
	var proto: Array = _buffers()
	var seen: Array = []
	for slot: int in visible:
		var id: int = roundi((buf[slot][0] as Transform3D).origin.x / 10.0)
		seen.append(id)
		check((buf[slot][0] as Transform3D).is_equal_approx(proto[id][0]), "%s: slot %d (id %d) has a foreign transform" % [what, slot, id])
		check((buf[slot][1] as Color).is_equal_approx(proto[id][1]), "%s: slot %d (id %d) has a foreign colour" % [what, slot, id])
		check((buf[slot][2] as Color).is_equal_approx(proto[id][2]), "%s: slot %d (id %d) has foreign custom data" % [what, slot, id])
		check(absf((buf[slot][0] as Transform3D).basis.determinant()) > 1e-6, "%s: slot %d is singular" % [what, slot])
	seen.sort()
	var want: Array = kept.duplicate()
	want.sort()
	check(seen == want, "%s: visible ids %s, expected %s" % [what, str(seen), str(want)])


func _case(indices: Array, kept: Array, what: String) -> void:
	var mmi: MultiMeshInstance3D = _mmi()
	var buf: Array = _buffers()
	var count: int = _pass(mmi, buf, N, indices)
	check(count == kept.size(), "%s: visible_instance_count %d, expected %d" % [what, count, kept.size()])
	_expect_kept(buf, kept.size(), kept, what)
	mmi.free()


func test_compaction_nothing_dropped() -> void:
	_case([], range(N), "nothing dropped")


func test_compaction_one_dropped() -> void:
	_case([2], [0, 1, 3, 4, 5, 6, 7], "one dropped")


func test_compaction_several_dropped_including_the_tail() -> void:
	_case([1, 5, 7, 6], [0, 2, 3, 4], "several dropped")  # unsorted, and the last two slots are dropped too
	_case([3, 3, 0], [1, 2, 4, 5, 6, 7], "repeated index")  # a repeated index counts once


func test_compaction_all_dropped() -> void:
	_case(range(N), [], "all dropped")


## A second pass works on the slots of the visible prefix left by the first one and starts from its count.
func test_compaction_second_pass() -> void:
	var mmi: MultiMeshInstance3D = _mmi()
	var buf: Array = _buffers()
	var count: int = _pass(mmi, buf, N, [0, 7])  # slot 0 takes id 6: slots hold 6,1,2,3,4,5
	check(count == 6, "first pass: visible_instance_count %d, expected 6" % count)
	_expect_kept(buf, 6, [1, 2, 3, 4, 5, 6], "first pass")
	var slot_of_5: int = -1
	for s: int in count:
		if roundi((buf[s][0] as Transform3D).origin.x / 10.0) == 5:
			slot_of_5 = s
	count = _pass(mmi, buf, count, [slot_of_5, 1])
	check(count == 4, "second pass: visible_instance_count %d, expected 4" % count)
	var kept: Array = [2, 3, 4, 6]  # slots held 6,1,2,3,4,5; ids 5 and 1 went
	_expect_kept(buf, 4, kept, "second pass")
	count = _pass(mmi, buf, count, range(4))
	check(count == 0, "third pass (all): visible_instance_count %d, expected 0" % count)
	mmi.free()


## No script of the street fronts writes a zero scale into a transform (that was the singular instance matrix).
func test_no_zero_scale_transform_in_street_fronts_scripts() -> void:
	var rx := RegEx.new()
	rx.compile("(from_scale|scaled)\\(\\s*(Vector3\\.ZERO|Vector3\\(\\s*0(\\.0)?\\s*,\\s*0(\\.0)?\\s*,\\s*0(\\.0)?\\s*\\))\\s*\\)|scale\\s*=\\s*(Vector3\\.ZERO|Vector3\\(\\s*0(\\.0)?\\s*,\\s*0(\\.0)?\\s*,\\s*0(\\.0)?\\s*\\))")
	var scanned: int = 0
	for f: String in DirAccess.get_files_at(FRONTS_DIR):
		if not f.ends_with(".gd"):
			continue
		scanned += 1
		var n: int = 0
		for line: String in FileAccess.get_file_as_string(FRONTS_DIR + f).split("\n"):
			n += 1
			var code: String = line.get_slice("#", 0)
			if rx.search(code) != null:
				failures.append("%s:%d writes a zero scale: %s" % [f, n, line.strip_edges()])
	check(scanned >= 2, "only %d street_fronts scripts scanned" % scanned)
	metric("scripts_scanned", scanned)
