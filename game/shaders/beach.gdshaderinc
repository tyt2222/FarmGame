// Ondas da praia. Cada uma nasce no raso, anda ate a areia e sobe por ela, com alcance proprio em cada trecho.
// A mesma conta esta em sea/sea.gd (_beach), para o barco e a boia seguirem a agua desenhada.
uniform sampler2D shore_map : filter_linear, repeat_disable; // metros ate a beira (terrain.gd, shore)
uniform float shore_span = 140.0; // lado coberto pelo shore_map (m)
uniform float clock = 0.0;      // posicao do audio do mar (s), vinda do sea.gd

const float PERIOD = 7.0;       // segundos entre uma onda grande e outra
const float SET = 8.0;          // ondas ate o audio recomecar
const float GAP = 7.0;          // distancia entre elas (m)

// metros da linha d'agua para o mar; negativo = areia
float to_sea(vec2 q) {
	return -0.75 - textureLod(shore_map, q / shore_span + 0.5, 0.0).r;
}

// ondas que ja chegaram neste trecho: a parte inteira diz qual, a fracao, em que ponto do vai e vem
float beat(vec2 q) {
	return clock / PERIOD + 0.05 * sin(q.x * 0.21 + q.y * 0.13) + 0.04 * sin(q.y * 0.31 - q.x * 0.17);
}

// altura que a onda n alcanca na areia (m)
float reach(vec2 q, float n) {
	n = mod(n, SET);
	return 0.20 + 0.055 * sin(q.x * 0.35 + n * 2.1) + 0.045 * sin(q.y * 0.47 - n * 3.3) + 0.025 * sin((q.x + q.y) * 1.1 + n * 1.7);
}

// sobe rapido, volta devagar
float surge_at(float t) {
	return t < 0.4 ? sin(t / 0.4 * PI * 0.5) : 0.5 + 0.5 * cos((t - 0.4) / 0.6 * PI);
}

// forca da crista no trecho: quebrada em pedacos, nunca uma linha so
float crest_size(vec2 q, float n) {
	n = mod(n, SET);
	return clamp(0.62 + 0.30 * sin(q.x * 0.42 - n * 2.7) + 0.28 * sin(q.y * 0.38 + n * 1.9), 0.12, 1.1);
}

// distancia ate a crista da onda: negativa na frente dela (lado da areia), positiva atras
float from_crest(float so, float c) {
	float f = fract(c + so / GAP);
	return (f < 0.5 ? f : f - 1.0) * GAP;
}

float crest(vec2 q, float so, float c) {
	float b = from_crest(so, c);
	b /= b < 0.0 ? 0.65 : 1.5; // frente ingreme, costas compridas
	return exp(-b * b) * crest_size(q, floor(c + so / GAP + 0.5)) * (1.0 - smoothstep(4.0, 10.5, so)) * smoothstep(-0.4, 1.8, so);
}

// altura da agua acima do nivel baixo (m)
float beach_level(vec2 q, float so) {
	float c = beat(q);
	// a marola do meio do caminho e menor e alcanca a grande ainda voltando
	float run = max(reach(q, floor(c)) * surge_at(fract(c)), 0.42 * reach(q.yx, floor(c + 0.5)) * surge_at(fract(c + 0.5)));
	return mix(run, 0.08, smoothstep(1.0, 8.0, so)) + 0.13 * crest(q, so, c) + 0.06 * crest(q.yx, so, c + 0.5);
}
