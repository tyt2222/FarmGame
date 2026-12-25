shader_type spatial;
render_mode cull_back, specular_disabled, fog_disabled;
varying vec2 sky_at; // lugar no chao, para a sombra das nuvens (toon_light)
varying vec3 spot;
varying vec3 facing;

// Letras do logo: tabuas de barco com a frente pintada de creme, gasta nas pontas e perto da agua, onde a madeira aparece.
uniform sampler2D albedo_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform vec3 paint : source_color = vec3(1.0, 0.90, 0.68);
uniform float seed = 0.0;

void vertex() {
	spot = VERTEX;
	facing = NORMAL;
}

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

void fragment() {
	sky_at = vec2(-1.0e6); // o titulo nunca fica na sombra
	vec3 ao = mix(vec3(0.52, 0.34, 0.36), vec3(1.0), clamp(COLOR.r * 1.06, 0.0, 1.0));
	vec3 wood = texture(albedo_tex, UV).rgb * vec3(1.18, 1.10, 1.02);
	float grain = dot(wood, vec3(0.4, 0.5, 0.1));
	vec2 at = floor(spot.xy * 48.0) / 48.0;      // gasto em quadradinhos, do tamanho dos da textura
	float worn = noise(at * vec2(5.0, 5.0) + seed * 7.3) * 0.65 + noise(at * 17.0 + seed) * 0.35;
	float coat = step(0.20 + 0.34 * (1.0 - smoothstep(0.20, 0.75, spot.y)), worn) * step(0.7, facing.z) * step(0.19, spot.y);
	ALBEDO = mix(wood, paint * mix(0.80, 1.08, clamp(grain * 2.2, 0.0, 1.0)), coat) * ao;
	EMISSION = ALBEDO * mix(0.20, 0.42, coat);
	ROUGHNESS = 1.0;
}

#include "res://shaders/toon_light.gdshaderinc"
