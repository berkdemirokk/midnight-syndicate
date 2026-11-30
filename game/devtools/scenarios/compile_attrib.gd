extends SceneTree
## Launcher for compile_attrib_run.gd. Run as a -s script, like hitch_probe.gd.

func _initialize() -> void:
	await process_frame
	var runner: Node = load("res://devtools/scenarios/compile_attrib_run.gd").new() as Node
	root.add_child(runner)
