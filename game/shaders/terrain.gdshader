shader_type spatial;
render_mode specular_disabled;
varying vec2 sky_at; // lugar no chao, para a sombra das nuvens (toon_light)

// COLOR.r = quanto ha de grama, COLOR.g = trilha, UV.x = rua calcada
#include "res://shaders/rain.gdshaderinc"
uniform vec3 sand : source_color = vec3(0.88, 0.70, 0.46);
uniform vec3 damp_sand : source_color = vec3(0.62, 0.50, 0.36);
uniform vec3 grass : source_color = vec3(0.40, 0.52, 0.20);
uniform vec3 path : source_color = vec3(0.70, 0.54, 0.36);
uniform vec4 blots[24];      // construcoes: xz do meio, meia largura e fundo (fundo < 0: circulo de raio z)
uniform vec2 plaza = vec2(1000.0);  // meio da praca
uniform vec2 blot_dirs[24];  // eixo da largura de cada uma, no chao

varying vec3 world;

#include "res://shaders/beach.gdshaderinc"

float hash(vec2 p) { // sem seno: o seno de numeros grandes deixava emendas quadradas no chao
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

// Calcamento: pedras de uns 45 cm com terra nas juntas e, na praca, aneis em volta da fonte com um meio-fio escuro.
// town: na saida da vila as pedras encolhem, afundam na terra e somem. bed: quanto e trilha; na beira tambem encolhem.
vec3 cobbles(vec2 cell, vec3 dirt, float town, float bed) {
	vec2 at = (cell + 0.5) / 14.0 - plaza;
	float r = length(at), gap, wear;
	vec2 id;
	float curb = 0.0;
	float firm = smoothstep(0.20, 0.95, town);
	if (r < 4.62) {
		float k = floor(r / 0.42), n = floor(2.0 * PI * (k + 0.5) * 0.42 / 0.52);
		float a = (atan(at.y, at.x) / (2.0 * PI) + 0.5) * n + hash(vec2(k, 5.0));
		float side = min(fract(a), 1.0 - fract(a)) * 2.0 * PI * r / n;
		gap = min(min(fract(r / 0.42), 1.0 - fract(r / 0.42)) * 0.42, side);
		id = vec2(mod(floor(a), n) + 300.0, k);
		curb = step(9.5, k);
		wear = step(gap, 0.085);
		gap = step(0.036, gap);
	} else {
		vec2 p = cell / 6.6, i = floor(p);
		float a = 9.0, b = 9.0;
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec2 n = i + vec2(float(x), float(y));
				float d = length(n + 0.5 + 0.55 * (vec2(hash(n), hash(n + 47.0)) - 0.5) - p);
				if (d < a) {
					b = a;
					a = d;
					id = n;
				} else if (d < b) {
					b = d;
				}
			}
		}
		float small = 0.16 + 0.42 * (1.0 - firm) * (0.6 + 0.8 * hash(id + 29.0)) + 0.22 * (1.0 - smoothstep(0.50, 0.85, bed));
		wear = step(b - a, small + 0.14);
		gap = step(small, b - a) * step(0.42, town + (hash(id + 83.0) - 0.5) * 0.75);
	}
	float tone = hash(id + 11.0);
	vec3 stone = mix(vec3(0.46, 0.43, 0.40), vec3(0.58, 0.52, 0.45), floor(tone * 3.99) / 3.0);
	stone *= (1.0 - 0.10 * wear) * (1.0 - 0.22 * curb);
	stone = mix(dirt, stone, 0.50 + 0.50 * firm);            // empoeirada perto da terra
	return mix(dirt * (1.0 - 0.14 * firm), stone, gap);
}

varying float close_by; // quanto falta para a construcao mais perto; longe delas o pixel nem faz a conta

// 1 encostado numa construcao, 0 a 1,4 m dela, negativo mais longe
float beside(vec2 wp) {
	float near = -100.0;
	for (int i = 0; i < 24; i++) {
		vec4 b = blots[i];
		if (b.z <= 0.0) continue;
		vec2 d = wp - b.xy;
		float s;
		if (b.w < 0.0) {
			s = length(d) - b.z;
		} else {
			vec2 e = abs(vec2(dot(d, blot_dirs[i]), dot(d, vec2(-blot_dirs[i].y, blot_dirs[i].x)))) - b.zw;
			s = length(max(e, 0.0)) + min(max(e.x, e.y), 0.0);
		}
		near = max(near, 1.0 - s / 1.4);
	}
	return near;
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	close_by = beside(world.xz);
}

