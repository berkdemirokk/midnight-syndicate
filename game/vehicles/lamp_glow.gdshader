shader_type spatial;
// Night lamp glow of one car, one draw (LampGlow): lens halos at the head lamps (UV.x = 0), tail halos (UV.x = 1) and
// the head lamp beams in the air (UV.x = 2, UV.y = 0 at the lens to 1 at the far end). Halos face the camera: VERTEX is
// the lamp centre, UV2 the quad corner (-1..1), NORMAL the lamp's facing. Additive, unlit, no depth write.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float front_gain = 1.0;
uniform float rear_gain = 1.0;
uniform float beam_gain = 0.0;
uniform float front_size_m = 0.34;  // the quad's half size: nothing of a head lamp is drawn farther from its centre
// Head lamp, in parts of front_size_m: a small hot core that stays inside the lamp unit and a faint soft halo, so the lamp's
// own shape shows behind them. The tail lamp shape (core 1.6 with a 9 cm radius, halo 0.35 out to 0.42 m) drew every head
// lamp as a white blob half a metre across over the lamp and the bumper, at sunset as much as at night (2026-12-14).
uniform float front_core = 1.2;
uniform float front_core_tight = 100.0;  // 1/e radius 0.1 of the quad: 3.4 cm
uniform float front_halo = 0.07;
uniform float rear_size_m = 0.30;
uniform float halo_pull_m = 0.4;  // halos drawn this much toward the camera so the lamp's own glass does not cut them

varying float kind;
varying float along;
varying vec2 corner;
varying float facing;

void vertex() {
	kind = UV.x;
	along = UV.y;
	corner = UV2;
	facing = 1.0;
	if (kind < 1.5) {
		vec4 c = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
		vec3 to_cam = normalize(-c.xyz);
		vec3 lamp_dir = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		facing = smoothstep(0.2, 0.75, dot(lamp_dir, to_cam));  // a lamp seen from behind its glass does not glare
		c.xyz += to_cam * halo_pull_m;
		c.xy += UV2 * (kind < 0.5 ? front_size_m : rear_size_m);
		POSITION = PROJECTION_MATRIX * c;
	} else {
		vec3 n = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		vec3 v = normalize(-(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
		facing = pow(1.0 - abs(dot(n, v)), 1.5);  // soft cone edges: the beam is thickest seen through its middle
		facing = 1.0 - facing;
	}
}

void fragment() {
	vec3 c;
	if (kind < 1.5) {
		float r = length(corner);
		if (kind < 0.5) {
			float halo = exp(-r * r * 6.0) * (1.0 - smoothstep(0.6, 1.0, r));  // 1/e radius 14 cm, gone at the quad's edge
			c = COLOR.rgb * (exp(-r * r * front_core_tight) * front_core + halo * front_halo) * front_gain * facing;
		} else {
			float core = exp(-r * r * 22.0);  // hot lens
			float halo = exp(-r * r * 4.0) * (1.0 - smoothstep(0.75, 1.0, r));
			c = COLOR.rgb * (core * 1.6 + halo * 0.35) * rear_gain * facing;
		}
	} else {
		float fade = pow(1.0 - along, 2.2) * smoothstep(0.0, 0.06, along);
		c = COLOR.rgb * fade * facing * beam_gain;
	}
	ALBEDO = c;
}
