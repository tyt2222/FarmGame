shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled, fog_disabled;

// Vidro da frente: so um brilho fraco nas bordas.
void fragment() {
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = vec3(1.0, 0.72, 0.42);
	ALPHA = 0.04 + 0.16 * rim * rim;
}
