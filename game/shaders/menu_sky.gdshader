shader_type sky;
render_mode use_half_res_pass; // tudo e macio: metade da resolucao basta

// Ceu do menu: degrade suave e nuvens macias de ruido em camadas, que se deformam devagar com o vento.
uniform vec3 zenith : source_color = vec3(0.23, 0.49, 0.66);
uniform vec3 middle : source_color = vec3(0.50, 0.72, 0.79);
uniform vec3 horizon : source_color = vec3(0.90, 0.88, 0.79);
uniform vec3 cloud_lit : source_color = vec3(1.00, 0.97, 0.90);
uniform float cover = 0.0;      // ceu fechado de chuva
uniform vec3 cloud_dim : source_color = vec3(0.66, 0.74, 0.80);

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float fbm(vec2 p, int octaves) {
	float sum = 0.0, size = 0.5, total = 0.0;
	for (int i = 0; i < octaves; i++) {
		sum += noise(p) * size;
		total += size;
		size *= 0.5;
		p = mat2(vec2(1.62, 1.18), vec2(-1.18, 1.62)) * p + 7.3; // gira a cada oitava: nada de grade
	}
	return sum / total;
}

void sky() {
	if (!AT_HALF_RES_PASS && !AT_CUBEMAP_PASS) {
		COLOR = HALF_RES_COLOR.rgb;
	} else {
	float h = max(EYEDIR.y, 0.0);
	vec3 c = mix(horizon, middle, smoothstep(0.0, 0.22, h));
	c = mix(c, zenith, smoothstep(0.15, 0.75, h));
	if (EYEDIR.y > 0.02) {
		// as nuvens ficam num teto la em cima: encolhem sozinhas em direcao ao horizonte
		vec2 p = EYEDIR.xz / (EYEDIR.y + 0.16) * 1.15 + vec2(TIME * 0.012, TIME * 0.005);
		vec2 warp = vec2(fbm(p * 0.8 + TIME * 0.006, 3), fbm(p * 0.8 + 19.0 - TIME * 0.005, 3)) - 0.5;
		vec2 q = p + warp * 1.5;
		float thick = fbm(q, 5);
		float body = smoothstep(0.50 - 0.42 * cover, 0.74 - 0.30 * cover, thick);
		// luz: compara com a espessura um passo na direcao do sol
		float lit = clamp(0.62 + (thick - fbm(q + vec2(0.16, 0.12), 4)) * 3.2, 0.0, 1.0);
		float wisps = smoothstep(0.45, 0.95, fbm(p * vec2(0.5, 1.9) + warp * 2.0 + 41.0, 4)) * 0.35;
		c = mix(c, cloud_lit, wisps * smoothstep(0.10, 0.40, h));
		c = mix(c, mix(cloud_dim, cloud_lit, lit), body * mix(0.85, 1.0, cover) * smoothstep(0.08, 0.30, h)); // limpo atras do logo
	}
	COLOR = c;
	}
}
