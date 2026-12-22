shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_draw_never, depth_test_disabled, shadows_disabled;

// Facho do farol: nao ha forma nenhuma, so uma caixa em volta. Em cada pixel soma a luz espalhada no ar ao longo do olhar:
// densa no eixo, sem borda, abrindo e enfraquecendo com a distancia, com nevoa passando dentro. Nasce em z = span / 2 e vai para -Z.
global uniform float lamps;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform float span = 60.0;
varying vec3 at;

float hash(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float noise(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 a = vec4(hash(i), hash(i + vec3(1, 0, 0)), hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)));
	vec4 b = vec4(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)));
	vec4 c = mix(a, b, f.z);
	return mix(mix(c.x, c.y, f.x), mix(c.z, c.w, f.x), f.y);
}

float width(float z) {
	return 0.24 + 0.045 * max(z, 0.0);
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec3 eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	vec3 dir = normalize(at - eye);
	// ate onde o olhar vai antes de bater em alguma coisa
	float depth = texture(depth_tex, SCREEN_UV).r;
	vec4 hit = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	float wall = depth < 1e-6 ? 1e5 : length(hit.xyz / hit.w);
	// trecho em volta do ponto em que o olhar passa mais perto do eixo
	float across = max(dot(dir.xy, dir.xy), 1e-4);
	float mid = -dot(eye.xy, dir.xy) / across;
	float z = clamp(span * 0.5 - (eye.z + dir.z * mid), 0.0, span);
	float reach = 2.6 * width(z) / max(sqrt(across) - 0.12, 0.03);
	float t0 = max(mid - reach, 0.0), t1 = min(min(mid + reach, wall), length(at - eye));
	float sum = 0.0;
	if (t1 > t0) {
		float dt = (t1 - t0) / 20.0;
		for (int i = 0; i < 20; i++) {
			vec3 p = eye + dir * (t0 + (float(i) + 0.5) * dt);
			float far = span * 0.5 - p.z;
			float w = width(far);
			float light = exp(-dot(p.xy, p.xy) / (w * w)) / (w * w);
			light *= smoothstep(-0.1, 0.5, far) * exp(-far / 26.0) * (1.0 - smoothstep(0.45, 1.0, far / span));
			sum += light * dt;
		}
		vec3 mist = (MODEL_MATRIX * vec4(eye + dir * clamp(mid, t0, t1), 1.0)).xyz + vec3(-0.5, 0.05, 0.25) * TIME;
		sum *= 0.62 + 0.76 * (noise(mist * 0.33) * 0.65 + noise(mist * 0.9) * 0.35);
	}
	ALBEDO = mix(vec3(1.0, 0.74, 0.40), vec3(1.0, 0.93, 0.76), clamp(sum * 0.4, 0.0, 1.0));
	ALPHA = (1.0 - exp(-sum * 0.30)) * 0.75 * lamps;
}
