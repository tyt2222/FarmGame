shader_type spatial;
render_mode specular_disabled;
// As maos que seguram o mapa: pele lisa, com um contorno macio mais escuro.

uniform vec3 tint : source_color = vec3(1.0);

void fragment() {
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = tint * mix(vec3(1.0), vec3(0.50, 0.34, 0.38), smoothstep(0.35, 1.0, rim) * 0.85);
	ROUGHNESS = 1.0;
}

void light() {
	float w = clamp((dot(NORMAL, LIGHT) + 0.4) / 1.4, 0.0, 1.0);
	DIFFUSE_LIGHT += w * ATTENUATION * LIGHT_COLOR / PI;
}
