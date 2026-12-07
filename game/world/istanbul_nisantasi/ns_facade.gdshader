shader_type spatial;
// Nisantasi Belle Epoque kit (assets_src/world/istanbul_nisantasi/belle_epoque): one shader for the stone, glass,
// card and impostor surfaces. Vertex colour (glTF COLOR_0) of the stone carries the bake: RGB = block tint x AO x base
// grime, A = in-ground uplight wash mask (pier feet, gone by the second floor). night: 1 night, ~0.4 sunset, 0 day.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D orm_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D emission_tex : source_color, hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec3 albedo_mul = vec3(1.0);
uniform bool use_vertex_colour = false;
uniform bool use_normal = false;
uniform bool use_orm = false;
uniform float roughness = 0.85;
uniform float metallic = 0.0;
uniform float normal_depth = 1.0;
uniform float night = 0.0;
uniform float wash_strength = 2.2;
uniform vec3 wash_colour = vec3(1.0, 0.62, 0.32);
uniform float emission_energy = 0.0;   // emission_tex x this (windows, boutique cards, impostor night map)
uniform float emission_day = 0.0;      // floor of the emission when night is 0 (lit interiors by day)
uniform float near_discard_m = 0.0;    // impostor only: nothing drawn nearer than this (far LOD picks are throttled; a
                                       // teleported camera would otherwise see a flat lit box at arm's length)

void fragment() {
	if (near_discard_m > 0.0 && length(VERTEX) < near_discard_m) {
		discard;
	}
	vec3 base = texture(albedo_tex, UV).rgb * albedo_mul;
	if (use_vertex_colour) {
		base *= COLOR.rgb;
	}
	ALBEDO = base;
	ROUGHNESS = roughness;
	METALLIC = metallic;
	if (use_orm) {
		vec3 orm = texture(orm_tex, UV).rgb;
		ROUGHNESS = orm.g;
		AO = orm.r;
		AO_LIGHT_AFFECT = 0.4;
	}
	if (use_normal) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
		NORMAL_MAP_DEPTH = normal_depth;
	}
	vec3 em = texture(emission_tex, UV).rgb * emission_energy * max(night, emission_day);
	if (use_vertex_colour) {
		em += base * wash_colour * COLOR.a * wash_strength * night;
	}
	EMISSION = em;
}
