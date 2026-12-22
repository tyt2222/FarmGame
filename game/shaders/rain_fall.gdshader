shader_type particles;

// As gotas de weather.gd: nascem num circulo la em cima e, ao tocar o mapa de alturas, somem e soltam um respingo na superficie.
uniform vec3 box = vec3(36.0, 1.5, 36.0);
uniform vec3 way = vec3(-0.5, -17.0, -0.25);

float rand(uint n) {
	n = (n << 13U) ^ n;
	n = n * (n * n * 15731U + 789221U) + 1376312589U;
	return float(n & 0x7fffffffU) / 2147483647.0;
}

void start() {
	uint s = NUMBER * 7U + RANDOM_SEED;
	// a haste (1 m, em y) fica deitada no rumo da queda
	vec3 up = -normalize(way), side = normalize(cross(up, vec3(0.0, 0.0, 1.0)));
	TRANSFORM = mat4(vec4(side, 0.0), vec4(up, 0.0), vec4(cross(side, up), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	// num circulo, e nao num quadrado: a beira da chuva fica a mesma de qualquer lado que se olhe
	// e rareia para fora, em vez de acabar numa linha
	float far = pow(rand(s), 0.7), turn = rand(s + 1U) * TAU;
	TRANSFORM[3].xyz = EMISSION_TRANSFORM[3].xyz + vec3(cos(turn) * far, rand(s + 2U) * 2.0 - 1.0, sin(turn) * far) * box;
	VELOCITY = way * mix(0.9, 1.15, rand(s + 3U));
}

void process() {
	if (COLLIDED) {
		mat4 at = mat4(1.0);
		at[3].xyz = TRANSFORM[3].xyz + COLLISION_NORMAL * COLLISION_DEPTH; // de volta para cima da superficie
		emit_subparticle(at, vec3(0.0), vec4(1.0), vec4(0.0), FLAG_EMIT_POSITION | FLAG_EMIT_ROT_SCALE);
		ACTIVE = false;
	}
}
