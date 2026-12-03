shader_type spatial;
// Balcony railing on the LOD1 building meshes (Istanbul side districts). The kit's LOD1 draws each railing as one solid
// iron panel (no balusters, to save triangles), which read as grey slabs along the street. RailPanels rewrites the UVs of
// those panels: UV.x = metres along the rail, UV.y = 100 + 0..1 up the panel. Here the panel keeps a bottom rail, a mid
// rail, a top rail and balusters every pitch_m; the rest is cut. Every other face of the surface (UV.y < 100) stays solid.
// Far away the balusters thicken until the panel is solid again (no shimmer where a baluster is under a pixel).

render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

uniform vec3 albedo : source_color = vec3(0.11, 0.115, 0.13);
uniform float roughness : hint_range(0.0, 1.0) = 0.45;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;
uniform float pitch_m : hint_range(0.05, 0.5) = 0.13;
uniform float bar_fraction : hint_range(0.05, 1.0) = 0.22;
uniform float rail_v : hint_range(0.01, 0.2) = 0.06;
uniform float ao_strength : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	ALBEDO = albedo * mix(vec3(1.0), COLOR.rgb, ao_strength);
	ROUGHNESS = roughness;
	METALLIC = metallic;
	if (UV.y >= 99.5) {
		float v = UV.y - 100.0;
		float u = UV.x / pitch_m;
		float w = clamp(bar_fraction + fwidth(u) * 0.9, bar_fraction, 1.0);
		float bar = step(abs(fract(u) - 0.5), 0.5 * w);
		float fv = fwidth(v);
		float rails = step(v, rail_v + fv) + step(1.0 - rail_v - fv, v) + step(abs(v - 0.5), 0.5 * rail_v + fv);
		if (bar + rails < 0.5) {
			discard;
		}
	}
}
