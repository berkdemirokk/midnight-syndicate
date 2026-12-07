extends "res://tests/test_case.gd"
## CarWheelBatch writes its tyre MultiMesh instances on the physics tick only. With physics interpolation on, a
## MultiMesh written from _process trips "MultiMesh interpolation is being triggered from outside physics process",
## and a High night race segfaulted right after that warning (Taksim lane, 2026-12-08).

const SCENE: String = "res://vehicles/noctra_sable/noctra_sable.tscn"


## The poses the batch last wrote into its tyre MultiMeshes (the MultiMesh getter reads back the interpolated buffer).
func _tyre_xforms(batch: Node) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for g: Dictionary in batch.get("_tyre_groups"):
		for xf: Transform3D in g["last"]:
			out.append(xf)
	return out


func test_tyres_move_on_physics_tick_only() -> void:
	check(ProjectSettings.get_setting("physics/common/physics_interpolation", false), "physics interpolation is off: this guard would test nothing")
	var car: CarLod = (load(SCENE) as PackedScene).instantiate() as CarLod
	car.set("force_lod0", true)
	add(car)
	await frames(2)
	var batch: Node = car.get_node("LOD0").find_child(CarWheelBatch.BATCH_NAME, true, false)
	check(batch != null, "Sable LOD0 has no wheel batch")
	if batch == null:
		await cleanup([car])
		return
	var before: Array[Transform3D] = _tyre_xforms(batch)
	check(not before.is_empty(), "no batched tyres")
	var wheel: Node3D = car.get_node("LOD0").find_child("wheel_FL", true, false) as Node3D
	wheel.rotate_object_local(Vector3.RIGHT, 0.7)
	batch.call("_process", 1.0 / 60.0)
	check(_tyre_xforms(batch) == before, "_process wrote tyre instances (must be physics tick only)")
	batch.call("_physics_process", 1.0 / 60.0)
	check(_tyre_xforms(batch) != before, "_physics_process did not move the spun tyre")
	await cleanup([car])
