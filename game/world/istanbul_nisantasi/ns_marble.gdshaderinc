// Nisantasi marble pattern, shared by ns_marble.gdshader (the pavement) and ns_marble_pool.gdshader (the warm lit pools
// on it): the same slabs, bands and veins at the same world position, so a pool lights the pattern that lies under it.
// The including shader declares the uniforms base_colour, stone_m, joints, granite_colour, band_every, tone_spread,
// vein_depth. uv: world xz turned into the street frame (a = across, b = along); top: a horizontal face.

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), f.x), mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0)), f.x), f.y);
}

vec3 ns_marble_rot(vec2 xz, float yaw) {
	float c = cos(yaw);
	float s = sin(yaw);
	return vec3(xz.x * c - xz.y * s, xz.x * s + xz.y * c, 0.0);
}

void ns_marble(vec2 uv, bool top, out vec3 col, out float joint, out float granite, out float vein) {
	// slabs twice as long along the street as across, every other row shifted half a slab
	vec2 size = vec2(stone_m, stone_m * 2.0);
	vec2 sc = uv / size;
	sc.y += 0.5 * mod(floor(sc.x), 2.0);
	vec2 cell = floor(sc);
	vec2 f = fract(sc);
	float h = hash12(cell);
	vec2 jm = min(f, 1.0 - f) * size;
	float j = min(jm.x, jm.y);
	joint = (1.0 - smoothstep(0.006, 0.022, j)) * joints;

	// granite: a band every band_every rows across the street (one slab wide), and a scatter of dark inlays
	granite = 0.0;
	if (top && band_every > 0) {
		granite = step(mod(cell.x, float(band_every)), 0.5);
	}
	// veins: a warped noise ridge, sparse and soft, its direction per slab
	vec2 vu = uv * 1.6 + vec2(h * 13.0, h * 7.0);
	float w = vnoise(vu * 0.7) * 3.0;
	vein = 1.0 - smoothstep(0.0, 0.06, abs(fract(vu.x * 0.55 + vu.y * 0.3 * (h - 0.5) + w) - 0.5) - 0.44);
	vein *= 0.6 + 0.4 * vnoise(vu * 3.0);

	float tone = 1.0 - 0.5 * tone_spread + tone_spread * hash12(cell + 7.0);  // slab to slab: the race camera must read the slab grid
	float cloud = 0.93 + 0.12 * vnoise(uv * 0.9 + h * 5.0);
	vec3 marble = base_colour.rgb * tone * cloud;
	marble = mix(marble, marble * vec3(0.62, 0.62, 0.64), vein * vein_depth);
	vec3 gran = granite_colour.rgb * (0.85 + 0.3 * vnoise(uv * 30.0)) * (0.9 + 0.2 * hash12(cell + 3.0));
	col = mix(marble, gran, granite);
	// dirt from the street and the shoes: slow macro grime, a touch more at the joints
	col *= 0.92 + 0.1 * vnoise(uv / 7.0);
	col = mix(col, col * 0.35, joint);

}
