extends RefCounted
## Optional iOS ProcessInfo.thermalState provider. Unsupported or invalid readings stay unknown.

const UNKNOWN: int = -1
const NOMINAL: int = 0
const FAIR: int = 1
const SERIOUS: int = 2
const CRITICAL: int = 3

static var plugin_available: bool = false


static func get_thermal_state() -> int:
	plugin_available = false
	if not Engine.has_singleton("ThermalStateProvider"):
		return UNKNOWN
	var native: Object = Engine.get_singleton("ThermalStateProvider")
	if native == null or not native.has_method("get_thermal_state"):
		return UNKNOWN
	plugin_available = true
	var level: Variant = native.call("get_thermal_state")
	return level if level is int and level >= NOMINAL and level <= CRITICAL else UNKNOWN
