shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, depth_test_disabled;

// Fumaca de chamine (origem embaixo, no cano). O ruido sobe, entorta a coluna e a abre com a altura; ela sai densa, vai com o
// vento e se desfaz.
#include "res://shaders/volume.gdshaderinc"
uniform float own_seed = -1.0;            // chamine que anda (barco): sorteio fixo, senao a fumaca muda a cada passo
uniform float front = 1.0;               // ate onde a fumaca ja subiu, ao acender (0 a 1)
uniform float tail = 0.0;                // e ate onde ela ja acabou, depois de apagar
uniform vec2 wind = vec2(0.8, -0.35);   // para onde vai, em x e z do mundo
global uniform vec3 daylight;
varying float seed;

float billow(vec3 p) {
	return noise3(p) * 0.66 + noise3(p * 2.2 + 17.0) * 0.34;
}

void vertex() {
	base = MODEL_MATRIX[3].xyz;
	big = vec2(length(MODEL_MATRIX[0].xyz) * 0.5, length(MODEL_MATRIX[1].xyz));
	seed = own_seed >= 0.0 ? own_seed : fract(base.x * 0.37 + base.z * 0.61) * 50.0;
	spot = cover_corner(UV, INV_VIEW_MATRIX);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(spot, 1.0);
}

// o meio da coluna nesta altura, em meias larguras
vec2 middle(float y) {
	float up = y * 3.4 - TIME * 0.42;
	vec2 sway = vec2(noise(vec2(up * 0.9, seed)), noise(vec2(up * 0.9, seed + 23.0))) - 0.5;
	return wind * 0.42 * y * y + sway * 0.62 * smoothstep(0.0, 0.7, y);
}

float width(float y) {
	return mix(0.075, 0.44, pow(max(y, 0.0), 0.75));
}

void fragment() {
	vec3 ray = normalize(spot - CAMERA_POSITION_WORLD);
	float wall = wall_at(SCREEN_UV, INV_PROJECTION_MATRIX);
	vec3 from = (CAMERA_POSITION_WORLD - base) / big.xyx;
	vec3 way = ray / big.xyx;
	float across = max(dot(way.xz, way.xz), 1.0e-5);
	// onde o raio passa mais perto do meio da coluna, que e torta: acerta em tres passos
	float near = dot(base + vec3(0.0, big.y * 0.5, 0.0) - CAMERA_POSITION_WORLD, ray);
	for (int i = 0; i < 3; i++) {
		float y = clamp(from.y + way.y * near, 0.0, 1.0);
		near = mix(near, dot(middle(y) - from.xz, way.xz) / across, across * big.x * big.x);
	}
	float reach = 1.5 * width(clamp(from.y + way.y * near, 0.15, 1.0)) / max(sqrt(across), 0.45 / big.x);
	float thick = 0.0, bright = 0.0, seen = 0.0;
	const int STEPS = 9;
	for (int i = 0; i < STEPS; i++) {
		float d = near + reach * ((float(i) + 0.5) / float(STEPS) * 2.0 - 1.0);
		vec3 q = from + way * d;
		float y = q.y;
		if (d > wall || y < 0.0 || y > 1.0) {
			continue;
		}
		vec2 off = q.xz - middle(y);
		float body = 1.0 - length(off) / width(y);
		if (body < -0.3) {
			continue;
		}
		vec3 p = vec3(off.x * 2.6 + seed, (y * 3.4 - TIME * 0.42) * 1.7, off.y * 2.6 + seed);
		float puff = billow(p);
		float a = smoothstep(0.0, 0.85, body + (puff - 0.5) * mix(0.5, 2.6, smoothstep(0.0, 0.5, y))) * smoothstep(-0.3, 0.2, body);
		a *= smoothstep(0.0, 0.05, y) * (1.0 - smoothstep(0.30, 0.97, y));
		a *= 1.0 - smoothstep(mix(-0.25, 1.0, front), mix(0.0, 1.25, front), y);
		a *= smoothstep(mix(-0.30, 1.0, tail), mix(-0.05, 1.2, tail), y);
		if (a <= 0.0) {
			continue;
		}
		float lit = clamp(0.5 + (puff - billow(p + vec3(0.25, 0.30, 0.18))) * 2.2 + y * 0.25, 0.0, 1.0);   // clara do lado do sol
		float add = a * exp(-thick * 2.0);
		bright += lit * add;
		seen += add;
		thick += a / float(STEPS) * 3.2;
	}
	if (seen <= 0.0) {
		discard;
	}
	ALBEDO = mix(vec3(0.44, 0.45, 0.50), vec3(0.86, 0.84, 0.81), bright / seen) * daylight;
	ALPHA = (1.0 - exp(-thick)) * 0.72;
}
