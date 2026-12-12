class_name FxWarm
extends Node3D
## First-use warm-up of the player's car FX (lead, 2026-12-08: no hitch on the first nitro or the first hit on iPhone).
## RaceWarmup parents this to its ghost rig, which sits in front of the main warm-up camera behind the black card, so
## every FX material and particle shader is drawn in the main viewport (a SubViewport compiles fewer of the same
## pipelines, see RaceWarmup) under the same light states as the race. Behind the camera it would be culled and draw
## nothing. Each node builds its exact materials in its own _ready; this node then keeps all of them emitting.
## Also drawn here (soak 2026-12-11: pipelines compiled after GO that the first version of this rig never showed):
## the skid mark mesh (an empty ArrayMesh until the first drift, so the ghost cars copied nothing), the wheel spray on
## the presets that have it, and every FX on the player's body render layers, which put the camera's car fill light on
## them (an FX on layer 1 only was a different light class, so a different pipeline from the one the race asks for).

const REBURST_S: float = 0.2  ## one-shot sparks and debris die in 0.45-0.8 s: burst again so they draw on every view
const WHEELS: PackedVector3Array = [Vector3(-0.8, 0.0, 1.3), Vector3(0.8, 0.0, 1.3)]

var flames: NitroFlame
var trail: AirTrail
var sparks: Sparks
var smoke: TireSmoke
var skid: SkidMarks
var spray: WheelSpray  ## null on Low: the race gives no car a WheelSpray there
var body_layers: int = 1  ## render layers of the player's body meshes (RaceWarmup sets it before the node enters the tree), as CarFx reads them
var _clock: float = 0.0


func _ready() -> void:
	name = "FxWarm"
	flames = NitroFlame.new()
	flames.with_light = false  # the rig already carries the player's lamps, the nitro light included
	trail = AirTrail.new()
	sparks = Sparks.new()
	smoke = TireSmoke.new()
	skid = SkidMarks.new()
	for n: Node3D in [flames, trail, sparks, smoke, skid]:
		add_child(n)
	flames.set_mesh_layers(body_layers)
	smoke.set_puff_layers(body_layers)
	trail.layers = body_layers
	skid.layers = body_layers
	if Settings.get_preset_id() != "low":
		spray = WheelSpray.new()
		add_child(spray)
		for e: GPUParticles3D in [spray._mist, spray._streaks]:
			e.emitting = true
			e.amount_ratio = 1.0
	flames.set_exhaust_points(PackedVector3Array([Vector3(-0.3, 0.3, 2.1), Vector3(0.3, 0.3, 2.1)]))
	flames.daylight = true
	flames.set_active(true)
	trail._fade = 1.0
	trail._active = true
	trail.visible = true
	_kick()


func _process(delta: float) -> void:
	_clock += delta
	if _clock >= REBURST_S:
		_clock = 0.0
		_kick()
	_lay_skid(delta)


## A short mark under the rig's rear wheels on every frame (the rig jumps a route step per frame, so a mark laid in one
## place would be out of sight on the next view). The first update after the jump starts a run, the second 0.5 m on
## adds the segment (SkidMarks.STEP_M 0.4): only a segment makes a surface to draw.
func _lay_skid(delta: float) -> void:
	for k: int in 2:
		var pts := PackedVector3Array()
		for w: Vector3 in WHEELS:
			pts.append(to_global(w + Vector3(0.0, -0.3, 0.5 * k)))
		skid.update(pts, PackedByteArray([1, 1]), delta)


## Bursts, pops and refreshes every FX so each one has geometry on screen this frame.
func _kick() -> void:
	flames.pop()
	sparks.burst(to_global(Vector3(1.0, 0.4, 0.0)))
	var pts := PackedVector3Array()
	for w: Vector3 in WHEELS:
		pts.append(to_global(w))
	smoke.update_puffs(pts, PackedFloat32Array([1.0, 1.0]), global_basis.x, 2.0)
	trail._hist.clear()
	for k: int in 3:
		trail._hist.append(PackedVector3Array([to_global(Vector3(-0.8, 0.8, 2.0 + k)), to_global(Vector3(0.8, 0.8, 2.0 + k))]))
	trail.corners = PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
	trail._build(true)


## Every FX this warms, for the test.
func nodes() -> Array[Node3D]:
	return [flames, trail, sparks, smoke, skid]
