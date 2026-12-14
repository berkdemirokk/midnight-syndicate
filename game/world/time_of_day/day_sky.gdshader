// Day and sunset sky: gradient from a hazy horizon to a deep zenith, a sun disk with a soft halo, a sunset
// band around the sun, and soft cumulus built from a few octaves of noise on a plane above the city.
// Static (no TIME): the radiance map used for ambient and reflections is drawn once. The night sky stays
// in world/materials/night_sky.gdshader, untouched.
shader_type sky;

uniform vec3 zenith_colour : source_color = vec3(0.09, 0.26, 0.58);
uniform vec3 horizon_colour : source_color = vec3(0.62, 0.78, 0.95);
uniform vec3 ground_colour : source_color = vec3(0.50, 0.58, 0.68);
// unit vector toward the sun (world space), set from the preset
uniform vec3 sun_dir = vec3(0.0, 0.7, 0.7);
uniform vec3 sun_colour : source_color = vec3(1.0, 0.95, 0.85);
uniform float sun_disk_cos = 0.99985;     // cos of the disk angular radius
uniform float sun_disk_energy = 8.0;
uniform float halo_power = 28.0;          // higher = tighter glow around the disk
uniform float halo_energy = 0.55;
// sunset band: warm light spread along the horizon on the sun's side
uniform vec3 band_colour : source_color = vec3(1.0, 0.45, 0.2);
uniform float band_energy = 0.0;
uniform float band_height = 0.22;
uniform float band_spread = 2.0;          // exponent on the sun-side falloff
uniform float cloud_cover : hint_range(0.0, 1.0) = 0.45;
uniform vec3 cloud_lit : source_color = vec3(1.0, 0.99, 0.97);
uniform vec3 cloud_shade : source_color = vec3(0.62, 0.70, 0.82);
uniform float cloud_scale = 1.3;
uniform float cloud_edge = 0.28;          // width of the cover threshold: lower = firmer cloud outlines
uniform float cloud_flatten = 0.18;       // added to the elevation in the cloud plane projection: higher = less stretch toward the horizon
// horizon haze: a bright thin layer of dust and moisture at the horizon, warmer toward the sun (amount 0 = off)
uniform vec3 haze_colour : source_color = vec3(0.9, 0.85, 0.8);
uniform float haze_amount : hint_range(0.0, 1.0) = 0.0;
uniform float haze_height = 0.12;
// cumulus bank standing on the horizon (0 = off and free): towers with lit tops and shaded bases behind the far shore
uniform float bank_amount : hint_range(0.0, 1.0) = 0.0;
uniform float bank_height = 0.2;
// Golden hour, all off by default (every other sky keeps its look). sunside: the horizon turns to this colour on the sun's
// compass side only (band_colour warms the whole ring and added up to a flat pink sky). glow: a second, tight lobe around the
// disk. cloud_sun_add: the sun colour added to clouds near the sun (0.5 clipped them to yellow-white facing a low sun).
uniform vec3 sunside_colour : source_color = vec3(1.0, 0.74, 0.44);
uniform vec3 sunside_low : source_color = vec3(1.0, 0.74, 0.44);  // the same sector at the horizon line: orange there, the paler sunside_colour above it (one colour mixed into the blue passed through pink)
uniform vec3 sunside_top : source_color = vec3(1.0, 0.74, 0.44);  // the same sector where it fades out, upward and to the sides: a pale yellow takes the mix into the blue through cream (orange into blue is pink)
uniform float sunside_amount : hint_range(0.0, 1.0) = 0.0;
uniform float sunside_width = 3.0;        // exponent on the compass falloff: higher = a narrower warm sector
uniform float sunside_height = 0.2;       // elevation (sine) where the warm sector has faded to about a third
uniform float glow_power = 400.0;
uniform float glow_energy = 0.0;
uniform float cloud_sun_add = 0.5;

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
		p = p * 2.03 + vec2(17.0, 9.0);
		a *= 0.5;
	}
	return s;
}

