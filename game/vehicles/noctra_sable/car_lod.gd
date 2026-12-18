class_name CarLod
extends Node3D
## Root of the Noctra Sable scene. Holds LOD0 to LOD3 models (LOD3 is optional: a car without it ends at LOD2), switches them by distance with visibility
## ranges, hides col_body in every LOD and says which LOD's wheel nodes are the active set (get_wheel_nodes).
## Applies the engine materials to all LODs with one paint per car (CarMaterials.apply).

const LOD_NAMES: PackedStringArray = ["LOD0", "LOD1", "LOD2", "LOD3"]
const PLATE_INTO_TRIM: PackedStringArray = ["noctra_titan", "noctra_regent"]  ## one draw over the 20 budget: their plate quad becomes white trim
const PLATE_NAME: String = "plate_rear"
const PLATE_LIFT_M: float = 0.006  ## LOD1's own blank plate lies up to 3.5 mm outside the LOD0 quad
const PLATE_LIFT_OWN: Dictionary = {"bosfor_vali": 0.016}  ## its LOD1 bumper bulges 12 mm over the plate (the Tenryu R plate now stands proud of its lip at LOD0, see hero_reshape/lynx_plate.py)
const COL_NAME: String = "col_body"
const WHEEL_NAMES: PackedStringArray = ["wheel_FL", "wheel_FR", "wheel_RL", "wheel_RR"]
const BRAKE_NAMES: PackedStringArray = ["brake_FL", "brake_FR", "brake_RL", "brake_RR"]
const DETAIL_LAYER_BIT: int = 1 << 2  ## LOD0 meshes (instead of the default bit 0): the planar mirror leaves them out
const MIRROR_LAYER_BIT: int = 1 << 3  ## mirror-only LOD1 copy: the main, chase and replay cameras leave it out
const MIRROR_LOD_NAME: String = "LOD1Mirror"
const MIRROR_LOD2_NAME: String = "LOD2Mirror"
const SHADOW_PROXY_NAME: String = "SunShadowProxy"
const MIRROR_LOD2_START_M: float = 10.0  ## the mirror shows the 7k-tri LOD2 copy from here to lod2_start_m: a blurry wet-road reflection does not need LOD1 there

@export var lod1_start_m: float = 22.0  ## LOD0 ends and LOD1 starts here (metres from the camera)
@export var lod2_start_m: float = 70.0  ## LOD1 ends and LOD2 starts here
@export var lod3_start_m: float = 140.0  ## LOD2 ends and LOD3 (about 2k triangles, 3 materials) starts here
@export var fade_margin_m: float = 2.0  ## dithered fade band at the LOD1/LOD2/LOD3 switches, metres; 0 = hard switches everywhere (Low)
@export_range(0, 1) var min_lod: int = 0  ## 1 (race on Low): LOD0 is never drawn, LOD1 covers the near range from 0 m
@export_range(0.05, 1.0) var mesh_lod_bias: float = 1.0  ## lod_bias of every LOD's meshes: below 1 the engine picks their imported mesh LODs sooner (Low)
## Script switching (race on Low): exactly one LOD root is visible at a time, picked from the camera's distance to the
## car origin, with hysteresis_m against flicker at a boundary. Engine visibility ranges measure each mesh's own AABB
## centre, so wheels, glass and body of one car switched at different distances: two LODs drew together for a few
## metres (a rival in the band cost 97-115k primitives) and a part could vanish for a frame. No ranges are set then.
@export var script_switch: bool = false
@export_range(0.0, 5.0, 0.1) var hysteresis_m: float = 1.0
## Race on the phone profile (rivals): the road mirror shows a LOD2 copy to the split and a LOD3 copy beyond, instead of
## LOD1 and LOD2 (a blurred wet-road reflection; about 5k primitives less per rival in every High frame). Set before build_mirror_lod().
@export var mirror_lod3: bool = false
@export var force_lod0: bool = false  ## player car and garage: LOD0 always, no distance switching
@export var force_lod: int = -1  ## capture and tests: -1 automatic, 0..3 forces that LOD
@export var paint_colour: Color = CarMaterials.DEFAULT_PAINT

static var batch_draws: bool = true  ## off: wheels, brakes and underbody keep their own draws (set before the car enters the tree)

var _lods: Array[Node3D] = []
var _active: int = 0
var _mirror_lod: Node3D = null
var _mirror_lod2: Node3D = null


