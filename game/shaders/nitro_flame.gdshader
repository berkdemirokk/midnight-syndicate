shader_type spatial;
// Nitro jet of one tail pipe, one draw (NitroFlame): a strip along the mesh's +Y that always turns its flat side to the
// camera (UV.x -1..1 across, UV.y 0 at the pipe to 1 at the tip) and a small round glow at the pipe mouth (UV2.x = 1).
// Nothing here has an edge: the profile texture (NitroFlame.flame_profile: R the white core, G the blue envelope) is zero
// on its whole border, so there are no facets and no outline whatever the distance. Flicker and shock diamonds run on
// TIME, so a burning flame writes no parameter per frame. Additive, unlit, no depth write.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;

uniform sampler2D profile : filter_linear, repeat_disable;
uniform float glow = 1.0;
uniform float ignite : hint_range(0.0, 1.0) = 0.0;  // 1 at ignition, 0 after the surge: the orange root
uniform float half_width_m = 0.17;
uniform float mouth_m = 0.15;  // half size of the round glow at the pipe
uniform float pull_m = 0.12;  // drawn this much toward the camera, so the pipe's own rim does not cut the root
uniform float diamonds = 4.5;  // shock diamonds along the whole jet
uniform vec3 core_colour = vec3(0.66, 0.86, 1.0);
uniform vec3 blue = vec3(0.05, 0.30, 1.0);
uniform vec3 heat = vec3(1.0, 0.36, 0.07);

varying flat float mouth;
varying flat float seed;

void vertex() {
	mouth = UV2.x;
	seed = UV2.y;
	vec3 p = (MODELVIEW_MATRIX * vec4(0.0, VERTEX.y, 0.0, 1.0)).xyz;
	vec3 to_cam = normalize(-p);
	if (mouth > 0.5) {
		p.xy += UV * mouth_m;
	} else {
		vec3 axis = normalize((MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
		p += normalize(cross(axis, to_cam) + vec3(1e-5, 0.0, 0.0)) * UV.x * half_width_m;
	}
	VERTEX = p + to_cam * pull_m;
}

void fragment() {
	float beat = 1.0 + 0.07 * sin(TIME * 131.0 + seed * 2.1) + 0.05 * sin(TIME * 71.0 + seed * 5.3);
	vec3 c;
	if (mouth > 0.5) {
		float r2 = dot(UV, UV);
		float soft = exp(-r2 * 5.0) * (1.0 - smoothstep(0.6, 1.0, r2));
		c = (blue * 0.35 * (1.0 - ignite) + mix(core_colour, heat * 1.6, ignite) * exp(-r2 * 16.0) + heat * (0.10 + 0.7 * ignite)) * soft;
	} else {
		float t = UV.y;
		float wave = 0.6 * sin(t * 19.0 - TIME * 83.0 + seed) + 0.4 * sin(t * 41.0 - TIME * 127.0 + seed * 3.7);
		vec2 f = texture(profile, vec2(0.5 + 0.5 * (UV.x + wave * 0.07 * t), clamp(t * (1.0 + 0.05 * wave), 0.0, 1.0))).rg;
		float d = 0.5 + 0.5 * cos((t * diamonds - 0.15) * TAU);
		float core = f.r * mix(0.8, 1.2, d);
		// the root burns orange at ignition: in place of the blue there, because orange on top of blue adds up to pink
		float root = (0.12 + 0.88 * ignite) * (1.0 - smoothstep(0.02, 0.3 + 0.3 * ignite, t));
		c = mix(core_colour, heat * 1.3 + 0.1, root * ignite) * core * 1.5 + mix(blue * 0.75, heat * 0.9, root) * f.g;
	}
	ALBEDO = c * glow * beat;
}
