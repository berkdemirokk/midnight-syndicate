extends SceneTree
## Launcher for pack_telemetry_run.gd (loaded after the first frame, when the autoloads exist).
## godot --headless --audio-driver Dummy --fixed-fps 60 --path game -s res://devtools/scenarios/pack_telemetry.gd -- --out=<abs json> [--tracks=city,maslak,bogaz] [--seconds=30]


func _initialize() -> void:
	await process_frame
	root.add_child(load("res://devtools/scenarios/pack_telemetry_run.gd").new() as Node)