// Cada pixel so calcula o chao que aparece nele: areia, calcada ou gramado.
void fragment() {
	sky_at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz;
	ROUGHNESS = 1.0;
	if (world.y < -2.2) { // a agua ja tapa tudo
		ALBEDO = damp_sand;
	} else {
		float gloss = 0.0;
		vec2 cell = floor(world.xz * 14.0); // pixels do chao, ~7 cm
		float fine = hash(cell);
		float mid = noise(cell * 0.2);
		float edge = (fine - 0.5) * 0.22 + (mid - 0.5) * 0.5;
		float rim = (fine - 0.5) * 0.20 + (mid - 0.5) * 0.20;  // beira das trilhas: granulado fino, sem mordidas
		// bordas de grama e trilha: recortadas em curvas largas, sem chuvisco nem ilhotas soltas
		float clean = (noise(cell * 0.09 + 60.0) - 0.5) * 0.30 + (noise(cell * 0.24 + 80.0) - 0.5) * 0.10;
		float road = step(0.5, COLOR.g + rim);  // beira granulada
		// chao pisado em volta das construcoes: o caminho das palafitas para onde ele comeca
		float k = 0.0;
		if (close_by > -0.8) { // vertices a 1 m: a folga cobre o que muda entre eles
			k = max(0.0, beside((cell + 0.5) / 14.0)) + (noise(cell * 0.3) - 0.5) * 0.2 + (fine - 0.5) * 0.12;
		}
		float trampled = step(0.55, k) * step(-0.05, world.y);
		// caminho das palafitas: so um rastro; COLOR.a leva ele da cor da trilha principal ate ficar fraco
		float faint = mix(0.8, 1.0, COLOR.a);
		float track = step(0.5, COLOR.b + rim) * (1.0 - trampled);
		// a emenda com a areia e granulada e passa por um meio-tom, mas sem ilhotas soltas
		float fray = clean * 0.6 + (fine - 0.5) * 0.10 + (mid - 0.5) * 0.08;
		float bare = 1.0 - max(road, track);  // nada de grama dentro da trilha
		float g = step(0.5, COLOR.r + fray) * bare;
		float thin = step(0.5, COLOR.r + fray + 0.07) * bare;  // grama rala, avancando na areia
		vec3 c = path;
		if (g < 0.5 && road < 0.5) {
			c = mix(damp_sand, sand, step(0.10, world.y + edge * 0.25));
			float dry = step(0.10, world.y + edge * 0.25);
			// areia: dunas rasas em tons largos, marolas de vento em manchas e areia grossa perto da agua
			float dune = noise(cell * 0.022) * 0.65 + noise(cell * 0.06 + 31.0) * 0.35;
			c *= 1.0 + dry * (0.055 * (step(0.56, dune) + step(0.68, dune)) - 0.045 * (step(dune, 0.42) + step(dune, 0.31)));
			float wind = sin((cell.x * 0.35 + cell.y * 0.94) * 0.62 + (noise(cell * 0.055) - 0.5) * 11.0);
			float breezy = smoothstep(0.50, 0.62, noise(cell * 0.030 + 77.0)) * dry;
			c *= 1.0 + breezy * (0.075 * step(0.55, wind) - 0.095 * step(wind, -0.62));
			float grit = noise(cell * 0.30 + 13.0);
			c = mix(c, c * vec3(0.84, 0.80, 0.80), step(0.80, grit) * (1.0 - smoothstep(0.20, 0.42, world.y)));
			// linha da mare: restinhos escuros que a onda mais alta deixou
			float line = abs(world.y - 0.19 - 0.07 * (noise(cell * 0.05 + 5.0) - 0.5));
			c = mix(c, vec3(0.42, 0.33, 0.22), step(line, 0.022) * step(0.60, noise(cell * 0.24 + 50.0)) * 0.75);
			if (world.y > -0.2 && world.y < 0.26) { // areia que a onda acabou de molhar
				vec2 q = cell / 14.0;
				float b = beat(q), t = fract(b);
				float top = -0.12 + reach(q, floor(b)), last = -0.12 + reach(q, floor(b) - 1.0);
				float here = world.y + (fine - 0.5) * 0.012;
				float after = smoothstep(0.36, 0.44, t);
				// brilho escuro que seca aos poucos, ate a proxima chegar
				float damp = max(step(here, top) * after * (1.0 - 0.55 * smoothstep(0.5, 1.0, t)), step(here, last) * 0.45 * (1.0 - smoothstep(0.0, 0.8, t)));
				c *= mix(vec3(1.0), vec3(0.80, 0.79, 0.84), damp);
				// fio de espuma esquecido onde ela parou
				float left = 1.0 - smoothstep(0.004, 0.011, abs(here - top + 0.008 + 0.012 * noise(q * 2.2)));
				left *= after * (1.0 - smoothstep(0.55, 0.95, t)) * smoothstep(0.30 + 0.45 * t, 0.42 + 0.45 * t, noise(q * 3.3 + floor(b)));
				c = mix(c, vec3(0.90, 0.93, 0.88), left * 0.75);
			}
		}
		c = mix(c, path, faint * track * (1.0 - road));
		if (UV.x >= 0.02 && bare < 0.5) {
			c = cobbles(cell, path, UV.x, max(COLOR.g, COLOR.b));
		}
		if (thin > 0.5) {
			// gramado: manchas largas, mais quentes no alto e mais frias perto da areia, e touceiras de tom em manchas medias
			float big = noise(cell * 0.016 + 200.0) * 0.75 + noise(cell * 0.045 + 300.0) * 0.25;
			float warmth = clamp((big - 0.5) * 3.0 + 0.5 + (world.y - 0.7) * 0.5, 0.0, 1.0);
			vec3 gc = mix(grass * vec3(0.80, 0.95, 1.12), grass * vec3(1.20, 1.12, 0.82), floor(warmth * 3.99) / 3.0);
			float clump = noise(cell * 0.11 + 400.0);
			gc *= 1.0 + 0.07 * step(0.66, clump) - 0.07 * step(clump, 0.30) + 0.04 * (noise(cell * 0.09) - 0.5);
			gc *= mix(0.9, 1.0, smoothstep(0.55, 0.85, COLOR.r));  // perto da areia, mais escuro
			c = mix(c, gc, max(g, thin * 0.45));
		}
		// em volta das construcoes: chao pisado e a sombra de contato, nos mesmos pixels
		c = mix(c, mix(c, path * 0.95, 0.6), trampled);
		c *= 1.0 - 0.10 * step(0.82, k) - 0.07 * step(0.97, k);
		c *= 0.95 + 0.09 * floor(fine * 3.0) / 2.0;
		if (wet > 0.0 && world.y > 0.12) {
			c = soak(c, 1.0, world.y);
			// pocas: nas baixadas da rua e da terra; crescem com a chuva e somem devagar. Contorno curvo, sem quinas
			vec2 wp = (cell + 0.5) / 14.0;
			vec2 bent = wp + 0.55 * vec2(noise(wp * 1.7 + 7.0) - 0.5, noise(wp * 1.7 + 61.0) - 0.5);
			float low = noise(bent * 0.62 + 120.0) * 0.62 + noise(bent.yx * 1.25 + 40.0) * 0.38;
			float soft = 1.0 - bare;
			float over = low - (0.655 + 0.25 * (1.0 - wet)) - 0.4 * (1.0 - soft);
			c *= 1.0 - 0.20 * step(-0.045, over);      // terra encharcada em volta
			float pool = step(0.0, over);
			if (pool > 0.0) {
				vec3 eye = normalize(CAMERA_POSITION_WORLD - world);
				float skim = pow(1.0 - clamp(eye.y, 0.0, 1.0), 1.5);
				float sway = noise(floor(world.xz * 28.0) / 28.0 * vec2(1.1, 3.4) + vec2(TIME * 0.35, TIME * 0.15));
				vec3 sky = vec3(0.36, 0.45, 0.53) * (sway > 0.62 ? 1.35 : sway > 0.45 ? 1.12 : 1.0);
				c = mix(c * vec3(0.50, 0.56, 0.62), sky, 0.38 + 0.45 * skim);
				c = mix(c, vec3(0.62, 0.70, 0.75), 0.30 * step(over, 0.012));     // a beirada pega luz
				gloss = 1.0;
				if (rain > 0.0 && distance(world, CAMERA_POSITION_WORLD) < 32.0) {
					c = mix(c, vec3(0.80, 0.87, 0.91), min(drop_rings(floor(world.xz * 28.0) / 28.0, TIME), 1.0) * 0.55);
				}
			}
			gloss = max(gloss, 0.30 * soft * wet);
		}
		ALBEDO = c;
		ROUGHNESS = 1.0 - gloss * 0.9;     // o brilho dos postes na agua: ver toon_light
	}
}

#include "res://shaders/toon_light.gdshaderinc"
