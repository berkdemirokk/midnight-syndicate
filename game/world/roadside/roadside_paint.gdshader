shader_type spatial;
// Painted kerb blocks, painted edge-barrier panels and road studs (RoadsideNear). One material for all three, so a lap
// cell is one MultiMesh draw. The paint colour comes from the instance colour; the weathering is the CC0 dirty
// concrete texture (already shipped, ASSET_MANIFEST) projected in world space on the face's own plane, so the paint
// shows the stone under it and no two blocks look the same. INSTANCE_CUSTOM.r = 1 marks a stud: its reflector glows
// by `glow` (0 by day, set at night by RoadsideNear), smoother finish.

uniform sampler2D grime : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grime_rough : hint_roughness_gray, filter_linear_mipmap, repeat_enable;
uniform float wear : hint_range(0.0, 1.0) = 0.45;
uniform float tile_m = 1.6;
uniform float glow = 0.0;

varying vec3 w_pos;
varying vec3 w_nrm;
varying float stud;
varying float far;  // a stud throws the headlights back from a distance; beside the car it is a dull grey body

void vertex() {
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	stud = INSTANCE_CUSTOM.r;
	far = smoothstep(12.0, 32.0, length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz));
}

void fragment() {
	vec3 a = abs(w_nrm);
	vec2 uv = a.y > max(a.x, a.z) ? w_pos.xz : (a.x > a.z ? w_pos.zy : w_pos.xy);
	uv /= tile_m;
	float g = dot(texture(grime, uv).rgb, vec3(0.333));
	float r = texture(grime_rough, uv).r;
	// The concrete basecolor averages about 0.45: centre it on 1, darken the dirty spots more than it lightens.
	float shade = clamp(g / 0.45, 0.35, 1.2);
	float k = wear * (1.0 - 0.7 * stud);
	ALBEDO = COLOR.rgb * mix(1.0, shade, k) * mix(1.0, 0.14, stud);
	ROUGHNESS = mix(mix(0.6, 0.92, r), 0.35, stud);
	SPECULAR = 0.4;
	EMISSION = COLOR.rgb * stud * glow * far;
}
