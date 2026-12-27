// What presses the plants down round the player (GroundBend): a map of the
// ground that wraps, one texel every BEND_CELL metres. Red and green are the
// way the stalks lean, blue how far. `jolt` is one blow that shakes leaves:
// where (x, z), how wide, how hard now.
global uniform sampler2D bend_map : filter_linear, repeat_enable, hint_default_black;
global uniform vec4 bend_at;
global uniform vec4 jolt;

// the lean's way (x, z) and how far it is pressed, 0..1
vec3 bend_of(vec2 at) {
	float inside = 1.0 - smoothstep(bend_at.z * 0.86, bend_at.z, max(abs(at.x - bend_at.x), abs(at.y - bend_at.y)));
	if (inside <= 0.0) { return vec3(0.0); }
	vec4 t = textureLod(bend_map, at / max(bend_at.z * 2.0, 1.0), 0.0);
	return vec3(t.rg * 2.0 - 1.0, t.b * inside);
}

// a stalk's own point moved: `up` 0 at its root to 1 at its tip
vec3 pressed(vec3 v, mat4 model, float up) {
	vec3 b = bend_of(model[3].xz);
	if (b.z < 0.01) { return v; }
	b.z = smoothstep(0.0, 0.62, b.z);      // a step is enough to lay it nearly flat
	float tall = v.y;
	vec3 way = transpose(mat3(model)) * vec3(b.x, 0.0, b.y) / max(dot(model[1].xyz, model[1].xyz), 0.0001);
	v.y *= 1.0 - 0.82 * b.z;
	v.xz += way.xz * tall * up * b.z * 0.85;
	return v;
}

// how hard leaves at a place shake from the last blow
float jolt_of(vec2 at) {
	return jolt.w * (1.0 - smoothstep(jolt.z * 0.3, max(jolt.z, 0.01), distance(at, jolt.xy)));
}