func _ready() -> void:
	for n: String in LOD_NAMES:
		_lods.append(get_node_or_null(n) as Node3D)
	for lod: Node3D in _lods:
		if lod != null:
			_hide_col_body(lod)
	if CarBadge.car_id_of(self) == "noctra_sable":
		preload("res://vehicles/noctra_sable/kagero_rim.gd").fit(self)
	CarMaterials.apply(self, paint_colour)
	_batch_lods()
	_plate_on_lod1()
	_apply_ranges()
	if force_lod0:  # garage and menu: the key light's shadow pass drew body, trim and wheels of LOD0 again (about 65k triangles)
		add_shadow_proxy(1)
	var maker_car: String = CarBadge.car_id_of(self)  # catalog cars only: maker emblem decals and calipers
	if maker_car != "":
		CarBadge.attach(self, maker_car)
		BrandPaint.apply_caliper(self, maker_car)
		if CarBrands.MODEL_RIM.has(maker_car):
			CarMaterials.set_rim_color(self, CarBrands.default_rim(maker_car))


## LOD0 and LOD1 draw batching (docs/design/CAR_AUDIT.md): underbody into trim, wheels and brakes into one skinned mesh
## plus tyre MultiMeshes. LOD2 batches its four wheels too (the rival LOD at a race start: 4 wheel draws -> 1-2 per car).
## LOD3 batches them too (fx/perf: Low rivals take LOD3 from 28 m, where four 90-triangle wheels were four draws). Runs after CarMaterials.apply (it copies the finished
## materials) and before the ranges and the brand paint, so the new nodes get both. batch_draws = false (measurement,
## tests) leaves the car as authored.
func _batch_lods() -> void:
	if not batch_draws:
		return
	for i: int in mini(_lods.size(), 4):
		if _lods[i] != null:
			if i < 2:
				CarDrawMerge.merge_into(_lods[i], "trim", "underbody")
				if PLATE_INTO_TRIM.has(CarBadge.car_id_of(self)):
					CarDrawMerge.merge_plate(_lods[i], "trim", PLATE_NAME)
			CarWheelBatch.build(self, _lods[i], i, WHEEL_NAMES, BRAKE_NAMES)


## Twenty cars carry only a white patch where LOD1's plate should be, so a rival wore a blank plate from 6 m on. LOD1
## draws the LOD0 quad too (same mesh, same M_Plate of this car), just outside its own surface: one draw. The
## PLATE_INTO_TRIM cars print the number with a decal that reaches LOD1 already.
func _plate_on_lod1() -> void:
	var id: String = CarBadge.car_id_of(self)
	if _lods[0] == null or _lods[1] == null or _lods[1].find_child(PLATE_NAME, true, false) != null or PLATE_INTO_TRIM.has(id):
		return
	var src: MeshInstance3D = _lods[0].find_child(PLATE_NAME, true, false) as MeshInstance3D
	if src == null:
		return
	var plate: MeshInstance3D = src.duplicate() as MeshInstance3D
	_lods[1].add_child(plate)
	plate.transform = _lods[0].global_transform.affine_inverse() * src.global_transform
	plate.position.z -= float(PLATE_LIFT_OWN.get(id, PLATE_LIFT_M))  # the tail looks along -Z


func _process(_delta: float) -> void:
	refresh()


## Picks the LOD for the current camera now. Call it right after another camera is made current: the warm-up's
## fly-through camera left every car on a far LOD, and the first chase frame drew it (phone grid shot, crumpled hero car).
func refresh() -> void:
	var prev: int = _active
	if _forced_index() >= 0:
		_active = _forced_index()
	elif script_switch:
		_active = _switched_lod(_distance_to_camera(), _active)
	else:
		_active = lod_for_distance(_distance_to_camera())
	if script_switch and _active != prev:
		_show_only(_active)


## Script switching: the LOD for distance d given the LOD shown now. A switch happens only hysteresis_m past the
## boundary, in either direction, so a car held at a boundary does not swap meshes every frame.
func _switched_lod(d: float, current: int) -> int:
	var want: int = lod_for_distance(d)
	if want == current or _lod_root(current) == null:
		return want
	var nearer: int = lod_for_distance(maxf(d - hysteresis_m, 0.0))
	var farther: int = lod_for_distance(d + hysteresis_m)
	return current if (want > current and nearer == current) or (want < current and farther == current) else want


## Script switching: the one LOD root that draws (the others are hidden with all their meshes and wheel batches).
func _show_only(index: int) -> void:
	for i: int in _lods.size():
		if _lods[i] != null:
			_lods[i].visible = i == index


