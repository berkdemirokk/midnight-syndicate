class_name RoadsideNear
extends RefCounted
## Near-car speed references (speed-feel lane, 2026-12-10). RoadsideRhythm puts its bollards behind the race corridor,
## 7-10 m from the racing line on the wide streets: too far out to streak past. The nearest things to the car are the
## kerb and, on the walled streets, the low edge barrier 0.3 m behind it, and both were plain grey stone. This paints them:
## - kerb blocks along both kerbs, red / white on the bends (and 12 m either side), weathered black / white on the
##   straights, as Istanbul's painted kerbs are. Block lengths are jittered, so the pattern never strobes or seems to
##   stand still at a frame rate (a regular 1 m pattern at 200 km/h and 30 fps moves almost one period per frame);
## - the same paint on the road face of the edge barrier, where a barrier is there;
## - road studs on both edge lines every STUD_STEP_M (amber left, white right) and in the gaps of the dashed lane lines
##   (CityBuilder.lane_lines_m, the build_road config's lane_lines), whose reflectors glow at night. The lane studs are
##   the only references inside the corridor, 0-4 m from the racing line: 2 cm high, no collider, a car rolls over them.
## Everything is found on the real geometry with ray casts a physics frame after the build (as TrackGuard does): a block
## goes down only where the kerb step is measured, a barrier panel only where a barrier face is hit 0.3 m behind it, so
## no paint floats in a tunnel, a trench, a crossing or over a missing kerb. Scaled unit boxes with one shader, grouped
## per CELL_M of lap into one MultiMesh (one draw), distance culled, no shadows, no colliders (the guard wall stands in
## front: no car reaches them).

const SHADER: Shader = preload("res://world/roadside/roadside_paint.gdshader")
const GRIME: String = "res://assets/textures/cc0/dirty_concrete/basecolor.jpg"  ## CC0 Poly Haven, already shipped
const GRIME_ROUGH: String = "res://assets/textures/cc0/dirty_concrete/roughness.jpg"
const CELL_M: float = 48.0
const END_M: Dictionary = {"low": 60.0, "medium": 90.0, "high": 120.0}  ## view range per preset id
## Kerb profile of build_road.py: face from the road edge up to 0.15 m, top 0.05-0.30 m out; barrier face at +0.30 m.
const KERB_H: float = 0.15
const KERB_TOP_M: float = 0.30
const PAINT_SKIN_M: float = 0.012  ## paint box stands this far proud of the stone it covers
const PAINT_LIFT_M: float = 0.03  ## and this far above the kerb top: at 0.012 the stone showed through as hairlines at distance
const BLOCK_BEND: Vector2 = Vector2(0.9, 1.3)  ## block length range (m) on bends
const BLOCK_STRAIGHT: Vector2 = Vector2(1.7, 2.8)  ## and on the straights
const BLOCK_JOINT_M: float = 0.04  ## unpainted joint between two blocks
const BEND_RADIUS_M: float = 140.0  ## same threshold as the RoadsideRhythm delineators
const BEND_PAD: int = 6  ## centreline samples either side of a bend that keep the bend colours (about 12 m)
const STUD_STEP_M: float = 8.0
const STUD_IN_M: float = 0.30  ## stud centre inside the kerb line (on the 0.225-0.375 m edge line)
const LANE_DASH_M: Vector2 = Vector2(12.0, 3.0)  ## build_road.py lane dashes: a 3 m dash every 12 m from s = 0
const LANE_KERB_CLEAR_M: float = 0.8  ## no lane stud nearer the kerb than this (a lane line that runs into a narrowing)
const STUD_SIZE: Vector3 = Vector3(0.09, 0.014, 0.07)  ## across, up, along; 12 x 10 cm and bright, they read as loose white tiles beside the car
const KERB_STEP_RANGE: Vector2 = Vector2(0.09, 0.22)  ## measured kerb top above the road beside it, to count as a kerb
const BARRIER_HIT_RANGE: Vector2 = Vector2(0.18, 0.45)  ## barrier face distance outside the kerb line, to count
const BARRIER_MIN_H: float = 0.3
const OWN_STRETCH: int = 20  ## centreline samples either side that are the block's own stretch (crossing check)
const GRID_M: float = 16.0
const WORLD_MASK: int = 1

