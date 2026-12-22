shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never, specular_disabled;
varying vec2 sky_at; // lugar no chao, para a sombra das nuvens (toon_light)

// Vidro de caneca e garrafa: ve-se atraves no meio, mais cheio nas bordas, com um risco de luz. A cor vem da fileira da textura
// (branco = vidro limpo).
uniform sampler2D albedo_tex : source_color, filter_nearest;
uniform float cut = 100000.0;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	sky_at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz;
	if (world.y > cut) discard;
	vec3 tint = texture(albedo_tex, UV).rgb;
	float most = max(tint.r, max(tint.g, tint.b));
	float dyed = smoothstep(0.30, 0.50, (most - min(tint.r, min(tint.g, tint.b))) / max(most, 0.001));
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = smoothstep(0.35, 0.95, edge);
	vec3 c = mix(mix(vec3(0.80, 0.90, 0.92), vec3(0.95, 0.99, 1.0), rim), mix(tint * 0.95, tint * 0.55, rim), dyed);
	float a = mix(0.04 + 0.50 * rim, 0.66 + 0.30 * rim, dyed);
	// risco de luz do lado esquerdo e um fio do direito
	float shine = smoothstep(0.05, 0.0, abs(NORMAL.x + 0.52) - 0.07) + 0.5 * smoothstep(0.04, 0.0, abs(NORMAL.x - 0.72) - 0.03);
	shine *= smoothstep(0.75, 0.45, abs((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).y * NORMAL.y));
	c = mix(c, vec3(1.0, 0.98, 0.93), shine * 0.6);
	ALBEDO = c * 0.72;
	ROUGHNESS = 1.0;
	ALPHA = clamp(a + shine * 0.45, 0.0, 1.0);
}

#include "res://shaders/toon_light.gdshaderinc"
