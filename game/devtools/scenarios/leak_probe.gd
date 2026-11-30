extends SceneTree
## Launcher for leak_probe_run.gd. Run as a -s script, like compile_attrib.gd.

func _initialize() -> void:
	await process_frame
	var runner: Node = load("res://devtools/scenarios/leak_probe_run.gd").new() as Node
	root.add_child(runner)

