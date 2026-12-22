shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;

// Um fio de chuva: claro no meio, some nas pontas e quando passa rente a camera.
#include "res://shaders/rain.gdshaderinc"
global uniform vec3 daylight;
varying float close_;

void vertex() {
	close_ = distance((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
}

void fragment() {
	float side = 1.0 - abs(UV.x * 2.0 - 1.0);
	float along = smoothstep(0.0, 0.35, UV.y) * (1.0 - smoothstep(0.85, 1.0, UV.y));
	ALBEDO = vec3(0.80, 0.88, 0.94) * (0.35 + 0.65 * daylight);
	ALPHA = side * along * 0.55 * smoothstep(1.5, 5.0, close_) * (1.0 - smoothstep(24.0, 40.0, close_));
}
