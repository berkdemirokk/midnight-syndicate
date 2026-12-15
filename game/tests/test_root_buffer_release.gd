extends "res://tests/test_case.gd"
## Leaving a race lets the root viewport free its 3D render buffers (RaceScene.release_root_buffers) and puts the
## anti-aliasing back, unless something else set it meanwhile.


func test_msaa_is_released_and_restored() -> void:
	var before: Viewport.MSAA = tree.root.msaa_3d
	tree.root.msaa_3d = Viewport.MSAA_2X
	RaceScene.release_root_buffers(tree)
	check(tree.root.msaa_3d == Viewport.MSAA_DISABLED, "msaa off while the buffers are released")
	await frames(4)
	check(tree.root.msaa_3d == Viewport.MSAA_2X, "msaa restored after the release")
	tree.root.msaa_3d = before


func test_a_newer_setting_wins() -> void:
	var before: Viewport.MSAA = tree.root.msaa_3d
	tree.root.msaa_3d = Viewport.MSAA_2X
	RaceScene.release_root_buffers(tree)
	tree.root.msaa_3d = Viewport.MSAA_4X
	await frames(4)
	check(tree.root.msaa_3d == Viewport.MSAA_4X, "the profile the next screen applied is kept")
	tree.root.msaa_3d = before


func test_disabled_stays_disabled() -> void:
	var before: Viewport.MSAA = tree.root.msaa_3d
	tree.root.msaa_3d = Viewport.MSAA_DISABLED
	RaceScene.release_root_buffers(tree)
	await frames(4)
	check(tree.root.msaa_3d == Viewport.MSAA_DISABLED, "nothing to release, nothing changed")
	tree.root.msaa_3d = before
