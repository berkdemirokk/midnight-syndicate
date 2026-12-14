class_name Cockpit
extends Node
## What the driver's-seat view needs from the car it sits in (ChaseCamera view "driver"): the dark window tint goes, and the
## steering wheel, a loose part inside the merged cabin meshes, gets its own node and turns with the front wheels.
## race_scene attaches one to the player's car. Outside that view the car draws exactly the meshes it always had.

const NODE_NAME: String = "Cockpit"
const WHEEL_REACH_M: float = 0.275  ## loose parts lying wholly within this of CarSpec.steer_wheel turn with it: rim, spokes, hub
const RIM_MIN_M: float = 0.28  ## a part at least this wide is the rim: it gives the centre and the tilt
const PARTS: PackedStringArray = ["interior", "trim", "exhaust"]  ## cabin meshes that can hold a wheel (the classics have it in trim and chrome)
const WHEEL_RATIO: float = 14.0  ## steering-wheel angle over front-wheel angle
const WHEEL_MAX_RAD: float = 2.4
const WHEEL_FOLLOW_HZ: float = 18.0

var _car: ArcadeCar = null
var _to_lod: Transform3D = Transform3D.IDENTITY  ## car space -> LOD0 space with the body at rest
var _lod0: Node3D = null
var _glass: MeshInstance3D = null
var _pivot: Node3D = null  ## the turning wheel, in LOD0 space; null when the cabin has no wheel of its own
var _axis: Vector3 = Vector3.BACK  ## out of the wheel toward the driver, LOD0 space
var _centre: Vector3 = Vector3.ZERO
var _swap: Array[Dictionary] = []  ## {mi, whole, rest}: the cabin mesh as imported and the one without the wheel
var _turn: float = 0.0
var _on: bool = false


## Call once, after the car is in the tree (the car's own materials are set by then).
static func attach(car: ArcadeCar) -> Cockpit:
	var c := Cockpit.new()
	c.name = NODE_NAME
	car.add_child(c)
	c._build(car)
	return c


static func of(car: Node) -> Cockpit:
	return car.get_node_or_null(NODE_NAME) as Cockpit if is_instance_valid(car) else null


func is_active() -> bool:
	return _on


## The car as its body is drawn now: the car's transform plus the lean and dive of the sprung body.
func body_xf(car_xf: Transform3D) -> Transform3D:
	return _lod0.get_global_transform_interpolated() * _to_lod if is_instance_valid(_lod0) else car_xf


func has_wheel() -> bool:
	return _pivot != null


## Driver's-seat view on or off.
func set_active(on: bool) -> void:
	if on == _on:
		return
	_on = on
	if is_instance_valid(_glass):
		_glass.visible = not on
	for s: Dictionary in _swap:
		(s["mi"] as MeshInstance3D).mesh = s["rest"] if on else s["whole"]
	if _pivot != null:
		_pivot.visible = on
	set_process(on)


func _build(car: ArcadeCar) -> void:
	_car = car
	process_mode = Node.PROCESS_MODE_ALWAYS  # a replay or photo camera that takes over during a pause must not film a car without windows
	set_process(false)
	for n: Node in car.find_children("LOD0", "Node3D", true, false):
		_lod0 = n as Node3D
		break
	if _lod0 == null:
		return
	_to_lod = _lod0.global_transform.affine_inverse() * car.global_transform
	_glass = _lod0.find_child("glass", true, false) as MeshInstance3D
	if car.spec == null or car.spec.steer_wheel == Vector3.ZERO:
		return
	var at: Vector3 = _to_lod * car.spec.steer_wheel
	var found: Array[Dictionary] = []
	for part: String in PARTS:
		var mi: MeshInstance3D = _lod0.find_child(part, true, false) as MeshInstance3D
		if mi == null or not (mi.mesh is ArrayMesh):
			continue
		var cut: Dictionary = split_near(mi.mesh as ArrayMesh, mi.transform.affine_inverse() * at, WHEEL_REACH_M)
		if not cut.is_empty():
			cut["mi"] = mi
			found.append(cut)
		if part == "interior" and not cut.is_empty() and (cut["rim"] as AABB).size.x >= RIM_MIN_M:
			break  # the wheel is here: no need to search the big trim mesh
	var rim: Dictionary = {}
	for cut: Dictionary in found:
		if (cut["rim"] as AABB).size.x >= RIM_MIN_M and (rim.is_empty() or (cut["rim"] as AABB).size.x > (rim["rim"] as AABB).size.x):
			rim = cut
	if rim.is_empty():
		return
	var rim_mi: MeshInstance3D = rim["mi"] as MeshInstance3D
	_centre = rim_mi.transform * (rim["rim"] as AABB).get_center()
	_axis = (rim_mi.transform.basis * (rim["normal"] as Vector3)).normalized()
	if _axis.dot(_to_lod.basis.z) < 0.0:  # the driver sits behind the wheel, toward +Z of the car
		_axis = -_axis
	_pivot = Node3D.new()
	_pivot.name = "SteerWheel"
	_pivot.visible = false
	_lod0.add_child(_pivot)
	for cut: Dictionary in found:
		var src: MeshInstance3D = cut["mi"] as MeshInstance3D
		_swap.append({"mi": src, "whole": src.mesh, "rest": cut["rest"]})
		var part := MeshInstance3D.new()
		part.mesh = cut["near"]
		part.transform = src.transform
		part.layers = src.layers
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for s: int in src.mesh.get_surface_count():
			part.set_surface_override_material(s, src.get_active_material(s))
		_pivot.add_child(part)
	_pose(0.0)


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d() as ChaseCamera
	if cam == null or not cam.in_driver_seat():
		set_active(false)
		return
	if not is_instance_valid(_car) or _pivot == null:
		return
	# Positive steer is a right turn: clockwise for the driver, a negative turn about the axis that points at him.
	var goal: float = -clampf(_car.steer_angle_rad * WHEEL_RATIO, -WHEEL_MAX_RAD, WHEEL_MAX_RAD)
	_turn = lerpf(_turn, goal, 1.0 - exp(-WHEEL_FOLLOW_HZ * delta))
	_pose(_turn)


