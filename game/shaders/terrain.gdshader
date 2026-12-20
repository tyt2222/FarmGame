shader_type spatial;
render_mode specular_disabled;

// COLOR.r = quanto ha de grama, COLOR.g = trilha
uniform vec3 sand : source_color = vec3(0.88, 0.70, 0.46);
uniform vec3 wet : source_color = vec3(0.62, 0.50, 0.36);
uniform vec3 grass : source_color = vec3(0.40, 0.52, 0.20);
uniform vec3 path : source_color = vec3(0.70, 0.54, 0.36);

varying vec3 world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 cell = floor(world.xz * 14.0); // pixels do chao, ~7 cm
	float fine = hash(cell);
	float soft = noise(cell * 0.09);
	float edge = (fine - 0.5) * 0.22 + (noise(cell * 0.2) - 0.5) * 0.5;
	vec3 c = mix(wet, sand, step(0.10, world.y + edge * 0.25));
	c = mix(c, path, step(0.5, COLOR.g + edge));
	float g = step(0.5, COLOR.r * (1.0 - COLOR.g) + edge);
	c = mix(c, grass * mix(0.82, 1.22, floor(soft * 4.0) / 3.0), g);
	ALBEDO = c * (0.95 + 0.09 * floor(fine * 3.0) / 2.0);
	ROUGHNESS = 1.0;
}

#include "res://shaders/toon_light.gdshaderinc"
