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
// flat: interpolated, the per-house seed wobbled in its last bit and the hashes turned that into per-pixel speckle
varying flat vec4 cust;
varying flat vec3 origin;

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
	float side = 1.0 - step(0.5, abs(wnrm.y));
	float along = wpos.x * abs(wnrm.z) + wpos.z * abs(wnrm.x);
	float ly = wpos.y - origin.y - cust.x;
	// One box is a terrace: every 7-11 m of wall is its own house with its own plaster (white, ochre, rose, grey-blue,
	// each lighter or darker), gable ends sit a tone down and the foot is darker, so a box is never one flat pale face.
	float unit = floor(along / mix(7.0, 11.0, hash21(vec2(cust.z, 4.2))) + cust.z * 7.3);
	float hu = hash21(vec2(unit, cust.z * 3.1));
	vec3 plaster = mix(vec3(1.0), vec3(1.0, 0.84, 0.62), step(0.45, hu));
	plaster = mix(plaster, vec3(1.0, 0.78, 0.7), step(0.68, hu));
	plaster = mix(plaster, vec3(0.78, 0.85, 0.94), step(0.82, hu));
	plaster *= mix(0.68, 1.08, hash21(vec2(unit * 1.7, cust.z)));
	vec3 base = COLOR.rgb * albedo_k * plaster * mix(1.0, 0.68, abs(wnrm.z) * side) * mix(0.7, 1.0, smoothstep(0.0, 5.0, ly));
	// by day the foot (and the wall bared below the ground line on the downhill side) sits in shrubs and shade: a clean pale edge read as a box floating on the slope
	base *= mix(vec3(1.0), vec3(0.4, 0.48, 0.36), (1.0 - smoothstep(-1.5, 2.0, ly)) * (1.0 - night));
	// per house: window pitch and opening size vary (2026-12-08 lead look note: one uniform grid of identical windows)
	float hs = hash21(vec2(cust.z * 17.0, 3.7));
	vec2 pitch = vec2(mix(2.7, 4.3, hs), mix(2.9, 3.4, hash21(vec2(cust.z * 5.0, 9.1))));
	vec2 cell = vec2(along / pitch.x, ly / pitch.y);
	vec2 f = fract(cell);
	vec2 id = floor(cell);
	float half_w = mix(0.2, 0.32, hash21(vec2(cust.z * 11.0, 1.3)));  // narrow sash windows to wide flat panes (0.17-0.27: the rows did not read from across the strait)
	// one pixel of smooth edge: the hard step() grid crawled and stair-stepped on the Low preset (no MSAA)
	vec2 w = max(fwidth(cell), vec2(0.0001));
	float wx = smoothstep(0.5 - half_w - w.x, 0.5 - half_w + w.x, f.x) * (1.0 - smoothstep(0.5 + half_w - w.x, 0.5 + half_w + w.x, f.x));
	float wy = smoothstep(0.25 - w.y, 0.25 + w.y, f.y) * (1.0 - smoothstep(0.72 - w.y, 0.72 + w.y, f.y));
	// by day, under five pixels a window cell the grid is speckle (Low, 700 m): it fades to its mean cover, a wall a tone darker;
	// the lit windows of the night keep their points
	float crisp = max(night, clamp(1.9 - max(w.x, w.y) * 4.5, 0.0, 1.0));
	float win = side * mix(half_w * 0.94, wx * wy, crisp) * step(1.0, ly) * step(id.y, 6.0);
	float lit = step(hash21(id + vec2(cust.z * 13.0, cust.z * 7.0)), cust.y);
	// dark blocks: runs of four windows on a floor (a flat away, an office) go dark together
	lit *= step(0.27, hash21(vec2(floor(id.x / 4.0) + cust.z * 29.0, id.y * 1.7)));
	float hb = hash21(id + 3.0 + cust.z);
	float bright = mix(0.5, 1.7, hb * hb);  // most rooms soft, a few bright (0.3-1.3 read dimmer than the old even grid)
	float hc = hash21(id * 1.31 + cust.z * 3.0);
	vec3 tint = glow_tint;  // warm tungsten
	tint = mix(tint, vec3(1.0, 0.86, 0.66), step(0.55, hc));  // warm white LED
	tint = mix(tint, vec3(0.66, 0.78, 1.0), step(0.86, hc));  // cool TV / daylight LED
	tint = mix(tint, vec3(0.86, 1.0, 0.84), step(0.95, hc));  // stairwell fluorescent
	ALBEDO = mix(base, vec3(0.05, 0.06, 0.07), win * 0.82);
	ROUGHNESS = mix(0.9, 0.2, win);
	EMISSION = tint * glow_energy * night * win * lit * bright;
}
