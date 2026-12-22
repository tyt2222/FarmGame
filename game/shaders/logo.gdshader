shader_type spatial;
render_mode cull_back, specular_disabled, fog_disabled;
varying vec2 sky_at; // lugar no chao, para a sombra das nuvens (toon_light)

// Madeira das letras do logo: a do barco, mais clara e com a frente acesa, para saltar do fundo.
uniform sampler2D albedo_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform vec3 boost = vec3(1.0);

void fragment() {
	sky_at = vec2(-1.0e6); // o titulo nunca fica na sombra
	vec3 ao = mix(vec3(0.52, 0.34, 0.36), vec3(1.0), clamp(COLOR.r * 1.06, 0.0, 1.0));
	ALBEDO = texture(albedo_tex, UV).rgb * ao * boost;
	EMISSION = ALBEDO * 0.16;
	ROUGHNESS = 1.0;
}

#include "res://shaders/toon_light.gdshaderinc"
