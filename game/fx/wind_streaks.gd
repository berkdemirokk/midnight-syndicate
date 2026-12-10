class_name WindStreaks
extends Node3D
## World-space speed cue (owner, 2026-12-08: feel-first; screen-edge and radial blur stay banned): thin air streaks in a
## box just ahead of and around the camera, lying along the car's travel. They stand still in the world, so the car
## sweeps past them and their own motion tells the speed. Nothing below FROM_KMH, full at FULL_KMH. One GPUParticles3D
## (one draw); the player's CarFx only.

const FROM_KMH: float = 150.0
const FULL_KMH: float = 230.0
const AMOUNT: int = 40
const LIFETIME_S: float = 0.45
const BOX: Vector3 = Vector3(7.0, 3.0, 10.0)  ## around the camera, car space (x right, y up, z back)
const AHEAD_M: float = 7.0  ## box centre ahead of the camera, along the car's travel
const UP_M: float = 0.6
const STREAK_M: Vector2 = Vector2(0.03, 2.4)  ## width, length
const ALPHA_MAX: float = 0.7  ## 0.32 vanished against the day sky (fx_feel day 2026-12-08)
const EASE_RATE: float = 4.0  ## 1/s

var car: ArcadeCar = null
var intensity: float = 0.0  ## 0..1, eased
var warm: bool = false  ## FxWarm: emit at full strength with no car, so RaceWarmup compiles the material
var _emitter: GPUParticles3D = null
var _mat: StandardMaterial3D = null


func _ready() -> void:
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = BOX * 0.5
	pm.direction = Vector3(0.0, 0.0, 1.0)  ## a slow drift toward the car's tail aligns each streak with the travel
	pm.spread = 0.0
	pm.initial_velocity_min = 0.5
	pm.initial_velocity_max = 0.5
	pm.gravity = Vector3.ZERO
	pm.particle_flag_align_y = true
	pm.scale_min = 0.6
	pm.scale_max = 1.2
	pm.color_ramp = FxUtil.ramp(PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)]))
	_mat = FxUtil.billboard_material(false, Color(0.92, 0.95, 1.0, 0.0), false)
	_mat.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED  # align_y lays the streak along its velocity
	_mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	_mat.distance_fade_min_distance = 0.8  ## no streak across the lens
	_mat.distance_fade_max_distance = 3.0
	_emitter = GPUParticles3D.new()
	_emitter.amount = AMOUNT
	_emitter.lifetime = LIFETIME_S
	_emitter.process_material = pm
	_emitter.draw_pass_1 = _cross_mesh(_mat)
	_emitter.local_coords = false
	_emitter.visibility_aabb = AABB(-BOX, BOX * 2.0)
	_emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_emitter.emitting = false
	add_child(_emitter)


func _process(delta: float) -> void:
	var kmh: float = car.speed_kmh if car != null and is_instance_valid(car) else 0.0
	if warm:
		kmh = FULL_KMH
	intensity = lerpf(intensity, target_for(kmh), 1.0 - exp(-EASE_RATE * delta))
	var on: bool = intensity > 0.02
	if _emitter.emitting != on:
		_emitter.emitting = on
	if not on:
		return
	_emitter.amount_ratio = intensity
	_mat.albedo_color.a = ALPHA_MAX * intensity
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam != null and car != null:
		var b: Basis = car.global_transform.basis.orthonormalized()
		global_transform = Transform3D(b, cam.global_position - b.z * AHEAD_M + Vector3.UP * UP_M)


## 0 below FROM_KMH, 1 at FULL_KMH and above.
static func target_for(kmh: float) -> float:
	return clampf((kmh - FROM_KMH) / (FULL_KMH - FROM_KMH), 0.0, 1.0)


## Two crossed quads along +Y (the streak length): a streak reads from any side, never edge-on.
func _cross_mesh(mat: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w: float = STREAK_M.x * 0.5
	var h: float = STREAK_M.y * 0.5
	for axis: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
		var corners: Array[Vector3] = [-axis * w + Vector3.DOWN * h, axis * w + Vector3.DOWN * h, axis * w + Vector3.UP * h, -axis * w + Vector3.UP * h]
		var uvs: Array[Vector2] = [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.set_uv(uvs[k])
			st.add_vertex(corners[k])
	st.set_material(mat)
	return st.commit()
