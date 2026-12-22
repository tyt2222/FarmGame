shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// Agua da fonte, nos mesmos pixels grossos das texturas. falling: a que escorre da taca; senao, o espelho d'agua com aneis.
uniform bool falling = false;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void fragment() {
	vec3 deep = vec3(0.20, 0.50, 0.56), pale = vec3(0.42, 0.72, 0.74), foam = vec3(0.90, 0.97, 0.95);
	if (falling) {
		float x = floor(fract(UV.x) * 4.0);
		float y = floor(UV.y * 16.0 + TIME * 14.0);          // desce
		float n = hash(vec2(x + floor(UV.x) * 7.0, floor(y / 3.0)));
		ALBEDO = mix(pale, foam, 0.25 + 0.6 * step(0.72, n));
		if (n < 0.20 + 0.30 * (1.0 - UV.y)) {
			discard;
		}
	} else {
		vec2 p = (floor(UV * 14.0) + 0.5) / 14.0;
		float r = length(p);
		float rings = sin(r * 26.0 - TIME * 4.0);
		vec3 c = mix(deep, pale, step(0.35, rings) * 0.6);
		// onde a agua cai, espuma que pisca
		float a = mod(atan(p.y, p.x) - 0.3 + PI / 6.0, PI / 3.0) - PI / 6.0;
		float hit = length(vec2(a * r, r - 0.9));
		c = mix(c, foam, step(hit, 0.13) * step(0.35, hash(floor(UV * 14.0) + floor(TIME * 6.0))));
		ALBEDO = c;
	}
}
