shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;

// Agua de aquario: verde-azul translucido, com luz ondulando devagar, bolhas subindo e a linha clara da superficie.
uniform vec3 size = vec3(1.0, 0.5, 0.5);
varying vec3 at;
varying vec3 face;

float hash(float n) { return fract(sin(n * 127.1) * 43758.5453); }

void vertex() {
	at = VERTEX;
	face = NORMAL;
}

void fragment() {
	vec3 p = floor(at * 40.0) / 40.0;                     // no mesmo pixel grosso das texturas
	float u = abs(face.x) > 0.5 ? p.z : p.x;
	float v = abs(face.y) > 0.5 ? p.z : p.y;
	float deep = clamp(0.5 - p.y / size.y, 0.0, 1.0);
	vec3 col = mix(vec3(0.36, 0.80, 0.80), vec3(0.10, 0.42, 0.58), deep);
	float wave = sin(u * 13.0 + TIME * 0.7 + sin(v * 9.0 - TIME * 0.5) * 1.6) * sin(v * 11.0 + u * 5.0 - TIME * 0.6);
	col += vec3(0.16, 0.22, 0.18) * smoothstep(0.55, 0.9, wave) * (1.0 - deep * 0.7);
	float alpha = 0.26;
	float top = step(size.y * 0.5 - 0.03, p.y) * step(abs(face.y), 0.5);
	col = mix(col, vec3(0.80, 0.97, 0.95), top);
	alpha = mix(alpha, 0.75, top);
	// duas colunas de bolhas
	if (abs(face.y) < 0.5) {
		for (int i = 0; i < 6; i++) {
			float n = float(i);
			float rise = fract(TIME * (0.10 + 0.05 * hash(n)) + hash(n + 9.0));
			vec2 b = vec2((n < 3.0 ? -0.31 : 0.27) * max(size.x, size.z) + 0.02 * sin(TIME * 1.7 + n * 2.0), (rise - 0.5) * size.y);
			vec2 q = floor((vec2(u, p.y) - b) * 40.0 + 0.5);
			float big = step(0.5, hash(n + 3.0));                 // de um pixel ou de dois por dois
			float d = step(0.0, q.x) * step(0.0, q.y) * step(max(q.x, q.y), big);
			col = mix(col, vec3(0.88, 1.0, 1.0), d);
			alpha = mix(alpha, 0.7, d);
		}
	}
	ALBEDO = col;
	ALPHA = alpha;
}
