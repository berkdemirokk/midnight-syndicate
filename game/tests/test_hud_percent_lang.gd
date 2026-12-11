extends "res://tests/test_case.gd"
## The lap-panel percent follows the language: Turkish writes "%12" (sign first, no space), English "12%".

var _saved_language: String = "en"


func _begin() -> void:
	_saved_language = Settings.language


func _end() -> void:
	Settings.set_language(_saved_language)


func test_percent_order_by_language() -> void:
	Settings.set_language("en")
	check(I18n.t("hud.percent") % 12 == "12%", "EN percent reads 12%: " + (I18n.t("hud.percent") % 12))
	Settings.set_language("tr")
	check(I18n.t("hud.percent") % 12 == "%12", "TR percent reads %12: " + (I18n.t("hud.percent") % 12))
