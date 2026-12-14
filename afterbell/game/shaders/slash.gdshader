shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
// A sword arc: a ribbon whose UV.x runs along the swing (0 = start,
// 1 = tip of the swing) and UV.y across the blade (0 = hilt, 1 = tip).
// progress sweeps a bright head along the arc; fade dims it out.

uniform vec4 color : source_color = vec4(0.4, 0.8, 1.0, 1.0);
uniform float progress = 0.0;
uniform float fade = 1.0;
uniform float energy = 3.0;

void fragment() {
	float along = UV.x;
	float across = UV.y;
	float head = progress;
	float trail = smoothstep(head - 0.65, head, along) * step(along, head + 0.02);
	float edge = pow(across, 3.0);                   // brightest at the blade tip
	float core = smoothstep(0.92, 1.0, across) * 1.5;
	float flicker = 0.85 + 0.15 * sin(along * 60.0 - TIME * 40.0);
	float a = trail * (edge + core) * fade * flicker;
	ALBEDO = color.rgb * energy * (0.6 + core);
	ALPHA = clamp(a, 0.0, 1.0);
}
