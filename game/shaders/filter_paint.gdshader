shader_type canvas_item;
render_mode unshaded;
// Aquarela: cada ponto pega a cor do lado mais liso em volta dele (Kuwahara), o que junta os pixels em pinceladas sem borrar as
// quinas. Por cima, tinta acumulada nas bordas, manchas de agua e o grao do papel.
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D noise_tex : filter_linear, repeat_enable;
uniform float grain = 1.0;
uniform float brush = 1.25;      // tamanho da pincelada

float luma(vec3 c) {
	return dot(c, vec3(0.30, 0.59, 0.11));
}

float cloud(vec2 p) {
	return textureLod(noise_tex, p / 256.0, 0.0).r;
}

void fragment() {
	float unit = brush / SCREEN_PIXEL_SIZE.y / 1080.0;     // a mesma pincelada em qualquer tela
	vec2 px = SCREEN_PIXEL_SIZE * unit;
	vec2 paper = FRAGCOORD.xy / unit;
	// a beirada da mancha treme um pouco
	vec2 uv = SCREEN_UV + (vec2(cloud(paper * 0.16), cloud(paper * 0.16 + 71.0)) - 0.5) * px * 1.3;
	vec3 best = vec3(0.0);
	float weight = 0.0;
	for (int k = 0; k < 4; k++) {
		vec2 way = vec2((k & 1) == 0 ? -1.0 : 1.0, k < 2 ? -1.0 : 1.0);
		vec3 sum = vec3(0.0), sq = vec3(0.0);
		for (int j = 0; j < 5; j++) {
			for (int i = 0; i < 5; i++) {
				vec3 s = textureLod(screen, uv + vec2(float(i), float(j)) * way * px, 0.0).rgb;
				sum += s;
				sq += s * s;
			}
		}
		sum /= 25.0;
		vec3 v = abs(sq / 25.0 - sum * sum);
		float w = 1.0 / (1.0 + pow(1800.0 * (v.r + v.g + v.b), 3.0));
		w = max(w, 1e-6);
		best += sum * w;
		weight += w;
	}
	vec3 c = best / weight;
	float l = luma(c);
	// a tinta junta onde a cor muda e clareia no meio da mancha
	float around = luma(textureLod(screen, SCREEN_UV, 3.0).rgb);
	c *= 1.0 - clamp((around - l) * 1.1, -0.10, 0.22);
	float wash = cloud(paper * 0.035) * 0.65 + cloud(paper * 0.09 + 31.0) * 0.35;
	c = mix(vec3(l), c, 1.20);
	c *= 0.93 + 0.16 * wash;
	float ink = smoothstep(0.02, 0.14, l);      // no preto o papel nao aparece
	c = mix(c, vec3(0.99, 0.95, 0.87), (0.055 + 0.07 * smoothstep(0.55, 0.85, wash)) * ink);
	float tooth = cloud(paper * 0.55) - cloud(paper * 0.55 + vec2(0.9, 0.9));
	c *= 1.0 + tooth * 0.075;
	vec2 q = SCREEN_UV * 2.0 - 1.0;
	c = mix(c, vec3(0.98, 0.94, 0.86), 0.26 * ink * smoothstep(0.75, 1.55, length(q * vec2(1.0, 0.95))));
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
