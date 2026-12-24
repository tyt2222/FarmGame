shader_type spatial;
render_mode cull_back, specular_disabled;
// O peixe de ouro: o desenho dele em tons de metal, com um brilho que passa devagar da cabeca ao rabo (Fishing.make_fish).
varying vec2 sky_at;
varying vec3 own;

uniform sampler2D albedo_tex : source_color, filter_nearest_mipmap, repeat_enable, hint_default_white;

void vertex() {
	own = VERTEX;
}

void fragment() {
	sky_at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz;
	float ao = clamp(COLOR.r * 1.06, 0.0, 1.0);
	float tone = pow(dot(texture(albedo_tex, UV).rgb, vec3(0.35, 0.45, 0.20)), 0.45) * mix(0.62, 1.0, ao);
	vec3 metal = mix(vec3(0.20, 0.07, 0.01), vec3(0.86, 0.47, 0.05), smoothstep(0.15, 0.62, tone));
	metal = mix(metal, vec3(1.0, 0.80, 0.30), smoothstep(0.60, 0.95, tone));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	metal = mix(metal, vec3(1.0, 0.74, 0.26), 0.45 * rim);
	float run = fract((own.y + own.x * 0.5) * 0.55 + TIME * 0.28);
	float glint = smoothstep(0.86, 0.90, run) * (1.0 - smoothstep(0.96, 1.0, run));
	ALBEDO = mix(metal, vec3(1.0, 0.95, 0.72), 0.65 * glint);
	EMISSION = metal * 0.16 + vec3(1.0, 0.82, 0.40) * 0.30 * glint;      // a noite ainda se ve que e ouro
	ROUGHNESS = 1.0;
}

#include "res://shaders/toon_light.gdshaderinc"