const C_BEND: Array[Color] = [Color(0.48, 0.035, 0.03), Color(0.78, 0.78, 0.74)]
const C_STRAIGHT: Array[Color] = [Color(0.1, 0.1, 0.105), Color(0.66, 0.66, 0.62)]  ## dark block 0.035 until 2026-12-14: in shade it was a black hole, not painted concrete
const C_STUD: Array[Color] = [Color(0.95, 0.52, 0.08), Color(0.86, 0.88, 0.9)]  ## left (amber), right (white)
const GLOW: Dictionary = {"night": 1.4, "sunset": 0.15, "day": 0.0}

var counts: Dictionary = {"kerb": 0, "barrier": 0, "stud": 0, "lane_stud": 0}
var rejected: Dictionary = {"no_kerb": 0, "crossing": 0}
var records: Array[Dictionary] = []  ## {kind, s, side, xf (builder space, scaled unit box), lat (signed m from the centreline sample)}
var material: ShaderMaterial = null
var root: Node3D = null
var _grid: Dictionary = {}


## Plans and emits a physics frame after now (the road colliders must be in the space). Returns the planner at once;
## its counts fill in when `root` is set.
static func build_soon(b: CityBuilder, preset_id: String) -> RoadsideNear:
	var r := RoadsideNear.new()
	if "--no-roadside-near" in OS.get_cmdline_user_args() or not b.is_inside_tree():
		return r
	r._deferred(b, preset_id)
	return r


func _deferred(b: CityBuilder, preset_id: String) -> void:
	await b.get_tree().physics_frame
	if not is_instance_valid(b) or not b.is_inside_tree():
		return
	plan(b, b.get_world_3d().direct_space_state)
	emit(b, preset_id)
	b.helper_count(-1)


func plan(b: CityBuilder, space: PhysicsDirectSpaceState3D) -> void:
	counts = {"kerb": 0, "barrier": 0, "stud": 0, "lane_stud": 0}
	rejected = {"no_kerb": 0, "crossing": 0}
	records.clear()
	var n: int = b._c_pos.size()
	if n < BEND_PAD * 2 + 1:
		return
	_index(b)
	var bend := PackedByteArray()
	bend.resize(n)
	for i: int in n:
		if _bend_radius(b, i) < BEND_RADIUS_M:
			for k: int in range(-BEND_PAD, BEND_PAD + 1):
				bend[posmod(i + k, n)] = 1
	var lap: float = b._c_spacing * float(n)
	var rng := RandomNumberGenerator.new()
	for side: int in [-1, 1]:
		rng.seed = 7919 + side  # same pattern every load
		var s: float = 0.0
		var colour: int = 0
		while s < lap:
			var i: int = posmod(roundi(s / b._c_spacing), n)
			var span: Vector2 = BLOCK_BEND if bend[i] == 1 else BLOCK_STRAIGHT
			var len_m: float = rng.randf_range(span.x, span.y)
			_place_block(b, space, s, minf(s + len_m, lap), side, (C_BEND if bend[i] == 1 else C_STRAIGHT)[colour])
			colour = 1 - colour
			s += len_m
		var t: float = STUD_STEP_M * (0.5 if side > 0 else 0.0)
		while t < lap:
			_place_stud(b, space, t, side)
			t += STUD_STEP_M
	for u: float in b.lane_lines_m:
		var t: float = LANE_DASH_M.y + (LANE_DASH_M.x - LANE_DASH_M.y) * 0.5  # middle of each gap
		while t < lap:
			_place_lane_stud(b, space, t, -u)  # build_road u is +left; the corridor's lateral is +right
			t += LANE_DASH_M.x


## Kerb point (builder space, centreline height) and unit outward vector at lap distance s on side (-1 left, +1 right).
func _kerb_at(b: CityBuilder, s: float, side: int) -> Dictionary:
	var n: int = b._c_pos.size()
	var f: float = s / b._c_spacing
	var i0: int = posmod(floori(f), n)
	var i1: int = posmod(i0 + 1, n)
	var w: float = f - floorf(f)
	var lat0: float = b._c_kerb_r[i0] if side > 0 else b._c_kerb_l[i0]
	var lat1: float = b._c_kerb_r[i1] if side > 0 else b._c_kerb_l[i1]
	var p0: Vector2 = b._c_pos[i0] + b._c_right[i0] * lat0
	var p1: Vector2 = b._c_pos[i1] + b._c_right[i1] * lat1
	var out: Vector2 = (b._c_right[i0].lerp(b._c_right[i1], w)).normalized() * float(side)
	return {"p": p0.lerp(p1, w), "y": lerpf(b._c_y[i0], b._c_y[i1], w), "out": out, "i": i0 if w < 0.5 else i1,
		"lat": lerpf(lat0, lat1, w)}


