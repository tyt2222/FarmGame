// Luz suave "wrap": sombras macias e coloridas, sem especular.
void light() {
	float ndl = dot(NORMAL, LIGHT);
	float w = clamp((ndl + 0.55) / 1.55, 0.0, 1.0);
	w = mix(w, smoothstep(0.10, 0.80, w), 0.35);
	DIFFUSE_LIGHT += w * ATTENUATION * LIGHT_COLOR / PI;
}
