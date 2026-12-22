shader_type spatial;
render_mode cull_disabled, specular_disabled;
varying vec2 sky_at; // lugar no chao, para a sombra das nuvens (toon_light)
varying float fold;

// Bandeira da vila ao vento: presa em UV.x = 0, ondula mais na ponta. Azul com sol dourado e ondas brancas.
float wave(float x) {
	return (sin(x * 7.0 - TIME * 4.2) * 0.13 + sin(x * 12.0 - TIME * 6.1 + 1.3) * 0.045) * smoothstep(0.0, 0.45, x);
}

void vertex() {
	float x = UV.x;
	VERTEX.z += wave(x) + (UV.y - 0.5) * 0.10 * sin(TIME * 2.3) * x;
	VERTEX.y -= 0.10 * x * x + 0.02 * sin(x * 7.0 - TIME * 4.2) * x;
	float slope = (wave(x + 0.02) - wave(x - 0.02)) / 0.04;
	NORMAL = normalize(vec3(-slope * 0.7, 0.0, 1.0));
	fold = slope;
}

void fragment() {
	sky_at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz;
	vec2 p = (floor(UV * vec2(36.0, 24.0)) + 0.5) / vec2(36.0, 24.0); // mesmos blocos das texturas
	vec3 c = vec3(0.10, 0.24, 0.45);
	vec2 d = (p - vec2(0.5, 0.46)) * vec2(1.5, 1.0);
	if (length(d) < 0.22) {
		c = vec3(0.93, 0.66, 0.16);
	}
	float sea = 0.60 + 0.035 * sin(p.x * 25.0);
	if (p.y > sea) {
		c = vec3(0.90, 0.88, 0.80);
	}
	if (p.y > sea + 0.12) {
		c = vec3(0.10, 0.24, 0.45);
	}
	if (p.y > sea + 0.20 && p.y < sea + 0.27) {
		c = vec3(0.90, 0.88, 0.80);
	}
	ALBEDO = c * (1.0 - 0.13 * clamp(fold, -1.0, 1.0));
	ROUGHNESS = 1.0;
}

#include "res://shaders/toon_light.gdshaderinc"
