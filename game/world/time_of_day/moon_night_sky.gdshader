// Moonlit night sky (TimeOfDay night_env tracks, first Bogaz): blue-black zenith, a broken cloud deck with silver
// edges on the moon side, a moon disc with a soft halo in a gap of the cloud, a thin warm city glow on the horizon.
// Static (no TIME): the radiance map is drawn once. About the cost of day_sky.gdshader (14 noise taps).
shader_type sky;

uniform vec3 zenith_colour : source_color = vec3(0.03, 0.045, 0.105);
uniform vec3 horizon_colour : source_color = vec3(0.07, 0.10, 0.20);
uniform vec3 below_colour : source_color = vec3(0.02, 0.03, 0.05);
uniform vec3 glow_colour : source_color = vec3(0.28, 0.20, 0.13);  // sodium light pollution
uniform float glow_height = 0.05;
// unit vector toward the moon (world space), set from the preset
uniform vec3 moon_dir = vec3(0.3, 0.33, 0.9);
uniform vec3 moon_colour : source_color = vec3(0.88, 0.93, 1.0);
uniform float moon_size = 0.017;  // angular radius in radians (about 4x the real moon: it has to read on a phone)
uniform float moon_energy = 1.15;  // highlands just under the glow threshold (1.2): at 1.5 the bloom clipped the disc to a flat white dot
uniform float halo_energy = 1.0;
uniform float cloud_cover : hint_range(0.0, 1.0) = 0.55;
uniform float cloud_scale = 2.4;
uniform float cloud_edge = 0.07;  // width of the cover threshold: 0.13 with the 1.1 warp drew long smoke wisps, not broken cloud
uniform float cloud_warp = 0.45;  // domain warp that tears the round noise blobs
uniform float moon_gap = 0.16;  // cover threshold lift around the moon: thin cloud opens, thick cloud stays (an irregular gap, no ring)
uniform vec3 cloud_dark : source_color = vec3(0.15, 0.175, 0.25);
uniform vec3 cloud_lit : source_color = vec3(0.44, 0.50, 0.63);
uniform float lining_energy = 0.6;  // silver edge of the cloud around the moon

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), f.x),
			mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float a = 0.5;
	float s = 0.0;
	for (int i = 0; i < 5; i++) {
		s += a * noise2(p);
		p = p * 2.07 + vec2(17.0, 9.0);
		a *= 0.5;
	}
	return s;
}

void sky() {
	float up = EYEDIR.y;
	vec3 md = normalize(moon_dir);
	float cm = dot(EYEDIR, md);
	float toward = max(cm, 0.0);
	if (up < 0.0) {
		COLOR = mix(horizon_colour + glow_colour * 0.5, below_colour, smoothstep(0.0, 0.08, -up));
	} else {
		vec3 c = mix(horizon_colour, zenith_colour, pow(up, 0.5));
		c += glow_colour * exp(-up / glow_height);
		// moonlight scattered in the air: tight glow, wide faint veil
		c += moon_colour * halo_energy * (pow(toward, 600.0) * 0.16 + pow(toward, 60.0) * 0.06 + pow(toward, 6.0) * 0.008);
		// broken cloud deck on a plane above the city
		vec2 uv = EYEDIR.xz / (up + 0.3) * cloud_scale;
		uv += (vec2(noise2(uv * 0.7 + 3.1), noise2(uv * 0.7 + 11.7)) - 0.5) * cloud_warp;
		float d = fbm(uv);
		float thr = mix(0.75, 0.3, cloud_cover) + moon_gap * smoothstep(0.962, 0.9995, cm);
		float cov = smoothstep(thr, thr + cloud_edge, d);
		cov *= smoothstep(0.02, 0.16, up);  // the deck thins out over the far shore: no stretched bands on the horizon
		// lit from the moon side: density a step toward the moon shades the far side; the thick middle lets no moonlight
		// through, the thin rim takes a silver lining
		float d2 = fbm(uv + md.xz * 0.22);
		float lit = clamp(0.3 + (d - d2) * 4.0, 0.0, 1.0);
		float near = pow(toward, 6.0);
		float core = smoothstep(thr, thr + 0.22, d);
		vec3 cc = mix(cloud_dark, cloud_lit, lit * (0.12 + 0.88 * near)) * mix(1.0, 0.55, core);
		cc += moon_colour * lining_energy * cov * (1.0 - core) * (0.03 + 0.5 * pow(toward, 14.0));
		cc = min(cc, vec3(0.7));  // beside the moon a cloud is silver, never a white blob
		cc += glow_colour * 0.7 * exp(-up / (glow_height * 3.0));  // bellies lit by the city near the horizon
		c = mix(c, cc, cov);
		// disc in its own plane: mp runs -1..1 across it. Dark maria and a darker limb, so it is not a flat white dot.
		vec3 mx = normalize(cross(vec3(0.0, 1.0, 0.0), md));
		vec2 mp = vec2(dot(EYEDIR, mx), dot(EYEDIR, cross(md, mx))) / moon_size;
		float rr = length(mp);
		float disc = (1.0 - smoothstep(0.88, 1.0, rr)) * step(0.0, cm) * (1.0 - cov * 0.8);
		float maria = smoothstep(0.34, 0.54, 0.65 * noise2(mp * 1.5 + 5.3) + 0.35 * noise2(mp * 3.7 + 1.9));
		c = mix(c, moon_colour * moon_energy * mix(0.42, 1.0, maria) * (0.78 + 0.22 * sqrt(max(1.0 - rr * rr, 0.0))), disc);
		COLOR = c;
	}
}
