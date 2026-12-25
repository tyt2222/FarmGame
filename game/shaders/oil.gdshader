shader_type spatial;
render_mode cull_back, specular_disabled;
varying vec2 sky_at; // lugar no chao, para a sombra das nuvens (toon_light)

// Oleo de tempera no barril do ferreiro: grosso e escuro, com veios que se arrastam, o brilho do ceu que escorrega por cima,
// uma pelicula furta-cor bem fraca e, de vez em quando, um anel lento que chega na beirada.
global uniform vec3 daylight;
uniform vec2 middle;         // no modelo
uniform float radius = 0.205;
uniform vec3 fire = vec3(-1.0, 0.0, 0.0);   // para que lado fica a forja: o reflexo quente

varying vec2 pot;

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
	pot = VERTEX.xz - middle;
}

void fragment() {
	sky_at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz;
	float r = length(pot) / radius;
	vec2 p = pot * 9.0;
	vec2 drag = p + 1.1 * vec2(noise(p * 0.9 + TIME * 0.07), noise(p * 0.9 + 9.0 - TIME * 0.06));
	float vein = noise(drag * 1.4 + vec2(TIME * 0.05, -TIME * 0.04));
	// um anel a cada sete segundos
	float beat = fract(TIME / 7.0);
	float ring = sin((r - beat * 1.6) * 26.0) * exp(-abs(r - beat * 1.6) * 7.0) * (1.0 - beat);
	vec3 c = mix(vec3(0.012, 0.007, 0.006), vec3(0.050, 0.024, 0.009), smoothstep(0.30, 0.80, vein + ring * 0.25));
	float film = noise(drag * 2.6 + 4.0) + r * 0.6;
	vec3 sheen = 0.5 + 0.5 * cos(6.283 * (film + vec3(0.0, 0.33, 0.67)));
	c = mix(c, sheen * 0.10, 0.22 * smoothstep(0.45, 0.75, vein));
	// brilhos: uma mancha comprida do ceu e a borda do lado do fogo
	float gloss = smoothstep(0.78, 0.84, noise(vec2(p.x * 0.35 + p.y * 0.2 + TIME * 0.03, p.y * 0.9) + 0.25 * drag + ring * 0.5 + 2.0));
	c = mix(c, vec3(0.26, 0.24, 0.21) * daylight, gloss * 0.38);
	float warm = smoothstep(0.35, 0.95, dot(normalize(pot + 1e-4), normalize(fire.xz + 1e-4)) * r + ring * 0.2) * smoothstep(1.0, 0.80, r);
	c *= mix(1.0, 0.45, smoothstep(0.82, 1.0, r));
	ALBEDO = c;
	EMISSION = vec3(1.0, 0.42, 0.10) * warm * (0.14 + 0.04 * sin(TIME * 6.0) * noise(vec2(TIME * 3.0, 1.0)));
	ROUGHNESS = 1.0;
}

#include "res://shaders/toon_light.gdshaderinc"
