extends "res://tests/test_case.gd"
## What the warm-up rig shows beyond the first version (soak 2026-12-11, pipelines still compiled after GO): skid marks,
## wheel spray, FX on the player's body layers, traffic meshes, skinned wheel rigs, canvas draw kinds under the card.

class StubTrack extends Node3D:
	var length: float = 300.0

	func get_point_at(offset: float) -> Vector3:
		return Vector3(offset, 0.0, 0.0)

	func get_point_ahead(offset: float, distance: float) -> Vector3:
		return get_point_at(offset + distance)


class StubScene extends Node:
	var _grid_t: float = 0.5
	var cars: Array = []
	var player: Node3D = null
	var camera: Camera3D = null


func test_fx_warm_draws_skid_marks_and_spray_on_body_layers() -> void:
	var mask: int = (1 << 2) | (1 << 19)
	var host: Node3D = add(Node3D.new()) as Node3D
	var fx := FxWarm.new()
	fx.body_layers = mask
	host.add_child(fx)
	await frames(3)
	check(fx.skid.triangle_count() > 0 and fx.skid.visible, "no skid mark surface drawn")
	check(fx.skid.layers == mask, "skid marks not on the body layers (no fill light, another pipeline)")
	check(fx.smoke._emitters[0].layers == mask, "tyre smoke not on the body layers")
	check(fx.trail.layers == mask, "air trail not on the body layers")
	check(fx.flames._pool.layers == mask, "nitro pool not on the body layers")
	check((fx.spray != null) == (Settings.get_preset_id() != "low"), "wheel spray follows the preset (none on Low)")
	if fx.spray != null:
		check(fx.spray._mist.emitting and fx.spray._streaks.emitting, "wheel spray not emitting")
	check(fx.nodes().has(fx.skid), "skid marks missing from nodes()")
	await cleanup([host])


func test_body_layers_skip_the_mirror_only_copy() -> void:
	var car := Node3D.new()
	var mirror := MeshInstance3D.new()
	mirror.layers = CarLod.MIRROR_LAYER_BIT
	var body := MeshInstance3D.new()
	body.layers = (1 << 2) | (1 << 19)
	car.add_child(mirror)
	car.add_child(body)
	check(RaceWarmup.body_layers_of(car) == ((1 << 2) | (1 << 19)), "first non-mirror mesh layers")
	check(RaceWarmup.body_layers_of(null) == 1, "no car: layer 1")
	car.free()


func test_traffic_meshes_join_the_ghosts_once_per_mesh() -> void:
	var host: Node3D = add(Node3D.new()) as Node3D
	var shared := BoxMesh.new()
	var ambient: Array = []
	for i: int in 3:
		var t := Node3D.new()
		host.add_child(t)
		var mi := MeshInstance3D.new()
		mi.mesh = shared
		mi.material_override = StandardMaterial3D.new()  ## a lamp material of its own per car
		t.add_child(mi)
		ambient.append(t)
	var specs: Array[Dictionary] = RaceWarmup._ghost_specs([], ambient)
	check(specs.size() == 1, "three traffic cars with one mesh make one ghost, got %d" % specs.size())
	await cleanup([host])


func test_typed_traffic_and_racers_use_separate_material_keys() -> void:
	var host := add(Node3D.new()) as Node3D
	var shared := BoxMesh.new()
	var racers: Array[Node3D] = [Node3D.new(), Node3D.new()]
	var traffic: Array[StaticBody3D] = [StaticBody3D.new(), StaticBody3D.new()]
	for group: Array in [racers, traffic]:
		for car: Node3D in group:
			host.add_child(car)
			var body := MeshInstance3D.new()
			body.mesh = shared
			body.material_override = StandardMaterial3D.new()
			car.add_child(body)
	var specs := RaceWarmup._ghost_specs(racers, traffic)
	check(specs.size() == 3, "two distinct racer finishes and one shared traffic mesh")
	await cleanup([host])


func test_skinned_mesh_ghost_has_a_skeleton() -> void:
	var host: Node3D = add(Node3D.new()) as Node3D
	var car := Node3D.new()
	host.add_child(car)
	var sk := Skeleton3D.new()
	sk.add_bone("a")
	sk.add_bone("b")
	sk.set_bone_parent(1, 0)
	car.add_child(sk)
	var mi := MeshInstance3D.new()
	mi.mesh = BoxMesh.new()
	var skin := Skin.new()
	skin.add_bind(0, Transform3D.IDENTITY)
	skin.add_bind(1, Transform3D.IDENTITY)
	mi.skin = skin
	sk.add_child(mi)
	mi.skeleton = NodePath("..")
	var plain := MeshInstance3D.new()
	plain.mesh = BoxMesh.new()
	car.add_child(plain)
	var rig := Node3D.new()
	host.add_child(rig)
	RaceWarmup._build_rig(rig, RaceWarmup._ghost_specs([car]), [] as Array[Light3D], null)
	var skels: int = 0
	var skinned: int = 0
	for c: Node in rig.get_children():
		if c is Skeleton3D:
			skels += 1
			check((c as Skeleton3D).get_bone_count() == 2 and (c as Skeleton3D).get_bone_parent(1) == 0, "ghost skeleton bones")
		elif c is MeshInstance3D and (c as MeshInstance3D).skin != null:
			skinned += 1
			check((c as MeshInstance3D).get_node_or_null((c as MeshInstance3D).skeleton) is Skeleton3D, "ghost skin points at a skeleton")
	check(skels == 1, "one shared ghost skeleton for all sets, got %d" % skels)
	check(skinned >= 2, "skinned ghost in every set, got %d" % skinned)
	await cleanup([host])


func test_fade_set_has_translucent_copies() -> void:
	var host: Node = add(Node3D.new())
	var car := Node3D.new()
	host.add_child(car)
	var mi := MeshInstance3D.new()
	mi.mesh = BoxMesh.new()
	car.add_child(mi)
	var rig := Node3D.new()
	host.add_child(rig)
	RaceWarmup._build_rig(rig, RaceWarmup._ghost_specs([car]), [] as Array[Light3D], null)
	var fading: int = 0
	var opaque: int = 0
	for c: Node in rig.get_children():
		if c is MeshInstance3D:
			if (c as MeshInstance3D).transparency > 0.0:
				fading += 1
			else:
				opaque += 1
	check(fading >= 1, "no translucent ghost for the LOD crossfade pipelines")
	check(opaque >= 1, "opaque ghosts must remain")
	await cleanup([host])


func test_canvas_ghost_sits_under_the_card() -> void:
	var host: Node = add(Node.new())
	var track := StubTrack.new()
	host.add_child(track)
	var scene := StubScene.new()
	host.add_child(scene)
	var w: RaceWarmup = RaceWarmup.start(host, track, scene)
	await frames(3)
	check(w._canvas_ghost != null and w._canvas_ghost.layer < w._card.layer, "canvas ghost not under the card")
	check(w._canvas_ghost != null and w._canvas_ghost.get_child_count() == 1, "canvas ghost has no control")
	await cleanup([host])
