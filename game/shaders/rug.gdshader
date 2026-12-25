shader_type spatial;
render_mode cull_disabled, specular_disabled;
varying vec2 sky_at; // lugar no chao, para a sombra das nuvens (toon_light)

// Tapete. Sem pelo: so a pintura. Com pelo: a mesma malha repetida em camadas (Rugs.make), cada uma um pouco mais alta; em cada
// camada so sobra o miolo dos fios, que afinam para a ponta, tombam em ondas e pegam a cor do desenho no pe deles.
uniform sampler2D albedo_tex : source_color, filter_nearest_mipmap, repeat_disable;
uniform float pile = 0.0;     // altura do pelo, em metros
uniform float layers = 1.0;
uniform float strands = 62.0; // tufos por metro
uniform vec2 per_metre;       // quanto a UV anda por metro (x, z)

varying flat float high;      // 0 no pe, 1 na ponta
varying vec2 spot;
varying float inner;

vec2 dice(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.xx + q.yz) * q.zy);
}

float soft(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(dice(i).x, dice(i + vec2(1, 0)).x, f.x), mix(dice(i + vec2(0, 1)).x, dice(i + vec2(1, 1)).x, f.x), f.y);
}

void vertex() {
	high = layers > 1.0 ? float(INSTANCE_ID) / (layers - 1.0) : 0.0;
	spot = VERTEX.xz;
	inner = COLOR.g;
	if (high > 0.0) {
		VERTEX.y += pile * high * mix(0.55, 1.0, COLOR.g);
		VERTEX.xz += normalize(VERTEX.xz + 1e-4) * (1.0 - COLOR.g) * pile * 0.45 * high * high;
		NORMAL = vec3(0.0, 1.0, 0.0);
	}
}

void fragment() {
	sky_at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz;
	vec3 c;
	if (pile <= 0.0) {
		c = texture(albedo_tex, UV).rgb;
	} else {
		// para onde o pelo tomba: ondas largas, como passada de mao
		float turn = soft(spot * 3.1) * 9.0 + soft(spot * 9.0) * 2.0;
		vec2 lean = vec2(cos(turn), sin(turn)) * pile * 0.42;
		vec2 p = (spot - lean * high * high) * strands;
		vec2 id = vec2(0.0);
		float near = 9.0;
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				vec2 k = floor(p) + vec2(float(i), float(j));
				float d = length(p - k - 0.2 - 0.6 * dice(k));
				if (d < near) { near = d; id = k; }
			}
		}
		vec2 luck = dice(id + 17.0);
		float top = 0.62 + 0.38 * luck.x;
		if (high > 0.0 && near > 0.78 * sqrt(max(1.0 - high / top, 0.0))) discard;
		vec2 root = (id + 0.5) / strands;
		c = textureLod(albedo_tex, UV + (root - spot) * per_metre, 0.0).rgb;
		c *= mix(0.50, 1.10, smoothstep(0.0, 0.85, high)) * (0.90 + 0.20 * luck.y);
		c *= 0.93 + 0.14 * soft(spot * 3.1 + 5.0);
	}
	ALBEDO = c * mix(0.55, 1.0, COLOR.r);
	ROUGHNESS = 1.0;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}

#include "res://shaders/toon_light.gdshaderinc"
