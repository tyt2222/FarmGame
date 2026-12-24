// O mar, em tres versoes (world.gd escolhe a de cada placa de agua):
//   water.gdshader        perto de barco, rastro, cardume, boia ou raio: tudo
//   water_quiet.gdshader  QUIET: nada disso por perto, entao nem pergunta
//   water_far.gdshader    FAR: as placas ate o horizonte, sem vertices no meio; as vagas saem em cada pixel
// A luz e calculada aqui (sun_light, bask), e nao pelo motor: o mar cobre a tela toda e so ela custava um terco do quadro.
#include "res://shaders/rain.gdshaderinc"
#include "res://shaders/grain.gdshaderinc"
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec3 shallow : source_color = vec3(0.36, 0.72, 0.66);
uniform vec3 deep : source_color = vec3(0.08, 0.30, 0.45);
uniform vec3 froth : source_color = vec3(0.90, 0.95, 0.92);

uniform mat4 to_boat = mat4(1.0);   // mundo -> barco (proa em +Z)
uniform mat4 to_ship = mat4(1.0);   // o mesmo para a traineira
uniform vec4 other_ships[3];        // as outras traineiras (amigos): x, z, seno e cosseno do rumo; 0 = nenhuma
uniform vec4 hug_at[5];             // cascos em que a agua se encosta: x, z, seno e cosseno do rumo
uniform vec4 hug_lay[5];            // a linha d'agua de cada um: altura no meio, quanto cai por metro em x e em z, e 1 = barco a remo, 2 = traineira
uniform bool ship_wake = false;     // o rastro e o da traineira, e nao o do barco a remo
uniform vec3 boat = vec3(0.0);      // posicao x e z do barco, e y = velocidade (m/s)
uniform vec4 wake_path[16];              // por onde a proa passou: x, z, idade (s), forca. 0 = agora

uniform vec4 fish_spots[6];      // cardumes: x, z, raio, forca (+2 em alto-mar)
uniform vec4 rings[3];           // circulos finos: mira da boia e ondinhas (x, z, raio, forca)

uniform vec4 fish_cells[6];      // a especie de cada cardume: recorte do vulto em fish_shade
uniform vec2 fish_sizes[6];      // comprimento do vulto (m) e quantos nadam
uniform vec4 fish_rare[6];       // o raro entre eles: comprimento (0 = nenhum), quao depressa, em que volta, 1 = de ouro

uniform vec4 hooked[4];          // peixe na linha ou rondando a boia, um por jogador: x, z, rumo, comprimento
uniform vec4 hooked_cell[4];
uniform float hooked_gold[4];    // 1 = de ouro
uniform float thrash[4];         // o quanto ele se debate: espuma em volta e um rastro atras
uniform vec2 hooked_look[4];     // quanto aparece e quao gordo esta
uniform sampler2D fish_shade : filter_nearest, repeat_disable, hint_default_black; // os vultos, um por especie (make_textures.py)

uniform sampler2D foam_map : filter_linear, repeat_disable, hint_default_black; // 1 encostado em pedras e estacas, 0 a 80 cm (shore.gd)
uniform float foam_span = 140.0;

uniform float swell_time = 0.0; // relogio das vagas de alto-mar, tambem do world.gd
uniform float sea_state = 0.4;   // 0 mar liso, 1 tempestade
uniform float storm = 0.0;       // tempestade de alto-mar (weather.gd)
uniform vec4 blasts[3];          // onde caiu raio: x, z, idade (s), forca (lightning.gd)
uniform vec3 haze : source_color = vec3(0.90, 0.88, 0.79); // cor do ceu no horizonte, onde o mar some (day_night.gd)
uniform vec2 center = vec2(0.0); // meio da malha detalhada (ela segue o jogador)

varying vec3 world;
uniform vec3 sun_dir = vec3(0.0, 1.0, 0.0);   // para onde esta o sol (ou a lua)
uniform vec3 sun_light = vec3(1.0);          // cor vezes forca, linear
uniform vec3 sky_light = vec3(0.3);          // a luz ambiente
uniform vec4 lamps_at[6];                    // lampioes perto da agua: x, y, z e alcance; 0 = nenhum
uniform vec4 lamps_glow[6];                  // cor vezes forca, e quanto cai com a distancia
#ifndef FAR
varying vec3 sea_v;                          // a vaga neste ponto: altura e inclinacao
#endif
varying float surge;            // 0 recuada, 1 no ponto mais alto

#include "res://shaders/beach.gdshaderinc"

float hash(vec2 p) { // sem seno: continua igual longe da origem
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	return grain_at(p);
}

// meia largura do casco na linha d'agua (ver half_breadth em tools/build_boat.py)
float hull(float z) {
	return 0.040 + 0.435 * (1.0 - pow(min(abs(z) / 1.40, 1.0), 2.4));
}

// o mesmo na traineira (half em trawler.gd), um pouco por dentro do costado
float ship_hull(float z) {
	float t = -z / 3.0;
	return 1.56 * (1.0 - pow(max(0.0, (-0.1 - t) / 0.9), 3.0) - 0.17 * pow(max(0.0, (t + 0.1) / 1.1), 2.6)) * 0.93 - 0.04;
}

