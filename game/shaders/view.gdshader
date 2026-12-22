shader_type spatial;
render_mode unshaded;

// O que se ve pela janela de dentro: ceu com nuvens que andam, o mar no horizonte e o verde da ilha. UV.x = metros / 1,536; a altura
// vem da primeira fileira da textura (0 embaixo, 1 em cima).
global uniform vec3 daylight;
global uniform float lamps;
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
	float y = clamp((UV.y * 8.0 - 0.03) / 0.94, 0.0, 1.0);
	float x = UV.x * 1.536;
	float place = floor(at.x * 0.5) * 3.0 + floor(at.z * 0.5) * 7.0;      // cada janela com o seu pedaco de ilha
	float night = lamps;
	vec3 sky = mix(vec3(0.80, 0.91, 0.94), vec3(0.42, 0.70, 0.90), smoothstep(0.42, 1.0, y));
	float cloud = noise(vec2(x * 3.2 + place + TIME * 0.02, y * 6.5)) * 0.65 + noise(vec2(x * 7.5 + place + TIME * 0.03, y * 15.0)) * 0.35;
	sky = mix(sky, vec3(0.97, 0.98, 0.98), smoothstep(0.54, 0.62, cloud) * smoothstep(0.42, 0.62, y) * 0.9);
	vec3 sea = mix(vec3(0.22, 0.58, 0.68), vec3(0.42, 0.74, 0.80), smoothstep(0.20, 0.42, y));
	sea = mix(sea, vec3(0.82, 0.94, 0.95), step(0.80, noise(vec2(x * 9.0 + place + TIME * 0.15, y * 70.0))) * 0.55);
	vec3 c = mix(sea, sky, smoothstep(0.415, 0.425, y));
	float hill = 0.24 + 0.13 * noise(vec2(x * 2.6 + place, 1.0)) + 0.035 * noise(vec2(x * 13.0 + place, 4.0));
	vec3 grass = mix(vec3(0.24, 0.46, 0.20), vec3(0.46, 0.64, 0.24), smoothstep(-0.12, 0.0, y - hill));
	grass = mix(grass, grass * 0.82, step(0.55, noise(vec2(x * 11.0 + place, y * 22.0))));
	c = mix(c, grass, step(y, hill));
	c *= daylight * mix(vec3(1.0), vec3(0.24, 0.32, 0.50), night);
	// estrelas e o reflexo da sala no vidro
	c += step(0.972, hash(floor(vec2(x * 46.0 + place, y * 46.0)))) * step(0.5, y) * night * 0.6;
	float sheen = smoothstep(0.035, 0.0, abs(fract(x * 1.1 + y * 0.55 + 0.15) - 0.5) - 0.06);
	ALBEDO = mix(c, vec3(1.0, 0.98, 0.94), sheen * mix(0.16, 0.05, night));
}
