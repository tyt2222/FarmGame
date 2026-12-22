shader_type spatial;
render_mode unshaded, shadows_disabled;

// Um pedaco de carvao em brasa: cinza e escuro em cima, aceso por baixo e nas quinas, cada um respirando no seu tempo.
varying vec3 at;
varying float seed;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	seed = hash(MODEL_MATRIX[3].xz * 37.0);
}

void fragment() {
	vec3 n = normalize(cross(dFdy(at), dFdx(at)));       // faces retas, como no resto
	n *= sign(dot(n, CAMERA_POSITION_WORLD - at));
	float breath = 0.5 + 0.5 * sin(TIME * (0.9 + seed) + seed * 20.0);
	float heat = 0.72 - 0.55 * n.y + 0.42 * seed + 0.24 * breath;
	vec3 c = mix(vec3(0.17, 0.12, 0.12), vec3(0.34, 0.09, 0.05), smoothstep(0.05, 0.25, heat));
	c = mix(c, vec3(0.80, 0.20, 0.03), smoothstep(0.25, 0.60, heat));
	ALBEDO = mix(c, vec3(1.0, 0.52, 0.12), smoothstep(0.70, 1.05, heat));
}
