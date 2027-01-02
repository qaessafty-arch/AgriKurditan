shader_type canvas_item;
// The camera's own traces (RojanLens): a little blur along the way the view
// moves, and sun rays drawn out of the bright sky past what stands before it.
// One pass; either half costs nothing while its strength is 0.
render_mode unshaded;
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform vec2 turn = vec2(0.0);       // how far the view turned this frame, in screens
uniform float rush = 0.0;            // forward speed: the edges draw out, the middle stays sharp
uniform vec2 sun = vec2(0.5);        // where the sun is on the screen
uniform vec3 ray_colour : source_color = vec3(1.0, 0.9, 0.7);
uniform float rays = 0.0;
uniform float aspect = 1.78;

float noise(vec2 p) { return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715)))); }

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 col = texture(screen, uv).rgb;
	float n = noise(FRAGCOORD.xy);
	vec2 from = (uv - vec2(0.5, 0.46)) * vec2(aspect, 1.0);
	float edge = smoothstep(0.34, 0.85, length(from));
	vec2 go = turn * smoothstep(0.12, 0.45, length(from)) + (uv - vec2(0.5, 0.46)) * rush * edge;
	if (dot(go, go) > 0.0000004) {
		vec3 sum = col;
		for (int i = 1; i < 8; i++)
			sum += texture(screen, uv + go * ((float(i) + n - 0.5) / 7.0 - 0.5)).rgb;
		col = sum / 8.0;
	}
	if (rays > 0.002) {
		vec2 to = sun - uv;
		float near = 1.0 - smoothstep(0.1, 0.95, length(to * vec2(aspect, 1.0)));
		if (near > 0.0) {
			float light = 0.0;
			for (int i = 0; i < 14; i++) {
				vec2 q = uv + to * (float(i) + n) / 14.0 * 0.92;
				vec3 s = texture(screen, clamp(q, vec2(0.001), vec2(0.999))).rgb;
				light += smoothstep(0.62, 0.95, dot(s, vec3(0.3, 0.5, 0.2))) * (1.0 - float(i) / 20.0);
			}
			col += ray_colour * (light / 14.0) * near * near * rays * (1.0 - dot(col, vec3(0.333)) * 0.7);
		}
	}
	COLOR = vec4(col, 1.0);
}
