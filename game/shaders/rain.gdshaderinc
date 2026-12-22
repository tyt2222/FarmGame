// Chuva (weather.gd). rain = quanto cai agora; wet = quanto as coisas estao molhadas, que demora a secar. Os dois de 0 a 1.
global uniform float rain;
global uniform float wet;

float drop_hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// Escurece e esfria o que esta molhado. up: quanto a face olha para o ceu. As salas ficam 45 m acima da ilha: nelas nao chove.
vec3 soak(vec3 c, float up, float high) {
	float k = wet * (high > 40.0 ? 0.0 : 1.0) * mix(0.55, 1.0, clamp(up, 0.0, 1.0));
	vec3 deep_ = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 1.04);       // molhada, a cor fica mais viva
	return mix(c, max(deep_, vec3(0.0)) * vec3(0.62, 0.68, 0.76), k);
}

// Aros que se abrem onde cada pingo bate: duas grades de celulas, cada uma com um pingo por vez em lugar sorteado.
float drop_rings(vec2 p, float time) {
	float sum = 0.0;
	for (int k = 0; k < 3; k++) {
		float scale = k == 0 ? 2.9 : k == 1 ? 2.1 : 1.35;
		vec2 q = p * scale + vec2(float(k) * 17.3, float(k) * 9.1);
		vec2 id = floor(q);
		float own = drop_hash(id + float(k) * 31.0);
		float cycle = time * (0.75 + 0.6 * own) + own * 7.0;
		vec2 seed = id + mod(floor(cycle), 97.0) * vec2(3.0, 7.0) + float(k) * 13.0;
		if (drop_hash(seed + 5.0) > 0.12 + 0.30 * rain) {
			continue;
		}
		float t = fract(cycle);
		vec2 at = 0.34 + 0.32 * vec2(drop_hash(seed), drop_hash(seed + 41.0));
		float r = length(fract(q) - at);
		float thin = 0.020 * scale;
		float ring = 1.0 - smoothstep(thin * 0.5, thin, abs(r - 0.33 * sqrt(t)));
		float second = 1.0 - smoothstep(thin * 0.5, thin, abs(r - 0.17 * sqrt(max(t - 0.15, 0.0))));     // um menor atras dele
		float hit = step(r, 0.026 * scale) * step(t, 0.07);       // o pingo batendo
		sum = max(sum, max(max(ring, second * (k == 2 ? 0.6 : 0.0)) * (1.0 - t) * (1.0 - t), hit * 1.3));
	}
	return sum * smoothstep(0.0, 0.15, rain);
}
