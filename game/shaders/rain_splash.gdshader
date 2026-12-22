shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, depth_draw_never, fog_disabled;

// Onde o pingo bate no chao ou no telhado: gotinhas de verdade (cubinhos) que saltam em roda e caem, sempre no mesmo rumo do mundo.
// UV2.x = qual gotinha. No mar quem desenha e o water.gdshader.
#include "res://shaders/rain.gdshaderinc"
global uniform vec3 daylight;
uniform bool deck = false;       // preso a um barco: o sorteio vem da particula, porque o lugar no mundo muda
varying float age;

void vertex() {
	age = clamp(INSTANCE_CUSTOM.y, 0.0, 1.0);
	vec3 at = MODEL_MATRIX[3].xyz;
	float own = deck ? INSTANCE_CUSTOM.x : drop_hash(floor(at.xz * 40.0));
	float mine = drop_hash(vec2(UV2.x * 7.0 + 1.0, own * 50.0));
	float turn = UV2.x * TAU / 5.0 + own * TAU;
	float jump = 0.45 + 0.35 * mine;
	vec3 fly = vec3(cos(turn), 0.0, sin(turn)) * (0.02 + (0.07 + 0.08 * mine) * age);
	fly.y = 0.02 + jump * age - 0.85 * age * age;
	VERTEX = VERTEX * (1.0 - 0.5 * age) + fly;
	if ((at.y < -0.02 && !deck) || fly.y < 0.0) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	ALBEDO = vec3(0.86, 0.93, 0.97) * (0.35 + 0.65 * daylight);
	ALPHA = (1.0 - age * age) * 0.7;
}
