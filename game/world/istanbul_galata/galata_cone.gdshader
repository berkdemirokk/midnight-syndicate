shader_type spatial;
// Galata tower cone (galata_tower.gd swaps it onto the M_Dome surface): dark lead with standing-seam ribs by day; at
// night a warm rim where the gallery floods graze the foot of the cone, fading to cool moonlit lead at the apex
// (concept 02_Galata). Model-space heights, so the 3x skyline copy grades the same. `night` comes from Landmarks.set_night.

uniform float night : hint_range(0.0, 1.0) = 0.0;
uniform vec4 base_color : source_color = vec4(0.17, 0.19, 0.23, 1.0);
uniform float roughness : hint_range(0.0, 1.0) = 0.45;
uniform float metallic : hint_range(0.0, 1.0) = 0.35;
uniform float ribs = 24.0;  // standing seams round the cone
uniform float base_y = 56.0;  // cone foot (galata_tower.gd DOME_BASE_Y)
uniform float cone_h = 19.0;  // galata_tower.gd CONE_H_M
uniform vec3 rim_colour : source_color = vec3(1.0, 0.62, 0.5);  // salmon spill of the arcade and gallery floods
uniform float rim_gain : hint_range(0.0, 6.0) = 1.4;
uniform float rim_h = 3.5;  // metres over which the rim fades up the cone
uniform vec3 moon_colour : source_color = vec3(0.5, 0.56, 0.72);
uniform float moon_gain : hint_range(0.0, 2.0) = 0.22;

varying vec3 m_pos;

void vertex() {
	m_pos = VERTEX;
}

void fragment() {
	float a = abs(fract(atan(m_pos.z, m_pos.x) / TAU * ribs) - 0.5) * 2.0;  // 1 on a seam
	float seam = smoothstep(0.86, 0.97, a);
	float up = clamp((m_pos.y - base_y) / cone_h, 0.0, 1.0);
	ALBEDO = base_color.rgb * (1.0 + 0.6 * seam);
	ROUGHNESS = roughness - 0.15 * seam;
	METALLIC = metallic;
	float rim = exp(-max(m_pos.y - base_y, 0.0) / rim_h);
	vec3 moon = moon_colour * moon_gain * (0.55 + 0.9 * seam) * mix(1.0, 0.45, up);
	EMISSION = (rim_colour * rim_gain * rim * (0.75 + 0.5 * seam) + moon) * night;
}
