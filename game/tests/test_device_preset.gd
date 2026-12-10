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


## Apple's model ids (hw.machine, what OS.get_model_name() returns on iOS) for the phones the owner tests on and their
## neighbours. A17 Pro and A18 start on Balanced; A16 and older stay on Performance.
const IPHONE_TABLE: Dictionary = {
	"iPhone15,4": "low",  # iPhone 15, A16
	"iPhone15,5": "low",  # iPhone 15 Plus, A16
	"iPhone15,2": "low",  # iPhone 14 Pro, A16
	"iPhone16,1": "medium",  # iPhone 15 Pro, A17 Pro
	"iPhone16,2": "medium",  # iPhone 15 Pro Max, A17 Pro
	"iPhone17,1": "medium",  # iPhone 16 Pro, A18 Pro
	"iPhone17,2": "medium",  # iPhone 16 Pro Max, A18 Pro
	"iPhone17,3": "medium",  # iPhone 16, A18
	"iPhone17,4": "medium",  # iPhone 16 Plus, A18
	"iPhone17,5": "medium",  # iPhone 16e, A18
}


func test_iphone_id_table() -> void:
	for id: String in IPHONE_TABLE:
		var got: String = SETTINGS.default_preset_for(true, RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU, id)
		check(got == IPHONE_TABLE[id], "%s starts on %s, got %s" % [id, IPHONE_TABLE[id], got])
