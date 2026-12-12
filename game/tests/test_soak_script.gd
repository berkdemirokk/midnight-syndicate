extends "res://tests/test_case.gd"
## The soak devtool (devtools/soak.gd) is run only on the GPU by hand, so no other test loads it: a parse error would
## surface only in the middle of a perf session. This keeps it compiling.


func test_soak_script_compiles() -> void:
	var s: GDScript = load("res://devtools/soak.gd") as GDScript
	check(s != null and s.can_instantiate(), "devtools/soak.gd compiles")
