extends RefCounted
## Cihaz termal durumunu raporlar. iOS'ta ProcessInfo.thermalState'i okur
## (tools/ios/thermal_state_plugin.mm, macOS CI'da derlenip IPA'ye dahil edilir).
## Diğer platformlarda ve plugin yoksa -1 (UNKNOWN) dondurur.

const UNKNOWN: int = -1
const NOMINAL: int = 0
const FAIR: int = 1
const SERIOUS: int = 2
const CRITICAL: int = 3

## iOS native plugin'i Engine singleton'i olarak yuklu mu? Bu bayrak plugin
## eksiginin UNKNOWN fallback arkasında gizlenmesini engellemek icin kullanilir.
static var plugin_available: bool = false

## Mevcut termal seviye. iOS'ta native plugin uzerinden, diger platformlarda UNKNOWN (-1).
static func get_thermal_state() -> int:
	if not Engine.has_singleton("ThermalStateProvider"):
		plugin_available = false
		return UNKNOWN
	var native = Engine.get_singleton("ThermalStateProvider")
	if native == null:
		plugin_available = false
		return UNKNOWN
	plugin_available = true
	return native.get_thermal_state()
