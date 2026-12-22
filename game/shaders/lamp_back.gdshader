shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;

// Vidro do fundo do lampiao: ambar escuro, aceso em volta da chama.
uniform float flicker = 1.0;
varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float d = length((at - vec3(0.0, -0.315, 0.0)) * vec3(1.0, 0.75, 1.0)) / 0.105;
	ALBEDO = mix(vec3(0.52, 0.22, 0.07), vec3(0.16, 0.06, 0.05), smoothstep(0.55, 1.15, d / flicker));
}
