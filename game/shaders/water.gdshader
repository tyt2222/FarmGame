shader_type spatial;
render_mode specular_disabled, shadows_disabled;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec3 shallow : source_color = vec3(0.36, 0.72, 0.66);
uniform vec3 deep : source_color = vec3(0.08, 0.30, 0.45);

varying vec3 world;

float wave(vec2 p) {
	return sin(p.x * 1.3 + TIME * 0.7 + 1.6 * sin(p.y * 0.7 + TIME * 0.3)) * sin(p.y * 1.5 - TIME * 0.5 + 1.4 * sin(p.x * 0.8));
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
	vec3 floor_pos = (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0)).xyz;
	float d = max(0.0, world.y - floor_pos.y);
	vec2 p = floor(world.xz * 10.0) / 10.0;
	float w = wave(p);
	float foam = step(d, 0.10 + 0.05 * w + 0.03 * sin(TIME * 0.9));
	float glint = step(abs(w), 0.035) * 0.35;
	ALBEDO = mix(mix(shallow, deep, smoothstep(0.1, 1.6, d)), vec3(0.95, 0.97, 0.9), max(foam, glint));
	ALPHA = max(mix(0.55, 1.0, smoothstep(0.0, 1.5, d)), foam);
	ROUGHNESS = 1.0;
}
