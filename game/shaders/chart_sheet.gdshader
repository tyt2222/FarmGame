shader_type canvas_item;
// O mapa no pergaminho (ui/chart.gd): a ilha fotografada de cima, em aquarela e tinta. O papel nasce em branco e o desenho aparece
// por onde ja se passou.

uniform sampler2D island : filter_linear_mipmap, repeat_disable;      // tudo, visto de cima, sem luz
uniform sampler2D things : filter_linear_mipmap, repeat_disable;      // so o que esta em cima do chao; alfa = tem algo
uniform sampler2D shore_map : filter_linear, repeat_disable;          // metros ate a beira; negativo = mar
uniform sampler2D seen : filter_linear, repeat_disable;
uniform vec2 across = vec2(300.0, 200.0);       // metros que cabem no papel
uniform vec2 seen_across = vec2(320.0, 240.0);
uniform vec4 shot = vec4(0.0, 0.0, 130.0, 130.0);       // meio e tamanho das fotos no chao
uniform float shore_span = 140.0;
uniform vec2 rose = vec2(110.0, -62.0);

const vec3 PAPER = vec3(0.86, 0.73, 0.54);
const vec3 INK = vec3(0.27, 0.15, 0.13);

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);      // sem seno: ele nao da o mesmo valor dos dois lados de uma celula
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float fbm(vec2 p) {
	return noise(p) * 0.55 + noise(p * 2.1 + 7.0) * 0.29 + noise(p * 4.3 + 3.0) * 0.16;
}

float shore(vec2 p) {
	float off = max(abs(p.x), abs(p.y)) - shore_span * 0.5 + 1.0;
	return textureLod(shore_map, p / shore_span + 0.5, 0.0).r - max(off, 0.0);
}

// quanto falta de papel aqui: a beirada comida e uns rasgos em bico
float torn(float along, float into, float seed) {
	float cut = 0.006 + 0.010 * noise(vec2(along * 9.0, seed)) + 0.004 * noise(vec2(along * 60.0, seed + 5.0));
	for (int i = 0; i < 4; i++) {
		float k = float(i);
		float at = (k + 0.15 + 0.7 * hash(vec2(k, seed))) / 4.0;
		float deep = 0.018 + 0.050 * hash(vec2(k + 9.0, seed));
		cut = max(cut, deep - abs(along - at) * mix(2.2, 4.0, hash(vec2(k, seed + 2.0))));
	}
	return into - cut;
}

