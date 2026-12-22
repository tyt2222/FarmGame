shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

// Fumaca de chamine: um quadro em pe que olha para a camera (origem embaixo, no cano). O ruido sobe, entorta a coluna e
// a abre com a altura; ela sai densa, vai com o vento e se desfaz.
uniform float own_seed = -1.0;            // chamine que anda (barco): sorteio fixo, senao a fumaca muda a cada passo
uniform float front = 1.0;               // ate onde a fumaca ja subiu, ao acender (0 a 1)
uniform float tail = 0.0;                // e ate onde ela ja acabou, depois de apagar
uniform vec2 wind = vec2(0.8, -0.35);   // para onde vai, em x e z do mundo
global uniform vec3 daylight;
varying float lean;
varying float seed;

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

float billow(vec2 p) {
	return noise(p) * 0.56 + noise(p * 2.1 + 17.0) * 0.29 + noise(p * 4.3 + 41.0) * 0.15;
}

void vertex() {
	vec3 side = normalize(cross(vec3(0, 1, 0), INV_VIEW_MATRIX[2].xyz));
	lean = dot(side.xz, wind);
	seed = own_seed >= 0.0 ? own_seed : fract(MODEL_MATRIX[3].x * 0.37 + MODEL_MATRIX[3].z * 0.61) * 50.0;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(side * length(MODEL_MATRIX[0].xyz), 0), vec4(0, length(MODEL_MATRIX[1].xyz), 0, 0),
			vec4(cross(side, vec3(0, 1, 0)), 0), MODEL_MATRIX[3]);
}

void fragment() {
	float y = 1.0 - UV.y;
	float x = UV.x * 2.0 - 1.0;
	float up = y * 3.4 - TIME * 0.42;                        // o que sobe junto com a fumaca
	x -= lean * 0.42 * y * y;                                 // vento: quanto mais alto, mais longe
	x -= (noise(vec2(up * 0.9, seed)) - 0.5) * 0.62 * smoothstep(0.0, 0.7, y);
	float wide = mix(0.075, 0.44, pow(y, 0.75));
	vec2 p = vec2(x * 2.6 + seed, up * 1.7);
	p += (vec2(noise(p * 1.3 + 7.0), noise(p * 1.3 + 29.0)) - 0.5) * 0.9;   // enrola
	float puff = billow(p);
	float body = 1.0 - abs(x) / wide;
	float dens = body + (puff - 0.5) * mix(0.5, 2.4, smoothstep(0.0, 0.5, y));
	float a = smoothstep(0.0, 0.85, dens) * smoothstep(-0.15, 0.25, body);
	a *= smoothstep(0.0, 0.05, y) * (1.0 - smoothstep(0.30, 0.97, y)) * 0.62;
	a *= 1.0 - smoothstep(mix(-0.25, 1.0, front), mix(0.0, 1.25, front), y);
	a *= smoothstep(mix(-0.30, 1.0, tail), mix(-0.05, 1.2, tail), y);
	a *= smoothstep(1.0, 0.8, abs(UV.x * 2.0 - 1.0));         // nunca corta na borda do quadro
	float lit = clamp(0.5 + (puff - billow(p + vec2(-0.28, 0.34))) * 2.2 + y * 0.25, 0.0, 1.0);   // clara do lado do sol
	ALBEDO = mix(vec3(0.44, 0.45, 0.50), vec3(0.86, 0.84, 0.81), lit) * daylight;
	ALPHA = a;
}