## Race only: copies of LOD1 and LOD2 (shared meshes and materials) on the mirror-only layer, LOD0 and LOD1 on the
## detail layer. With the mirror camera excluding the detail layer and every other camera excluding the mirror layer,
## the road reflection of a car costs LOD1 up to MIRROR_LOD2_START_M and LOD2 beyond, instead of LOD0/LOD1. Call after _ready().
func build_mirror_lod() -> void:
	if _mirror_lod != null or _lods.size() < 2 or _lods[0] == null or _lods[1] == null:
		return
	var shift: int = 1 if _mirror_shift() else 0
	_mirror_lod = _make_mirror_copy(_lods[1 + shift], MIRROR_LOD_NAME)
	if _lods.size() > 2 + shift and _lods[2 + shift] != null:
		_mirror_lod2 = _make_mirror_copy(_lods[2 + shift], MIRROR_LOD2_NAME)
	for lod: Node3D in _lods.slice(0, 2 + shift):
		for n: Node in _geometry_of(lod):
			var mi: GeometryInstance3D = n as GeometryInstance3D
			if mi.layers & MIRROR_LAYER_BIT == 0:  # not the copies (a copy of LOD1 sits under the car, not under LOD1)
				mi.layers = (mi.layers & ~1) | DETAIL_LAYER_BIT  # no default bit: a camera that skips the detail layer must not see it
	_apply_ranges()


## Shadow of the car from one far LOD only: every mesh stops casting and a copy of that LOD (the SHADOW_CASTERS
## nodes of it), on the detail layer and shadows-only, casts instead. No camera draws the copy and it has no
## visibility range, so it is a plain shadow caster at any distance. source_lod 2 (7k triangles) for the race sun,
## 1 for a close-up light (garage): the far LOD's body sits centimetres off LOD0 and would shade it in patches.
func add_shadow_proxy(source_lod: int = 2) -> void:
	var src: Node3D = _lod_root(source_lod)
	if src == null or has_node(SHADOW_PROXY_NAME):
		return
	for n: Node in _geometry_of(self):  # includes the wheel batch's tyres: they must not cast beside the proxy
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var proxy: Node3D = src.duplicate() as Node3D
	CarWheelBatch.unbatch(proxy)  # a LOD1 source carries the wheel batch: the proxy casts from the plain wheel meshes
	proxy.name = SHADOW_PROXY_NAME
	proxy.visible = true
	add_child(proxy)
	for n: Node in proxy.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		if not CarMaterials.SHADOW_CASTERS.has(String(mi.name)):
			mi.queue_free()  # glass, lamps and the like: not worth a draw in the shadow pass
			continue
		mi.layers = DETAIL_LAYER_BIT  # a sun shadow is drawn only from casters on a layer the camera sees; the planar mirror leaves this one out
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		mi.visibility_range_begin = 0.0
		mi.visibility_range_end = 0.0
		mi.visible = not String(mi.name).begins_with(COL_NAME)


