shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;

// Onde o pingo bate no chao ou no telhado: gotinhas que saltam para os lados e caem. No mar quem desenha e o water.gdshader.
#include "res://shaders/rain.gdshaderinc"
global uniform vec3 daylight;
varying float age;
varying float own;

void vertex() {
	age = INSTANCE_CUSTOM.y;
	vec3 at = MODEL_MATRIX[3].xyz;
	own = drop_hash(floor(at.xz * 40.0));
	if (at.y < -0.02) {
		VERTEX = vec3(0.0);
	}
	vec3 look = normalize(CAMERA_POSITION_WORLD - at);
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), look));
	vec3 p = at + side * VERTEX.x + (vec3(0.0, 1.0, 0.0) * VERTEX.y) + look * 0.04;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}

void fragment() {
	vec2 p = (floor(UV * 15.0) + 0.5) / 15.0 - vec2(0.5, 1.0);
	p.y = -p.y;                           // 0 no chao
	float t = clamp(age, 0.0, 1.0), on = 0.0;
	for (int i = 0; i < 4; i++) {
		float k = float(i) + own * 4.0;
		float out_ = (float(i) - 1.5) * 0.25 + 0.10 * sin(k * 5.0);
		float jump = 1.9 + 0.8 * sin(k * 9.0);
		vec2 c = vec2(out_ * (0.25 + t), jump * t - 2.9 * t * t + 0.06);
		on = max(on, step(length(p - c), 0.062) * step(0.0, c.y));
	}
	on = max(on, step(abs(p.x), 0.10 + 0.30 * t) * step(p.y, 0.07) * (1.0 - t) * 0.7);
	ALBEDO = vec3(0.86, 0.93, 0.97) * (0.35 + 0.65 * daylight);
	ALPHA = on * (1.0 - t * t) * 0.65;
}
