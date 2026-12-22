shader_type particles;

// As gotas de weather.gd: nascem num quadrado la em cima e, ao tocar o mapa de alturas, somem e soltam um respingo na superficie.
uniform vec3 box = vec3(20.0, 1.5, 20.0);
uniform vec3 way = vec3(-2.2, -17.0, -1.2);

float rand(uint n) {
	n = (n << 13U) ^ n;
	n = n * (n * n * 15731U + 789221U) + 1376312589U;
	return float(n & 0x7fffffffU) / 2147483647.0;
}

void start() {
	uint s = NUMBER * 7U + RANDOM_SEED;
	TRANSFORM = mat4(1.0);
	TRANSFORM[3].xyz = EMISSION_TRANSFORM[3].xyz + (vec3(rand(s), rand(s + 1U), rand(s + 2U)) * 2.0 - 1.0) * box;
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
