shader_type canvas_item;
// Full-screen finishing pass under the HUD: radial blur while nitro burns only (PostFx.blur_for; the centre, where the
// car is, stays sharp), a film-like grade (contrast, saturation, cool shadows) and a vignette. One screen copy and
// up to five taps (blur_taps); the taps are skipped whenever blur is 0 (no nitro). Off on the Low preset.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform float blur : hint_range(0.0, 1.0) = 0.0;
uniform vec2 blur_centre = vec2(0.5, 0.44);
uniform float saturation : hint_range(0.0, 2.0) = 1.1;
uniform float contrast : hint_range(0.5, 1.6) = 1.06;
uniform vec3 shadow_tint : source_color = vec3(0.92, 0.96, 1.08);
uniform vec3 highlight_tint : source_color = vec3(1.04, 1.0, 0.95);
uniform float vignette : hint_range(0.0, 1.0) = 0.32;
// A track may replace the hour's split tone and scale its saturation (BogazWaterfront._grade_track): track_tone 0 and
// track_saturation 1 keep the hour's own grade. Plain vectors, display space.
uniform float track_tone : hint_range(0.0, 1.0) = 0.0;
uniform vec3 track_shadow = vec3(1.0);
uniform vec3 track_highlight = vec3(1.0);
uniform float track_saturation = 1.0;
uniform float streak : hint_range(0.0, 1.0) = 0.0;  // nitro: bright edge pixels smear into light streaks (no extra taps)
uniform int blur_taps : hint_range(0, 5) = 5;  // extra samples per pixel; 0 turns the blur off

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 d = uv - blur_centre;
	float r = length(d * vec2(1.0, 0.8));
	vec3 c = texture(screen_tex, uv).rgb;
	if (blur_taps > 0 && blur > 0.001) {
		// Weak above the horizon: the skyline, the bridge lights and the far shore must stay readable at speed.
		float edge = smoothstep(0.28, 0.85, r);
		float amt = blur * 0.03 * edge * mix(0.3, 1.0, smoothstep(-0.2, 0.15, d.y));
		if (amt > 0.0004) {
			vec3 acc = c;
			vec3 peak = c;
			float n = 1.0;
			for (int i = 1; i < 6; i++) {
				if (i > blur_taps) {
					break;
				}
				vec3 s = texture(screen_tex, uv - d * amt * float(i)).rgb;
				acc += s;
				peak = max(peak, s * (1.0 - 0.12 * float(i)));
				n += 1.0;
			}
			c = mix(acc / n, max(acc / n, peak), streak * edge);
		}
	}
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, saturation * track_saturation);
	// The plain contrast line cut everything under 12 of 255 to zero at night; the dark half keeps 90 % of its light (2026-12-14).
	c = max((c - 0.5) * contrast + 0.5, c * 0.9);
	c *= mix(mix(shadow_tint, track_shadow, track_tone), mix(highlight_tint, track_highlight, track_tone), smoothstep(0.05, 0.7, l));
	c *= 1.0 - vignette * smoothstep(0.42, 1.0, r * 1.25);
	COLOR = vec4(max(c, vec3(0.0)), 1.0);
}
