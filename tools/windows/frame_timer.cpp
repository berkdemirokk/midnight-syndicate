#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <cstdio>
#include "gdextension_interface.h"

// Keep Godot's own timeBeginPeriod request effective for this process only.
static void initialize(void *, GDExtensionInitializationLevel level) {
    if (level != GDEXTENSION_INITIALIZATION_SCENE) return;
    PROCESS_POWER_THROTTLING_STATE state{};
    state.Version = PROCESS_POWER_THROTTLING_CURRENT_VERSION;
    state.ControlMask = PROCESS_POWER_THROTTLING_IGNORE_TIMER_RESOLUTION;
    if (SetProcessInformation(GetCurrentProcess(), ProcessPowerThrottling, &state, sizeof(state))) {
        std::puts("Street Empire: Windows frame timer active");
    } else {
        std::printf("Street Empire: default Windows frame timer (%lu)\n", GetLastError());
    }
}

static void deinitialize(void *, GDExtensionInitializationLevel) {}

extern "C" __declspec(dllexport) GDExtensionBool frame_timer_init(
        GDExtensionInterfaceGetProcAddress, GDExtensionClassLibraryPtr, GDExtensionInitialization *init) {
    init->minimum_initialization_level = GDEXTENSION_INITIALIZATION_SCENE;
    init->userdata = nullptr;
    init->initialize = initialize;
    init->deinitialize = deinitialize;
    return true;
}
