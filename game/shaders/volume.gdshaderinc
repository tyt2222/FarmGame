// Fogo e fumaca com volume: o quadro so cobre a area na tela, e cada pixel percorre um pedaco do espaco do mundo. Assim a forma
// fica parada no lugar quando a camera gira em volta. `base` = o pe da coluna; `big` = (meia largura, altura) em metros.
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
varying vec3 base;
varying vec2 big;
varying vec3 spot;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float noise3(vec3 p) {
	float i = floor(p.y), f = p.y - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(noise(p.xz + i * vec2(37.0, 17.0)), noise(p.xz + (i + 1.0) * vec2(37.0, 17.0)), f);
}

// o canto do quadro que cobre a coluna inteira, vista de qualquer altura
vec3 cover_corner(vec2 uv, mat4 cam) {
	vec2 c = vec2(uv.x * 2.0 - 1.0, 1.0 - uv.y * 2.0);
	float flat_ = abs(cam[1].y), tilt = length(cam[1].xz);
	vec3 mid = base + vec3(0.0, big.y * 0.5, 0.0);
	return mid + cam[0].xyz * c.x * big.x * 1.1 + cam[1].xyz * c.y * (big.y * 0.5 * flat_ + big.x * tilt) * 1.1;
}

// distancia da camera ate o que ja foi desenhado neste pixel
float wall_at(vec2 uv, mat4 inv_proj) {
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, texture(depth_tex, uv).r, 1.0);
	return abs(v.w) < 1.0e-6 ? 1.0e6 : length(v.xyz / v.w);
}