## Height of the first world surface under (x, z) between y + 2 and y - 2, or NAN.
static func _down(b: CityBuilder, space: PhysicsDirectSpaceState3D, p: Vector2, y: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(b.to_global(Vector3(p.x, y + 2.0, p.y)), b.to_global(Vector3(p.x, y - 2.0, p.y)), WORLD_MASK)
	var hit: Dictionary = space.intersect_ray(q)
	if hit.is_empty():
		return NAN
	return b.to_local(hit["position"]).y


func _place_block(b: CityBuilder, space: PhysicsDirectSpaceState3D, s0: float, s1: float, side: int, colour: Color) -> void:
	var a: Dictionary = _kerb_at(b, s0 + BLOCK_JOINT_M * 0.5, side)
	var c: Dictionary = _kerb_at(b, s1 - BLOCK_JOINT_M * 0.5, side)
	var mid: Dictionary = _kerb_at(b, (s0 + s1) * 0.5, side)
	var out: Vector2 = mid["out"]
	var pm: Vector2 = mid["p"]
	if _crossing(b, pm, float(mid["y"]), int(mid["i"])):
		rejected["crossing"] = int(rejected["crossing"]) + 1
		return
	var top: float = _down(b, space, pm + out * (KERB_TOP_M * 0.55), float(mid["y"]))
	var road: float = _down(b, space, pm - out * 0.35, float(mid["y"]))
	if is_nan(top) or is_nan(road) or top - road < KERB_STEP_RANGE.x or top - road > KERB_STEP_RANGE.y:
		rejected["no_kerb"] = int(rejected["no_kerb"]) + 1
		return
	if b.time_of_day == "day" and b.scene_file_path.contains("/istanbul_"):
		colour = colour.lerp(Color(0.24, 0.22, 0.19), 0.24).darkened(0.49)
	var dy: float = top - float(mid["y"])  # the measured kerb top relative to the centreline height, carried to both ends
	# On the inside kerb of a bend the arc bulges outward past the chord: push the block out by that bulge, so its road
	# face stays on or behind the kerb face along its whole length (on the outside kerb the chord is already behind).
	var sag: float = (pm - ((a["p"] as Vector2) + (c["p"] as Vector2)) * 0.5).dot(out)
	var bulge: float = maxf(0.0, sag)
	var pa := Vector3((a["p"] as Vector2).x + out.x * bulge, float(a["y"]) + dy, (a["p"] as Vector2).y + out.y * bulge)
	var pc := Vector3((c["p"] as Vector2).x + out.x * bulge, float(c["y"]) + dy, (c["p"] as Vector2).y + out.y * bulge)
	var shift := Vector3(out.x, 0.0, out.y) * (bulge - sag)  # the barrier panel's middle sits on the face's arc instead
	# Kerb block: from just in front of the kerb face to the barrier line, kerb top + skin down to the road surface.
	var h: float = top - road + PAINT_LIFT_M + 0.01
	var lat0: float = -PAINT_SKIN_M
	var lat1: float = KERB_TOP_M
	var xf: Transform3D = _box(pa, pc, out, lat0, lat1, top + PAINT_LIFT_M - h - float(mid["y"]) - dy, h)
	records.append({"kind": "kerb", "s": (s0 + s1) * 0.5, "side": side, "xf": xf, "colour": colour, "lat": float(mid["lat"])})
	counts["kerb"] = int(counts["kerb"]) + 1
	# Barrier panel: a horizontal ray at mid barrier height from the road side; a face 0.18-0.45 m out is the barrier.
	var y_mid: float = top + 0.25
	var from := Vector3(pm.x - out.x * 0.3, y_mid, pm.y - out.y * 0.3)
	var to := Vector3(pm.x + out.x * 1.0, y_mid, pm.y + out.y * 1.0)
	var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(b.to_global(from), b.to_global(to), WORLD_MASK))
	if hit.is_empty():
		return
	var col: Node = hit["collider"] as Node
	if col == null or col.get_parent() == null or not String(col.get_parent().name).begins_with("structure"):
		return  # only the road model's own edge barrier (structure_NN), never a building or prop box collider
	var hp: Vector3 = b.to_local(hit["position"])
	var face: float = (Vector2(hp.x, hp.z) - pm).dot(out)
	if face < BARRIER_HIT_RANGE.x or face > BARRIER_HIT_RANGE.y:
		return
	var nrm: Vector3 = (b.global_transform.basis.inverse() * (hit["normal"] as Vector3)).normalized()
	if Vector2(nrm.x, nrm.z).dot(out) > -0.7:
		return  # not a face looking back at the road
	var cap: float = _down(b, space, pm + out * (face + 0.12), top + 0.4)
	if is_nan(cap) or cap - top < BARRIER_MIN_H:
		return
	# Galata lowers the visible stone after import. Its taller collision wall is not a paint surface.
	if b.scene_file_path.ends_with("/istanbul_galata.tscn"):
		cap = minf(cap, road + GalataDistrict.KERB_TOP_M)
		if cap <= top:
			return
	var bx: Transform3D = _box(pa - shift, pc - shift, out, face - PAINT_SKIN_M, face + 0.03, top - float(mid["y"]) - dy, cap - top + 0.004)
	records.append({"kind": "barrier", "s": (s0 + s1) * 0.5, "side": side, "xf": bx, "colour": colour, "lat": float(mid["lat"])})
	counts["barrier"] = int(counts["barrier"]) + 1


