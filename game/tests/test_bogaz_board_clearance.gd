extends "res://tests/test_case.gd"

const Quay := preload("res://world/istanbul_bogaz/bogaz_pavement_crowd.gd")


func test_finish_board_clearance() -> void:
	check(Quay.behind_boards(229.0, 260.0, 2000.0), "grid spectator requires clearance")
	check(Quay.behind_boards(1990.0, 10.0, 2000.0), "board zone wraps around the lap")
	check(Quay.behind_boards(261.0, 260.0, 2000.0), "last board overhang")
	check(not Quay.behind_boards(270.0, 260.0, 2000.0), "open quay keeps normal offsets")
	check(Quay.MIN_OFFSET_M >= 1.6, "keep shoulders behind boards")
