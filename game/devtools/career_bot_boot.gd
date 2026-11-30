extends SceneTree
## Boot for the career playthrough bot (res://devtools/career_bot.gd): see that file for the options.


func _initialize() -> void:
	(func() -> void: root.add_child((load("res://devtools/career_bot.gd") as GDScript).new())).call_deferred()
