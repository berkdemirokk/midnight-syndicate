shader_type spatial;
render_mode cull_disabled;
// Yildirim street props built in code (yildirim_dressing.gd): bunting, laundry, the bufe kiosk, the cesme fountain,
// the bakery fronts. COLOR = albedo, UV.x = self-lit share (fridge glass, bakery window), YdMesh encoding.
uniform float glow = 1.0;

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.85;
	SPECULAR = 0.3;
	EMISSION = COLOR.rgb * glow * UV.x;
}
