varying vec2 sky_at; // lugar no chao, para a sombra das nuvens (toon_light)

// Pedras e afins na beira do mar. Musgo no que olha para cima, faixa molhada na linha d'agua.
// COLOR: r = sombra de contato, g = 0 nas cracas
#include "res://shaders/rain.gdshaderinc"
uniform sampler2D albedo_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D moss_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform float moss = 1.0;
uniform vec3 tint = vec3(1.0);
uniform float patches = 0.0; // manchas de musgo pelo mundo, e nao pela textura (telhados de pecas repetidas)
#ifdef CUT
uniform float cut = 100000.0; // nada acima desta altura (mundo) e desenhado: corte para ver por dentro
#endif
uniform float chunk = 1.0;   // pixels da textura juntados em blocos (construcoes: mais perto do pixel do chao)
uniform float foot = -1000.0; // chao em volta (mundo): a base suja de terra e areia ate uns 70 cm
uniform float dust = 0.0;    // areia nas frestas e em manchas pelo mundo (chao de pedra gasto)

varying vec3 world;
varying vec3 up;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = mat3(MODEL_MATRIX) * NORMAL;
}

void fragment() {
	sky_at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz;
#ifdef CUT
	if (world.y > cut) discard;
#endif
	vec2 cell = floor(UV * 128.0); // os mesmos pixels da textura pintada
	float ragged = noise(cell * 0.085) * 0.75 + noise(cell * 0.19 + 7.0) * 0.25;
	vec2 tuv = (floor(UV * 128.0 / chunk) + 0.5) * chunk / 128.0;
	float crisp = chunk > 1.0 ? 0.35 : 1.0; // menos media de mipmap: os pixels ficam vivos de longe, como no chao
	vec3 c = textureGrad(albedo_tex, tuv, dFdx(UV) * crisp, dFdy(UV) * crisp).rgb * tint;
	if (foot > -999.0) {
		// sujeira subindo do chao, em degraus no pixel do terreno (14 por metro)
		vec2 wc = floor(world.xz * 14.0) + floor(world.y * 14.0) * vec2(7.0, 3.0);
		float jag = (noise(floor(world.xz * 14.0) * 0.3) - 0.5) * 0.22 + (hash(wc) - 0.5) * 0.06;
		float hgt = world.y - foot + jag;
		c = mix(c, c * vec3(0.80, 0.72, 0.60), step(hgt, 0.70) * 0.55);
		c = mix(c, c * vec3(0.74, 0.64, 0.52), step(hgt, 0.40) * 0.6);
		c = mix(c, vec3(0.66, 0.53, 0.38), step(hgt, 0.16) * 0.45);
	}
	// musgo: cobre o topo e escorre um pouco pelos lados, em manchas largas, com uma sombra embaixo
	float grow = moss * smoothstep(0.12, 0.40, world.y) * (normalize(up).y + 0.55 * (ragged - 0.5));
	if (patches > 0.0) {
		vec2 spot = floor(world.xz * 16.0) / 16.0;
		grow += patches * ((noise(spot * 0.55) * 0.7 + noise(spot * 1.7 + 3.0) * 0.3) - 0.62);
	}
	vec3 green = texture(moss_tex, UV * 2.0).rgb;
	c = mix(c, c * 0.70, step(0.50, grow));
	c = mix(c, green, step(0.56, grow));
	if (dust > 0.0) {
		vec2 spot = floor(world.xz * 16.0) / 16.0;
		float d = noise(spot * 0.9 + 11.0) * 0.7 + noise(spot * 2.6) * 0.3;
		vec3 sand = vec3(0.86, 0.72, 0.52) * (0.92 + 0.16 * ragged);
		c = mix(c, mix(c, sand, 0.35), step(1.0 - dust * 0.42, d) * step(grow, 0.5)); // poeira leve em manchas
		c = mix(c, sand * 0.94, step(COLOR.r, 0.62 + 0.2 * dust) * step(grow, 0.5)); // frestas e beiradas
	}
	// limo e pedra molhada ate onde a onda alcanca
	float tide = world.y + (ragged - 0.5) * 0.16;
	c = mix(c, c * vec3(0.60, 0.68, 0.60), step(tide, 0.17));
	c = mix(c, c * vec3(0.70, 0.92, 0.66), step(tide, 0.02));
	if (COLOR.g < 0.5) { // craca: creme com gomos
		c = vec3(0.74, 0.66, 0.54) * (0.80 + 0.26 * step(0.5, fract(UV.x * 6.0)));
	}
	c = mix(c, vec3(0.03, 0.13, 0.20), 0.85 * smoothstep(0.05, 1.0, -world.y)); // some no azul do fundo
	vec3 ao = mix(vec3(0.52, 0.34, 0.36), vec3(1.0), clamp(COLOR.r * 1.06, 0.0, 1.0));
	ALBEDO = soak(c * ao, normalize(up).y, world.y);
	ROUGHNESS = 1.0;
}

#include "res://shaders/toon_light.gdshaderinc"
