// Luz suave "wrap": sombras macias e coloridas, sem especular.
#include "res://shaders/grain.gdshaderinc"

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float w = clamp((ndl + 0.55) / 1.55, 0.0, 1.0);
	w = mix(w, smoothstep(0.10, 0.80, w), 0.35);
	float sun = LIGHT_IS_DIRECTIONAL && sky_at.x > -1.0e5 ? 1.0 - 0.5 * cloud_at(sky_at, TIME) : 1.0;
	DIFFUSE_LIGHT += w * sun * ATTENUATION * LIGHT_COLOR / PI;
}
