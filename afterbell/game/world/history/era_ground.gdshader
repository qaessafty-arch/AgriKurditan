// The ground of a history chapter: grass, dry earth, a trodden path and rock,
// placed by slope and by the land's own painting (vertex colour: r path,
// g trodden yard, b bare rock, a snow-free). Season values come from EraStage.
shader_type spatial;
render_mode world_vertex_coords;

uniform sampler2D grass_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dry_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bare_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bare_nor : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_nor : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D path_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D yard_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_map : filter_linear, repeat_enable;
uniform sampler2D wear_map : filter_linear_mipmap, repeat_disable, hint_default_transparent;   // EraWear
uniform vec4 wear_area = vec4(0.0, 0.0, 1.0, 1.0);
uniform float dryness = 0.4;
uniform float dormant = 0.0;
uniform float snow = 0.0;
uniform float scorch = 0.0;
uniform float lava = 0.0;              // 1: the rock is black basalt, not limestone
uniform float green_line = 100000.0;   // metres: over it nothing grows
uniform float snow_line = 100000.0;    // metres: over it snow lies all the year
global uniform float wetness;
global uniform float puddles;
global uniform vec4 air_colour;

varying vec3 wpos;
varying vec3 wnor;

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	return textureLod(noise_map, (i + f * f * (3.0 - 2.0 * f) + 0.5) / 256.0, 0.0).r;
}

void vertex() {
	wpos = VERTEX;
	wnor = NORMAL;
}

// a photo seen near and far: its small repeat fades into a larger one
vec3 layer(sampler2D t, vec2 uv, float far) {
	return mix(texture(t, uv).rgb, texture(t, uv * 0.21).rgb, 0.25 + far * 0.6);
}

