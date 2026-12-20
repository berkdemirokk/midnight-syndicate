#include "ThermalStateProvider.h"
#include "core/config/engine.h"

#import <Foundation/Foundation.h>
#include <mach/mach.h>

void ThermalStateProvider::_bind_methods() {
	ClassDB::bind_method(D_METHOD("get_thermal_state"), &ThermalStateProvider::get_thermal_state);
	ClassDB::bind_method(D_METHOD("get_process_memory_bytes"), &ThermalStateProvider::get_process_memory_bytes);
}

int ThermalStateProvider::get_thermal_state() const {
	switch ([NSProcessInfo processInfo].thermalState) {
		case NSProcessInfoThermalStateNominal: return 0;
		case NSProcessInfoThermalStateFair: return 1;
		case NSProcessInfoThermalStateSerious: return 2;
		case NSProcessInfoThermalStateCritical: return 3;
		default: return -1;
	}
}

int64_t ThermalStateProvider::get_process_memory_bytes() const {
	task_vm_info_data_t info = {};
	mach_msg_type_number_t count = TASK_VM_INFO_COUNT;
	if (task_info(mach_task_self(), TASK_VM_INFO, reinterpret_cast<task_info_t>(&info), &count) != KERN_SUCCESS ||
			count < TASK_VM_INFO_REV1_COUNT) {
		return -1;
	}
	return static_cast<int64_t>(info.phys_footprint);
}

static ThermalStateProvider *provider = nullptr;

// Godot generates C++ calls to these hooks from thermal_state.gdip.
void register_thermal_state() {
	provider = memnew(ThermalStateProvider);
	Engine::get_singleton()->add_singleton(Engine::Singleton("ThermalStateProvider", provider));
}

void unregister_thermal_state() {
	if (provider) {
		Engine::get_singleton()->remove_singleton("ThermalStateProvider");
		memdelete(provider);
		provider = nullptr;
	}
}
