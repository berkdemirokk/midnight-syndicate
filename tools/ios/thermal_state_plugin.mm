#import <Godot.hpp>
#import <Foundation/Foundation.h>

## iOS cihazın termal durumunu (ProcessInfo.thermalState) GDScript'e sunan Godot 4 iOS eklentisi.
## tools/ios/thermal_state_plugin.mm olarak shipped; macOS GitHub Actions IPA derlemesinde
## Xcode projesine eklenip derlenir. Godot 4.7 iOS export plugin API'sine gore guncellenebilir.

class ThermalStateProvider : public RefCounted {
    GDCLASS(ThermalStateProvider, RefCounted);

protected:
    static void _bind_methods() {
        ClassDB::bind_method(D_METHOD("get_thermal_state"), &ThermalStateProvider::get_thermal_state);
    }

public:
    enum ThermalLevel {
        THERMAL_UNKNOWN = -1,
        THERMAL_NOMINAL = 0,
        THERMAL_FAIR = 1,
        THERMAL_SERIOUS = 2,
        THERMAL_CRITICAL = 3,
    };

    ## Dondurulen deger: -1 UNKNOWN, 0 NOMINAL, 1 FAIR, 2 SERIOUS, 3 CRITICAL.
    int get_thermal_state() const {
        if (@available(iOS 11.0, *)) {
            switch ([ProcessInfo processInfo].thermalState) {
                case ProcessInfoThermalStateNominal: return THERMAL_NOMINAL;
                case ProcessInfoThermalStateFair: return THERMAL_FAIR;
                case ProcessInfoThermalStateSerious: return THERMAL_SERIOUS;
                case ProcessInfoThermalStateCritical: return THERMAL_CRITICAL;
                default: return THERMAL_UNKNOWN;
            }
        }
        return THERMAL_UNKNOWN;
    }
};

## Godot iOS export tarafinda eklenti kayit icin cagrilabilir giris noktasi.
## ThermalStateProvider'i Engine singleton'i olarak kaydeder; GDScript Engine.get_singleton("ThermalStateProvider")
## ile erisebilir. Eger bu isimle giris noktasi cagrilmazsa, GDScript get_thermal_state() UNKNOWN dondurur
## ve thermal_guard frame-rate proxy'sini kullanmaya devam eder.
extern "C" {
    void GDE_EXPORT ios_thermal_state_register_singleton() {
        auto *provider = memnew(ThermalStateProvider);
        Engine::get_singleton()->add_singleton("ThermalStateProvider", provider);
    }
}
