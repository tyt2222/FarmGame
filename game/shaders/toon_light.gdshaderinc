// Luz suave "wrap": sombras macias e coloridas, sem especular.
float cloud_hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float cloud_noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(cloud_hash(i), cloud_hash(i + vec2(1, 0)), f.x), mix(cloud_hash(i + vec2(0, 1)), cloud_hash(i + vec2(1, 1)), f.x), f.y);
}

// 0 = sol, 1 = debaixo de nuvem; anda devagar com o vento
float cloud_at(vec2 at, float time) {
	vec2 p = (floor(at * 7.0) / 7.0 - vec2(1.1, 0.6) * time) / 15.0;
	return smoothstep(0.52, 0.68, cloud_noise(p) * 0.7 + cloud_noise(p * 2.7 + 9.0) * 0.3);
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float w = clamp((ndl + 0.55) / 1.55, 0.0, 1.0);
	w = mix(w, smoothstep(0.10, 0.80, w), 0.35);
	float sun = LIGHT_IS_DIRECTIONAL && sky_at.x > -1.0e5 ? 1.0 - 0.5 * cloud_at(sky_at, TIME) : 1.0;
	DIFFUSE_LIGHT += w * sun * ATTENUATION * LIGHT_COLOR / PI;
	if (ROUGHNESS < 0.95) {      // chao molhado (terrain): a luz se espelha, esticada
		float shine = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), 45.0);
		shine = LIGHT_IS_DIRECTIONAL ? 0.0 : floor(shine * 6.0 + 0.5) / 6.0;
		DIFFUSE_LIGHT += (1.0 - ROUGHNESS) * shine * ATTENUATION * LIGHT_COLOR * 0.45 / max(ALBEDO, vec3(0.12));
	}
}