// rastro da traineira: agua batida que se alarga e se desfaz atras da popa, uma onda fina de cada lado e espuma no costado
float big_wake(vec2 p, float near, float back, float age, float force, float lace) {
	float old = clamp(age / 5.5, 0.0, 1.0);
	float wide = mix(0.85, 1.75, sqrt(old));
	float fine = noise(p * 1.9 + 13.0) * 0.55 + lace * 0.45;       // manchas largas, sem granulado
	float body = 1.0 - smoothstep(wide * 0.45, wide, near + 0.35 * (noise(p * 1.4) - 0.5));
	float churn = body * smoothstep(0.34 + 0.36 * old, 0.52 + 0.36 * old, fine) * mix(0.62, 0.25, old);
	float veil = body * 0.12;                                    // a agua fica mais clara por onde ele passou
	float rim = abs(near - 1.25 - 0.26 * back) / (0.10 + 0.035 * back);
	float arm = (1.0 - smoothstep(0.5, 1.0, rim + 0.5 * (lace - 0.5))) * (1.0 - smoothstep(3.0, 9.0, back)) * 0.38;
	float trail = max(max(churn, veil), arm) * (1.0 - smoothstep(0.55, 1.0, old)) * force * step(near, 8.0);
	// junto do casco: grossa na proa, um fio nos lados
	vec2 s = (to_ship * vec4(p.x, 0.0, p.y, 1.0)).xz;
	float out_ = abs(s.x) - ship_hull(clamp(s.y, -2.9, 2.9)) + max(0.0, abs(s.y) - 2.95) * 1.5;
	float bow = smoothstep(-0.5, 2.6, s.y);
	float skirt = 1.0 - smoothstep(0.4, 1.0, (out_ + 0.12 * (lace - 0.5)) / mix(0.12, 0.42, bow));
	return max(trail, skirt * mix(0.45, 0.9, bow) * smoothstep(0.22, 0.40, fine) * wake_path[0].w);
}

// uma vaga: crista mais pontuda que a cava. x = altura, yz = quanto ela sobe por metro
vec3 wave(vec2 q, vec2 dir, float len, float speed, float phase) {
	float k = 2.0 * PI / len, at = dot(q, dir) * k - swell_time * speed + phase;
	float up = max(0.5 + 0.5 * sin(at), 0.0001), most = pow(up, 0.6);
	return vec3(2.0 * up * most - 0.78, 1.6 * most * cos(at) * k * dir);
}

// quanto da tempestade chega aqui: nada perto da ilha
float gale(float off) {
	return storm * smoothstep(0.25, 0.62, off);
}

// a onda redonda que sai de onde o raio caiu, e o buraco que ele abre
float blast_wave(vec2 q) {
	float h = 0.0;
	for (int i = 0; i < 3; i++) {
		if (blasts[i].w > 0.0) {
			float r = distance(q, blasts[i].xy), a = blasts[i].z;
			float ring = (r - 1.5 - 6.5 * a) / 1.6;
			h += blasts[i].w * (1.1 * exp(-ring * ring - a * 0.75) - 1.3 * exp(-r * r * 0.25 - a * 4.0));
		}
	}
	return h;
}

// altura das vagas de alto-mar (m) e a inclinacao em x e z. A mesma conta esta em world.gd, para o barco boiar nelas
// off: quanto ja e alto-mar. As vagas longas chegam primeiro perto da ilha; as curtas, so la fora
vec3 swell(vec2 at, float off) {
	vec2 bend_ = vec2(at.y * 0.071 + at.x * 0.023, at.x * 0.053 - at.y * 0.031);
	vec2 q = at + 3.0 * sin(bend_); // entorta: nada de grade
	vec3 h = 0.10 * wave(q, vec2(0.62, 0.785), 19.7, 1.15, 0.6)
		+ 0.14 * wave(q, vec2(0.80, 0.60), 13.0, 1.45, 0.0)
		+ 0.09 * smoothstep(0.0, 0.5, off) * wave(q, vec2(0.96, 0.28), 8.3, 1.80, 1.7)
		+ 0.055 * smoothstep(0.15, 0.7, off) * wave(q, vec2(0.45, 0.893), 5.7, 2.15, 4.1)
		+ 0.032 * smoothstep(0.3, 0.9, off) * wave(q, vec2(0.98, -0.199), 3.9, 2.60, 2.3);
	float group = 0.75 + 0.25 * sin(q.x * 0.11 + q.y * 0.047 - swell_time * 0.3); // vem em series
	h *= group * off * mix(0.4, 4.0, sea_state);
	float k = gale(off);
	if (k > 0.0) { // as montanhas de agua da tempestade, de tres rumos
		h += k * (0.85 + 0.15 * sin(q.x * 0.05 - q.y * 0.03 + swell_time * 0.21)) * (1.15 * wave(q, vec2(0.80, 0.60), 38.0, 1.25, 0.4)
			+ 0.62 * wave(q, vec2(0.35, 0.937), 23.0, 1.62, 2.1)
			+ 0.32 * wave(q, vec2(0.98, 0.199), 12.5, 2.15, 5.0)
			+ 0.14 * wave(q, vec2(0.60, -0.80), 7.5, 2.75, 1.0));
	}
	vec2 c = 3.0 * cos(bend_);       // a inclinacao de volta para antes de entortar
	return vec3(h.x, h.y * (1.0 + 0.023 * c.x) + h.z * 0.053 * c.y, h.y * 0.071 * c.x + h.z * (1.0 - 0.031 * c.y));
}

