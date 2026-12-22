shader_type spatial;
render_mode unshaded, blend_add, cull_back, shadows_disabled, depth_draw_never, fog_disabled;

// Raio (lightning.gd): o miolo quase branco e, em volta, um tubo mais grosso e fraco. UV.x = 1 no clarao de fora.
uniform float power = 1.0;

void fragment() {
	ALBEDO = mix(vec3(0.92, 0.95, 1.0), vec3(0.42, 0.50, 1.0), UV.x);
	float rim = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.5);
	ALPHA = power * mix(1.0, 0.30 * rim, UV.x);
}
