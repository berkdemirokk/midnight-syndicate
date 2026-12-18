class_name CaptureScenario
extends RefCounted
## Base for capture scenarios in devtools/scenarios/. A scenario subclasses this by path:
##   extends "res://devtools/capture_scenario.gd"
## and overrides run(). Use cap.load_scene, cap.wait_frames, cap.wait_seconds, cap.shot, cap.measure, cap.set_size, cap.fail.

var cap: CaptureHarness
var tree: SceneTree


func run() -> void:
	cap.fail("scenario did not override run()")


## Autopilot owns the inputs. Keep the displayed tank and finish visibility tied to the race.
func add_phone_pads(scene: RaceScene) -> void:
	var touch := (load(RaceScene.TOUCH_SCENE) as PackedScene).instantiate() as TouchControls
	touch.force_visible = true
	scene._touch = touch
	scene.hud.add_child(touch)
	var sync_nitro := func() -> void:
		var car := scene.player
		if is_instance_valid(car):
			touch.set_nitro(car.nitro_amount, car.nitro_active, car.spec.nitro_min_to_start if car.spec != null else 0.0)
	tree.process_frame.connect(sync_nitro)
	touch.tree_exiting.connect(func() -> void: tree.process_frame.disconnect(sync_nitro))
