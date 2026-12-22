shader_type spatial;
render_mode unshaded, shadows_disabled;

// Janelas (o escuro de dentro das casas) e vidros dos postes: apagados de dia, luz de lampiao a noite. on: apaga na hora de dormir.
global uniform float lamps;
uniform vec3 off : source_color = vec3(0.13, 0.10, 0.11);
uniform vec3 warm : source_color = vec3(1.0, 0.70, 0.34);
uniform float on = 1.0;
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
	vec2 cell = floor(vec2(world.x + world.z, world.y) * 14.0);
	float tone = 0.80 + 0.12 * floor(hash(floor(cell / 3.0)) * 3.0) / 2.0 + 0.05 * hash(cell);
	ALBEDO = mix(off, warm * tone, lamps * on);
}