func _make_mirror_copy(src: Node3D, copy_name: String) -> Node3D:
	var copy: Node3D = src.duplicate() as Node3D
	copy.name = copy_name
	CarWheelBatch.unbatch(copy)  # the copy is a plain scene again: its own nodes are posed by nobody
	add_child(copy)
	for n: Node in copy.find_children("*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).layers = MIRROR_LAYER_BIT
	return copy


func get_mirror_lod() -> Node3D:
	return _mirror_lod


## Forces LOD index (-1 back to distance switching) after the car is in the tree.
func set_forced(index: int) -> void:
	force_lod = index
	if is_node_ready():
		_apply_ranges()


## LOD index a camera at this distance (metres) sees. Matches the visibility ranges written by _apply_ranges.
func lod_for_distance(d: float) -> int:
	if force_lod0:
		return 0
	if force_lod >= 0:
		return clampi(force_lod, 0, 3 if _has_lod3() else 2)
	if d < lod1_start_m:
		return min_lod
	if d < lod2_start_m:
		return 1
	if d < lod3_start_m or not _has_lod3():
		return 2
	return 3


## LODs a camera at distance d (metres) draws: visibility range widened by its margins (a fade band draws both
## sides of the switch). Measurement scenarios and tests read it.
func lods_drawn_at(d: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	if script_switch and _forced_index() < 0:
		out.append(_active)
		return out
	for i: int in _lods.size():
		if _lods[i] == null or not _lods[i].visible:
			continue
		var geo: Array[Node] = _geometry_of(_lods[i])
		if geo.is_empty():
			continue
		var mi: GeometryInstance3D = geo[0] as GeometryInstance3D
		var begin_ok: bool = mi.visibility_range_begin <= 0.0 or d >= mi.visibility_range_begin - mi.visibility_range_begin_margin
		var end_ok: bool = mi.visibility_range_end <= 0.0 or d < mi.visibility_range_end + mi.visibility_range_end_margin
		if begin_ok and end_ok:
			out.append(i)
	return out


## The LOD the distance rule or force picks this frame (updated each process frame).
func get_active_lod() -> int:
	return _active


## Wheel nodes (wheel_FL, wheel_FR, wheel_RL, wheel_RR) of the active LOD. CarVisual drives this set only.
func get_wheel_nodes() -> Array[Node3D]:
	return _nodes_of(_lod_root(_active), WHEEL_NAMES)


## Brake disc and caliper nodes of the active LOD (LOD2 has none, so the result is empty there).
func get_brake_nodes() -> Array[Node3D]:
	return _nodes_of(_lod_root(_active), BRAKE_NAMES)


func _has_lod3() -> bool:
	return _lods.size() > 3 and _lods[3] != null


func _forced_index() -> int:
	if force_lod0:
		return 0
	return force_lod if force_lod >= 0 else -1


## Distance ranges per LOD (0 = no limit). A forced LOD is the only one drawn and has no range at all.
func _apply_ranges() -> void:
	var f: int = _forced_index()
	if script_switch and f < 0:
		_active = lod_for_distance(_distance_to_camera())  # never the stale LOD0 of before the switch was set (min_lod 1)
	for i: int in _lods.size():
		var lod: Node3D = _lods[i]
		if lod == null:
			continue
		var forced: bool = f >= 0
		lod.visible = i == f if forced else (i == _active if script_switch else i >= min_lod)
		var begin: float = 0.0 if i <= min_lod else (lod1_start_m if i == 1 else (lod2_start_m if i == 2 else lod3_start_m))
		var end: float = lod1_start_m if i == 0 else (lod2_start_m if i == 1 else (lod3_start_m if i == 2 and _has_lod3() else 0.0))
		# LOD0 -> LOD1 is a hard switch: a fade band draws both meshes, and LOD0 is 75-112k triangles (a rival in the band cost 97-115k)
		var margin: float = fade_margin_m if i == 1 or (i == 2 and _has_lod3()) else 0.0
		if forced or script_switch:
			begin = 0.0
			end = 0.0
			margin = 0.0
		for n: Node in _geometry_of(lod):
			var mi: GeometryInstance3D = n as GeometryInstance3D
			mi.visibility_range_begin = begin
			mi.visibility_range_end = end
			mi.visibility_range_end_margin = margin
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF if margin > 0.0 else GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
			mi.lod_bias = mesh_lod_bias
	_apply_mirror_ranges(f)


## Mirror view of a car (LOD1 is on the detail layer, so the mirror sees only these copies and the regular LOD2):
## LOD1 copy from 0 to the split, LOD2 copy from the split to lod2_start_m. LOD0 or LOD1 forced: the LOD1 copy with
## no range stands in; LOD2 forced: the regular LOD2 is seen by the mirror and the copies are hidden. Hard switches: no fade in a mirror.
func _apply_mirror_ranges(forced: int) -> void:
	if _mirror_lod == null:
		return
	var split: float = minf(MIRROR_LOD2_START_M, lod1_start_m)
	var shift: int = 1 if _mirror_shift() else 0  # mirror_lod3: the copies are LOD2/LOD3 and the regular LOD2 is on the detail layer
	var far_end: float = lod3_start_m if shift == 1 else lod2_start_m
	_set_mirror_range(_mirror_lod, forced <= 1 + shift, 0.0, split if forced < 0 and _mirror_lod2 != null else (far_end if forced < 0 else 0.0))
	if _mirror_lod2 != null:
		_set_mirror_range(_mirror_lod2, forced < 0, split, far_end)


func _mirror_shift() -> bool:
	return mirror_lod3 and _has_lod3() and _lods[2] != null


func _set_mirror_range(root: Node3D, shown: bool, begin: float, end: float) -> void:
	root.visible = shown
	for n: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		mi.visibility_range_begin = begin
		mi.visibility_range_begin_margin = 0.0
		mi.visibility_range_end = end
		mi.visibility_range_end_margin = 0.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF


func _distance_to_camera() -> float:
	var cam: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return 0.0
	return cam.global_position.distance_to(global_position)


## Every mesh and multimesh instance under root (the wheel batch adds MultiMeshInstance3Ds).
func _geometry_of(root: Node) -> Array[Node]:
	return root.find_children("*", "MeshInstance3D", true, false) + root.find_children("*", "MultiMeshInstance3D", true, false)


func _lod_root(i: int) -> Node3D:
	if i < 0 or i >= _lods.size():
		return null
	return _lods[i]


func _nodes_of(root: Node3D, names: PackedStringArray) -> Array[Node3D]:
	var out: Array[Node3D] = []
	if root == null:
		return out
	for nm: String in names:
		var n: Node = root.find_child(nm, true, false)
		if n is Node3D:
			out.append(n as Node3D)
	return out


func _hide_col_body(lod: Node3D) -> void:
	for n: Node in lod.find_children(COL_NAME, "", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi != null:
			mi.visible = false
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
