class_name ThermalState
extends RefCounted
## Cihaz termal durumunu raporlar. iOS'ta ProcessInfo.thermalState'i okur
## (tools/ios/thermal_state_plugin.mm, macOS CI'da derlenip IPA'ye dahil edilir).
## Diğer platformlarda ve plugin yoksa UNKNOWN dondurur; thermal_guard bu durumda
## zaten frame-rate proxy'sini kullanmaya devam eder.

enum ThermalLevel { UNKNOWN = -1, NOMINAL = 0, FAIR = 1, SERIOUS = 2, CRITICAL = 3 }

## Mevcut termal seviye. iOS'ta native plugin uzerinden, diger platformlarda UNKNOWN.
static func get_thermal_state() -> ThermalLevel:
	var native = Engine.get_singleton("ThermalStateProvider")
	if native != null:
		return native.get_thermal_state()
	return UNKNOWN

static var _instance: ThermalState = null

static func get_instance() -> ThermalState:
	if _instance == null:
		_instance = ThermalState.new()
	return _instance
