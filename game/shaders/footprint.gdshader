shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled, depth_draw_never;

uniform float clock = 0.0;
uniform float life = 16.0;
uniform vec3 dent : source_color = vec3(0.42, 0.28, 0.17);
uniform vec3 edge : source_color = vec3(1.0, 0.86, 0.62);

varying flat vec2 info;

// Sola em pixels: bico largo na frente, cintura estreita e salto atras.
float sole(vec2 p) {
	vec2 toe = (p - vec2(0.04, 0.20)) / vec2(0.36, 0.25);
	vec2 heel = (p - vec2(-0.02, -0.28)) / vec2(0.27, 0.15);
	return min(dot(toe, toe), dot(heel, heel));
}

void vertex() {
	info = INSTANCE_CUSTOM.xy;
}

void fragment() {
	vec2 p = (floor(UV * vec2(12.0, 18.0)) + 0.5) / vec2(12.0, 18.0) - 0.5;
	float s = sole(p);
	float rim = step(1.0, s) * step(sole(p + vec2(0.0, 0.07)), 1.0); // areia empurrada na borda
	float age = clamp((clock - info.x) / life, 0.0, 1.0);
	ALBEDO = mix(dent, edge, rim);
	ALPHA = max(step(s, 1.0) * 0.72, rim * 0.45) * info.y * (1.0 - smoothstep(0.45, 1.0, age));
	ROUGHNESS = 1.0;
}

#include "res://shaders/toon_light.gdshaderinc"
