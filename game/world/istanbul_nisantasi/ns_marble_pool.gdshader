shader_type spatial;
// Warm lit pool on the Nisantasi marble pavement at night (lead review 2026-12-08: concept05 has honey stone lit in pools
// under every lamp and shop, the dark base alone read near black). Additive and unshaded like glow_pool.gdshader, but the
// light it adds is the marble albedo under it (ns_marble.gdshaderinc, same slabs at the same world position, the street
// yaw of the pavement chunk in INSTANCE_CUSTOM.r), so the slab grid, granite bands and veins read inside the pool.
// Local +Z points at the road; past INSTANCE_CUSTOM.g (local z where the pavement ends) it falls back to the plain warm glow.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;

uniform vec3 tint : source_color = vec3(1.0, 0.74, 0.48);
uniform float strength = 0.3;
uniform float radius_m = 4.6;
uniform float stone_gain = 2.2;  // light on the marble: albedo x gain (the marble albedo is about 0.45)
uniform vec4 base_colour : source_color = vec4(0.5, 0.45, 0.38, 1.0);
uniform float stone_m = 0.75;
uniform float joints = 1.0;
uniform vec4 granite_colour : source_color = vec4(0.13, 0.13, 0.14, 1.0);
uniform int band_every = 4;
uniform float tone_spread = 0.5;
uniform float vein_depth = 0.85;

varying vec3 local_pos;
varying vec3 world_pos;
varying float v_yaw;
varying float v_edge;

#include "res://world/istanbul_nisantasi/ns_marble.gdshaderinc"

void vertex() {
	local_pos = VERTEX;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_yaw = INSTANCE_CUSTOM.r;
	v_edge = INSTANCE_CUSTOM.g;
}

void fragment() {
	float r = clamp(length(local_pos.xz) / radius_m, 0.0, 1.0);
	float a = pow(1.0 - r, 1.6);  // a fuller core than glow_pool's square: the pool edge reads against the dark stone
	vec3 col;
	float joint;
	float granite;
	float vein;
	ns_marble(ns_marble_rot(world_pos.xz, v_yaw).xy, true, col, joint, granite, vein);
	float on_pave = 1.0 - smoothstep(v_edge - 0.15, v_edge + 0.15, local_pos.z);
	ALBEDO = tint * strength * a * mix(vec3(0.15), col * stone_gain, on_pave);  // off the pavement only a faint spill: the full glow laid a dry brown sheet over the wet outer lane (round 3, nisantasi_night_low)
	ALPHA = 1.0;
}
