#pragma once

#include "core/object/class_db.h"

class ThermalStateProvider : public Object {
	GDCLASS(ThermalStateProvider, Object);

protected:
	static void _bind_methods();

public:
	int get_thermal_state() const;
	int64_t get_process_memory_bytes() const;
};
