shader_type canvas_item;
render_mode unshaded;
// Retro: pixels grandes, poucas cores, com a passagem de uma para outra em xadrez, como nos portateis antigos. As sombras puxam
// para o roxo e as luzes para o amarelo.
uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;
uniform float grain = 3.0;         // pixels da tela em cada pixel do jogo
uniform float steps = 13.0;      // tons do escuro ao claro
uniform float tints = 26.0;       // forca das cores

const float BAYER[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

float luma(vec3 c) {
	return dot(c, vec3(0.30, 0.59, 0.11));
}

void fragment() {
	vec2 cell = floor(FRAGCOORD.xy / grain);
	vec3 c = textureLod(screen, (cell + 0.5) * grain * SCREEN_PIXEL_SIZE, 0.0).rgb;
	float y = luma(c);
	c = max(mix(vec3(y), c, 1.12), 0.0);
	c = mix(c, c * c * (3.0 - 2.0 * c), 0.35);
	float l = luma(c);
	ivec2 b = ivec2(mod(cell, 4.0));
	float d = (BAYER[b.y * 4 + b.x] + 0.5) / 16.0 - 0.5;
	float flat_ = (floor(sqrt(l) * steps + 0.5 + d * 0.34)) / steps;
	flat_ *= flat_;
	// a cor em volta do cinza, em poucos passos: a mesma tinta serve ao claro e ao escuro
	vec3 hue = (c - l) / max(l, 0.04);
	hue = floor(hue * tints * 0.5 + 0.5 + d * 0.30) / (tints * 0.5);
	vec3 o = flat_ * (1.0 + hue);
	o += mix(vec3(0.024, 0.004, 0.044), vec3(0.018, 0.010, -0.008), smoothstep(0.0, 0.75, flat_));
	COLOR = vec4(clamp(o, 0.0, 1.0), 1.0);
}
