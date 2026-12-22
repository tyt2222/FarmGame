shader_type spatial;
render_mode cull_back, specular_disabled;
varying vec2 sky_at; // lugar no chao, para a sombra das nuvens (toon_light)

// Chapa pintada do barco do jogador. A pintura e o conserto sao so estes dois valores; o desenho anda com o barco.
#include "res://shaders/rain.gdshaderinc"
uniform vec3 paint : source_color = vec3(0.8);
uniform float rust = 0.0;       // 0 = novo, 1 = abandonado

instance uniform float cut = 1000.0;     // nada acima desta altura: a cabine aberta, para ver quem esta dentro

// estampa do casco (tools/make_prints.py): segue o contorno do costado, da proa ate o meio da popa
uniform sampler2D decal : source_color, filter_nearest_mipmap, repeat_disable;
uniform bool printed = false;
uniform float contour[33];               // metros da proa ate cada altura do barco, de z = 3 a z = -3 (Trawler.contour)
uniform float stern = 1.3;               // meia largura da popa
const vec2 DECAL = vec2(8.0, 1.4);       // metros
const float DECAL_TOP = 1.44;

const float PIXELS = 16.0;      // por metro, como nas construcoes
varying vec3 body;
varying vec3 out_n;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	body = VERTEX;
	out_n = NORMAL;
}

void fragment() {
	if (body.y > cut) discard;
	sky_at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz;
	vec3 n = abs(cross(dFdx(body), dFdy(body)));
	bool flat_top = n.y > n.x && n.y > n.z;
	vec2 cell = floor((flat_top ? body.zx : n.x > n.z * 1.2 ? body.zy : body.xy) * PIXELS + 0.001) + 200.0;
	// pinceladas largas, em tres tons quase iguais
	float brush = noise(vec2(cell.x * 0.10, cell.y * 0.42));
	vec3 c = paint * (0.93 + 0.07 * floor(brush * 3.0));
	if (printed) {
		bool back = body.z < -2.6 && out_n.z < -0.8;
		float side = out_n.x * sign(body.x) + (body.z > 0.0 ? out_n.z : 0.0);
		if ((back || side > 0.25) && abs(out_n.y) < 0.85) {       // so por fora
			float k = clamp((3.0 - body.z) / 6.0 * 32.0, 0.0, 31.999);
			float far = back ? contour[32] + max(stern - abs(body.x), 0.0) : mix(contour[int(k)], contour[int(k) + 1], fract(k));
			vec4 ink = texture(decal, vec2(far, DECAL_TOP - body.y) / DECAL);
			c = mix(c, ink.rgb * (0.95 + 0.05 * floor(brush * 3.0)), step(0.5, ink.a));
		}
	}
	c = mix(c, vec3(dot(c, vec3(0.3, 0.5, 0.2))) * vec3(1.06, 1.0, 0.92), 0.22 * rust); // tinta queimada de sol
	// ferrugem: poucas manchas largas, mais nas quinas e perto da agua, e fios que escorrem nas paredes
	float spot = noise(cell * 0.055 + 31.0) * 0.72 + noise(cell * 0.21) * 0.24 + hash(cell) * 0.04;
	spot += (1.0 - COLOR.r) * 0.16 + 0.05 * smoothstep(0.45, 0.0, body.y);
	float drip = flat_top ? 0.0 : noise(vec2(cell.x * 0.75, cell.y * 0.045 + 9.0));
	spot += 0.16 * smoothstep(0.62, 0.95, drip);
	float limit = rust > 0.0 ? 1.06 - 0.38 * rust : 9.0;
	c = mix(c, mix(c, vec3(0.42, 0.20, 0.10), 0.38), step(limit - 0.06, spot));   // tinta manchada em volta
	c = mix(c, vec3(0.34, 0.145, 0.07) * (0.88 + 0.2 * brush), step(limit, spot));
	c = mix(c, vec3(0.21, 0.09, 0.055), step(limit + 0.10, spot));
	vec3 ao = mix(vec3(0.52, 0.34, 0.36), vec3(1.0), clamp(COLOR.r * 1.06, 0.0, 1.0));
	ALBEDO = soak(c * ao, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y, 0.0);
	ROUGHNESS = 1.0;
}

#include "res://shaders/toon_light.gdshaderinc"
