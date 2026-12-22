shader_type spatial;
render_mode cull_back, specular_disabled;
varying vec2 sky_at; // lugar no chao, para a sombra das nuvens (toon_light)

#include "res://shaders/rain.gdshaderinc"
uniform sampler2D albedo_tex : source_color, filter_nearest_mipmap, repeat_enable, hint_default_white;
uniform vec3 tint : source_color = vec3(1.0);
// Bits das regioes do corpo escondidas pela roupa (indice gravado em UV2.x)
uniform int hide_mask = 0;

void vertex() {
	if (((hide_mask >> int(UV2.x)) & 1) == 1) {
		VERTEX = vec3(0.0); // triangulo degenerado: nao e desenhado
	}
}

void fragment() {
	sky_at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz;
	// o AO puxa para um tom quente em vez de cinza
	vec3 ao = mix(vec3(0.52, 0.34, 0.36), vec3(1.0), clamp(COLOR.r * 1.06, 0.0, 1.0));
	ALBEDO = texture(albedo_tex, UV).rgb * tint * ao;
	ALBEDO = soak(ALBEDO, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y, (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y);
	ROUGHNESS = 1.0;
}

#include "res://shaders/toon_light.gdshaderinc"
