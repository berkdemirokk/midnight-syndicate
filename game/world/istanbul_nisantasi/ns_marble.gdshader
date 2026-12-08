shader_type spatial;
// Nisantasi pavement after the concept (docs/art/refs_local/districts/05_Nisantasi.png): large honed marble slabs in a
// running bond, a dark granite band every few rows along the street and a granite border course, soft grey veins.
// Same uniforms as paving.gdshader (M_Paving), so TimeOfDay's tod_* metadata keeps scaling it by the hour.
// The slab grid follows the street: ns_boulevard sets the per-instance street yaw (grid_yaw) of each pavement chunk.

render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

uniform vec4 base_colour : source_color = vec4(0.66, 0.63, 0.58, 1.0);
uniform float stone_m : hint_range(0.2, 2.0) = 0.8;
uniform float joints : hint_range(0.0, 1.0) = 1.0;
uniform float roughness_value : hint_range(0.0, 1.0) = 0.7;
uniform float specular_scale : hint_range(0.0, 1.0) = 1.0;
uniform float wetness : hint_range(0.0, 1.0) = 0.0;
uniform vec4 granite_colour : source_color = vec4(0.13, 0.13, 0.14, 1.0);
uniform int band_every = 4;            // rows of slabs between two granite bands (0: no bands, plain slabs)
uniform float polish = 0.32;           // honed marble roughness when dry
uniform float tone_spread = 0.26;      // slab-to-slab value range; night widens it so the stone reads polished, not a pale slab
uniform float vein_depth = 0.55;
instance uniform float grid_yaw = 0.0; // street direction of this chunk, radians (atan2 of the tangent's x, z)

varying vec3 world_pos;
varying vec3 world_nrm;

#include "res://world/istanbul_nisantasi/ns_marble.gdshaderinc"

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 wn = normalize(world_nrm);
	bool top = abs(wn.y) > 0.5;
	vec2 uv = top ? world_pos.xz : (abs(wn.x) > abs(wn.z) ? world_pos.zy : world_pos.xy);
	if (top) {
		// a = across the street, b = along it
		uv = ns_marble_rot(uv, grid_yaw).xy;
	}
	vec3 col;
	float joint;
	float granite;
	float vein;
	ns_marble(uv, top, col, joint, granite, vein);
	col *= mix(1.0, 0.7, wetness * (0.5 + 0.5 * joint));
	ALBEDO = col;
	float r = mix(mix(polish, polish * 0.7, granite), 0.12, wetness);
	ROUGHNESS = clamp(r + joint * 0.3 + vein * 0.05, 0.0, 1.0);
	SPECULAR = 0.5 * specular_scale;
	METALLIC = 0.0;
}
