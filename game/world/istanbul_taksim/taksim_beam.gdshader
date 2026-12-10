shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Taksim searchlight shafts behind the gateway arch (taksim_dressing._add_beams), High night only. UV.x across the
// shaft, UV.y up it: brightest at the soft core and the foot, gone by the top; additive, so it only lightens the sky.
uniform vec3 colour = vec3(1.0, 0.86, 0.62);
uniform float intensity = 0.22;

void fragment() {
	float across = 1.0 - abs(UV.x * 2.0 - 1.0);
	float core = pow(across, 2.2);
	float up = (1.0 - UV.y) * (1.0 - UV.y);
	ALBEDO = colour * core * up * intensity;  // unshaded: albedo is the output, added to what is behind
}