// 0 no mar calmo em volta da ilha, 1 no alto-mar. A borda e torta para nao desenhar um circulo
float open_sea(vec2 q) {
	float r = length(q) + 7.0 * sin(q.x * 0.11 + q.y * 0.05) + 5.0 * sin(q.y * 0.17 - q.x * 0.07);
	return smoothstep(42.0, 155.0, r);
}

// Junto do casco a agua acompanha a linha d'agua dele, que se inclina com o barco: assim o recorte do fundo fica sempre
// debaixo do costado e nenhuma vaga passa por dentro. Mais longe ela volta aos poucos a ser a vaga.
float hug(vec3 p) {
	float y = p.y;
	for (int i = 0; i < 5; i++) {
		float kind = hug_lay[i].w;
		if (kind < 0.5) {
			continue;
		}
		vec2 far = p.xz - hug_at[i].xy;
		vec2 q = vec2(far.x * hug_at[i].w - far.y * hug_at[i].z, far.x * hug_at[i].z + far.y * hug_at[i].w);
		vec2 half_ = kind > 1.5 ? vec2(1.2, 2.5) : vec2(0.3, 1.1);
		float gap = length(max(abs(q) - half_, vec2(0.0)));
		float near = kind > 1.5 ? 1.0 - smoothstep(1.3, 4.2, gap) : 1.0 - smoothstep(0.9, 2.2, gap);
		y = mix(y, hug_lay[i].x + dot(far, hug_lay[i].yz), near);
	}
	return y;
}

// a luz que chega na agua: a mesma conta de toon_light
vec3 bask(vec3 at, vec3 n) {
	float w = clamp((dot(n, sun_dir) + 0.55) / 1.55, 0.0, 1.0);
	w = mix(w, smoothstep(0.10, 0.80, w), 0.35);
	vec3 sum = sky_light + sun_light * w * sun_through(at.xz, TIME);
	for (int i = 0; i < 6; i++) {
		float reach_ = lamps_at[i].w;
		if (reach_ <= 0.0) {
			break;
		}
		vec3 to = lamps_at[i].xyz - at;
		float far = length(to), k = far / reach_;
		if (k < 1.0) {
			float fall = 1.0 - k * k * k * k;
			float l = clamp((dot(n, to / far) + 0.55) / 1.55, 0.0, 1.0);
			sum += lamps_glow[i].rgb * mix(l, smoothstep(0.10, 0.80, l), 0.35) * fall * fall * pow(max(far, 0.0001), -lamps_glow[i].w);
		}
	}
	return sum;
}

// 1 dentro do vulto. q: 0 na boca a 1 na cauda, e o lado, em comprimentos do peixe
float fish_shape(vec2 q, vec4 cell) {
	if (q.x < 0.0 || q.x > 1.0 || abs(q.y) > 0.24) {
		return 0.0;
	}
	return step(0.5, textureLod(fish_shade, cell.xy + cell.zw * vec2(q.x, 0.5 - q.y * 2.0), 0.0).r);
}

// o de ouro: um fundo dourado e um brilho que corre da boca ao rabo
float gilded(float along) {
	float run = fract(along * 0.6 - TIME * 0.45);
	return 0.34 + 0.60 * smoothstep(0.72, 0.80, run) * (1.0 - smoothstep(0.92, 1.0, run));
}


void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	surge = surge_at(fract(beat(world.xz)));
	// longe da ilha o vai e vem da praia da lugar as vagas
	float off = open_sea(world.xz);
	vec3 sea_ = swell(world.xz, off);
#ifndef FAR
	sea_v = sea_;
#endif
	float lift = (off < 1.0 ? beach_level(world.xz, to_sea(world.xz)) * (1.0 - off) : 0.0) + sea_.x + blast_wave(world.xz);
	// na borda da malha a agua fica plana, para emendar sem fresta com a agua distante
	vec2 away = abs(world.xz - center);
	lift *= 1.0 - smoothstep(52.0, 59.5, max(away.x, away.y));
#ifndef QUIET
	lift = hug(world + vec3(0.0, lift, 0.0)) - world.y;
#endif
	VERTEX.y += lift;
	world.y += lift;
}

