shader_type spatial;
render_mode cull_back, specular_disabled;
varying vec2 sky_at; // lugar no chao, para a sombra das nuvens (toon_light)

// Papel de parede do quarto do barco (tools/make_prints.py), por cima das tabuas: a estampa segue a parede, e nao cada tabua.
uniform sampler2D paper : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D boards : source_color, filter_nearest_mipmap, repeat_enable;
const float TILE = 1.2;      // metros
varying vec3 spot;
varying vec3 facing;

void vertex() {
	spot = VERTEX;
	facing = NORMAL;
}

void fragment() {
	sky_at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz;
	float along = abs(facing.x) > 0.5 ? -spot.z * sign(facing.x) : spot.x * sign(facing.z);
	float grain = dot(texture(boards, UV).rgb, vec3(0.333)) / 0.72;      // as juntas das tabuas aparecem de leve
	vec3 ao = mix(vec3(0.62, 0.48, 0.50), vec3(1.0), clamp(COLOR.r * 1.06, 0.0, 1.0));
	ALBEDO = texture(paper, vec2(along, 0.8 - spot.y) / TILE).rgb * mix(1.0, clamp(grain, 0.6, 1.15), 0.5) * ao;
	ROUGHNESS = 1.0;
}

#include "res://shaders/toon_light.gdshaderinc"
