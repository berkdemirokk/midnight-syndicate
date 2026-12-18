#import <Godot.hpp>

## iOS cihazın termal durumunu (ProcessInfo.thermalState) GDScript'e sunan Godot 4 iOS eklentisi.
## tools/ios/thermal_state_plugin.mm ile birlikte derlenir.

class ThermalStateProvider : public RefCounted {
    GDCLASS(ThermalStateProvider, RefCounted);

protected:
    static void _bind_methods();

public:
    enum ThermalLevel {
        THERMAL_UNKNOWN = -1,
        THERMAL_NOMINAL = 0,
        THERMAL_FAIR = 1,
        THERMAL_SERIOUS = 2,
        THERMAL_CRITICAL = 3,
    };

    int get_thermal_state() const;
};

## Xcode projesine eklenen AppDelegate.mm / GodotViewController.mm'den çağrılır:
## engine başlatıldıktan sonra Engine singleton'i olarak kaydeder.
extern "C" void ios_thermal_state_register_singleton();
