shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;

// Splash ripple: a flat, soft ring on the road. rain.gd's particle scale curve grows the quad over the
// particle lifetime and the colour ramp (COLOR.a) fades it, so the ring expands and dies.
uniform vec4 ring_color : source_color = vec4(0.6, 0.75, 1.0, 0.6);
uniform float rain_alpha = 1.0;

varying float v_fade;

void vertex() {
	VERTEX = vec3(VERTEX.x, 0.0, VERTEX.y);
	float d = length(CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz);
	// Near rings read as big hard ellipses under the car (Bogaz High night), far ones alias into lines at grazing angles.
	v_fade = smoothstep(6.0, 11.0, d) * (1.0 - smoothstep(18.0, 26.0, d));
}

void fragment() {
	float r = length(UV - vec2(0.5)) * 2.0;
	// Gaussian rings, not 0.06-wide hard bands: a drop ripple is a soft swell on the water film.
	float ring = exp(-pow((r - 0.68) / 0.14, 2.0)) + 0.35 * exp(-pow((r - 0.38) / 0.12, 2.0));
	ring *= 1.0 - smoothstep(0.82, 1.0, r);
	ALBEDO = ring_color.rgb;
	ALPHA = ring * ring_color.a * COLOR.a * rain_alpha * v_fade;
}
