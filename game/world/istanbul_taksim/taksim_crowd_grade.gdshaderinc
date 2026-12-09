// Evening-street clothing grade shared by the Taksim crowd impostor cards and the 3D figures: the baked sprite or
// vertex colours are the shading, the hue is replaced per person from a muted autumn palette (mostly dark coats).
// src = baked linear colour, h = height on the body (0 feet, 1 top of head), whole = 1 for a one-piece dress,
// r = four per-person random numbers 0..1.
const vec3 COAT[12] = vec3[12](
	vec3(0.008, 0.008, 0.009), vec3(0.022, 0.022, 0.024), vec3(0.008, 0.013, 0.034), vec3(0.036, 0.020, 0.011),
	vec3(0.070, 0.042, 0.024), vec3(0.026, 0.030, 0.014), vec3(0.044, 0.010, 0.014), vec3(0.055, 0.055, 0.060),
	vec3(0.014, 0.016, 0.020), vec3(0.012, 0.022, 0.026), vec3(0.030, 0.040, 0.055), vec3(0.090, 0.075, 0.060));
const vec3 PANTS[7] = vec3[7](
	vec3(0.008, 0.008, 0.009), vec3(0.020, 0.020, 0.022), vec3(0.012, 0.026, 0.060), vec3(0.007, 0.014, 0.038),
	vec3(0.050, 0.038, 0.022), vec3(0.007, 0.010, 0.026), vec3(0.012, 0.012, 0.013));
const vec3 SKIN[6] = vec3[6](
	vec3(0.50, 0.30, 0.22), vec3(0.42, 0.24, 0.16), vec3(0.34, 0.19, 0.12), vec3(0.50, 0.32, 0.24),
	vec3(0.26, 0.13, 0.08), vec3(0.14, 0.07, 0.045));
const vec3 HAIR[7] = vec3[7](
	vec3(0.006, 0.005, 0.005), vec3(0.012, 0.009, 0.008), vec3(0.022, 0.012, 0.007), vec3(0.045, 0.027, 0.013),
	vec3(0.008, 0.007, 0.007), vec3(0.11, 0.105, 0.10), vec3(0.10, 0.065, 0.028));

const float CLOTH_KEEP_SAT = 0.55;  // share of the card's saturation kept (the atlas is baked in flat saturated colours)
const vec3 CLOTH_WARM = vec3(0.50, 0.44, 0.38);
const vec3 CLOTH_COOL = vec3(0.36, 0.40, 0.46);
const vec3 CLOTH_DARK = vec3(0.16, 0.16, 0.17);
const float CLOTH_LOWER = 0.7;  // trousers a step darker than the top
const float CLOTH_MAX = 0.32;  // linear albedo cap: no white-hot garment under the noon sun

float crowd_hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

vec4 crowd_random(float id, float salt) {
	return vec4(crowd_hash(id * 1.37 + salt), crowd_hash(id * 2.11 + salt + 3.1), crowd_hash(id * 3.73 + salt + 7.7), crowd_hash(id * 5.19 + salt + 1.9));
}

vec3 crowd_grade(vec3 src, float h, float whole, vec4 r) {
	float lum = dot(src, vec3(0.299, 0.587, 0.114));
	float mx = max(src.r, max(src.g, src.b));
	float mn = min(src.r, min(src.g, src.b));
	float sat = (mx - mn) / max(mx, 0.0001);
	float hue_t = (src.g - src.b) / max(src.r - src.b, 0.0001);
	bool skin = src.r >= src.g && src.g >= src.b && sat > 0.16 && sat < 0.72 && hue_t > 0.18 && hue_t < 0.9 && mx > 0.1;
	float shade = clamp(0.6 + lum * 1.5, 0.65, 1.45);
	if (skin) {
		int si = int(min(pow(r.x, 1.6) * 6.0, 5.0));
		return SKIN[si] * clamp(lum / 0.42, 0.72, 1.25);
	}
	if (h > 0.885) {
		int hi = int(r.y * 7.0 * 0.9999);
		return HAIR[hi] * clamp(0.6 + lum * 2.0, 0.7, 1.6);
	}
	if (h < 0.07) {
		return vec3(0.02 + r.z * 0.05) * shade;
	}
	// Clothes (gap audit row 11): three tints per person model taken from the card's own baked colour (r.w picks warm,
	// cool or dark), muted towards grey, instead of one near-black palette coat for everyone (a row of those read as a
	// dark fence by day). Black baked garments stay dark (the tint scales the card's own value); COAT and PANTS are
	// no longer used for clothes.
	int look = int(r.w * 3.0 * 0.9999);
	vec3 muted = mix(vec3(lum), src, CLOTH_KEEP_SAT);
	vec3 tinted = muted * (look == 0 ? CLOTH_WARM : (look == 1 ? CLOTH_COOL : CLOTH_DARK));
	bool lower = h < 0.5 && whole < 0.5;
	return min(tinted * (lower ? CLOTH_LOWER : 1.0), vec3(CLOTH_MAX));
}
