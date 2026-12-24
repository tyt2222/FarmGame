shader_type spatial;
render_mode cull_disabled, specular_disabled;
varying vec2 sky_at; // lugar no chao, para a sombra das nuvens (toon_light)

// Banheira: agua morna com a luz dancando no fundo de cobre, aneis de gotas e espuma. UV.x = 1 nas bolhas de espuma.
uniform vec2 middle;
const vec2 HALF = vec2(0.379, 0.768);   // meia largura e meio comprimento da agua (m)
varying vec2 pool;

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

float web(vec2 p) {   // rede de luz: onde duas ondulacoes se cruzam
	float a = abs(noise(p + vec2(TIME * 0.22, TIME * 0.13)) - 0.5);
	float b = abs(noise(p * 1.3 + vec2(7.0 - TIME * 0.17, TIME * 0.21)) - 0.5);
	return smoothstep(0.07, 0.0, min(a, b));
}

void vertex() {
	pool = VERTEX.xz - middle;
	if (UV.x > 0.5) {
		VERTEX.y += 0.005 * sin(TIME * 1.3 + pool.y * 5.0 + pool.x * 3.0);      // a espuma boia
	}
}

void fragment() {
	sky_at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz;
	vec3 up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec3 foam = vec3(0.90, 0.95, 0.96);
	vec3 c;
	float glow = 0.06;
	if (UV.x > 0.5) {
		c = mix(vec3(0.40, 0.55, 0.64), foam * 0.78, smoothstep(-0.1, 0.75, up.y + 0.25 * up.x));
	} else {
		vec2 p = (floor(pool * 110.0) + 0.5) / 110.0;      // no pixel das texturas
		float edge = length(p / HALF);
		vec2 sway = 0.02 * vec2(noise(p * 7.0 + TIME * 0.35), noise(p * 7.0 + 20.0 - TIME * 0.3));
		vec3 look = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
		vec2 below = p + sway - look.xz / max(look.y, 0.35) * 0.16;      // o fundo, mais longe do que a agua
		float wall = smoothstep(0.62, 1.05, length(below / HALF));
		c = mix(vec3(0.035, 0.22, 0.29), vec3(0.09, 0.36, 0.41), smoothstep(0.2, 0.8, noise(below * 5.0 + TIME * 0.08)));
		c = mix(c, vec3(0.20, 0.20, 0.17), wall * 0.45);       // o cobre aparece atraves da agua
		c += vec3(0.07, 0.15, 0.14) * web(below * 6.0) * (1.0 - wall * 0.6);
		// gotas: um anel que abre de tempos em tempos
		for (int i = 0; i < 2; i++) {
			float clock = TIME * 0.24 + float(i) * 0.5;
			float n = floor(clock), t = fract(clock);
			vec2 drop = (vec2(hash(vec2(n, float(i))), hash(vec2(n, float(i) + 5.0))) - 0.5) * vec2(0.36, 0.7) + vec2(0.0, -0.12);
			float ring = abs(length(p - drop) - t * 0.32);
			c += vec3(0.14, 0.20, 0.19) * smoothstep(0.012, 0.004, ring) * (1.0 - t) * (1.0 - t);
		}
		// reflexo da janela passando em faixas
		float shine = noise(vec2(p.x * 5.0 + p.y * 2.0, p.y * 16.0 - p.x * 6.0) + vec2(TIME * 0.18, TIME * 0.25));
		c = mix(c, vec3(0.50, 0.72, 0.75), smoothstep(0.80, 0.90, shine) * 0.4);
		// renda de espuma em volta das bolhas e na beirada
		float lace = noise(p * 26.0 + sway * 12.0) * 0.6 + noise(p * 52.0) * 0.4;
		float bed = 1.0 - smoothstep(0.20, 0.36, length((p - vec2(0.0, 0.40)) * vec2(1.1, 1.0)));
		float white = step(1.0 - 0.62 * bed, lace) + step(1.09 - 0.10 * lace, edge + 0.02 * noise(p * 12.0 + TIME * 0.2) + 0.05);
		c = mix(c, foam * 0.72, clamp(white, 0.0, 1.0) * 0.85);
		glow = 0.10;
	}
	ALBEDO = c;
	EMISSION = c * glow;
	ROUGHNESS = 1.0;
}

#include "res://shaders/toon_light.gdshaderinc"
