class_name FxWarm
extends Node3D
## First-use warm-up of the player's car FX (lead, 2026-12-08: no hitch on the first nitro or the first hit on iPhone).
## RaceWarmup parents this to its ghost rig, which sits in front of the main warm-up camera behind the black card, so
## every FX material and particle shader is drawn in the main viewport (a SubViewport compiles fewer of the same
## pipelines, see RaceWarmup) under the same light states as the race. Behind the camera it would be culled and draw
## nothing. Each node builds its exact materials in its own _ready; this node then keeps all of them emitting.

const REBURST_S: float = 0.2  ## one-shot sparks and debris die in 0.45-0.8 s: burst again so they draw on every view
const WHEELS: PackedVector3Array = [Vector3(-0.8, 0.0, 1.3), Vector3(0.8, 0.0, 1.3)]

var flames: NitroFlame
var trail: AirTrail
var sparks: Sparks
var smoke: TireSmoke
var wind: WindStreaks
var _clock: float = 0.0


func _ready() -> void:
	name = "FxWarm"
	flames = NitroFlame.new()
	flames.with_light = false  # the rig already carries the player's lamps, the nitro light included
	trail = AirTrail.new()
	sparks = Sparks.new()
	smoke = TireSmoke.new()
	wind = WindStreaks.new()
	wind.warm = true
	for n: Node3D in [flames, trail, sparks, smoke, wind]:
		add_child(n)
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
	return [flames, trail, sparks, smoke, wind]
