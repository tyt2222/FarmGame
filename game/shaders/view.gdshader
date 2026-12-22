shader_type spatial;
render_mode unshaded;

// Atras das janelas de dentro: a mesma nevoa escura da porta, um pouco mais clara embaixo. A altura vem da primeira fileira da textura
// (0 embaixo, 1 em cima).
void fragment() {
	float y = clamp((UV.y * 8.0 - 0.03) / 0.94, 0.0, 1.0);
	ALBEDO = mix(vec3(0.07, 0.075, 0.08), vec3(0.012, 0.016, 0.02), smoothstep(0.0, 0.8, y));
}
