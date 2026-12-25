shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;
// O traco do estilo em pixels: um quadro na frente da camera que escurece a silhueta das coisas, sempre com um pixel do 3D de
// largura. E desenhado antes do mar, da fumaca e do vidro, que passam por cima dele. Ver ui/filters.gd.
// Clarear tambem as quinas nao deu certo: nas diagonais vira um pontilhado.

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 tone = vec3(0.030, 0.014, 0.022);     // o roxo escuro da interface
uniform float dark = 0.52;       // forca do traco
uniform float reach = 60.0;      // daqui para longe ele some (m): la um pixel ja e uma folha inteira

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

void fragment() {
	ivec2 p = ivec2(FRAGCOORD.xy);
	ivec2 end = ivec2(VIEWPORT_SIZE) - 1;
	float c = texelFetch(depth_tex, p, 0).x;
	if (c <= 0.0) {
		discard; // ceu
	}
	float a = texelFetch(depth_tex, max(p - ivec2(1, 0), ivec2(0)), 0).x, b = texelFetch(depth_tex, min(p + ivec2(1, 0), end), 0).x;
	float e = texelFetch(depth_tex, max(p - ivec2(0, 1), ivec2(0)), 0).x, f = texelFetch(depth_tex, min(p + ivec2(0, 1), end), 0).x;
	// a profundidade crua e reta na tela em cima de um plano: o que sobra aqui e degrau, e so do lado de quem esta na frente
	float edge = smoothstep(0.007, 0.024, max(2.0 * c - a - b, 2.0 * c - e - f) / c);
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, c, 1.0);
	ALBEDO = tone;
	ALPHA = edge * dark * (1.0 - smoothstep(reach * 0.35, reach, -view.z / view.w));
}
