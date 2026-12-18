shader_type spatial;
render_mode cull_back;
// Taksim infill fronts (taksim_dressing.gd _place_infills): the layout leaves 1-9 m slots between first-row blocks, and
// each slot showed the next block's blank ashlar side wall. A unit quad per slot, scaled here, closes it at the front
// line with a vertical slice of a generated neo-classical front elevation (taksim_row_01: two houses of five bays, about
// 15 m wide each), so the avenue reads as one continuous stone frontage. Cheap relief in the same draw: recessed shop, awning, string course, cornice. INSTANCE_CUSTOM = (width m, height m, slice centre u,
// stone tone 0..2). night: 1 night, ~0.1 sunset, 0 day.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D emission_tex : source_color, hint_default_black, filter_linear_mipmap_anisotropic;
uniform float u_per_m = 0.0333;  // picture width per metre of front
uniform float night = 1.0;
uniform float emission_energy = 1.0;
uniform float wash_strength = 1.6;  // the kit's warm uplight on the first floors after dark
uniform vec3 wash_colour = vec3(1.0, 0.62, 0.32);
uniform vec3 tone_a = vec3(1.04, 0.9, 0.7);  // taksim_dressing.gd STONE_TONES
uniform vec3 tone_b = vec3(1.0, 1.0, 1.0);
uniform vec3 tone_c = vec3(0.8, 0.83, 0.88);
uniform vec3 sky_col = vec3(0.52, 0.62, 0.76);  // day: the lit panes mirror a pale sky instead of reading as a night room

varying vec2 v_uv;
varying flat vec3 v_tone;
varying float v_up;
varying flat float v_jamb;  // 1 on a recess jamb: its picture column is one pixel wide, read blurred

void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	// relief mesh (taksim_dressing.gd _infill_mesh): UV2 anchors a corner to a fraction of the slot, VERTEX adds metres,
	// so the cornice, awning and recess keep their real depth and inset on every slot width; UV.y is the picture row
	VERTEX.xy += UV2 * c.xy;
	v_up = VERTEX.y;
	v_jamb = (UV.x > 0.5 && UV.x < 1.5) ? 1.0 : 0.0;
	v_uv = vec2(c.z + (VERTEX.x / c.x - 0.5) * c.x * u_per_m, UV.y);
	// faces across the front take u from depth (one picture column smeared flat) in a known part of the house: UV.x 1 a
	// recess jamb, the rusticated stone at the house's left edge (the slot-end column was dark door frame, a black slab);
	// UV.x 2 an awning cheek, the awning at the house's middle
	if (UV.x > 0.5) {
		float house = floor(c.z * 2.0) * 0.5;
		v_uv.x = house + (UV.x < 1.5 ? 0.002 + abs(VERTEX.z) * 0.025 : 0.25 + VERTEX.z * u_per_m);
	}
	v_tone = (c.w < 0.5 ? tone_a : (c.w < 1.5 ? tone_b : tone_c)) * COLOR.r;  // COLOR.r: baked occlusion of soffits and the recess
}

void fragment() {
	// a jamb reads ONE picture column stretched over its whole height: at full detail that is the shop window and its glow
	// as horizontal stripes across the ground floor (taksim:day and :night, 2026-12-15 review); a blurred read keeps only its tone
	vec3 base = (v_jamb > 0.5 ? textureLod(albedo_tex, v_uv, 6.0).rgb : texture(albedo_tex, v_uv).rgb) * v_tone;
	vec3 glow = v_jamb > 0.5 ? textureLod(emission_tex, v_uv, 6.0).rgb * 0.4 : texture(emission_tex, v_uv).rgb;
	// panes: whatever the night glow lights (shop glass, lit flats); the stone and the off windows stay out
	float pane = smoothstep(0.05, 0.22, dot(glow, vec3(0.2126, 0.7152, 0.0722)));
	float day_pane = pane * (1.0 - night);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	// glass is dark: the picture's lit room is emission at night (lamps on its albedo clipped the patisserie) and a dim
	// room under a sky sheen by day (the bright photo glass read as a pale flat card in the sun)
	float glass_dim = mix(1.0, 0.7, day_pane) * mix(1.0, 0.12, pane * night);  // night 0.25 lit the pane albedo to a beige haze
	ALBEDO = mix(base * glass_dim, sky_col, day_pane * (0.1 + 0.4 * fres));
	ROUGHNESS = mix(0.85, 0.18, day_pane);
	// the uplight washes the stone only: on the already lit shop glass it doubled it to a flat orange blowout
	float wash = (1.0 - smoothstep(1.0, 8.0, v_up)) * (1.0 - pane);
	vec3 e = pow(glow, vec3(1.35)) * emission_energy;  // contrast before the knee: the knee alone flattened the glass to fog
	e = e / (1.0 + 0.8 * e);  // soft knee: the brightest glass keeps its cake and lamp detail instead of clipping
	EMISSION = (e + base * wash_colour * wash * wash_strength) * night;
}
