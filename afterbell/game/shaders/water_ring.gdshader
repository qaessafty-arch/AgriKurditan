shader_type spatial;
// Ripples going out over water (WaterFx.ring): a few soft crests that catch
// the sky, with a dark trough behind each. Lit like the water.
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_schlick_ggx;
uniform float strong = 0.7;
uniform float gone = 0.0;     // 0 when it starts, 1 when it has died away

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	// three crests, the first the strongest, thinning out as they go
	float d = (0.94 - r) * mix(16.0, 26.0, gone);
	float wave = cos(d) * exp(-d * 0.26) * step(-1.6, d);
	float edge = smoothstep(1.0, 0.93, r) * smoothstep(0.0, 0.25, r);
	float crest = max(wave, 0.0);
	float trough = max(-wave, 0.0);
	ALBEDO = mix(vec3(0.02, 0.04, 0.05), vec3(0.42, 0.48, 0.50), step(0.0, wave));
	ALPHA = clamp((crest * crest * 0.75 + trough * 0.4) * edge * strong * (1.0 - gone), 0.0, 1.0);
	ROUGHNESS = 0.25;
}
