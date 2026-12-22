shader_type spatial;
render_mode cull_back, specular_disabled;
varying vec2 sky_at; // lugar no chao, para a sombra das nuvens (toon_light)

uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 eye_color : source_color = vec3(0.3, 0.5, 0.3);
uniform vec3 brow_color : source_color = vec3(0.3, 0.2, 0.1);
uniform sampler2D eyes_tex : source_color, filter_nearest;   // linhas: aberto, fechado, mascara da iris
uniform sampler2D brows_tex : source_color, filter_nearest;
uniform sampler2D mouth_tex : source_color, filter_nearest;
uniform sampler2D marks_tex : source_color, filter_nearest;
// x = celula escolhida, y = total de celulas
uniform vec2 eyes = vec2(0.0, 1.0);
uniform vec2 brows = vec2(0.0, 1.0);
uniform vec2 mouth = vec2(0.0, 1.0);
uniform vec2 marks = vec2(0.0, 1.0);
uniform float blink = 0.0;

vec2 cell(vec2 uv, vec2 c) {
	return vec2((c.x + uv.x) / c.y, uv.y);
}

void fragment() {
	sky_at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz;
	vec2 uv = clamp(UV, 0.002, 0.998);
	vec3 ao = mix(vec3(0.52, 0.34, 0.36), vec3(1.0), clamp(COLOR.r * 1.06, 0.0, 1.0));
	vec3 c = tint;
	vec4 k = texture(marks_tex, cell(uv, marks));
	c = mix(c, k.rgb, k.a);
	vec2 e = cell(uv, eyes);
	vec4 m = texture(mouth_tex, cell(uv, mouth));
	c = mix(c, m.rgb, m.a);
	vec4 o = texture(eyes_tex, vec2(e.x, (e.y + step(0.5, blink)) / 3.0));
	c = mix(c, o.rgb, o.a);
	vec4 iris = texture(eyes_tex, vec2(e.x, (e.y + 2.0) / 3.0));
	c = mix(c, eye_color * (0.45 + iris.r), iris.a * (1.0 - step(0.5, blink)));
	vec4 b = texture(brows_tex, cell(uv, brows));
	c = mix(c, brow_color * 0.8, b.a);
	ALBEDO = c * ao;
	ROUGHNESS = 1.0;
}

#include "res://shaders/toon_light.gdshaderinc"
