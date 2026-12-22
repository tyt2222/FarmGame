shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// A agua que salta onde o raio cai, como bala de canhao: uma coroa que se abre, um jato no meio e gotas grandes que voam.
// UV = (volta, altura) na coroa e no jato. UV2.x = parte (0 coroa, 1 jato, 2 gota); UV2.y = qual gota. A onda e a espuma no mar sao
// do water.gdshader.
uniform float age = 0.0;        // segundos desde o raio
uniform float seed = 0.0;
uniform vec2 slope = vec2(0.0);  // como a vaga esta inclinada ali: a coroa nasce rente a ela
global uniform vec3 daylight;
varying vec2 around;            // volta em metros e altura de 0 a 1
varying float part;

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
	if (part < 1.5) {
		float a = UV.x * TAU;
		vec2 dir = vec2(cos(a), sin(a));
		float lump = noise(dir * 4.2 + seed) * 0.7 + noise(dir * 9.0 + seed) * 0.3;           // cada lado sobe um tanto: bordas irregulares
		float v = UV.y, r, high;
		if (part < 0.5) {
			high = max(0.0, (5.6 * age - 3.9 * age * age) * (0.65 + 0.7 * lump));
			r = 0.7 + 2.6 * (1.0 - exp(-2.2 * age)) + v * v * (0.5 + 1.5 * age);
		} else {
			high = max(0.0, (13.5 * age - 8.8 * age * age) * (0.9 + 0.2 * lump));
			r = mix(1.05, 0.30, v) * (1.0 + 0.5 * age) * (0.8 + 0.4 * noise(vec2(v * 4.0 - age * 3.0, a)));
		}
		// a barra fica bem dentro d'agua; quando a agua volta a cair, a peca some em vez de sobrar um disco
		VERTEX = vec3(dir.x * r, v * (high + 1.0) - 1.0 + dot(dir * r, slope), dir.y * r) * step(0.04, high);
		around = vec2(UV.x, v);
	} else {
		float k = UV2.y + seed;
		float a = hash(vec2(k, 1.0)) * TAU, h = hash(vec2(k, 2.0));
		vec3 v0 = vec3(cos(a) * (1.4 + 3.4 * hash(vec2(k, 3.0))), 5.0 + 6.5 * h, sin(a) * (1.4 + 3.4 * hash(vec2(k, 3.0))));
		vec3 at = v0 * age - vec3(0.0, 4.9 * age * age, 0.0);
		float turn = age * 5.0 + k;
		VERTEX.xy = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * VERTEX.xy;
		VERTEX = VERTEX * mix(0.10, 0.27, hash(vec2(k, 4.0))) * step(-0.4, at.y - dot(at.xz, slope)) + at;
		around = vec2(0.0, 1.0);
	}
}

void fragment() {
	vec3 c = vec3(0.90, 0.95, 0.95);
	if (part < 1.5) {
		// pixels do mesmo tamanho dos da agua; a lamina abre buracos de cima para baixo e se desfaz
		vec2 p = floor(vec2(around.x * 72.0, around.y * mix(28.0, 48.0, part)));
		float n = noise(vec2(p.x * 0.42, p.y * 0.30 + age * 9.0) + seed) * 0.65 + noise(vec2(p.x * 0.9, p.y * 0.7 + age * 14.0)) * 0.35;
		float open = smoothstep(0.15, 1.35, age) * 0.75 + around.y * around.y * 0.42 - 0.12;
		if (n < open) {
			discard;
		}
		c = mix(vec3(0.36, 0.60, 0.68), c, step(open + 0.10, n) * 0.55 + step(0.52, n) * 0.45);
	}
	ALBEDO = c * (0.30 + 0.70 * daylight);
}