void sky() {
	vec3 sd = normalize(sun_dir);
	float up = EYEDIR.y;
	float cs = max(dot(EYEDIR, sd), 0.0);
	vec3 c;
	// 1 toward the sun's compass direction, 0 opposite it
	float compass = sunside_amount > 0.0 ? pow(clamp(dot(normalize(EYEDIR.xz + vec2(1e-5)), normalize(sd.xz + vec2(1e-5))) * 0.5 + 0.5, 0.0, 1.0), sunside_width) : 0.0;
	if (up < 0.0) {
		c = mix(horizon_colour * 0.9, ground_colour, smoothstep(0.0, 0.1, -up));
		c += band_colour * band_energy * 0.25 * pow(cs, band_spread);
		c = mix(c, sunside_low * 0.9, sunside_amount * compass * (1.0 - smoothstep(0.0, 0.1, -up)));
	} else {
		float t = pow(clamp(up, 0.0, 1.0), 0.45);
		c = mix(horizon_colour, zenith_colour, t);
		// full strength up to about half of sunside_height (the sun stands inside it), then a short fade: the long exponential
		// tail left a third of the orange in the blue 30 degrees up, which is the pink wash
		float e = up / sunside_height;
		vec3 warm = mix(sunside_low, sunside_colour, smoothstep(0.0, 0.35, e));
		warm = mix(sunside_top, warm, smoothstep(0.3, 0.8, compass) * (1.0 - smoothstep(0.5, 1.1, e)));
		c = mix(c, warm, sunside_amount * compass * exp(-e * e * e));
		// sunset band along the horizon, strongest toward the sun
		float side = pow(cs, band_spread);
		c += band_colour * band_energy * exp(-up / band_height) * (0.25 + 0.75 * side);
		c = mix(c, haze_colour * (1.0 + 0.6 * side), haze_amount * exp(-up / haze_height));
		c += sun_colour * (halo_energy * pow(cs, halo_power) + glow_energy * pow(cs, glow_power));
		// clouds on a plane above the city; thin out toward the horizon
		vec2 uv = EYEDIR.xz / (up + cloud_flatten) * cloud_scale;
		float d = fbm(uv);
		float cov = smoothstep(1.0 - cloud_cover, 1.0 - cloud_cover + cloud_edge, d);
		float fade = smoothstep(0.02, 0.2, up);
		// self shadow: density a step toward the sun darkens the cloud belly
		float d2 = fbm(uv + sd.xz * 0.25);
		float lit = clamp(0.55 + (d - d2) * 3.0, 0.0, 1.0);
		vec3 cc = mix(cloud_shade, cloud_lit, lit);
		cc += band_colour * band_energy * 0.5 * pow(cs, band_spread) * exp(-up * 2.5);
		cc += sun_colour * cloud_sun_add * pow(cs, 6.0);
		c = mix(c, cc, cov * fade * 0.92);
		if (bank_amount > 0.0) {
			float az = atan(EYEDIR.x, EYEDIR.z);
			float h = up / bank_height;
			float n = fbm(vec2(az * 3.2, up * 9.0) + 31.0) + 0.45 * noise2(vec2(az * 1.3, 4.7));  // billows + tower heights
			float bank = smoothstep(0.56, 0.63, n - h * 0.5) * bank_amount;
			bank *= 1.0 - smoothstep(2.8, 3.1, abs(az));  // the noise is not periodic: a gap in the bank hides the seam
			float bl = clamp(0.25 + h * 0.6 + (n - 0.75) * 1.6 + 0.3 * side, 0.0, 1.0);  // tops and puffs bright, bases in shade
			vec3 bc = mix(cloud_shade, cloud_lit, bl);
			bc = mix(bc, haze_colour, haze_amount * exp(-up / haze_height));  // the base sinks into the haze
			c = mix(c, bc, bank);
		}
		// sun disk (HDR so the glow pass blooms it), hidden behind thick cloud
		float disk = smoothstep(sun_disk_cos - 0.00018, sun_disk_cos + 0.00006, cs);
		c += sun_colour * sun_disk_energy * disk * (1.0 - cov * fade * 0.9);
	}
	COLOR = c;
}
