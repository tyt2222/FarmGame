shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

// Chama: um quadro que sempre olha para a camera. O ruido sobe e entorta a silhueta, e a cor vem do calor.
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

varying float seed;   // cada chama no seu tempo
varying vec2 across;  // para que lado do mundo fica a direita da tela: a chama se inclina no mundo, e nao com a camera

void vertex() {
	seed = fract(dot(MODEL_MATRIX[3].xz, vec2(3.17, 5.71))) * 40.0;
	vec3 side = normalize(cross(vec3(0, 1, 0), CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz));
	across = side.xz;
	float size = length(MODEL_MATRIX[1].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(side * size, 0), vec4(0, size, 0, 0), vec4(cross(side, vec3(0, 1, 0)) * size, 0), MODEL_MATRIX[3]);
}

void fragment() {
	float y = 1.0 - UV.y;
	float x = UV.x * 2.0 - 1.0;
	float t = TIME + seed;
	// a ponta balanca mais que a base
	x += dot(vec2(noise(vec2(t * 1.3, 3.0)), noise(vec2(t * 1.3, 23.0))) - 0.5, across) * 0.9 * y * y;
	x += dot(vec2(noise(vec2(1.0, y * 2.6 - t * 2.4)), noise(vec2(21.0, y * 2.6 - t * 2.4))) - 0.5, across) * 0.85 * y;
	float tall = 0.80 + 0.20 * noise(vec2(t * 2.1, 9.0));
	float v = y / tall;
	float wide = 0.62 * pow(clamp(v + 0.10, 0.0, 1.0), 0.45) * pow(clamp(1.0 - v, 0.0, 1.0), 0.80) * 1.5;
	float heat = 1.0 - abs(x) / max(wide, 0.001);
	heat += (noise(vec2(x * 3.0 + 5.0, y * 4.0 - t * 3.2)) - 0.5) * 0.35 * smoothstep(0.15, 0.8, v);
	if (heat < 0.04 || v > 1.0) {
		discard;
	}
	float core = heat * (1.15 - 0.75 * v);
	vec3 c = mix(vec3(0.86, 0.24, 0.05), vec3(1.0, 0.50, 0.09), smoothstep(0.05, 0.24, core));
	c = mix(c, vec3(1.0, 0.78, 0.24), smoothstep(0.26, 0.46, core));
	c = mix(c, vec3(1.0, 0.96, 0.74), smoothstep(0.52, 0.78, core));
	c = mix(vec3(0.36, 0.42, 0.72), c, smoothstep(0.0, 0.13, v + 0.05 * heat)); // azulado junto do pavio
	ALBEDO = c;
}
