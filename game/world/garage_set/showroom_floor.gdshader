shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Dark glossy showroom floor. The planar mirror (PlanarReflection) is added as emission with a fresnel
// weight, blurred along the mirror image's vertical axis and faded with distance from the car so the
// floor melts into the backdrop. A faint cool pool under the car keeps the floor from reading flat.

uniform vec3 albedo_dark : source_color = vec3(0.012, 0.013, 0.018);
uniform vec3 pool_colour : source_color = vec3(0.10, 0.12, 0.2);
uniform float pool_radius = 4.5;
uniform float roughness_base = 0.2;
uniform sampler2D planar_reflection : source_color, filter_linear_mipmap, repeat_disable;
uniform float planar_enabled : hint_range(0.0, 1.0) = 0.0;
uniform mat4 planar_vp;
uniform float reflection_strength = 1.0;
uniform float reflection_floor = 0.22;  // reflectance at normal incidence, lifted above real 0.04 for a showroom gloss
uniform float light_specular = 0.3;
uniform float reflection_cap = 1.0;  // ceiling strips mirror at HDR 20: capped so they never read as solid white
uniform float reflection_smear = 0.006;
uniform float reflection_smear_x = 0.0;  // > 0: also blurred sideways, so vertical wall edges and panel seams melt into soft streaks
uniform float refl_near_r = 0.0;  // > 0: full mirror within this radius of the car, refl_far_gain beyond (smooth): walls mirror softly, the car clearly
uniform float refl_far_gain = 1.0;
uniform float fade_start = 5.0;
uniform float fade_end = 22.0;
uniform vec3 fade_colour : source_color = vec3(0.02, 0.016, 0.04);
// Garage only: a generated concrete picture replaces the dark albedo, repeated every concrete_tile_m metres (no mirroring).
uniform sampler2D concrete_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float concrete_on = 0.0;
uniform float concrete_tile_m = 5.0;
uniform float concrete_gain = 0.3;
uniform sampler2D concrete_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D concrete_rough : hint_roughness_gray, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float concrete_normal_strength = 0.0;
uniform float light_pool_r = 0.0;  // > 0: the key light's pool on the concrete, falling to light_pool_floor toward the walls
uniform float light_pool_floor = 0.25;
uniform vec2 light_pool_at = vec2(0.0);
uniform vec3 concrete_tint = vec3(1.0);  // linear multiplier on the picture: the garage cools the brown cast to neutral grey
uniform float rough_var = 0.0;  // roughness spread from the concrete picture: duller patches reflect less and blurrier

