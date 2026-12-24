shader_type spatial;
render_mode cull_disabled, specular_disabled;
// O pergaminho nas maos: a folha pronta (chart_sheet) com um pouco de volume.

uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;

void fragment() {
	vec4 c = texture(sheet, UV);
	if (c.a < 0.5) discard;
	ALBEDO = FRONT_FACING ? c.rgb : vec3(0.55, 0.42, 0.28);
	ROUGHNESS = 1.0;
}

void light() {
	float w = clamp((dot(NORMAL, LIGHT) + 0.5) / 1.5, 0.0, 1.0);
	DIFFUSE_LIGHT += w * ATTENUATION * LIGHT_COLOR / PI;
}
