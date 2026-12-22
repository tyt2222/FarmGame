shader_type particles;

// Respingos presos a um barco (weather.gd): cada um nasce num ponto sorteado do conves ou do teto, no espaco do barco.
uniform sampler2D spots : filter_nearest, repeat_disable;
uniform float ceiling = 100.0;     // acima desta altura nada: a cabine esta cortada para ver por dentro

float rand(uint n) {
	n = (n << 13U) ^ n;
	n = n * (n * n * 15731U + 789221U) + 1376312589U;
	return float(n & 0x7fffffffU) / 2147483647.0;
}

void start() {
	uint s = NUMBER * 7U + RANDOM_SEED;
	int n = textureSize(spots, 0).x;
	TRANSFORM = mat4(1.0);
	TRANSFORM[3].xyz = texelFetch(spots, ivec2(int(rand(s) * float(n)) % n, 0), 0).xyz;
	CUSTOM = vec4(rand(s + 1U), 0.0, 0.0, 0.0);
	if (TRANSFORM[3].y > ceiling) {
		TRANSFORM[0].x = 0.0;
		TRANSFORM[1].y = 0.0;
		TRANSFORM[2].z = 0.0;
	}
}

void process() {
	CUSTOM.y += DELTA / LIFETIME;
}
