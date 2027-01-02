shader_type spatial;
// Embers breathe: each piece of charcoal brightens and dims on its own.
render_mode unshaded, shadows_disabled;
varying float own;

void vertex() {
	own = UV.x * 6.28;
}

void fragment() {
	float g = 0.62 + 0.25 * sin(TIME * 1.3 + own) + 0.13 * sin(TIME * 3.7 + own * 3.0);
	ALBEDO = mix(vec3(0.05, 0.03, 0.025), mix(vec3(0.75, 0.10, 0.015), vec3(1.5, 0.52, 0.10), g), COLOR.r * g);
}
