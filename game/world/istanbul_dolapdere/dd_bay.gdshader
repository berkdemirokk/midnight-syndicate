shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Dolapdere open workshop bay (DolapdereDressing._bays): a parallax room behind the opening of a bld_dd_f* bay, one
// quad per bay, all bays of a cell in one mesh. Back and side walls come from the project's own workshop wall picture
// (garage_side_wall_day: tyre racks, oil drums, tool board, benches; generated for this project, ASSET_MANIFEST
// photo_garage_side_wall_day), the ceiling carries fluorescent tubes, the floor is stained concrete. Lit cold-white at
// night, a dim cave by day. Unshaded: the room is its own light, and it costs one draw a cell on Low.
//
// Per vertex (same contract as interior_mapping.gdshader):
//   UV  = position on the opening in 0..1 (x from the viewer's left, y from the floor)
//   UV2 = opening size in metres (x wide, y high)
//   COLOR.g = per-bay seed 0..1 (DolapdereDressing._quad): where along the picture the bay starts, and which bays mirror it

uniform sampler2D wall_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float room_depth_m = 4.6;
uniform float night = 1.0;
uniform float day_light = 0.55;
uniform float night_light = 1.6;
uniform vec3 tube_tint : source_color = vec3(0.86, 0.95, 0.9);
// garage_side_wall_day.jpg is 2048 x 1024 with the 1536 px picture on the left (the rest repeats its last column).
const float PIC_U = 0.75;
const float PX_PER_M = 248.0;  // the shelves (545 px) are about 2.2 m tall
const float FLOOR_PX = 49.0;  // floor line above the picture's bottom edge

varying vec3 world_pos;
varying vec3 world_n;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float hash_b(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

// Wall picture at (metres along the wall from a per-bay start, metres up).
vec3 wall_at(float x_m, float y_m, float start_m) {
	float u = fract((start_m + x_m) * PX_PER_M / 1536.0) * PIC_U;
	float v = 1.0 - (FLOOR_PX + y_m * PX_PER_M) / 1024.0;
	return texture(wall_tex, vec2(u, clamp(v, 0.002, 0.998))).rgb;
}

void fragment() {
	vec3 n = normalize(world_n);
	vec3 t = normalize(cross(vec3(0.0, 1.0, 0.0), n));
	vec3 ray = normalize(world_pos - CAMERA_POSITION_WORLD);
	vec3 r = vec3(dot(ray, t), ray.y, max(dot(ray, -n), 1e-3));
	vec2 size = UV2;
	vec2 p = UV * size;
	float tx = r.x > 0.0 ? (size.x - p.x) / r.x : (r.x < 0.0 ? -p.x / r.x : 1e6);
	float ty = r.y > 0.0 ? (size.y - p.y) / r.y : (r.y < 0.0 ? -p.y / r.y : 1e6);  // ceiling at the lintel: the tubes show from the road
	float tz = room_depth_m / r.z;
	float th = min(min(tx, ty), tz);
	vec3 hit = vec3(p + r.xy * th, r.z * th);
	float d01 = clamp(hit.z / room_depth_m, 0.0, 1.0);
	// one bay start per opening, from the mesh (a world-position hash gave neighbours the same crop); every other bay mirrored
	float seed = COLOR.g;
	float start = seed * 6.2;
	bool flip = fract(seed * 7.0) > 0.5;
	if (flip) {
		hit.x = size.x - hit.x;
	}
	vec3 col;
	float lamp = 0.0;  // the tube itself (emits past the room light)
	if (th == tz) {
		col = wall_at(hit.x, hit.y, start);
	} else if (th == tx) {
		// side wall: the same picture run along the depth, a little darker (the tubes hang in the middle)
		col = wall_at(hit.z, hit.y, start + 2.7) * 0.72;
	} else if (r.y > 0.0) {
		// corrugated dark ceiling with two tube rows along the depth
		float ribs = 0.8 + 0.2 * step(0.5, fract(hit.x * 6.0));
		col = vec3(0.07, 0.07, 0.075) * ribs;
		float xr = hit.x / size.x;
		float tube = max(smoothstep(0.05, 0.0, abs(xr - 0.3)), smoothstep(0.05, 0.0, abs(xr - 0.7)));
		tube *= step(0.08, d01) * step(d01, 0.92) * step(0.15, fract(d01 * 2.0));
		lamp = tube;
	} else {
		// stained concrete floor: oil patches in two sizes, darker near the middle; a dim sheen under the tubes mid-room,
		// fading to dark at the sill (a near-white slab with a hard edge at the opening, review 2026-12-11)
		float stain = 0.7 + 0.3 * hash_b(floor(vec3(hit.x * 1.3, seed * 9.0, hit.z * 1.3)));
		stain *= 0.75 + 0.25 * hash_b(floor(vec3(hit.x * 0.45, seed * 5.0, hit.z * 0.45)));
		float oil = smoothstep(0.9, 0.2, abs(hit.x / size.x - 0.5) * 2.0) * 0.35;
		col = vec3(0.24, 0.235, 0.22) * stain * (1.0 - oil) * mix(1.0, 0.4, night);
		float xr = hit.x / size.x;
		col += vec3(0.05) * night * max(smoothstep(0.12, 0.0, abs(xr - 0.3)), smoothstep(0.12, 0.0, abs(xr - 0.7))) * smoothstep(0.1, 0.5, d01);
		col *= smoothstep(0.0, 0.12, d01) * 0.7 + 0.3;
	}
	// night: the fluorescent tubes wash the warm photo walls cold-white, brightest on the top of the back wall under them
	if (th == tz || th == tx) {
		float l = dot(col, vec3(0.2126, 0.7152, 0.0722));
		col = mix(col, vec3(l) * vec3(0.9, 1.0, 1.06), 0.65 * night);
		col += tube_tint * night * 0.35 * smoothstep(0.8, 1.0, hit.y / size.y);
	}
	// light: brightest under the tubes near the front at night; by day the room darkens toward the back
	float gain = mix(day_light * mix(1.0, 0.45, d01), night_light * mix(1.05, 0.75, d01), night);
	vec3 light = mix(vec3(1.0), tube_tint, night);
	col = col * gain * light + tube_tint * lamp * mix(0.6, 4.0, night);
	ALBEDO = col;
}
