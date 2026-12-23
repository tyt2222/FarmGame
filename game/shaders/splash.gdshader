shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// Respingo da pesca (splash.gd): uma coroa de agua baixinha que se abre e se rasga, e gotas que voam dela.
// UV = (volta, altura) na coroa. UV2.x = 0 coroa, 1 gota; UV2.y = qual gota.
instance uniform float age = 0.0;        // segundos
instance uniform float seed = 0.0;
instance uniform float power = 1.0;      // 0.3 um tapinha, 2 um peixe enorme saindo da agua
global uniform vec3 daylight;
varying float part;
varying vec2 around;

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
	part = UV2.x;
	float t = age / sqrt(power);             // o grande sobe mais e demora mais
	if (part < 0.5) {
		vec2 dir = vec2(cos(UV.x * TAU), sin(UV.x * TAU));
		float lump = noise(dir * 3.4 + seed) * 0.55 + noise(dir * 9.0 - seed) * 0.45;
		float high = power * max(0.0, 1.45 * t - 3.0 * t * t) * (0.30 + 1.3 * lump);
		float r = power * (0.07 + 0.30 * (1.0 - exp(-4.5 * t)) + UV.y * UV.y * (0.04 + 0.28 * t));
		VERTEX = vec3(dir.x * r, UV.y * (high + 0.08) - 0.08, dir.y * r) * step(0.004, high);
		around = UV;
	} else {
		float k = UV2.y + seed;
		float a = hash(vec2(k, 1.0)) * TAU;
		float out_ = (0.25 + 0.75 * hash(vec2(k, 3.0))) * sqrt(power);
		vec3 v = vec3(cos(a) * out_, (1.5 + 1.7 * hash(vec2(k, 2.0))) * sqrt(power), sin(a) * out_);
		vec3 at = v * age - vec3(0.0, 4.9 * age * age, 0.0);
		vec3 go = normalize(v - vec3(0.0, 9.8 * age, 0.0));
		vec3 side = normalize(cross(go, vec3(0.31, 0.2, 0.93)));
		float size = mix(0.012, 0.034, pow(hash(vec2(k, 4.0)), 2.0)) * sqrt(power) * step(-0.05, at.y);
		VERTEX = (side * VERTEX.x + go * VERTEX.y * 1.7 + cross(side, go) * VERTEX.z) * size + at;      // esticada no rumo do voo
		around = vec2(0.0, 0.5);
	}
}

void fragment() {
	vec3 c = vec3(0.86, 0.94, 0.93);
	if (part < 0.5) {
		float t = age / sqrt(power);
		float torn = noise(vec2(around.x * 44.0 + seed, around.y * 3.0 - t * 6.0)) * 0.65 + noise(vec2(around.x * 90.0 - seed, around.y * 7.0 - t * 9.0)) * 0.35;
		if (torn < 0.08 + 1.9 * t + 0.34 * around.y) { // vira renda, de cima para baixo, e some antes de cair
			discard;
		}
		c = mix(vec3(0.34, 0.62, 0.68), c, smoothstep(0.15, 0.80, around.y + 0.9 * (torn - 0.5)));
	}
	ALBEDO = c * daylight;
}
