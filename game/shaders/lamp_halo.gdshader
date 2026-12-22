shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

// Clarao em volta do lampiao; fica atras dele, para nao lavar a cor da chama.
uniform float flicker = 1.0;

void vertex() {
	float size = length(MODEL_MATRIX[1].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
	MODELVIEW_MATRIX[3].xyz *= 1.0 + 0.15 * size / length(MODELVIEW_MATRIX[3].xyz);
}

void fragment() {
	float d = length(UV * 2.0 - 1.0);
	ALBEDO = vec3(1.0, 0.60, 0.25);
	ALPHA = pow(max(0.0, 1.0 - d), 2.2) * 0.42 * flicker;
}
