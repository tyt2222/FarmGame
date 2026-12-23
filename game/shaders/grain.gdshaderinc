#ifndef GRAIN
#define GRAIN
// Ruido suave lido de uma textura pronta (tools/make_grain.py): uma leitura no lugar de quatro sorteios por pixel.
global uniform sampler2D grain_tex : filter_linear, repeat_enable;

float grain_at(vec2 p) {
	vec2 i = floor(p), f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return textureLod(grain_tex, (i + f + 0.5) / 256.0, 0.0).r;
}

// o mesmo em 3D: as camadas de baixo e de cima vem juntas, no vermelho e no verde
float grain_3d(vec3 p) {
	vec3 i = floor(p), f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	vec2 two = textureLod(grain_tex, (i.xz + f.xz + i.y * vec2(37.0, 17.0) + 0.5) / 256.0, 0.0).rg;
	return mix(two.r, two.g, f.y);
}

float cloud_noise(vec2 p) {
	return grain_at(p);
}

// 0 = sol, 1 = debaixo de nuvem; anda devagar com o vento
float cloud_at(vec2 at, float time) {
	vec2 p = (floor(at * 7.0) / 7.0 - vec2(1.9, 1.0) * time) / 15.0;
	return smoothstep(0.51, 0.60, cloud_noise(p) * 0.78 + cloud_noise(p * 2.3 + 9.0) * 0.22);
}

// quanto do sol passa pelas nuvens
float sun_through(vec2 at, float time) {
	return 1.0 - 0.60 * cloud_at(at, time);
}
#endif
