shader_type spatial;
render_mode cull_back, specular_disabled;
varying vec2 sky_at; // lugar no chao, para a sombra das nuvens (toon_light)

// Caixilho e cortinas das janelas de dentro. Tem relevo, entao some quando a camera esta do outro lado da parede, como ela.
uniform sampler2D albedo_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform vec3 room;           // meia largura, fundo e altura da sala
varying float gone;

void vertex() {
	vec3 eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	float side = room.x - abs(VERTEX.x), front = abs(VERTEX.z), back = room.y - front;
	if (side < front && side < back) {
		gone = step(room.x, eye.x * sign(VERTEX.x));
	} else {
		gone = front < back ? step(0.0, eye.z) : step(eye.z, -room.y);
	}
}

void fragment() {
	sky_at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz;
	if (gone > 0.5) discard;
	vec3 c = texture(albedo_tex, UV).rgb;
	ALBEDO = c * mix(vec3(0.62, 0.48, 0.50), vec3(1.0), clamp(COLOR.r * 1.06, 0.0, 1.0));
	ROUGHNESS = 1.0;
}

#include "res://shaders/toon_light.gdshaderinc"
