extends "res://tests/test_case.gd"
## Fresh-install preset by device (lane F, 2026-12-08): iPhone16,x and newer start on Balanced (medium), older and
## unknown phones on Performance (low), High (Quality) is never auto-picked. Desktop rules are unchanged.

const SETTINGS: GDScript = preload("res://core/settings.gd")


func test_phone_model_picks_the_preset() -> void:
	for m: String in ["iPhone17,3", "iPhone16,1", "iPhone18,2"]:
		check(SETTINGS.phone_preset_for_model(m) == "medium", "%s starts on Balanced" % m)
	for m: String in ["iPhone15,2", "iPhone14,7", "iPhone12,8", "iPad13,4", "SM-G991B", "", "iPhone", "iPhone9"]:
		check(SETTINGS.phone_preset_for_model(m) == "low", "'%s' starts on Performance" % m)


func test_high_is_never_auto_picked_on_a_phone() -> void:
	for m: String in ["iPhone99,1", "iPhone17,1", "iPhone10,6", ""]:
		check(SETTINGS.default_preset_for(true, RenderingDevice.DEVICE_TYPE_DISCRETE_GPU, m) != "high", "phone %s is not on High" % m)
	check(SETTINGS.default_preset_for(false, RenderingDevice.DEVICE_TYPE_DISCRETE_GPU, "iPhone17,1") == "high", "desktop rule ignores the model")
