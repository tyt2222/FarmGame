shader_type spatial;
render_mode cull_back, specular_disabled;
varying vec2 sky_at; // lugar no chao, para a sombra das nuvens (toon_light)

// Ensopado no caldeirao: caldo que gira devagar, pedacos boiando e, de vez em quando, uma bolha que incha e estoura.
varying vec3 world;
varying vec2 pot;            // no caldeirao, a partir do meio dele (m)
uniform vec2 middle;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	pot = VERTEX.xz - middle;
}

void fragment() {
	sky_at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz;
	float r = length(pot);
	float turn = TIME * 0.10;
	vec2 p = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * pot;
	float swirl = noise(p * 15.0 + vec2(noise(p * 9.0 + TIME * 0.12) * 2.5));
	vec3 c = mix(vec3(0.52, 0.20, 0.05), vec3(0.78, 0.38, 0.09), smoothstep(0.25, 0.75, swirl));
	c = mix(c, vec3(0.90, 0.56, 0.20), smoothstep(0.70, 0.80, swirl));       // olhos de gordura
	// pedacos: cenoura, batata e folha
	vec2 g = p * 15.0;
	vec2 id = floor(g);
	float kind = hash(id + 3.0);
	vec2 off = g - id - 0.5 - (vec2(hash(id), hash(id + 7.0)) - 0.5) * 0.45;
	float bit = step(length(off * vec2(1.0, 1.35)), 0.27) * step(0.52, kind) * step(length((id + 0.5) / 15.0), 0.165);
	c = mix(c, kind > 0.84 ? vec3(0.30, 0.46, 0.12) : kind > 0.68 ? vec3(0.95, 0.42, 0.06) : vec3(0.93, 0.78, 0.44), bit);
	c *= mix(1.0, 0.62, smoothstep(0.15, 0.205, r));
	// bolhas: cada celula tem a sua vez
	vec3 glow = vec3(0.0);
	for (int i = 0; i < 6; i++) {
		float k = float(i);
		float clock = TIME * (0.42 + 0.10 * hash(vec2(k, 1.0))) + hash(vec2(k, 5.0)) * 7.0;
		float life = fract(clock);
		vec2 pick = vec2(hash(vec2(k, floor(clock))), hash(vec2(floor(clock), k + 11.0)));
		if (pick.x > 0.72) continue;      // desta vez nao veio
		vec2 at = vec2(cos(pick.y * 6.283), sin(pick.y * 6.283)) * 0.15 * sqrt(pick.x / 0.72);
		float big = 0.018 + 0.020 * hash(vec2(k, floor(clock) + 3.0));
		float d = length(pot - at);
		if (life < 0.72) {                // incha
			float now = big * smoothstep(0.0, 0.62, life);
			float in_ = smoothstep(now, now - 0.004, d);
			c = mix(c, mix(vec3(0.94, 0.62, 0.26), vec3(0.62, 0.27, 0.07), smoothstep(0.3, 1.0, d / max(now, 0.001))), in_ * 0.9);
			glow += vec3(1.0, 0.9, 0.7) * smoothstep(now * 0.30, now * 0.18, length(pot - at + now * vec2(0.32, 0.32))) * in_ * 0.75;
		} else {                          // estoura: um anel que abre
			float open = (life - 0.72) / 0.28;
			c = mix(c, vec3(0.96, 0.68, 0.34), smoothstep(0.005, 0.0, abs(d - big * (1.0 + 1.3 * open))) * (1.0 - open));
		}
	}
	ALBEDO = c;
	EMISSION = c * 0.16 + glow * 0.5;
	ROUGHNESS = 1.0;
}

#include "res://shaders/toon_light.gdshaderinc"
