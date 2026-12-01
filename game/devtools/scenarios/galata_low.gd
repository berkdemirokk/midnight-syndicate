extends "res://devtools/scenarios/galata_gate.gd"
## Karakoy - Galata quality frames on the Low graphics preset, into their own folder (evidence/screens/galata_low/).
## Same views and camera as galata_gate. Run with --preset=low; the scenario fails on any other preset, so a High
## frame can never be filed as Low. Option: --tod=day|sunset|night (galata_gate reads it).


func run() -> void:
	if Settings.get_preset_id() != "low":
		cap.fail("galata_low needs --preset=low, got '%s'" % Settings.get_preset_id())
		return
	await super.run()
