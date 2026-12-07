shader_type spatial;
// Maslak facade plinth: photo granite (CC0, Poly Haven granite_tile_03) with dirty concrete (dirty_concrete) taking over
// at the pavement: road grime and splash darken and stain the foot. Triplanar in world metres, so one unit box serves
// every strip length.
render_mode specular_schlick_ggx;

uniform sampler2D stone_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_rough : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grime_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tile_m = 1.6;
uniform vec3 tint : source_color = vec3(0.62, 0.62, 0.66);

varying vec3 wpos;
varying vec3 wnrm;
varying float vloc;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vloc = VERTEX.y;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec4 tri(sampler2D t, vec3 p, vec3 w) {
	return texture(t, p.zy / tile_m) * w.x + texture(t, p.xz / tile_m) * w.y + texture(t, p.xy / tile_m) * w.z;
}

void fragment() {
	vec3 w = pow(abs(wnrm), vec3(4.0));
	w /= w.x + w.y + w.z;
	// unit box: local y runs -0.5 (pavement) to 0.5 (top); the lower two thirds carry the road grime
	float foot = 1.0 - smoothstep(-0.5, 0.2, vloc);
	vec3 stone = tri(stone_albedo, wpos, w).rgb * tint;
	vec3 dirt = tri(grime_albedo, wpos * 0.8, w).rgb * 0.55;
	ALBEDO = mix(stone, dirt, foot * 0.75);
	ROUGHNESS = mix(tri(stone_rough, wpos, w).r, 0.95, foot);
	NORMAL_MAP = tri(stone_normal, wpos, w).rgb;
	NORMAL_MAP_DEPTH = 0.7;
}
