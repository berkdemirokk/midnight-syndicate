shader_type spatial;
// FOG_MARKER
// (BogazShore swaps the line above for the fog-disabled render mode by day: the shore carries its own aerial perspective, the scene fog only bleached it pink)
// Far-shore houses of the Bogaz track: instance colour is the plaster, INSTANCE_CUSTOM = (sink depth, lit share, seed, 0).
// Windows are a world-space grid on the vertical faces (dark glass by day, a share of them warm at night): the houses are
// 700 m away, so one hash per window is all the detail that reads.

uniform float night : hint_range(0.0, 1.0) = 0.0;
uniform float albedo_k = 0.5;
uniform vec3 glow_tint : source_color = vec3(1.0, 0.68, 0.34);
uniform float glow_energy = 2.2;

varying vec3 wpos;
varying vec3 wnrm;
varying vec4 cust;
varying vec3 origin;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	cust = INSTANCE_CUSTOM;
	origin = MODEL_MATRIX[3].xyz;
}

void fragment() {
	vec3 base = COLOR.rgb * albedo_k;
	float side = 1.0 - step(0.5, abs(wnrm.y));
	float along = wpos.x * abs(wnrm.z) + wpos.z * abs(wnrm.x);
	float ly = wpos.y - origin.y - cust.x;
	vec2 cell = vec2(along / 3.3, ly / 3.1);
	vec2 f = fract(cell);
	vec2 id = floor(cell);
	// one pixel of smooth edge: the hard step() grid crawled and stair-stepped on the Low preset (no MSAA)
	vec2 w = max(fwidth(cell), vec2(0.0001));
	float wx = smoothstep(0.28 - w.x, 0.28 + w.x, f.x) * (1.0 - smoothstep(0.72 - w.x, 0.72 + w.x, f.x));
	float wy = smoothstep(0.25 - w.y, 0.25 + w.y, f.y) * (1.0 - smoothstep(0.72 - w.y, 0.72 + w.y, f.y));
	float win = side * wx * wy * step(1.0, ly) * step(id.y, 6.0);
	float lit = step(hash21(id + vec2(cust.z * 13.0, cust.z * 7.0)), cust.y);
	ALBEDO = mix(base, vec3(0.05, 0.06, 0.07), win * 0.7);
	ROUGHNESS = mix(0.9, 0.2, win);
	EMISSION = glow_tint * glow_energy * night * win * lit * (0.7 + 0.3 * hash21(id + 3.0));
}
