shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Estrelinha de quatro pontas virada para a camera, que pisca (sea/sparkle.gd). A cor e o fim vem da particula.
varying flat float seed;

void vertex() {
	seed = fract(float(INSTANCE_ID) * 0.618);
	float size = length(MODEL_MATRIX[0].xyz) * (0.65 + 0.35 * sin(TIME * 13.0 + seed * 40.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = abs(UV * 2.0 - 1.0);
	if (sqrt(p.x) + sqrt(p.y) > 1.0) {
		discard;
	}
	float core = 1.0 - smoothstep(0.0, 0.35, p.x + p.y);
	ALBEDO = mix(COLOR.rgb, vec3(1.0, 0.98, 0.88), core);
}
