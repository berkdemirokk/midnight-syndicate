extends "res://tests/test_case.gd"
## Garage framing after a car pick: the pick entrance turns the stand and unwinds it to zero, so the car stands square
## to the stand (as the fit assumes) and its screen box sits between the stat column and the right panel in every preset.


func test_picked_car_lands_square_and_inside_the_panels() -> void:
	for size: Vector2i in [Vector2i(1920, 1080), Vector2i(2341, 1080)]:
		MSTheme.set_phone(size.x > 2000)
		var sv := SubViewport.new()
		sv.size = size
		tree.root.add_child(sv)
		var g: Node3D = (load("res://ui/garage/garage.tscn") as PackedScene).instantiate() as Node3D
		sv.add_child(g)
		await frames(4)
		g.show_car("arden_bruiser")
		await frames(150)  # past the entrance (1.1 s at 60 fps)
		check(absf(wrapf(g._pivot.rotation.y, -PI, PI)) < 0.05, "%s: stand is square after the entrance (%.3f rad)" % [size, g._pivot.rotation.y])
		var free: Rect2 = g.get_hud().car_rect()
		var air: float = free.size.x * 0.03
		for view: String in GarageOrbit.PRESETS:
			var r: Rect2 = g.car_screen_rect(view)
			check(r.position.x >= free.position.x - air and r.end.x <= free.end.x + air, "%s %s: car %s between the panels %s" % [size, view, r, free])
		sv.queue_free()
		await frames(1)
	MSTheme.set_phone(false)