void fragment() {
#ifndef QUIET
	vec2 b = (to_boat * vec4(world, 1.0)).xz;
	if (abs(b.y) < 1.40 && abs(b.x) < hull(b.y)) {
		discard; // dentro do casco nao ha agua
	}
	vec2 s = (to_ship * vec4(world, 1.0)).xz;
	if (abs(s.y) < 2.97 && abs(s.x) < ship_hull(s.y)) {
		discard;
	}
	for (int i = 0; i < 3; i++) {
		vec4 o = other_ships[i];
		vec2 q = world.xz - o.xy;
		q = vec2(q.x * o.w - q.y * o.z, q.x * o.z + q.y * o.w);
		if (o.z * o.z + o.w * o.w > 0.5 && abs(q.y) < 2.97 && abs(q.x) < ship_hull(q.y)) {
			discard;
		}
	}
#endif
	vec3 floor_pos = world;
	floor_pos.y = world.y - 10.0; // nada atras: mar fundo
#ifdef QUIET
	bool ground = max(abs(world.x), abs(world.z)) < 72.0; // fora do terreno e tudo fundo
#else
	bool ground = true;
#endif
	float behind = ground ? textureLod(depth_tex, SCREEN_UV, 0.0).r : 0.0;
	if (behind > 0.0) {
		vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, behind, 1.0);
		floor_pos = (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0)).xyz;
	}
	float d = max(0.0, world.y - floor_pos.y);
	float detail = 1.0 - smoothstep(25.0, 70.0, distance(world, CAMERA_POSITION_WORLD)); // longe, os miudos somem
	vec2 p = floor(world.xz * 14.0) / 14.0; // mesmos pixels do chao

	// renda de espuma: manchas quebradas que escorrem devagar
	float lace = noise(p * 3.1 + vec2(TIME * 0.25, -TIME * 0.18)) * 0.6 + noise(p * 7.3 - TIME * 0.3) * 0.4;
	float foam = 0.0, swell_lit = 0.0;
	float so = to_sea(p);
	if (so < 11.0) { // praia
		// a lingua termina em recortes redondos, nao na linha reta da malha
		d = max(0.0, d - (1.0 - smoothstep(0.5, 2.5, so)) * (0.036 * noise(p * 0.9 + vec2(TIME * 0.10, 3.0)) + 0.012 * noise(p * 2.7 - TIME * 0.15)));
		float c = beat(p);
		float t = fract(c), t2 = fract(c + 0.5);
		float lead = reach(p, floor(c)) * surge_at(t), late = 0.42 * reach(p.yx, floor(c + 0.5)) * surge_at(t2);
		float age = lead > late ? t : t2;                      // a onda que esta por cima neste ponto
		float fresh = 1.0 - smoothstep(0.30, 0.50, age);      // 1 subindo, 0 voltando
		// teia: vai e volta com a agua e abre buracos ate sumir
		float web = 0.0;
		if (so < 7.5 || d < 0.36) { // mais fora ela nao aparece
			vec2 uphill = vec2(to_sea(p + vec2(0.5, 0.0)) - to_sea(p - vec2(0.5, 0.0)), to_sea(p + vec2(0.0, 0.5)) - to_sea(p - vec2(0.0, 0.5)));
			vec2 w = p + uphill / max(length(uphill), 0.01) * max(lead, late) * 7.0;
			w += 0.35 * vec2(noise(p * 1.3 + TIME * 0.15), noise(p * 1.3 + 40.0 - TIME * 0.12));
			web = (1.0 - abs(2.0 * noise(w * 1.7) - 1.0)) * 0.62 + (1.0 - abs(2.0 * noise(w * 4.1 + 9.0) - 1.0)) * 0.38;
		}
		// lingua na areia: borda grossa e fofa subindo, fio fino na volta
		float lip = mix(0.018, 0.030 + 0.065 * lace, fresh);
		float edge = 1.0 - smoothstep(lip * 0.7, lip + 0.012, d);
		float holes = mix(0.50, 0.94, smoothstep(0.15, 0.95, age));
		float sheet = smoothstep(holes, holes + 0.07, web) * (1.0 - smoothstep(0.10, 0.36, d)) * step(so, 3.5);
		edge *= mix(1.0, smoothstep(0.40, 0.56, web), smoothstep(0.014, 0.030, d)); // so o fio da frente e cheio
		foam = max(edge * mix(0.55, 0.92, fresh), sheet * 0.62) * smoothstep(0.0, 0.004, d);
		// cristas: rolo branco na frente e renda que fica para tras
		for (int k = 0; k < 2; k++) {
			float ck = c + 0.5 * float(k);
			float b2 = from_crest(so, ck) + (lace - 0.5) * 0.5;
			float strong = crest_size(k == 0 ? p : p.yx, floor(ck + so / GAP + 0.5)) * (k == 0 ? 1.0 : 0.7);
			float breaks = smoothstep(0.30, 0.75, strong + 0.35 * (1.0 - smoothstep(1.0, 5.0, so))) * (1.0 - smoothstep(3.5, 7.5, so)) * smoothstep(-0.5, 0.4, so);
			float roll = smoothstep(-0.34, -0.22, b2) * (1.0 - smoothstep(0.02, 0.34, b2));
			float behind_it = smoothstep(0.1, 0.4, b2) * (1.0 - smoothstep(0.8, 3.0, b2));
			float torn = 0.60 + 0.28 * smoothstep(0.4, 3.0, b2);
			foam = max(foam, breaks * max(roll * smoothstep(0.22, 0.42, lace) * 0.85, behind_it * smoothstep(torn, torn + 0.08, web) * 0.55));
		}
		swell_lit = crest(p, so, c) + 0.5 * crest(p.yx, so, c + 0.5);
	}
	// pedras e estacas: um colar de espuma que incha com a onda e um aro que se solta dele e some
	vec2 fp = floor(world.xz * 28.0) / 28.0; // pixel mais fino que o do chao
	float touch = texture(foam_map, fp / foam_span + 0.5).r;
	if (touch > 0.0) {
		float gap = (1.0 - touch) * 0.8;  // metros ate a pedra
		float bite = noise(fp * 5.0 + vec2(TIME * 0.35, -TIME * 0.28));
		float collar = 1.0 - smoothstep(-0.02, 0.06, gap - 0.015 - 0.10 * (0.4 + surge) * bite);
		collar *= smoothstep(0.22, 0.46, bite + 0.25 * touch * touch);
		float out_t = fract(clock / PERIOD * 2.0 + 0.3 * noise(world.xz * 0.5));
		float ripple = 1.0 - smoothstep(0.015, 0.05, abs(gap - 0.14 - 0.50 * out_t));
		ripple *= smoothstep(0.38, 0.62, bite) * (1.0 - out_t);
		foam = max(foam, max(collar * 0.62, ripple * 0.40));
	}
	// cardumes: espuma rendada em volta, fervura e bolhas no pixel da agua, e o cardume nadando junto em roda.
	// w = forca (0..1) + 2 se for de alto-mar (maior, mais escuro, peixe grande)
	float school = 0.0, shade = 0.0, gild = 0.0;
