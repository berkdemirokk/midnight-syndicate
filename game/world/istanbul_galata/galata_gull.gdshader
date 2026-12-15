shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled;

// Each instance stays anchored above its own block. Local +Z follows the tangent of the turn.
varying vec3 plumage;

void vertex() {
	float seed = INSTANCE_CUSTOM.g;
	float phase = TAU * (TIME / 12.0 + INSTANCE_CUSTOM.r + 0.14 * seed);
	float radius = 13.0 + 8.0 * INSTANCE_CUSTOM.b;
	float beat = TAU * (TIME * 2.5 + seed);
	float flapping = smoothstep(-0.25, 0.55, sin(phase * 3.0 + 5.0 * seed));
	float span = abs(VERTEX.x);
	plumage = mix(vec3(0.33, 0.37, 0.41), vec3(0.024), smoothstep(0.43, 0.84, span));
	if (span > 0.16) {
		// Rotate about the shoulder. The outer feathers lag the leading edge on each stroke.
		float stroke = flapping * 0.64 * sin(beat - 1.3 * span);
		float wing = span - 0.08;
		VERTEX.x = sign(VERTEX.x) * (0.08 + wing * cos(stroke));
		VERTEX.y += wing * sin(stroke);
	}
	float bank = atan(radius * 0.028);
	vec2 xy = mat2(vec2(cos(bank), sin(bank)), vec2(-sin(bank), cos(bank))) * VERTEX.xy;
	VERTEX.y = xy.y + 0.85 * sin(phase * 2.0 + seed) - 0.04 * flapping * sin(beat);
	vec2 radial = vec2(cos(phase), sin(phase));
	VERTEX.xz = radial * (radius + xy.x) + vec2(-radial.y, radial.x) * VERTEX.z;
}

void fragment() {
	ALBEDO = plumage;
}