func _pose(angle: float) -> void:
	var b := Basis(_axis, angle)
	_pivot.transform = Transform3D(b, _centre - b * _centre)


## Cuts the loose parts of a mesh that lie wholly within reach of a point (mesh space). {} when there are none, else
## {near, rest: ArrayMesh with the same surfaces, rim: box of the widest part, normal: the direction it is thinnest in}.
static func split_near(mesh: ArrayMesh, at: Vector3, reach: float) -> Dictionary:
	if not mesh.get_aabb().grow(reach).has_point(at):
		return {}
	var near := ArrayMesh.new()
	var rest := ArrayMesh.new()
	var rim := AABB()
	var rim_pts := PackedVector3Array()
	for s: int in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(s)
		var pts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		if index.is_empty():
			index = PackedInt32Array(range(pts.size()))
		# Same place, same point: hard edges split the vertices of one part.
		var ids: Dictionary = {}
		var parent := PackedInt32Array()
		var far := PackedByteArray()  # 1: the part this point belongs to reaches outside
		var of := PackedInt32Array()  # vertex -> point, -1 outside the reach
		of.resize(pts.size())
		for i: int in pts.size():
			of[i] = -1
			if pts[i].distance_squared_to(at) <= reach * reach:
				var key := Vector3i((pts[i] * 5000.0).round())
				if not ids.has(key):
					ids[key] = parent.size()
					parent.append(parent.size())
					far.append(0)
				of[i] = ids[key]
		var t: int = 0
		while t < index.size():
			var a: int = of[index[t]]
			var b: int = of[index[t + 1]]
			var c: int = of[index[t + 2]]
			t += 3
			if a < 0 or b < 0 or c < 0:
				for p: int in [a, b, c]:
					if p >= 0:
						far[p] = 1
				continue
			parent[_root(parent, b)] = _root(parent, a)
			parent[_root(parent, c)] = _root(parent, a)
		for p: int in parent.size():
			if far[p] == 1:
				far[_root(parent, p)] = 1
		var in_near := PackedInt32Array()
		var in_rest := PackedInt32Array()
		var boxes: Dictionary = {}
		t = 0
		while t < index.size():
			var r: int = of[index[t]]
			if r >= 0:
				r = _root(parent, r)
			var out: bool = r < 0 or far[r] == 1
			for q: int in 3:
				(in_rest if out else in_near).append(index[t + q])
				if not out:
					boxes[r] = (boxes[r] as AABB).expand(pts[index[t + q]]) if boxes.has(r) else AABB(pts[index[t + q]], Vector3.ZERO)
			t += 3
		for r: int in boxes:
			if (boxes[r] as AABB).size.x > rim.size.x:
				rim = boxes[r]
				rim_pts.clear()
				for i: int in pts.size():
					if of[i] >= 0 and _root(parent, of[i]) == r:
						rim_pts.append(pts[i])
		_add(near, arrays, in_near, mesh.surface_get_material(s))
		_add(rest, arrays, in_rest, mesh.surface_get_material(s))
	if rim.size == Vector3.ZERO:
		return {}
	return {"near": near, "rest": rest, "rim": rim, "normal": _thin_axis(rim_pts)}


static func _root(parent: PackedInt32Array, i: int) -> int:
	while parent[i] != i:
		i = parent[i]
	return i


## One surface per source surface, so the surface materials keep their numbers (an empty one gets a point triangle).
static func _add(out: ArrayMesh, arrays: Array, index: PackedInt32Array, material: Material) -> void:
	var a: Array = arrays.duplicate()
	a[Mesh.ARRAY_INDEX] = index if not index.is_empty() else PackedInt32Array([0, 0, 0])
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	out.surface_set_material(out.get_surface_count() - 1, material)


## A steering wheel is symmetric left to right, so its tilt is a line in the (y, z) plane: the normal to that line.
static func _thin_axis(pts: PackedVector3Array) -> Vector3:
	var m := Vector3.ZERO
	for p: Vector3 in pts:
		m += p
	m /= maxf(pts.size(), 1.0)
	var yy: float = 0.0
	var zz: float = 0.0
	var yz: float = 0.0
	for p: Vector3 in pts:
		yy += (p.y - m.y) * (p.y - m.y)
		zz += (p.z - m.z) * (p.z - m.z)
		yz += (p.y - m.y) * (p.z - m.z)
	var t: float = 0.5 * atan2(2.0 * yz, yy - zz)
	return Vector3(0.0, -sin(t), cos(t))
