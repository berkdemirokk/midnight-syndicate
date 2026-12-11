shader_type spatial;
render_mode cull_disabled, fog_disabled;
// Yildirim far vista (yildirim_vista.gd): the lit hillside, the mosque and the bridge lights, 450-1200 m out.
// Fog is off: the track fog (120-1000 m) washed the hill out entirely; a gentler distance haze of its own is mixed
// in here instead, and the lights cut through it. COLOR = albedo, UV.x = self-lit share, UV.y = floodlit (YdMesh).
uniform float glow = 0.0;
uniform float flood = 0.0;
uniform vec3 flood_tint : source_color = vec3(1.0, 0.8, 0.56);
uniform float flood_base_y = 0.0;
uniform float flood_height_m = 70.0;
uniform vec3 haze_colour : source_color = vec3(0.06, 0.06, 0.1);
uniform float haze_begin_m = 250.0;
uniform float haze_end_m = 1800.0;
uniform float haze_max = 0.6;

varying float dist;
varying float wy;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wy = w.y;
	dist = length(w - CAMERA_POSITION_WORLD);
}

void fragment() {
	vec3 a = COLOR.rgb;
	float hz = clamp((dist - haze_begin_m) / (haze_end_m - haze_begin_m), 0.0, 1.0) * haze_max * COLOR.a;  // vertex alpha = haze share (the bridge keeps its steel at 1.5 km)
	ALBEDO = mix(a, haze_colour, hz);
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
	float up = clamp((wy - flood_base_y) / flood_height_m, 0.0, 1.0);
	vec3 e = a * glow * UV.x + a * flood_tint * flood * UV.y * mix(1.5, 0.18, pow(up, 0.7));  // floodlights at the foot: bright base, falling off up the walls
	EMISSION = e * (1.0 - hz * 0.5) + haze_colour * hz * 0.4;
}
