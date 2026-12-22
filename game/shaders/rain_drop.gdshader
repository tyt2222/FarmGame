shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, depth_draw_never, fog_disabled;

// Um fio de chuva: uma haste fina de verdade, parada no rumo da queda (nao vira para a camera). Some nas pontas e rente a camera.
#include "res://shaders/rain.gdshaderinc"
global uniform vec3 daylight;
varying float close_;
varying float along;

void vertex() {
	along = VERTEX.y + 0.5;
	close_ = distance((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
}

void fragment() {
	float tips = smoothstep(0.0, 0.15, along) * (1.0 - smoothstep(0.65, 1.0, along));
	ALBEDO = vec3(0.80, 0.88, 0.94) * (0.35 + 0.65 * daylight);
	ALPHA = tips * 0.42 * smoothstep(1.5, 5.0, close_) * (1.0 - smoothstep(24.0, 40.0, close_));
}
