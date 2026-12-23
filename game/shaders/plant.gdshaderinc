varying vec2 sky_at; // lugar no chao, para a sombra das nuvens (toon_light)

// Palmeiras, algas e corais. COLOR: r = sombra de contato, g = quanto balanca, b = altura (a ponta pega luz).
// Nas plantas repetidas, INSTANCE_CUSTOM.x escolhe a fileira de cor da textura.
#include "res://shaders/rain.gdshaderinc"
uniform sampler2D albedo_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform float bend = 0.10;     // quanto a ponta vai para o lado (m)
uniform float pace = 1.0;
uniform float glow = 0.0;      // cor a mais, para atravessar o verde da agua
#ifdef SEE_THROUGH   // some em pontilhado quando tapa o personagem
uniform vec3 hero = vec3(0.0, -50.0, 0.0);
uniform vec3 eye = vec3(0.0);
#endif
uniform float part_way = 0.0;  // quanto abre para o personagem passar (m)
uniform vec4 steps[17];        // x, y, z, forca: onde ele esta e por onde passou (negativa = a mola passou do ponto)
uniform vec2 ways[17];         // para onde ele ia em cada um: as folhas sao levadas junto
uniform float rustle = 0.0;    // 0 parado, 1 correndo: o quanto elas tremem em volta dele

uniform bool like_ground = false;  // puxa para o tom do gramado debaixo dela (o mesmo sorteio de terrain.gdshader)

#ifdef SEE_THROUGH
instance uniform float swap = 0.0;   // arvore: 1 a versao de perto, -1 a de longe; uma entra no pontilhado que a outra deixa
varying flat float away;
const vec2 SWAP = vec2(20.0, 27.0);  // onde troca (m); Flora.TREE_NEAR e TREE_FAR dao folga
#endif
varying vec3 world;
varying vec3 hue;

#include "res://shaders/toon_light.gdshaderinc"

void vertex() {
	UV.y -= INSTANCE_CUSTOM.x / 8.0;
	vec3 root = MODEL_MATRIX[3].xyz;
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	hue = vec3(1.0);
	if (like_ground) {
		float big = cloud_noise(root.xz * 14.0 * 0.016 + 200.0) * 0.75 + cloud_noise(root.xz * 14.0 * 0.045 + 300.0) * 0.25;
		hue = mix(vec3(0.90, 0.98, 0.86), vec3(1.16, 1.04, 0.60), clamp((big - 0.5) * 3.0 + 0.5 + (root.y - 0.7) * 0.5, 0.0, 1.0));
	}
	float t = TIME * pace;
	// vem em rajadas que atravessam a ilha, mais um tremor proprio de cada folha
	float gust = sin(t * 1.1 - dot(root.xz, vec2(0.35, 0.22))) * 0.7 + 0.3 * sin(t * 2.3 + root.x);
	float flutter = sin(t * 3.7 + dot(p, vec3(2.3, 1.1, 2.9)));
	vec3 move = vec3(0.8 * gust + 0.25 * flutter, 0.22 * flutter, 0.6 * gust - 0.2 * flutter) * bend * COLOR.g * (1.0 + 0.8 * rain);
	if (part_way > 0.0 && distance(root.xz, steps[0].xz) < 10.0) {
		vec2 push = vec2(0.0);
		float close = 0.0;
		for (int i = 0; i < 17; i++) {
			vec2 off = mix(root.xz, p.xz, 0.4) - steps[i].xz;
			float far = length(off);
			float near = (1.0 - smoothstep(0.12, 0.95, far)) * (1.0 - smoothstep(0.5, 0.9, abs(root.y - steps[i].y)));
			push += (off / max(far, 0.05) + ways[i] * 0.9) * near * steps[i].w;
			close = max(close, i == 0 ? near : 0.0);
		}
		push *= part_way / max(1.0, length(push));
		push += close * rustle * part_way * 0.22 * vec2(sin(TIME * 31.0 + dot(p, vec3(9.0, 5.0, 7.0))), cos(TIME * 27.0 + dot(p, vec3(6.0, 8.0, 11.0))));
		push *= COLOR.g;
		// deita em arco, sem esticar: quanto mais para o lado, mais baixa, e nunca abaixo do chao
		float tall = max(p.y - root.y, 0.0);
		push *= min(1.0, (tall * 0.92 + 0.10) / max(length(push), 0.001));
		float low = tall - sqrt(max(tall * tall - dot(push, push), 0.0));
		move += vec3(push.x, -min(low, max(tall - 0.04, 0.0)), push.y);
	}
	VERTEX += inverse(mat3(MODEL_MATRIX)) * move;
	world = p + move;
#ifdef SEE_THROUGH
	away = distance(CAMERA_POSITION_WORLD, root);
#endif
}

void fragment() {
	sky_at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz;
#ifdef SEE_THROUGH
	if (!IN_SHADOW_PASS) {
		if (swap != 0.0) {
			// grao continuo: em grade 4 x 4, um dezesseis avos da copa virava de uma vez
			float cell = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
			if ((cell < smoothstep(SWAP.x, SWAP.y, away)) == (swap > 0.0)) {
				discard;
			}
		}
		vec3 way = hero - eye;
		float along = dot(world - eye, way) / dot(way, way);
		float off = distance(world, eye + way * along);
		if (along < 0.93 && off < 1.5) {
			vec2 px = mod(floor(FRAGCOORD.xy / 2.0), 2.0);
			float grid = (px.x * 2.0 + abs(px.x - px.y) * 1.0 + 0.5) / 4.0;
			if (grid > smoothstep(0.7, 1.5, off)) {
				discard;
			}
		}
	}
#endif
	vec3 ao = mix(vec3(0.52, 0.34, 0.36), vec3(1.0), clamp(COLOR.r * 1.06, 0.0, 1.0));
	vec3 lift = mix(vec3(0.74, 0.66, 0.70), vec3(1.10, 1.07, 0.98), COLOR.b);
	ALBEDO = texture(albedo_tex, UV).rgb * ao * lift * hue;
	ALBEDO = mix(ALBEDO, soak(ALBEDO, 1.0, world.y), 0.75);
	vec3 c = ALBEDO;
	EMISSION = c * c * glow;
	ROUGHNESS = 1.0;
}
