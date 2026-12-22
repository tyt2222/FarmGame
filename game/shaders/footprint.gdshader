shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled, depth_draw_never;
varying vec2 sky_at; // lugar no chao, para a sombra das nuvens (toon_light)

uniform float clock = 0.0;
uniform float life = 16.0;
uniform vec3 dent : source_color = vec3(0.42, 0.28, 0.17);
uniform vec3 edge : source_color = vec3(1.0, 0.86, 0.62);

varying flat vec3 info;

float oval(vec2 p, vec2 c, vec2 r) {
	vec2 d = (p - c) / r;
	return dot(d, d);
}

// 1.0 dentro da marca. kind: 0 descalco, 1 bota, 2 tenis, 3 sandalia, 4 tamanco.
float sole(vec2 p, int kind) {
	if (kind == 0) { // planta, calcanhar, arco fino por fora e cinco dedos (dedao para dentro)
		float d = min(oval(p, vec2(0.0, 0.08), vec2(0.30, 0.15)), oval(p, vec2(-0.02, -0.27), vec2(0.21, 0.14)));
		d = min(d, oval(p, vec2(-0.14, -0.10), vec2(0.13, 0.20)));
		d = min(d, oval(p, vec2(0.19, 0.33), vec2(0.13, 0.09)));
		d = min(d, oval(p, vec2(0.00, 0.35), vec2(0.075, 0.055)));
		d = min(d, oval(p, vec2(-0.14, 0.31), vec2(0.070, 0.050)));
		d = min(d, oval(p, vec2(-0.26, 0.25), vec2(0.065, 0.048)));
		return step(d, 1.0);
	}
	if (kind == 1) { // sola pesada, salto separado e travas
		float front = step(oval(p, vec2(0.0, 0.14), vec2(0.42, 0.33)), 1.0) * step(-0.08, p.y);
		float heel = step(abs(p.x), 0.32) * step(abs(p.y + 0.29), 0.13);
		return max(front * step(0.3, fract(p.y * 8.0)), heel);
	}
	if (kind == 2) { // contorno arredondado e frisos em zigue-zague
		float d = min(oval(p, vec2(0.02, 0.17), vec2(0.38, 0.29)), oval(p, vec2(-0.01, -0.26), vec2(0.31, 0.20)));
		d = min(d, oval(p, vec2(0.0, -0.05), vec2(0.27, 0.30)));
		float inner = step(d, 0.55);
		return step(d, 1.0) * (1.0 - inner * step(fract((p.y + abs(p.x) * 0.5) * 7.0), 0.35));
	}
	if (kind == 3) { // sola fina e lisa, com o vinco das tiras
		float d = min(oval(p, vec2(0.02, 0.19), vec2(0.30, 0.25)), oval(p, vec2(-0.01, -0.28), vec2(0.23, 0.16)));
		d = min(d, oval(p, vec2(0.0, -0.06), vec2(0.17, 0.26)));
		float strap = step(abs(p.y - 0.30 + abs(p.x - 0.04) * 0.8), 0.035);
		return step(d, 1.0) * (1.0 - strap);
	}
	// tamanco de madeira: bloco largo, bico redondo e fundo reto
	float d = pow(abs(p.x) / 0.40, 4.0) + pow(abs(p.y) / 0.44, 4.0);
	return step(d, 1.0) * (1.0 - step(abs(p.y + 0.12), 0.04));
}

void vertex() {
	info = INSTANCE_CUSTOM.xyz;
}

void fragment() {
	sky_at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz;
	vec2 p = (floor(UV * vec2(16.0, 24.0)) + 0.5) / vec2(16.0, 24.0) - 0.5;
	int kind = int(info.z + 0.5);
	float s = sole(p, kind);
	float rim = (1.0 - s) * sole(p + vec2(0.0, 0.05), kind); // areia empurrada na borda
	float age = clamp((clock - info.x) / life, 0.0, 1.0);
	ALBEDO = mix(dent, edge, rim);
	ALPHA = max(s * 0.72, rim * 0.45) * info.y * (1.0 - smoothstep(0.45, 1.0, age));
	ROUGHNESS = 1.0;
}

#include "res://shaders/toon_light.gdshaderinc"
