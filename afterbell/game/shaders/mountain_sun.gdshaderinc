// Whether a spot of the land has the sun (or the moon) now, or lies in a
// mountain's shadow: 1 lit .. 0 in shade. The bake holds the hour the sun
// comes over the ridge and the hour it goes behind one
// (tools/assets/build_sun_hours.py), so one read is right all day.
// sun_now: the hour as the bake writes it, 1 when the moon shines, half the
// softness of the edge, and 1 while there is a bake for this land.
global uniform sampler2D sun_hours : filter_linear, repeat_disable, hint_default_white;
global uniform vec4 sun_now;

float sun_lit(vec2 at) {
	if (sun_now.w < 0.5) { return 1.0; }
	vec3 t = textureLod(sun_hours, at / 6144.0 + 0.5, 0.0).rgb;
	float day = smoothstep(t.r - sun_now.z, t.r + sun_now.z, sun_now.x) * (1.0 - smoothstep(t.g - sun_now.z, t.g + sun_now.z, sun_now.x));
	// never over the ridge at all: both hours are noon
	day *= smoothstep(0.0, 0.03, t.g - t.r);
	return mix(day, t.b, sun_now.y);
}
