shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never;
// Second pass over the car paint: a street panorama mirrored in the clear coat (strongest at grazing angles). The
// Mobile renderer has no screen-space reflections, so this is what makes the paint show the lit street.
uniform sampler2D pano : source_color, filter_linear_mipmap, repeat_enable;
uniform float strength = 0.5;
uniform float highlight = 0.0;  // extra gain on the bright parts of the picture: lamps are far brighter than an 8-bit photo holds
uniform float blur = 2.5;  // mip level: a soft mirror hides the facets of a low-poly body (0 = sharp, for glass)
// The street slides over the paint as the car drives: the panorama turns with the car's world position, so lamps and
// shop lights stream along the body instead of sitting still on it (one turn of the panorama per slide_period_m).
uniform float slide_period_m = 120.0;
// Fixed yaw of the panorama in turns (0..1): a still car in the garage would otherwise always show the same part of the
// photo on the same panel.
uniform float turn = 0.0;
// Level subtracted from the picture before it is added (0 = whole picture). The garage lifts it so the lit white
// cyclorama of the studio photo stops washing the flanks grey and only the softboxes draw crisp highlight lines.
uniform float floor_level = 0.0;
// Light the mirror picks up from the floor, added below the horizon of the reflection (0 = none: race and menu). The
// garage cuts the studio photo at floor_level and stands the car on a near-black plate, so every downward reflection
// was zero: the concave lower doors mirrored a black band and its edge drew the panel ripple (2026-12-03). The blend
// is wide (ground_soft, in reflection-vector y) so that edge is a gradient, not a line.
uniform float ground_level = 0.0;
uniform float ground_soft = 0.35;
// Race night: street-light strip bands in the reflection (0 = off: garage, menu, day). Two soft horizontal bands of warm lamp
// light at fixed reflection elevations, all the way round: on a rounded shoulder or haunch they are one continuous highlight
// line (the panorama alone gives lamp dots and blotches). road_damp scales the part of the picture that mirrors the wet road
// below the horizon: its orange lamp smears land on the bumper as blotches (1 = whole picture).
uniform float strip = 0.0;
uniform vec3 strip_colour : source_color = vec3(1.0, 0.82, 0.58);
uniform float strip_low = 0.16;  // reflection-vector y of the lower band (horizon lamps)
uniform float strip_high = 0.55;  // and of the upper band (an overhead light bar)
uniform float road_damp = 1.0;

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-v, n), 0.0)).xyz;
	vec2 uv = vec2(atan(r.x, r.z) / 6.2831853 + 0.5, acos(clamp(r.y, -1.0, 1.0)) / 3.1415927);
	uv.x += (NODE_POSITION_WORLD.x + NODE_POSITION_WORLD.z) / slide_period_m + turn;
	float fresnel = 0.12 + 0.88 * pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 3.0);
	vec3 c = min(textureLod(pano, uv, blur).rgb, vec3(6.0));  // an HDR studio photo holds softboxes at 50 and more
	c = max(c - vec3(floor_level), vec3(0.0));
	c *= mix(road_damp, 1.0, smoothstep(-0.12, 0.12, r.y));
	c *= 1.0 + highlight * smoothstep(0.55, 0.95, max(c.r, max(c.g, c.b)));
	c += vec3(ground_level) * (1.0 - smoothstep(-ground_soft, ground_soft * 0.5, r.y));
	float bands = exp(-pow((r.y - strip_low) / 0.035, 2.0)) + 0.8 * exp(-pow((r.y - strip_high) / 0.05, 2.0));
	c += strip_colour * strip * bands;
	ALBEDO = c * strength * fresnel;
}