void fragment() {
	vec2 p = (UV - 0.5) * across;
	float ratio = across.x / across.y;
	float left = min(min(torn(UV.x * ratio, UV.y, 1.0), torn(UV.x * ratio, 1.0 - UV.y, 2.0)), min(torn(UV.y, UV.x * ratio, 3.0), torn(UV.y, (1.0 - UV.x) * ratio, 4.0)));

	// o papel: manchas largas, dobras e a beira queimada
	float age = fbm(p * 0.022 + 4.0);
	vec3 c = PAPER * mix(0.86, 1.10, age);
	c = mix(c, c * vec3(0.80, 0.66, 0.58), smoothstep(0.55, 0.78, fbm(p * 0.035 + 31.0)) * 0.55);
	c *= 1.0 + 0.05 * (noise(p * vec2(0.5, 5.0)) - 0.5);
	vec2 fold = abs(fract(UV * vec2(3.0, 2.0) + 0.5) - 0.5) / vec2(3.0, 2.0) * across;
	c *= 1.0 - 0.10 * exp(-fold.x * 1.3) - 0.10 * exp(-fold.y * 1.3);
	c *= mix(0.55, 1.0, smoothstep(0.0, 0.055, left + 0.02 * (age - 0.5)));

	vec2 w = p + (vec2(noise(p * 0.45), noise(p * 0.45 + 50.0)) - 0.5) * 1.3;      // traco de mao: nada bem reto
	// linhas de rumo, saindo da rosa dos ventos
	vec2 from = w - rose;
	float a = atan(from.y, from.x) / PI * 12.0;
	float rumb = (1.0 - smoothstep(0.12, 0.42, abs(fract(a + 0.5) - 0.5) / 12.0 * PI * length(from))) * smoothstep(17.0, 24.0, length(from));
	c = mix(c, INK, rumb * 0.22 * (0.4 + 0.6 * noise(p * 0.12)));

	// o que ja foi visto, com a borda de aquarela
	float known = texture(seen, p / seen_across + 0.5).r + 0.55 * (fbm(p * 0.16) - 0.5);
	float ink = smoothstep(0.38, 0.52, known);
	float rim = ink * (1.0 - smoothstep(0.50, 0.66, known));

	float s = shore(w);
	vec2 at = (w - shot.xy) / shot.zw + 0.5;
	bool on = at.x > 0.0 && at.y > 0.0 && at.x < 1.0 && at.y < 1.0;
	vec4 thing = on ? texture(things, at) : vec4(0.0);
	vec2 d = 0.42 / shot.zw;
	float edge = 0.0, lines = 0.0;
	if (on) {
		vec4 l = texture(things, at - vec2(d.x, 0)), r = texture(things, at + vec2(d.x, 0)), u = texture(things, at - vec2(0, d.y)), b = texture(things, at + vec2(0, d.y));
		edge = clamp(abs(l.a - r.a) + abs(u.a - b.a), 0.0, 1.0);
		vec3 grey = vec3(0.35, 0.45, 0.20);
		lines = smoothstep(0.10, 0.36, abs(dot(l.rgb - r.rgb, grey)) + abs(dot(u.rgb - b.rgb, grey))) * thing.a;
	}
	vec3 wash = c;
	// o mar: um banho de azul que some para longe e linhas que acompanham a costa
	float sea = 1.0 - smoothstep(-0.4, 0.4, s);
	wash = mix(wash, wash * vec3(0.60, 0.80, 0.80), sea * mix(0.30, 1.0, smoothstep(-26.0, 0.0, s)) * (0.65 + 0.5 * fbm(p * 0.08)));
	for (int i = 0; i < 3; i++) {
		float far = 2.4 + 2.7 * float(i) + 0.35 * float(i * i);
		float ring = 1.0 - smoothstep(0.10, 0.38, abs(s + far + 0.8 * (noise(p * 0.25) - 0.5)));
		wash = mix(wash, INK * vec3(0.9, 1.4, 1.5), ring * (0.46 - 0.12 * float(i)) * step(0.3, noise(p * 0.35 + float(i) * 9.0)));
	}
	// ondinhas desenhadas
	vec2 cell = floor(p / vec2(17.0, 11.0)), q = (fract(p / vec2(17.0, 11.0)) - 0.5) * vec2(17.0, 11.0);
	if (hash(cell) > 0.68 && s < -11.0) {
		q -= (vec2(hash(cell + 3.0), hash(cell + 8.0)) - 0.5) * 6.0;
		for (int i = 0; i < 2; i++) {
			vec2 z = q - vec2(float(i) * 1.7, float(i) * 1.5);
			float crest = z.y + 0.75 * abs(sin(z.x * 1.15));
			wash = mix(wash, INK, (1.0 - smoothstep(0.12, 0.34, abs(crest))) * (1.0 - smoothstep(2.0, 2.9, abs(z.x))) * 0.55);
		}
	}
	// a terra e tudo o que esta nela: as cores de verdade, em poucas manchas de aguada
	vec3 real = on ? textureLod(island, at, 1.0).rgb : vec3(0.7);
	vec3 paint = pow(max(real, vec3(0.0)), vec3(0.72));
	paint = mix(vec3(dot(paint, vec3(0.3, 0.5, 0.2))), paint, 0.85);
	paint = mix(paint, floor(paint * 6.0 + 0.5) / 6.0, 0.5);
	vec3 land = mix(c, c * paint * 1.55, 0.86) * mix(0.92, 1.10, fbm(p * 0.3 + 9.0));
	float solid = max(1.0 - sea, thing.a);
	wash = mix(wash, land, solid);
	wash = mix(wash, INK, lines * 0.42);
	wash = mix(wash, INK, edge * 0.62);
	wash = mix(wash, INK, (1.0 - smoothstep(0.22, 0.75, abs(s))) * 0.85 * (1.0 - thing.a));
	c = mix(c, wash, ink);
	c = mix(c, c * vec3(0.70, 0.62, 0.58), rim * 0.55);
	COLOR = vec4(c, smoothstep(0.0, 0.0016, left));
}