func _place_stud(b: CityBuilder, space: PhysicsDirectSpaceState3D, s: float, side: int) -> void:
	var k: Dictionary = _kerb_at(b, s, side)
	var out: Vector2 = k["out"]
	var p: Vector2 = (k["p"] as Vector2) - out * STUD_IN_M
	if _crossing(b, k["p"], float(k["y"]), int(k["i"])):
		return
	var road: float = _down(b, space, p, float(k["y"]))
	var top: float = _down(b, space, (k["p"] as Vector2) + out * (KERB_TOP_M * 0.55), float(k["y"]))
	if is_nan(road) or is_nan(top) or top - road < KERB_STEP_RANGE.x or top - road > KERB_STEP_RANGE.y:
		return  # studs only along a real kerb (not across a junction mouth or a cobbled square)
	var fwd2 := Vector2(-out.y, out.x)  # along the kerb; never turned by side: that mirrored the left studs inside out
	var y: float = road + STUD_SIZE.y * 0.5 - 0.004
	var basis := Basis(Vector3(out.x, 0.0, out.y) * STUD_SIZE.x, Vector3.UP * STUD_SIZE.y, Vector3(fwd2.x, 0.0, fwd2.y) * STUD_SIZE.z)
	var xf := Transform3D(basis, Vector3(p.x, y, p.y))
	records.append({"kind": "stud", "s": s, "side": side, "xf": xf, "colour": C_STUD[0 if side < 0 else 1], "lat": float(k["lat"]) - STUD_IN_M * float(side)})
	counts["stud"] = int(counts["stud"]) + 1


func _place_lane_stud(b: CityBuilder, space: PhysicsDirectSpaceState3D, s: float, lat: float) -> void:
	var n: int = b._c_pos.size()
	var f: float = s / b._c_spacing
	var i0: int = posmod(floori(f), n)
	var i1: int = posmod(i0 + 1, n)
	var w: float = f - floorf(f)
	if lat < lerpf(b._c_kerb_l[i0], b._c_kerb_l[i1], w) + LANE_KERB_CLEAR_M or lat > lerpf(b._c_kerb_r[i0], b._c_kerb_r[i1], w) - LANE_KERB_CLEAR_M:
		return
	var r: Vector2 = b._c_right[i0].lerp(b._c_right[i1], w).normalized()
	var p: Vector2 = b._c_pos[i0].lerp(b._c_pos[i1], w) + r * lat
	var cy: float = lerpf(b._c_y[i0], b._c_y[i1], w)
	var i: int = i0 if w < 0.5 else i1
	if _crossing(b, p, cy, i):
		return
	var road: float = _down(b, space, p, cy)
	if is_nan(road) or absf(road - cy) > 0.35:
		return
	var fwd := Vector2(-r.y, r.x)
	var basis := Basis(Vector3(r.x, 0.0, r.y) * STUD_SIZE.x, Vector3.UP * STUD_SIZE.y, Vector3(fwd.x, 0.0, fwd.y) * STUD_SIZE.z)
	records.append({"kind": "lane_stud", "s": s, "side": 0, "xf": Transform3D(basis, Vector3(p.x, road + STUD_SIZE.y * 0.5 - 0.004, p.y)),
		"colour": C_STUD[1], "lat": lat})
	counts["lane_stud"] = int(counts["lane_stud"]) + 1


