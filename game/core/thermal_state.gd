class_name ThermalState
extends RefCounted
## Cihaz termal durumunu raporlar. iOS'ta ProcessInfo.thermalState'i okur
## (tools/ios/thermal_state_plugin.mm, macOS CI'da derlenip IPA'ye dahil edilir).
## Diğer platformlarda ve plugin yoksa UNKNOWN dondurur; thermal_guard bu durumda
## zaten frame-rate proxy'sini kullanmaya devam eder.

enum ThermalLevel { UNKNOWN = -1, NOMINAL = 0, FAIR = 1, SERIOUS = 2, CRITICAL = 3 }

## iOS native plugin'i Engine singleton'i olarak yuklu mu? GDScript bunu
## ThermalState.get_thermal_state() cagrisindan sonra gorebilir. Plugin eksiginin
## UNKNOWN fallback arkasında gizlenmesini engellemek icin bu bayrak kullanilir.
static var plugin_available: bool = false

## Mevcut termal seviye. iOS'ta native plugin uzerinden, diger platformlarda UNKNOWN.
static func get_thermal_state() -> ThermalLevel:
	var native = Engine.get_singleton("ThermalStateProvider")
	if native != null:
		plugin_available = true
		return native.get_thermal_state()
	plugin_available = false
	return UNKNOWN

static var _instance: ThermalState = null

static func get_instance() -> ThermalState:
	if _instance == null:
		_instance = ThermalState.new()
	return _instance