#ifndef QUIET
	for (int i = 0; i < 6; i++) {
		vec2 c = fp - fish_spots[i].xy;
		float r = length(c), big = fish_spots[i].z;
		float offshore = step(1.5, fish_spots[i].w);
		float on = fish_spots[i].w - 2.0 * offshore;
		float calm = 1.0; // com um na isca, os outros somem
		if (on <= 0.0 || r > big + 0.7) {
			continue;
		}
		for (int h = 0; h < 4; h++) {
			calm *= hooked[h].w > 0.0 && distance(hooked[h].xy, fish_spots[i].xy) < big + 2.5 ? 0.0 : 1.0;
		}
		foam *= mix(1.0, step(big + 0.25, r), on); // a espuma da praia nao passa por cima do cardume
		float a = atan(c.y, c.x);
		float fi = float(i) * 9.0;
		// aro: renda de espuma que vai e volta, com buracos, em dois tons como a da praia
		float edge_r = big + 0.07 * sin(a * 5.0 + TIME * 1.1 + fi) + 0.05 * sin(a * 3.0 - TIME * 0.8) + 0.04 * sin(TIME * 1.9 + fi);
		float lace = noise(vec2(a * big * 4.0, r * 5.0) + vec2(TIME * 0.4, fi));
		float band = abs(r - edge_r);
		school = max(school, step(band, 0.05 + 0.05 * lace) * step(0.42, lace) * 0.62 * on);
		school = max(school, step(band, 0.13) * step(0.66, lace) * 0.30 * on);
		// fervura: pontinhos que correm pela agua dentro do cardume
		float boil = noise(fp * 7.0 + vec2(TIME * 0.9, -TIME * 0.7) + fi);
		school = max(school, step(0.87, boil) * step(r, big * 0.85) * 0.30 * on * calm);
		// fundo mais escuro, em degraus
		shade = max(shade, floor((1.0 - smoothstep(0.25, 1.0, r / big)) * 3.0) / 3.0 * mix(0.16, 0.24, offshore) * on);
		// bolhas: nascem, incham e estouram num aro (no pixel da agua)
		for (int k = 0; k < 7; k++) {
			float id = float(i * 17 + k);
			float cycle = TIME / (1.0 + 0.9 * hash(vec2(id, 3.7))) + hash(vec2(id, 1.3));
			float t = fract(cycle);
			vec2 seed = vec2(id * 7.31, mod(floor(cycle), 289.0) * 3.17);
			vec2 at = vec2(cos(hash(seed) * TAU), sin(hash(seed) * TAU)) * sqrt(hash(seed + 11.0)) * big * 0.75;
			float e = length(c - at);
			float pop = step(0.72, t);
			float size = mix(mix(0.04, 0.08, t / 0.72), 0.08 + 0.30 * (t - 0.72), pop);
			float rim = step(abs(e - size), 0.022);
			float fill = step(e, size) * 0.30 * (1.0 - pop);
			float fade = step(0.08, t) * (1.0 - step(0.93, t));
			school = max(school, max(rim * mix(0.75, 0.45, pop), fill) * fade * on * mix(0.35, 1.0, calm));
		}
		// cardume: os peixes nadam juntos em roda, cada um com seu balanco; de vez em quando um vira e brilha
		int n = offshore > 0.5 ? 7 : 6;
		n = int(fish_sizes[i].y);
		float turn = TIME * mix(0.55, 0.38, offshore) + fi;
		for (int f = 0; f < 7; f++) {
			if (f >= n) break;
			float ff = float(f);
			bool odd = f == 0 && fish_rare[i].x > 0.0;
			float len = odd ? fish_rare[i].x : fish_sizes[i].x;
			float own = turn * (odd ? fish_rare[i].y : 1.0) - ff * TAU / float(n) + 0.15 * sin(TIME * 0.7 + ff * 2.3);
			float orbit = big * ((odd ? fish_rare[i].z : 0.30 + 0.38 * fract(ff * 0.618)) + 0.04 * sin(TIME * 0.9 + ff));
			vec2 pos = vec2(cos(own), sin(own)) * orbit;
			vec2 ahead = vec2(-sin(own), cos(own));
			vec2 d2 = c - pos;
			vec2 q = vec2(0.5 - dot(d2, ahead) / len, dot(d2, vec2(-ahead.y, ahead.x)) / len);
			q.y += 0.06 * sin(TIME * 10.0 + ff * 1.7 - q.x * 5.0) * smoothstep(0.35, 1.0, q.x);
			float fish = fish_shape(q, fish_cells[i]);
			shade = max(shade, fish * mix(0.72, 0.84, offshore) * on * calm);
			float flash = step(0.985, sin(TIME * 1.3 + ff * 2.9 + fi)) * fish * step(abs(q.x - 0.4), min(0.22, 0.12 / len)) * (odd ? 0.0 : 1.0);
			school = max(school, flash * 0.85 * on * calm);
			gild = max(gild, odd ? fish * gilded(q.x) * fish_rare[i].w * on * calm : 0.0);
		}
	}
	for (int h = 0; h < 4; h++) { // peixe fisgado: sombra presa pela boca, rabo batendo
		if (hooked[h].w <= 0.0) {
			continue;
		}
		vec2 ahead = vec2(sin(hooked[h].z), cos(hooked[h].z));
		vec2 d2 = fp - hooked[h].xy;
		float long = hooked[h].w;
		vec2 q = vec2(-dot(d2, ahead), dot(d2, vec2(-ahead.y, ahead.x))) / long;
		if (hooked_cell[h].x < 0.4 || hooked_cell[h].y < 0.6) { // o bau nao abana o rabo
			q.y += 0.08 * sin(TIME * 12.0 - q.x * 6.0) * smoothstep(0.3, 1.0, q.x);
		}
		q.y /= hooked_look[h].y;
		shade = max(shade, fish_shape(q, hooked_cell[h]) * hooked_look[h].x);
		gild = max(gild, fish_shape(q, hooked_cell[h]) * hooked_look[h].x * gilded(q.x) * hooked_gold[h]);
		// a briga: agua batida em volta da boca e do rabo, e dois riscos que se abrem para tras
		float gone = -dot(d2, ahead), beside_ = abs(dot(d2, vec2(-ahead.y, ahead.x)));
		if (thrash[h] > 0.0 && abs(gone) < 3.4 && beside_ < 2.0) {
			float froth_ = noise(fp * 5.5 + vec2(TIME * 1.7, -TIME * 1.3)) * 0.6 + lace * 0.4;
			float boil = 1.0 - smoothstep(0.20, 0.40 + 0.55 * thrash[h], length(d2 + ahead * 0.15) + 0.22 * (lace - 0.5));
			float streak = 1.0 - smoothstep(0.03, 0.11 + 0.05 * max(gone, 0.0), abs(beside_ - 0.10 - 0.30 * max(gone, 0.0)));
			streak *= smoothstep(-0.05, 0.25, gone) * (1.0 - smoothstep(0.6 + 1.0 * thrash[h], 1.2 + 2.0 * thrash[h], gone));
			foam = max(foam, boil * smoothstep(0.66 - 0.34 * thrash[h], 0.78 - 0.32 * thrash[h], froth_) * 0.90);
			foam = max(foam, streak * smoothstep(0.34, 0.52, froth_) * (0.25 + 0.55 * thrash[h]));
		}
	}
	for (int i = 0; i < 3; i++) {
		float r = abs(distance(fp, rings[i].xy) - rings[i].z);
		school = max(school, (1.0 - smoothstep(0.015, 0.055, r)) * rings[i].w * 0.5);
	}
	// esteira: fica na agua, por onde o barco passou. Dois riscos que se abrem e um borbulhar no meio
	float near = 9.0, back = 0.0, age = 0.0, force = 0.0, along = 0.0;
	bool by_wake = distance(p, wake_path[0].xy) < (ship_wake ? 26.0 : 7.0); // mais longe que isso a esteira ja sumiu
	for (int i = 0; i < 15 && by_wake; i++) {
		vec2 a = wake_path[i].xy;
		vec2 ab = wake_path[i + 1].xy - a;
		float len = length(ab);
		if (len < 0.001) {
			continue;
		}
		float h = dot(p - a, ab) / (len * len);
		if (along > 0.0 || h >= 0.0) { // nada a frente da proa
			h = clamp(h, 0.0, 1.0);
			float side = length(p - a - ab * h);
			if (side < near) {
				near = side;
				back = along + h * len;
				age = mix(wake_path[i].z, wake_path[i + 1].z, h);
				force = mix(wake_path[i].w, wake_path[i + 1].w, h);
			}
		}
		along += len;
	}
	if (ship_wake && by_wake) {
		foam = max(foam, big_wake(p, near, back, age, force, lace));
	}
	force *= ship_wake ? 0.0 : 1.0;
	float arm = 1.0 - smoothstep(0.03, 0.13 + 0.03 * back, abs(near - 0.16 - 0.30 * back));
	float churn = (1.0 - smoothstep(0.1, 0.45, near)) * smoothstep(2.3, 2.8, back) * 0.8;
	float wake = max(arm, churn) * (1.0 - smoothstep(1.5, 4.6, back)) * (1.0 - smoothstep(0.9, 2.0, age)) * force;
	foam = max(foam, wake * smoothstep(0.30, 0.62, lace) * 0.75);