## Scaled unit box from pa to pc (kerb line, builder space), across from lat0 to lat1 outward, from y0 up h (y0 relative
## to the kerb line points' height).
static func _box(pa: Vector3, pc: Vector3, out: Vector2, lat0: float, lat1: float, y0: float, h: float) -> Transform3D:
	var along: Vector3 = pc - pa
	var o3 := Vector3(out.x, 0.0, out.y)
	var up: Vector3 = o3.cross(along).normalized()
	if up.y < 0.0:
		up = -up
	var x: Vector3 = up.cross(along).normalized()
	var z: Vector3 = along
	if x.dot(o3) < 0.0:  # turn both axes: a mirrored box is drawn inside out (a MultiMesh does not flip culling per instance)
		x = -x
		z = -along
	var w: float = lat1 - lat0
	var centre: Vector3 = (pa + pc) * 0.5 + x * (lat0 + w * 0.5) + up * (y0 + h * 0.5)
	return Transform3D(Basis(x * w, up * h, z), centre)


## True when p (builder space) lies in the corridor of another stretch of the circuit at about the same height.
func _crossing(b: CityBuilder, p: Vector2, y: float, own: int) -> bool:
	var n: int = b._c_pos.size()
	var c0 := Vector2i(floori(p.x / GRID_M), floori(p.y / GRID_M))
	for dx: int in range(-1, 2):
		for dy: int in range(-1, 2):
			for k: int in (_grid.get(c0 + Vector2i(dx, dy), PackedInt32Array()) as PackedInt32Array):
				var dk: int = absi(k - own)
				if mini(dk, n - dk) <= OWN_STRETCH:
					continue
				if absf(b._c_y[k] - y) > 3.0:
					continue
				var d: Vector2 = p - b._c_pos[k]
				var r: Vector2 = b._c_right[k]
				if absf(d.dot(Vector2(r.y, -r.x))) > b._c_spacing:
					continue
				if absf(d.dot(r)) < b._c_half[k]:
					return true
	return false


func _index(b: CityBuilder) -> void:
	_grid.clear()
	for k: int in b._c_pos.size():
		var cell := Vector2i(floori(b._c_pos[k].x / GRID_M), floori(b._c_pos[k].y / GRID_M))
		if not _grid.has(cell):
			_grid[cell] = PackedInt32Array()
		(_grid[cell] as PackedInt32Array).append(k)


static func _bend_radius(b: CityBuilder, i: int) -> float:
	var n: int = b._c_pos.size()
	var a: Vector2 = b._c_pos[posmod(i - BEND_PAD, n)]
	var c: Vector2 = b._c_pos[posmod(i + BEND_PAD, n)]
	var sag: float = b._c_pos[i].distance_to((a + c) * 0.5)
	if sag < 0.01:
		return INF
	var chord: float = a.distance_to(c)
	return chord * chord / (8.0 * sag)


## One MultiMesh (unit box, colours + custom data) per CELL_M of lap under builder._geo/RoadsideNear.
func emit(b: CityBuilder, preset_id: String) -> Node3D:
	root = Node3D.new()
	root.name = "RoadsideNear"
	material = ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("grime", load(GRIME))
	material.set_shader_parameter("grime_rough", load(GRIME_ROUGH))
	material.set_shader_parameter("glow", float(GLOW.get(b.time_of_day, 0.0)))
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	box.material = material
	var groups: Dictionary = {}
	for rec: Dictionary in records:
		var cell: int = floori(float(rec["s"]) / CELL_M)
		if not groups.has(cell):
			groups[cell] = []
		(groups[cell] as Array).append(rec)
	var end_m: float = float(END_M.get(preset_id, END_M["medium"]))
	for cell: int in groups.keys():
		var recs: Array = groups[cell]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = box
		mm.instance_count = recs.size()
		var centre := Vector3.ZERO
		for j: int in recs.size():
			var rec: Dictionary = recs[j]
			mm.set_instance_transform(j, rec["xf"])
			var stud: bool = String(rec["kind"]).ends_with("stud")
			mm.set_instance_color(j, rec["colour"] as Color)
			mm.set_instance_custom_data(j, Color(1.0 if stud else 0.0, 0.0, 0.0, 0.0))
			centre += (rec["xf"] as Transform3D).origin
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "near_%d" % cell
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = end_m
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		mmi.set_meta("centre", centre / float(recs.size()))  # builder space; a headless run keeps no MultiMesh data
		root.add_child(mmi)
	root.set_meta("multimesh_surfaces", groups.size())
	b._geo.add_child(root)
	return root
