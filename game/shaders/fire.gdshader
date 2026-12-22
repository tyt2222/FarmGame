shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;

// Fogo de lenha: um quadro so, que olha para a camera. As linguas saem da mesma base, sobem, se soltam e somem; faiscas por cima.
uniform float flicker = 1.0;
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

void vertex() {
	seed = fract(dot(MODEL_MATRIX[3].xz, vec2(3.17, 5.71))) * 40.0;
	vec3 side = normalize(cross(vec3(0, 1, 0), INV_VIEW_MATRIX[2].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(side, 0), vec4(0, 1, 0, 0), vec4(cross(side, vec3(0, 1, 0)), 0), MODEL_MATRIX[3]);
}

// quanto do ponto e fogo: 0 fora, 1 no miolo
float body(vec2 p, float t, float tall) {
	float v = p.y / tall;
	float bend = (noise(vec2(p.x * 1.6 + 4.0, p.y * 2.2 - t * 1.5)) - 0.5) * 0.75 * smoothstep(0.0, 0.7, v);
	float x = p.x + bend;
	// cada lingua tem a sua altura, que muda devagar
	float tongues = 0.52 + 0.48 * noise(vec2(x * 3.4 + 7.0, t * 0.9)) + 0.22 * (noise(vec2(x * 7.0, t * 1.7 + 5.0)) - 0.5);
	float top = tongues * pow(max(0.0, 1.0 - x * x * 1.25), 0.7);
	float lick = noise(vec2(x * 4.2, p.y * 3.4 - t * 2.9)) * 0.65 + noise(vec2(x * 8.5, p.y * 6.5 - t * 4.4)) * 0.35;
	return top - v + (lick - 0.5) * 0.62 * smoothstep(0.05, 0.75, v);
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float t = TIME + seed;
	float back = body(p * vec2(1.0, 1.0), t * 0.8 + 20.0, 0.92);
	float front = body(p * vec2(1.22, 1.0), t, 0.66);
	float heart = body(p * vec2(1.7, 1.0), t * 1.15 + 9.0, 0.42);
	vec3 c = mix(vec3(0.78, 0.15, 0.03), vec3(0.96, 0.33, 0.05), smoothstep(0.02, 0.22, back));
	c = mix(c, vec3(1.0, 0.56, 0.10), smoothstep(0.0, 0.06, front));
	c = mix(c, vec3(1.0, 0.76, 0.22), smoothstep(0.16, 0.24, front));
	c = mix(c, vec3(1.0, 0.93, 0.60), smoothstep(0.04, 0.14, heart));
	float a = max(smoothstep(0.0, 0.05, back) * 0.86, smoothstep(0.0, 0.04, front));
	// a base se desfaz na brasa em vez de cortar reto
	a *= smoothstep(0.0, 0.07, p.y + 0.05 * noise(vec2(p.x * 9.0, t * 2.0)));
	// faiscas: sobem em colunas, cada uma no seu passo
	float col = floor(UV.x * 16.0);
	float pace = 0.30 + 0.35 * hash(vec2(col, 3.0));
	float run = t * pace + hash(vec2(col, 8.0));
	float life = fract(run);
	float lucky = step(0.62, hash(vec2(col, floor(run))));
	vec2 at = vec2((col + 0.5 + 0.38 * sin(life * 9.0 + col)) / 16.0, 0.22 + 0.76 * life);
	float dot_ = (1.0 - smoothstep(0.006, 0.013, length(vec2(UV.x, p.y) - at))) * lucky * (1.0 - life) * step(abs(at.x - 0.5), 0.36);
	c = mix(c, vec3(1.0, 0.74, 0.30), dot_);
	a = max(a, dot_);
	if (a < 0.01) discard;
	ALBEDO = c * (0.94 + 0.10 * flicker);
	ALPHA = a;
}
