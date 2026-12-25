shader_type canvas_item;
render_mode unshaded;
// Miniatura: a ilha como uma maquete fotografada de perto. Nitida na altura de quem joga e desfocada para cima e para baixo, com
// cores vivas, luz que vaza do que e claro e os cantos mais escuros.
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float grain = 1.0;
uniform float focus = 0.55;      // altura nitida, de cima para baixo
uniform float blur = 9.5;        // raio maior do desfoque, em pixels de uma tela de 1080

float luma(vec3 c) {
	return dot(c, vec3(0.30, 0.59, 0.11));
}

void fragment() {
	float off = SCREEN_UV.y - focus;
	float far = smoothstep(0.17, 0.60, off < 0.0 ? -off : off * 1.15);
	float r = blur * far / SCREEN_PIXEL_SIZE.y / 1080.0;
	vec3 c = textureLod(screen, SCREEN_UV, 0.0).rgb;
	if (r > 0.4) {
		vec3 sum = c;
		float n = 1.0;
		for (int i = 1; i < 28; i++) {
			float a = float(i) * 2.39996;
			vec2 o = vec2(cos(a), sin(a)) * sqrt(float(i) / 28.0) * r;
			vec3 s = textureLod(screen, SCREEN_UV + o * SCREEN_PIXEL_SIZE, clamp(log2(r * 0.35), 0.0, 2.0)).rgb;
			float w = 1.0 + 2.5 * pow(luma(s), 3.0);      // o claro vira bolinha de luz
			sum += s * w;
			n += w;
		}
		c = sum / n;
	}
	vec3 halo = textureLod(screen, SCREEN_UV, 3.0).rgb * 0.40 + textureLod(screen, SCREEN_UV, 4.5).rgb * 0.35 + textureLod(screen, SCREEN_UV, 6.0).rgb * 0.25;
	halo *= smoothstep(0.42, 0.95, luma(halo));
	c = 1.0 - (1.0 - clamp(c, 0.0, 1.0)) * (1.0 - clamp(halo * vec3(1.0, 0.88, 0.66), 0.0, 1.0) * 0.30);
	float l = luma(c);
	c = mix(vec3(l), c, 1.13);
	c = mix(c, c * c * (3.0 - 2.0 * c), 0.32);
	c *= mix(vec3(0.94, 0.98, 1.10), vec3(1.03, 1.01, 0.96), smoothstep(0.08, 0.65, l));    // sombra fria, luz quente
	vec2 q = SCREEN_UV * 2.0 - 1.0;
	c *= 1.0 - 0.34 * smoothstep(0.55, 1.65, length(q * vec2(0.95, 1.0)));
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