void fragment() {
	vec3 n = normalize(wnor);
	float dist = length(wpos - CAMERA_POSITION_WORLD);
	float far = smoothstep(20.0, 160.0, dist);
	float slope = 1.0 - clamp(n.y, 0.0, 1.0);
	float broad = vnoise(wpos.xz / 95.0);
	float mid = vnoise(wpos.xz / 23.0);
	float small = vnoise(wpos.xz / 3.1);
	vec2 uv = wpos.xz * 0.27;

	vec3 grass = layer(grass_alb, uv, far);
	float gl = dot(grass, vec3(0.3, 0.59, 0.11));
	vec3 green = vec3(0.075, 0.092, 0.036) * (0.45 + gl * 6.0);
	vec3 straw = vec3(0.262, 0.205, 0.108) * (0.45 + gl * 5.0);
	vec3 dull = vec3(0.150, 0.128, 0.092) * (0.5 + gl * 5.0);
	float gold = clamp(dryness + (mid - 0.5) * 0.7 + (broad - 0.5) * 0.4, 0.0, 1.0);
	vec3 col = mix(mix(green, straw, gold), dull, dormant * 0.8);
	vec3 dry = layer(dry_alb, uv * 0.9, far) * vec3(1.15, 1.12, 1.1);
	// ash and basalt dust are grey, where the other lands' earth is red
	dry = mix(dry, vec3(dot(dry, vec3(0.3, 0.59, 0.11))) * vec3(1.02, 0.93, 0.80), lava * 0.85);
	col = mix(col, dry, smoothstep(0.48, 0.72, broad * 0.6 + small * 0.4) * 0.55);

	vec3 bare = layer(bare_alb, uv * 0.8, far) * vec3(0.62, 0.68, 0.76);
	bare = mix(bare, vec3(dot(bare, vec3(0.3, 0.59, 0.11))) * vec3(1.06, 0.98, 0.88), lava * 0.8);
	float w_bare = max(smoothstep(0.12, 0.27, slope + (mid - 0.5) * 0.12), COLOR.b);
	col = mix(col, bare, w_bare * 0.9);

	// rock from the side: two flat projections, the stronger one leads
	vec3 a = abs(n);
	float sx = smoothstep(0.35, 0.65, a.x / (a.x + a.z + 0.001));
	vec2 ru = wpos.zy * 0.085;
	vec2 rv = wpos.xy * 0.085;
	vec3 rock = mix(texture(rock_alb, rv).rgb, texture(rock_alb, ru).rgb, sx);
	rock = mix(rock, mix(texture(rock_alb, rv * 0.23).rgb, texture(rock_alb, ru * 0.23).rgb, sx), 0.45);
	// broken lava lies on easy ground too: seen from above there, not from the side
	if (lava > 0.0) {
		rock = mix(rock, layer(rock_alb, wpos.xz * 0.11, far), smoothstep(0.42, 0.22, slope) * lava);
	}
	// limestone: the red is taken out of the photo, the beds are kept
	float rl = dot(rock, vec3(0.3, 0.59, 0.11));
	rock = mix(vec3(rl) * vec3(1.32, 1.24, 1.10), rock * vec3(0.72, 0.98, 1.3), 0.28) * 1.32;
	float bed = vnoise(vec2(wpos.y * 0.42 + broad * 3.0, broad * 9.0));
	rock *= 0.78 + bed * 0.42;
	rock = mix(rock, vec3(0.088, 0.083, 0.080) * (0.35 + rl * 2.6) * (0.8 + 0.4 * small), lava);
	float w_rock = max(smoothstep(0.30, 0.46, slope + (mid - 0.5) * 0.10), smoothstep(0.55, 0.9, COLOR.b));
	// a far range is drawn in big flat pieces: its rock is a tone there, not a picture
	float away = smoothstep(350.0, 1300.0, dist);
	rock = mix(rock, mix(vec3(0.34, 0.32, 0.285), vec3(0.135, 0.122, 0.115), lava) * (0.80 + 0.40 * broad), away * 0.85);
	w_rock *= 1.0 - away * 0.55 * smoothstep(0.35, 0.7, broad);
	float barren = smoothstep(-60.0, 90.0, wpos.y - green_line + (broad - 0.5) * 220.0 + (mid - 0.5) * 120.0);
	w_rock = max(w_rock, barren * (0.72 + 0.28 * smoothstep(0.35, 0.6, mid)));
	col = mix(col, rock, w_rock);

	vec3 trod = layer(path_alb, uv * 1.7, far);
	trod = mix(vec3(dot(trod, vec3(0.3, 0.59, 0.11))) * vec3(1.16, 1.0, 0.80), trod, 0.25) * 2.7;
	float w_path = smoothstep(0.28, 0.66, COLOR.r + (small - 0.5) * 0.45);
	float w_yard = smoothstep(0.35, 0.75, COLOR.g + (mid - 0.5) * 0.5 + (small - 0.5) * 0.3);
	// ways, yards' dirt, spilt straw and damp, their edges broken up
	vec2 on = (wpos.xz - wear_area.xy) / wear_area.zw;
	vec4 wear = all(greaterThan(on, vec2(0.0))) && all(lessThan(on, vec2(1.0))) ? texture(wear_map, on) : vec4(0.0);
	float tiny = vnoise(wpos.xz * 1.7);
	float way = smoothstep(0.18, 0.62, wear.r + (small - 0.5) * 0.30 + (tiny - 0.5) * 0.22);
	float dirt = smoothstep(0.12, 0.85, wear.g + (small - 0.5) * 0.45 + (tiny - 0.5) * 0.3);
	float w_trod = max(max(w_path, w_yard * 0.85), max(way, dirt * 0.8));
	// beaten earth in the yards, stones only where many feet or wheels go
	vec3 earth = layer(yard_alb, uv * 0.8, far) * 0.44;     // the photo is of pale sand
	earth = mix(vec3(dot(earth, vec3(0.3, 0.59, 0.11))) * vec3(1.20, 1.0, 0.78), earth, 0.2) * mix(1.10, 1.62, smoothstep(0.25, 0.75, mid * 0.6 + tiny * 0.4));
	trod = mix(earth, trod, clamp(max(w_path * 0.75, smoothstep(0.55, 0.8, mid * 0.5 + small * 0.5) * 0.7), 0.06, 0.62) * (1.0 - way * 0.8) * (1.0 - dirt * 0.5));
	// packed smooth and pale by feet, the stones trodden in or kicked aside
	vec3 packed = textureLod(yard_alb, uv * 0.8, 5.5).rgb * 0.44;
	packed = vec3(dot(packed, vec3(0.3, 0.59, 0.11))) * vec3(1.24, 1.0, 0.74) * (1.45 + 0.5 * (tiny - 0.5) + 0.35 * (small - 0.5));
	trod = mix(trod, mix(packed, trod, 0.22), way * 0.92);
	trod = mix(trod, trod * vec3(0.52, 0.46, 0.40), dirt * (0.6 + 0.4 * tiny));   // ash, dung and slops
	float wisps = smoothstep(0.62, 0.95, wear.b * 0.72 + gl * 2.2 + (tiny - 0.5) * 0.5) * step(0.02, wear.b);
	trod = mix(trod, vec3(0.36, 0.27, 0.13) * (0.5 + gl * 3.6), wisps * 0.8);
	col = mix(col, trod, w_trod);
	col = mix(col, col * vec3(0.34, 0.31, 0.29), scorch * w_yard * smoothstep(0.4, 0.7, small));

	float lying = snow * smoothstep(0.55, 0.30, slope + (small - 0.5) * 0.16) * smoothstep(0.10, 0.34, snow + (mid - 0.5) * 0.5 + (small - 0.5) * 0.25);
	float ice = smoothstep(-70.0, 60.0, wpos.y - snow_line + (broad - 0.5) * 260.0 + (mid - 0.5) * 120.0);
	lying = max(lying, ice * smoothstep(0.80, 0.52, slope + (mid - 0.5) * 0.2));
	lying *= 1.0 - max(way * 0.92, dirt * 0.75);
	// feet: the yards' snow is pocked and grey, only the open ground is clean
	float feet = max(w_yard, w_path) * smoothstep(0.30, 0.62, vnoise(wpos.xz * 3.1) * 0.55 + small * 0.6);
	lying *= 1.0 - feet * 0.55;
	col = mix(col, vec3(0.74, 0.77, 0.82) * (0.88 + small * 0.10 + tiny * 0.06) * (1.0 - feet * 0.22), lying);

	float level = smoothstep(0.06, 0.01, slope);
	float pool = puddles * level * smoothstep(0.62, 0.70, mid * 0.6 + small * 0.4) * (1.0 - lying);
	float damp = max(wetness, smoothstep(0.1, 0.8, wear.a + (small - 0.5) * 0.4) * 0.9);
	col *= mix(1.0, 0.56, damp * (1.0 - lying));
	col = mix(col, air_colour.rgb * 0.55, pool * 0.6);
	ALBEDO = col;
	ROUGHNESS = mix(mix(0.96, 0.62, damp * 0.8), 0.12, pool);
	SPECULAR = mix(0.25, 0.5, max(pool, wetness * 0.5));

	if (dist < 220.0) {
		vec3 nm = texture(bare_nor, uv * 0.8).xyz * 2.0 - 1.0;
		vec3 rm = mix(texture(rock_nor, rv).xyz, texture(rock_nor, ru).xyz, sx) * 2.0 - 1.0;
		float k = 1.0 - smoothstep(90.0, 220.0, dist);
		vec3 bent = n + vec3(nm.x, 0.0, nm.y) * 0.45 * (1.0 - max(way * 0.8, w_yard * 0.45)) * (1.0 - w_rock) * k * (1.0 - lying) * (1.0 - pool)
			+ mix(vec3(rm.x, rm.y, 0.0), vec3(0.0, rm.y, rm.x), sx) * 0.75 * w_rock * k;
		NORMAL = normalize((VIEW_MATRIX * vec4(normalize(bent), 0.0)).xyz);
	}
}