// Garage only: the floor is dull concrete; it is glossy only under the car (an ellipse round the origin) and in the oil
// patches (x, z, radius x, radius z). gloss_dull scales the mirror outside them (1.0 = the mirror everywhere, as before).
uniform float gloss_dull = 1.0;
uniform vec2 gloss_under = vec2(0.0);
uniform vec4 oil_patch[7];

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	float d = length(world_pos.xz);
	float pool = exp(-pow(d / pool_radius, 2.0));
	// Fine polished-concrete mottling: breaks the albedo flatness.
	float mott = 0.5;  // (the old hard 1.1 m slab squares are gone: a macro sample below breaks the tiling instead)
	vec3 base = albedo_dark * (0.9 + 0.2 * mott) + pool_colour * pool * 0.12;
	if (concrete_on > 0.5) {
		vec2 uv = world_pos.xz / concrete_tile_m;
		vec2 uvm = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * world_pos.xz / (concrete_tile_m * 3.7) + 0.17;  // rotated, larger: macro variation
		float macro = dot(texture(concrete_tex, uvm).rgb, vec3(0.333));
		vec3 alb = texture(concrete_tex, uv).rgb;
		alb = mix(vec3(dot(alb, vec3(0.333))), alb, 0.3);  // calm the leaf-litter blotches into grey concrete
		alb = mix(vec3(0.5), alb, 0.55);  // and halve the contrast of the dirt
		base = alb * concrete_tint * concrete_gain * (0.72 + 0.7 * macro) + pool_colour * pool * 0.12;
		if (light_pool_r > 0.0) {
			base *= mix(light_pool_floor, 1.0, exp(-pow(length(world_pos.xz - light_pool_at) / light_pool_r, 2.0)));
		}
		if (concrete_normal_strength > 0.0) {
			NORMAL_MAP = texture(concrete_normal, uv).rgb;
			NORMAL_MAP_DEPTH = concrete_normal_strength;
		}
	}
	float fade = smoothstep(fade_start, fade_end, d);
	ALBEDO = mix(base, fade_colour, fade);
	float dull = 0.0;
	if (concrete_on > 0.5 && rough_var > 0.0) {
		float lum = dot(texture(concrete_tex, world_pos.xz / (concrete_tile_m * 2.7) + 0.31).rgb, vec3(0.333));
		dull = clamp((0.55 - lum) * 2.0 + (mott - 0.5) * 0.6, 0.0, 1.0) * rough_var;
	}
	float gloss = 0.0;
	if (gloss_dull < 0.999) {
		if (gloss_under.x > 0.0) {
			gloss = 1.0 - smoothstep(0.55, 1.0, length(world_pos.xz / gloss_under));
		}
		for (int k = 0; k < 7; k++) {
			if (oil_patch[k].z > 0.0) {
				gloss = max(gloss, 1.0 - smoothstep(0.25, 0.95, length((world_pos.xz - oil_patch[k].xy) / oil_patch[k].zw)));
			}
		}
	}
	if (concrete_on > 0.5) {
		dull = clamp(dull + (texture(concrete_rough, world_pos.xz / concrete_tile_m).r - 0.6) * 0.25, 0.0, 1.0);
	}
	ROUGHNESS = mix(roughness_base + 0.02 * mott + dull, 0.16, gloss * 0.6 * (1.0 - gloss_dull));
	SPECULAR = light_specular;  // the mirror below carries the reflection; this only keeps light highlights
	METALLIC = 0.0;
	vec3 emit = pool_colour * pool * 0.05;
	if (planar_enabled > 0.5) {
		vec4 c = planar_vp * vec4(world_pos, 1.0);
		vec2 suv = c.xy / c.w * 0.5 + 0.5;
		suv.y = 1.0 - suv.y;
		float jit = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5;
		vec3 refl = vec3(0.0);
		float wsum = 0.0;
		int nx = reflection_smear_x > 0.0 ? 1 : 0;
		for (int i = -3; i <= 3; i++) {
			float fi = float(i) + jit;
			float w = exp(-fi * fi * 0.2);
			for (int j = -nx; j <= nx; j++) {
				float fj = float(j) * 1.6 + jit * 1.3;
				float wj = exp(-fj * fj * 0.25);
				refl += texture(planar_reflection, suv + vec2(fj * reflection_smear_x, fi * reflection_smear)).rgb * w * wj;
				wsum += w * wj;
			}
		}
		refl /= wsum;
		float ndv = clamp(dot(normalize(VIEW), NORMAL), 0.0, 1.0);
		float fres = reflection_floor + (1.0 - reflection_floor) * pow(1.0 - ndv, 5.0);
		// Soft-clip so softboxes mirror as bright but never as solid white slabs.
		refl = refl / (1.0 + refl * 0.35);
		refl = min(refl, vec3(reflection_cap));
		float near_k = refl_near_r > 0.0 ? mix(refl_far_gain, 1.0, 1.0 - smoothstep(refl_near_r * 0.6, refl_near_r * 1.6, d)) : 1.0;
		emit += refl * fres * near_k * reflection_strength * (1.0 - fade) * (1.0 - dull * 2.2) * mix(gloss_dull, 1.0, gloss);
	}
	EMISSION = emit;
}
