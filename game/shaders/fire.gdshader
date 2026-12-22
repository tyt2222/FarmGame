shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never, depth_test_disabled;

// Fogo de lenha, com volume. As linguas saem da mesma base, sobem, se soltam e somem; faiscas por cima.
#include "res://shaders/volume.gdshaderinc"
uniform float flicker = 1.0;
uniform vec2 size = vec2(1.15, 1.25);     // largura e altura (m)
varying float seed;

void vertex() {
	base = MODEL_MATRIX[3].xyz;
	big = vec2(size.x * 0.5, size.y);
	seed = fract(dot(base.xz, vec2(3.17, 5.71))) * 40.0;
	spot = cover_corner(UV, INV_VIEW_MATRIX);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(spot, 1.0);
}

// quanto do ponto e fogo em cada camada (fora, meio, miolo): 0 fora, 1 no centro
vec3 body(vec3 q, float t) {
	float y = q.y;
	vec2 bend = vec2(noise(vec2(4.0, y * 2.2 - t * 1.5)), noise(vec2(31.0, y * 2.2 - t * 1.5))) - 0.5;
	vec2 x = q.xz + bend * 0.55 * smoothstep(0.0, 0.7, y);
	float r = dot(x, x);
	if (r > 0.8) {
		return vec3(-1.0);
	}
	// cada lingua tem a sua altura, que muda devagar
	float tongues = 0.16 + 0.92 * smoothstep(0.22, 0.80, noise3(vec3(x.x * 4.6 + 7.0, t * 1.1, x.y * 4.6)));
	float lick = noise3(vec3(x.x * 4.2, y * 3.4 - t * 2.9, x.y * 4.2)) * 0.65 + noise3(vec3(x.x * 8.0, y * 6.5 - t * 4.4, x.y * 8.0)) * 0.35;
	lick = (lick - 0.60) * 0.95;      // menos que a media: o raio fica com o ponto mais forte do caminho
	vec3 top = tongues * pow(max(vec3(0.0), 1.0 - r * vec3(1.5, 2.8, 6.5)), vec3(0.7));
	vec3 v = y / vec3(0.92, 0.66, 0.42);
	return top - v + lick * smoothstep(vec3(0.05), vec3(0.75), v);
}

void fragment() {
	vec3 ray = normalize(spot - CAMERA_POSITION_WORLD);
	float wall = wall_at(SCREEN_UV, INV_PROJECTION_MATRIX);
	vec3 from = (CAMERA_POSITION_WORLD - base) / big.xyx;
	vec3 way = ray / big.xyx;
	float t = TIME + seed;
	// o trecho do raio dentro do cilindro, entre o chao e o topo
	float a2 = max(dot(way.xz, way.xz), 1.0e-5), b2 = dot(from.xz, way.xz), c2 = dot(from.xz, from.xz) - 1.0;
	float inside = b2 * b2 - a2 * c2;
	if (inside <= 0.0) {
		discard;
	}
	float d0 = (-b2 - sqrt(inside)) / a2, d1 = (-b2 + sqrt(inside)) / a2;
	float slope = abs(way.y) < 1.0e-4 ? 1.0e-4 : way.y;
	float h0 = -from.y / slope, h1 = (1.0 - from.y) / slope;
	d0 = max(max(d0, min(h0, h1)), 0.0);
	d1 = min(min(d1, max(h0, h1)), wall);
	vec3 most = vec3(-1.0);
	const int STEPS = 14;
	for (int i = 0; i < STEPS && d1 > d0; i++) {
		vec3 q = from + way * mix(d0, d1, (float(i) + 0.5) / float(STEPS));
		vec3 b = body(q, t);
		// a base se desfaz na brasa em vez de cortar reto
		b -= 0.25 * (1.0 - smoothstep(0.0, 0.07, q.y));
		most = max(most, b);
	}
	vec3 c = mix(vec3(0.78, 0.15, 0.03), vec3(0.96, 0.33, 0.05), smoothstep(0.02, 0.22, most.x));
	c = mix(c, vec3(1.0, 0.56, 0.10), smoothstep(0.0, 0.06, most.y));
	c = mix(c, vec3(1.0, 0.76, 0.22), smoothstep(0.16, 0.24, most.y));
	c = mix(c, vec3(1.0, 0.93, 0.60), smoothstep(0.04, 0.14, most.z));
	float a = max(smoothstep(0.0, 0.05, most.x) * 0.86, smoothstep(0.0, 0.04, most.y));
	// faiscas: cada uma sobe no seu passo, no seu canto
	for (int i = 0; i < 9; i++) {
		float k = float(i);
		float run = t * (0.30 + 0.35 * hash(vec2(k, 3.0))) + hash(vec2(k, 8.0));
		float life = fract(run);
		if (hash(vec2(k, floor(run))) < 0.45) {
			continue;
		}
		float turn = k * 2.4 + life * 1.5;
		vec3 at = base + vec3(cos(turn) * 0.45, 0.22 + 0.74 * life, sin(turn) * 0.45) * big.xyx;
		float d = dot(at - CAMERA_POSITION_WORLD, ray);
		float dot_ = (1.0 - smoothstep(0.006, 0.013, length(CAMERA_POSITION_WORLD + ray * d - at) / size.x)) * (1.0 - life) * step(d, wall);
		c = mix(c, vec3(1.0, 0.74, 0.30), dot_);
		a = max(a, dot_);
	}
	if (a < 0.01) discard;
	ALBEDO = c * (0.94 + 0.10 * flicker);
	ALPHA = a;
}
