shader_type spatial;
render_mode unshaded, shadows_disabled;

// Cama de brasas debaixo do fogo: carvao escuro com rachas acesas que respiram.
varying vec3 at;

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
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float coal = noise(at.xz * 22.0) * 0.6 + noise(at.xz * 47.0) * 0.4;
	float glow = smoothstep(0.30, 0.68, coal + 0.12 * sin(TIME * 1.3 + noise(at.xz * 6.0) * 9.0));
	vec3 c = mix(vec3(0.16, 0.05, 0.04), vec3(0.62, 0.09, 0.01), glow);
	ALBEDO = mix(c, vec3(0.95, 0.34, 0.05), smoothstep(0.80, 1.0, glow));
}
