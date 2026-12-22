shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// Agua doce, nos pixels grossos das texturas. Tres jeitos: o tanque da fonte (ondas saindo de onde a cortina bate, em HIT),
// a que cai (falling: fios que escorrem) e a parada das salinas (still).
global uniform vec3 daylight;
uniform bool falling = false;
uniform bool still = false;
uniform vec2 center = vec2(0.0);

const float HIT = 0.88;
varying vec3 world;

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

float ripple(float r) {   // aneis que saem de HIT para os dois lados e se apagam
	float d = abs(r - HIT);
	return sin(d * 34.0 - TIME * 6.5) * exp(-d * 3.2);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (!falling && !still) {
		VERTEX.y += 0.010 * ripple(length(world.xz - center));
	}
}

void fragment() {
	vec3 deep = vec3(0.13, 0.42, 0.50), pale = vec3(0.42, 0.72, 0.73), foam = vec3(0.86, 0.95, 0.94);
	if (falling) {
		bool spout = UV.x > 5.0;
		float col = floor(UV.x * 160.0);
		float fall = 1.0 - UV.y;
		float thread = spout ? 1.0 : noise(vec2(col * 0.17, 3.0 + floor(TIME * 3.0) * 0.05)) * 0.7 + noise(vec2(col * 0.61, 9.0)) * 0.3;
		// desce cada vez mais rapido: estica para baixo
		float run = floor((sqrt(fall + 0.05) * 1.5 - TIME * 1.7) * 20.0);
		float flow = noise(vec2(col * 0.8, run * 0.16)) * 0.75 + noise(vec2(col * 1.7, run * 0.5)) * 0.25;
		float open = 0.40 + 0.16 * fall;                       // os fios afinam na descida
		if (thread < open || (flow < 0.10 + 0.26 * fall && !spout)) {
			discard;
		}
		vec3 c = mix(mix(deep, pale, 0.72), pale, step(0.42, flow));
		ALBEDO = mix(c, foam, max(step(0.66, flow) * 0.75, step(0.92, fall) * 0.6)) * daylight;
		ALPHA = 0.55 + 0.25 * step(0.42, flow);
	} else {
		vec2 cell = floor(world.xz * 28.0);
		vec2 p = (cell + 0.5) / 28.0;
		float r = length(p - center);
		// luz ondulando: linhas finas que se entortam
		vec2 w = p * (still ? 3.2 : 5.0) + 0.55 * vec2(sin(p.y * 6.0 + TIME * 0.9), cos(p.x * 5.0 - TIME * 0.8));
		float a = abs(noise(w + TIME * 0.16) - 0.5), b = abs(noise(w * 1.4 - TIME * 0.13 + 7.0) - 0.5);
		float light = step(min(a, b), 0.030);
		vec3 c = mix(deep, pale, 0.30 + 0.25 * noise(p * 1.7 + TIME * 0.05));
		c = mix(c, vec3(0.70, 0.90, 0.88), light * 0.45);
		float alpha = still ? 0.86 : 0.58;
		if (!still) {
			float wave = ripple(r);
			c = mix(c, vec3(0.72, 0.91, 0.90), step(0.42, wave) * 0.6);
			c *= 1.0 - 0.16 * step(wave, -0.42);
			float churn = noise(cell * 0.45 + vec2(TIME * 3.0, -TIME * 2.4));
			float white = step(abs(r - HIT), 0.035 + 0.085 * churn) * step(0.34, churn);
			c = mix(c, foam, white);
			alpha = max(alpha, white * 0.95);
		}
		ALBEDO = c * daylight;
		ALPHA = alpha;
	}
}
