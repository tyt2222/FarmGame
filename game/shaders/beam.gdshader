shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

// Facho do farol: um cone de luz que some com a distancia e nas beiradas. UV.y = 0 na lente, 1 na ponta.
global uniform float lamps;

void fragment() {
	float edge = pow(abs(dot(normalize(NORMAL), VIEW)), 1.6);
	float far = pow(1.0 - UV.y, 1.3);
	ALBEDO = vec3(1.0, 0.86, 0.58);
	ALPHA = edge * far * smoothstep(0.0, 0.03, UV.y) * 0.16 * lamps;
}
