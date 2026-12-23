shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// Agua doce, lisa e transparente: o fundo aparece e o ceu clareia o que se ve de raspao. Tres jeitos: o tanque da fonte
// (ondas saindo de onde a cortina bate, em HIT), a que cai (falling: um veu com fios) e a parada (still: salinas e bacias).
global uniform vec3 daylight;
uniform bool falling = false;
uniform bool still = false;
uniform bool indoor = false;       // dentro de casa a luz nao muda com a hora
uniform float grain = 1.0;         // desenho mais miudo na agua pequena
uniform vec2 center = vec2(0.0);
uniform vec2 spout_at = vec2(0.475, 0.01);   // onde o jato do peixe bate na taca, a partir do meio
uniform float rim = 1000.0;        // acima desta altura e a agua da taca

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

float around(vec2 p, float turn) {   // o mesmo ruido, que emenda depois de uma volta
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mod(i.x, turn), b = mod(i.x + 1.0, turn);
	return mix(mix(hash(vec2(a, i.y)), hash(vec2(b, i.y)), f.x), mix(hash(vec2(a, i.y + 1.0)), hash(vec2(b, i.y + 1.0)), f.x), f.y);
}

float ripple(float r) {   // aneis que saem de HIT para os dois lados e se apagam
	float d = abs(r - HIT);
	return sin(d * 30.0 - TIME * 5.0) * exp(-d * 3.6);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (!falling && !still) {
		VERTEX.y += 0.010 * ripple(length(world.xz - center));
	}
}

void fragment() {
	vec3 deep = vec3(0.12, 0.44, 0.50), pale = vec3(0.40, 0.72, 0.72), sky = vec3(0.74, 0.88, 0.90), foam = vec3(0.90, 0.96, 0.95);
	vec3 light = indoor ? vec3(0.92) : daylight;
	if (falling) {
		bool spout = UV.x > 5.0;
		float fall = 1.0 - UV.y;
		float run = sqrt(fall + 0.05) * 5.0 - TIME * 3.2;      // desce cada vez mais rapido: estica para baixo
		float thread = around(vec2(UV.x * 22.0, 3.0 + TIME * 0.12), 22.0);
		float flow = around(vec2(UV.x * 64.0, run), 64.0) * 0.65 + around(vec2(UV.x * 128.0, run * 1.7), 128.0) * 0.35;
		float veil = smoothstep(0.24 + 0.14 * fall, 0.50 + 0.14 * fall, thread);   // o veu se abre na descida
		float shine = smoothstep(0.50, 0.78, flow);
		float mist = smoothstep(0.80, 1.0, fall) * 0.35;
		if (spout) {
			veil = 1.0;
			shine = smoothstep(0.35, 0.75, noise(vec2(UV.x * 9.0, run * 1.4)));
		}
		ALBEDO = mix(mix(pale, sky, 0.45), foam, max(shine * 0.8, mist)) * light;
		ALPHA = clamp(veil * (0.26 + 0.44 * shine) + mist * (0.4 + 0.6 * flow), 0.0, 0.85);
	} else {
		vec2 p = world.xz * grain;
		float graze = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.5);
		vec2 bend = p + 0.35 * vec2(noise(p * 1.3 + TIME * 0.10), noise(p * 1.3 + 9.0 - TIME * 0.09));
		float swell = noise(bend * 1.5 + vec2(TIME * 0.08, -TIME * 0.05));
		vec3 c = mix(deep, pale, (still ? 0.10 : 0.35) + 0.65 * smoothstep(0.25, 0.75, swell));
		// o ceu em manchas compridas que passam devagar
		float streak = noise(vec2(bend.x * 1.4 + bend.y * 0.5, bend.y * 5.0 - bend.x * 1.6) + vec2(TIME * 0.11, TIME * 0.16));
		float glance = smoothstep(0.50, 0.95, streak) * (0.22 + 0.45 * graze);
		float alpha = 0.50;
		if (!still) {
			float r = length(world.xz - center);
			bool cup = world.y > rim;
			float wave = ripple(r);
			if (cup) {
				r = length(world.xz - center - spout_at);
				wave = sin(r * 42.0 - TIME * 6.0) * exp(-r * 3.0);
				r += HIT - 0.04;
			}
			glance = max(glance * 0.6, smoothstep(0.25, 0.75, wave) * 0.45);
			c *= 1.0 - 0.14 * smoothstep(0.2, 0.7, -wave);
			float churn = noise(p * 13.0 + vec2(TIME * 1.6, -TIME * 1.3)) * 0.6 + noise(p * 27.0 - TIME * 1.9) * 0.4;
			float white = smoothstep(0.13, 0.0, abs(r - HIT)) * smoothstep(0.30, 0.62, churn);
			glance = max(glance, white);
			alpha = max(alpha, white * 0.9);
		}
		c = mix(c, sky, clamp(graze * (still ? 0.40 : 0.55), 0.0, 0.55));
		c = mix(c, foam, glance);
		ALBEDO = c * light;
		ALPHA = clamp(alpha + graze * 0.35 + glance * 0.35, 0.0, 0.92);
	}
}