#endif

	vec3 water = mix(shallow, deep, smoothstep(0.1, 1.6, d));
	// a crista pega luz; dois tons chapados, como no alto-mar
	water = mix(water, mix(shallow, froth, 0.30), (smoothstep(0.30, 0.38, swell_lit) + smoothstep(0.62, 0.70, swell_lit)) * 0.16);
	// ---- mar aberto, no mesmo pixel e na mesma renda da espuma da praia
	float off = open_sea(p);
	float open = smoothstep(0.45, 1.7, d);
	float relief = open;
	vec2 slope = vec2(0.0);
	float crest_foam = 0.0, breaking = 0.0;
	vec3 deep_now = deep;
	if (off > 0.0 && open > 0.0) { // no raso e no mar calmo nada disto aparece
		// relevo: a cor sai da propria altura e inclinacao da vaga, em tons chapados
		float size = mix(0.4, 4.0, sea_state);
#ifdef FAR
		vec3 sea = swell(p, off);
#else
		vec3 sea = sea_v; // vem dos vertices, corrigida para o canto do pixel do chao
		sea.x += dot(sea.yz, p - world.xz);
#endif
		float height_m = sea.x;
		slope = sea.yz;
		// o desenho aparece ja nas vagas baixinhas, mas suave; ganha contraste e borda dura para fora
		float rough = gale(off);
		float hn = height_m / mix(0.28 * size * pow(max(off, 0.001), 0.7), 1.7, rough);
		float state = max(sea_state, rough);
		water = mix(water, vec3(0.035, 0.125, 0.165), 0.62 * rough);      // verde-chumbo
		deep_now = mix(deep, vec3(0.03, 0.105, 0.145), 0.75 * rough);
		float ink = relief * smoothstep(0.0, 0.75, off);
		float soft = mix(0.26, 0.03, smoothstep(0.0, 0.7, off));
		float grain = (noise(p * 4.0 + swell_time * 0.35) - 0.5) * detail * off;
		float tone = hn * 0.5 + grain * 0.25;
		water = mix(water, deep_now * 0.72, ink * (1.0 - smoothstep(-0.26 - soft, -0.26 + soft, tone)));
		water = mix(water, mix(deep_now, vec3(0.13, 0.40, 0.57), 0.40), ink * smoothstep(0.15 - soft, 0.15 + soft, tone));
		water = mix(water, mix(deep_now, vec3(0.13, 0.40, 0.57), mix(0.80, 0.55, rough)), ink * smoothstep(0.45 - soft, 0.45 + soft, tone));
		// a face virada para o sol clareia, a outra escurece
		vec3 n = normalize(vec3(-slope.x, 1.0, -slope.y));
		float lit = dot(n, vec3(0.567, 0.695, 0.443)) - 0.695 + grain * 0.08;
		water = mix(water, deep_now * 0.66, ink * smoothstep(0.05, 0.07 + soft * 0.3, -lit) * 0.55);
		water = mix(water, shallow, ink * smoothstep(0.12, 0.14 + soft * 0.3, lit) * 0.10);
		float run = dot(p, vec2(0.8, 0.6)), across = dot(p, vec2(-0.6, 0.8));
		// carneirinhos: riscos curtos de espuma no alto das cristas, atravessados ao vento
		breaking = smoothstep(0.78 - 0.34 * state, 0.92 - 0.34 * state,
			noise(p * 0.19 + vec2(swell_time * 0.11, -swell_time * 0.07))) * relief;
		float streak = noise(vec2(run * 2.4 - swell_time * 1.6, across * 0.7));
		crest_foam = smoothstep(0.75 - 0.35 * state, 0.95 - 0.35 * state, hn) * smoothstep(0.58, 0.70, streak);
		if (rough > 0.0) {
			// a crista arrebenta em manchas brancas e deixa veus de espuma compridos, no rumo do vento
			float torn = noise(p * vec2(0.55, 0.8) + vec2(-swell_time * 0.5, swell_time * 0.2)) * 0.6 + lace * 0.4;
			crest_foam = max(crest_foam, rough * smoothstep(0.42, 0.62, hn) * smoothstep(0.46, 0.56, torn));
			breaking = max(breaking, rough);
			float veil = noise(vec2(across * 0.9 + 1.5 * noise(p * 0.35), run * 0.16 - swell_time * 0.25));
			foam = max(foam, rough * smoothstep(0.62, 0.80, veil) * smoothstep(0.36, 0.56, lace) * 0.30);
		}
	}
	// os mesmos reflexos no mar todo, curtos e esparsos, que acendem e apagam
	float spot = noise(p * vec2(0.9, 2.6) + vec2(TIME * 0.12, TIME * 0.2)) * noise(p * vec2(0.7, 1.9) - TIME * 0.15);
	water = mix(water, froth, smoothstep(0.55, 0.75, spot) * 0.14);
	foam = max(foam, crest_foam * breaking * smoothstep(0.25, 0.55, lace) * mix(0.3, 0.7, detail));
	if (rain > 0.0) {
		water = mix(water, vec3(dot(water, vec3(0.3, 0.5, 0.2))) * vec3(0.92, 1.02, 1.08), 0.28 * rain);     // sem sol o mar perde a cor
		float eye = distance(world, CAMERA_POSITION_WORLD);
		if (eye < 32.0) {
			float ring = drop_rings(fp, TIME) * (1.0 - smoothstep(16.0, 32.0, eye));
			water = mix(water, froth, min(ring, 1.0) * 0.36);
		}
	}
