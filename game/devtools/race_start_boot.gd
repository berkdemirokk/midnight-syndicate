extends Node
## Main scene of race_start_probe.gd: the probe is loaded here at run time, as soak_boot.gd does (autoloads are not ready under -s).


func _ready() -> void:
	var probe: Node = load("res://devtools/race_start_probe.gd").new()
	get_tree().root.add_child.call_deferred(probe)

