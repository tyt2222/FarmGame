shader_type spatial;
render_mode cull_back, specular_disabled;
varying vec2 sky_at; // lugar no chao, para a sombra das nuvens (toon_light)

// Bebida dentro do vidro. Ocre = cerveja, dourada no meio e ambar nas bordas, com bolhas; branco = espuma; o resto, a cor da garrafa.
uniform sampler2D albedo_tex : source_color, filter_nearest;
uniform float cut = 100000.0;

varying vec3 world;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	sky_at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz;
	if (world.y > cut) discard;
	vec3 tint = texture(albedo_tex, UV).rgb;
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float most = max(tint.r, max(tint.g, tint.b));
	float white = step(most - min(tint.r, min(tint.g, tint.b)), most * 0.35);
	float ocher = step(tint.b * 1.6, tint.g) * step(tint.g, tint.r) * step(tint.r, tint.g * 4.5);
	vec3 beer = mix(vec3(0.62, 0.22, 0.005), vec3(0.95, 0.52, 0.02), smoothstep(0.25, 0.95, face));
	// bolhas subindo em fios, medidas no mundo
	vec3 out_ = abs((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec2 b = vec2((out_.x > out_.z ? world.z : world.x) * 95.0, world.y * 95.0);
	float line = floor(b.x);
	float rise = b.y - TIME * (3.0 + 4.0 * hash(vec2(line, 1.0)));
	float bubble = step(0.86, hash(vec2(line, floor(rise)))) * step(length(fract(vec2(b.x, rise)) - 0.5), 0.36);
	beer = mix(beer, vec3(1.0, 0.90, 0.55), bubble * 0.75);
	vec3 foam = mix(vec3(0.80, 0.72, 0.60), vec3(0.98, 0.94, 0.85), smoothstep(-0.2, 0.9, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y));
	vec3 c = mix(mix(tint * 0.62, beer, ocher), foam, white);
	c *= 0.62;     // as velas e o sol ja clareiam bastante
	ALBEDO = c;
	EMISSION = c * 0.10 * (1.0 - white);      // a luz atravessa um pouco a bebida
	ROUGHNESS = 1.0;
}

#include "res://shaders/toon_light.gdshaderinc"