#ifndef QUIET
	for (int i = 0; i < 3; i++) { // o raio: um caldo branco que se abre e se desfaz, e a espuma na onda que sai dele
		if (blasts[i].w > 0.0) {
			float r = distance(p, blasts[i].xy), a = blasts[i].z;
			float left = 1.0 - smoothstep(2.0, 7.0, a);
			float disc = 1.0 - smoothstep(0.7, 1.0, r / (1.8 + 2.4 * sqrt(a)) + 0.5 * (lace - 0.5));
			foam = max(foam, disc * smoothstep(0.18 + 0.10 * a, 0.30 + 0.10 * a, lace) * left * 0.95);
			float ring = abs(r - 1.7 - 6.5 * a) / (0.35 + 0.25 * a);
			foam = max(foam, (1.0 - smoothstep(0.6, 1.0, ring)) * smoothstep(0.35, 0.50, lace) * exp(-a * 0.9) * 0.8);
		}
	}
#endif
	vec3 face = normalize(vec3(-slope.x * relief * 0.5, 1.0, -slope.y * relief * 0.5));
	water = mix(water, deep * 0.35, shade);
	water = mix(water, vec3(1.0, 0.66, 0.12), gild);
	water = mix(water, froth, school);
	ALBEDO = mix(water, froth, foam);
	// lamina rasa quase transparente sobre a areia
	ALPHA = max(mix(0.25, 1.0, smoothstep(0.0, 1.2, d)) * smoothstep(0.0, 0.02, d), foam);
	ALPHA = max(ALPHA, max(shade, school));
	vec3 bright = ALBEDO * bask(world, face);
	// sol baixo: o mar pega a cor do ceu e um caminho de lascas douradas vai ate ele
	float low = (1.0 - smoothstep(0.16, 0.46, sun_dir.y)) * smoothstep(0.02, 0.25, max(sun_light.r, sun_light.g)) * (1.0 - rain);
	if (low > 0.0) {
		vec3 look_ = world - CAMERA_POSITION_WORLD;
		float far_ = length(look_.xz);
		vec2 to_sun = normalize(sun_dir.xz);
		float graze = far_ / max(length(look_), 0.01);                       // deitada, a agua espelha mais
		float ahead_ = dot(look_.xz, to_sun) / max(far_, 0.01);
		float clear = low * smoothstep(0.15, 0.9, d) * (1.0 - foam) * (1.0 - shade);
		bright = mix(bright, haze * 0.85, clear * (0.06 + 0.24 * graze * graze) * smoothstep(-0.6, 1.0, ahead_));
		vec2 lane = vec2(dot(p, vec2(-to_sun.y, to_sun.x)), dot(p, to_sun));  // atravessado e no rumo do sol
		// longe, lascas maiores: nada de chuvisco. Duas medidas que se trocam aos poucos, cada uma parada no lugar
		float chip = noise(lane * vec2(1.1, 3.4) + vec2(TIME * 0.30, -TIME * 0.55)) * 0.6 + noise(lane * vec2(2.3, 5.9) - vec2(TIME * 0.42, TIME * 0.35)) * 0.4;
		float wide_ = noise(lane * vec2(0.23, 0.62) + vec2(TIME * 0.16, -TIME * 0.24)) * 0.6 + noise(lane * vec2(0.51, 1.3) - vec2(TIME * 0.21, TIME * 0.17)) * 0.4;
		chip = mix(chip, wide_, smoothstep(26.0, 60.0, far_));
		float path_ = smoothstep(0.86, 1.0, ahead_ + 0.05 * (noise(lane * 0.25) - 0.5));
		float need = mix(0.78, 0.50, path_ * graze);
		bright += sun_light * vec3(1.0, 0.86, 0.62) * smoothstep(need, need + 0.07, chip) * clear * mix(0.10, 0.62, path_) * sun_through(world.xz, TIME);
	}
	// ao longe o mar clareia ate encontrar o ceu
	float mist = smoothstep(60.0, 650.0, distance(world.xz, CAMERA_POSITION_WORLD.xz));
	mist = 0.88 * sqrt(mist);
	ALBEDO = bright * (1.0 - mist) + haze * mist;
}
