shader_type canvas_item;
// O mundo atras do mapa: fora de foco e na penumbra.

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float much = 0.0;

void fragment() {
	vec3 c = vec3(0.0);
	for (int i = 0; i < 12; i++) {
		float a = float(i) * 2.4;
		c += textureLod(screen, SCREEN_UV + vec2(cos(a), sin(a)) * sqrt(float(i) / 12.0) * 0.012 * much * vec2(0.5625, 1.0), 2.0 * much).rgb / 12.0;
	}
	float rim = length((UV - 0.5) * vec2(1.25, 1.0));
	COLOR = vec4(c * mix(1.0, mix(0.62, 0.30, smoothstep(0.2, 0.8, rim)), much), 1.0);
}
