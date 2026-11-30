extends "res://devtools/capture_scenario.gd"
## A/B of the player's headlight rig on a dark, wet-ish test road: the merged single spot (Headlights default) against the
## old two-spot rig (Headlights.diag_two_spots). Test rig, not art: one stand-in block, lane stripes, no scene lights.
## Shots: headlight_ab_merged_low / _high and headlight_ab_two_spots_low / _high (low chase view and a view from above).
##   godot --path game --audio-driver Dummy --resolution 1920x1080 --position 20000,0 res://devtools/capture_boot.tscn -- --capture=headlight_ab --timeout=240

const BLOCK_SIZE: Vector3 = Vector3(1.9, 0.9, 4.2)
const VIEWS: Dictionary = {
	"low": [Vector3(0.0, 1.5, 8.0), Vector3(0.0, 0.0, -14.0)],
	"high": [Vector3(0.0, 9.0, 6.0), Vector3(0.0, 0.0, -14.0)],
}


func run() -> void:
	var root := Node3D.new()
	tree.root.add_child(root)
	root.add_child(_world_environment())
	root.add_child(_ground())
	var block := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = BLOCK_SIZE
	block.mesh = box
	block.position = Vector3(0.0, BLOCK_SIZE.y * 0.5, 0.0)
	root.add_child(block)
	var cam := Camera3D.new()
	cam.fov = 55.0
	root.add_child(cam)
	for two: bool in [false, true]:
		Headlights.diag_two_spots = two
		var holder := Node3D.new()
		holder.position = Vector3(0.0, BLOCK_SIZE.y * 0.5, 0.0)
		root.add_child(holder)
		var heads := Headlights.new()
		holder.add_child(heads)
		heads.set_on(true)
		for v: String in ["low", "high"]:
			cam.position = VIEWS[v][0]
			cam.look_at(VIEWS[v][1])
			cam.make_current()
			await cap.wait_frames(20)
			await cap.shot("headlight_ab_%s_%s" % ["two_spots" if two else "merged", v])
		holder.queue_free()
		await cap.wait_frames(5)
	Headlights.diag_two_spots = false


func _world_environment() -> WorldEnvironment:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.01, 0.012, 0.02)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.1, 0.12, 0.18)
	env.ambient_light_energy = 0.3
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.glow_hdr_threshold = 1.0
	Settings.apply_to_environment(env)
	var we := WorldEnvironment.new()
	we.environment = env
	return we


func _ground() -> Node3D:
	var g := Node3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.12, 0.12, 0.13)
	mat.roughness = 0.35
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 80)
	plane.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	g.add_child(mi)
	var stripe_mat := StandardMaterial3D.new()
	stripe_mat.albedo_color = Color(0.7, 0.7, 0.68)
	stripe_mat.roughness = 0.6
	for x: float in [-4.5, 0.0, 4.5]:
		for i: int in range(-6, 3):
			var s := MeshInstance3D.new()
			var q := PlaneMesh.new()
			q.size = Vector2(0.15, 3.0)
			q.material = stripe_mat
			s.mesh = q
			s.position = Vector3(x, 0.01, i * 6.0)
			g.add_child(s)
	return g
