shader_type spatial;
// Island ground: grass tinted by the vertex colour (green/dry variation),
// rock on steep slopes and grained sand at the shore. The blend weights come
// from the mesh (UV2.x rock, UV2.y sand), so the shader does no height or
// slope work of its own. Sand darkens where it is wet, just above the sea.
// In rain (global wetness, milestone F) everything darkens and turns
// glossy, and puddles form on flat grass and paths with rain rings in them.
// Under snow (global snow_cover, the Frostmarch) flat ground above the
// tide line turns white in drifts; steep rock stays bare and dark.
render_mode cull_back;

uniform sampler2D grass_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 rock_tint : source_color = vec3(0.7, 0.68, 0.64);
uniform vec3 sand_tint : source_color = vec3(0.92, 0.85, 0.66);
uniform float sea_level = 0.0;
uniform float wet_band = 0.55;
uniform sampler2D puddle_noise : filter_linear_mipmap, repeat_enable;
global uniform float wetness;
global uniform float snow_cover;
// What the elements did to the ground (world/elements/elements.gd), one
// texel per 2 m cell over the land's square: R scorched by fire, G snow
// melted by heat, B frozen over. Black (nothing) when unset.
uniform sampler2D elements_map : hint_default_black, filter_linear, repeat_disable;
uniform float elements_size = 160.0;

varying float v_height;
varying vec2 v_xz;

void vertex() {
	v_height = VERTEX.y;
	v_xz = VERTEX.xz;
}

float hash12(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Expanding rings from raindrops, one drop per cell at a random phase.
float rain_rings(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p) - 0.5;
	float rnd = hash12(cell);
	vec2 o = vec2(hash12(cell + 3.1), hash12(cell + 7.7)) - 0.5;
	float ph = fract(TIME * 0.8 + rnd);
	float r = length(f - o * 0.5);
	return smoothstep(0.035, 0.0, abs(r - ph * 0.45)) * (1.0 - ph);
}

void fragment() {
	float rw = clamp(UV2.x, 0.0, 1.0);
	float sw = clamp(UV2.y, 0.0, 1.0);
	// Large-scale variation, so a hillside is not one tile repeated:
	// a slow field (m1, ~70 m) and a patchy one (m2, ~15 m).
	float m1 = texture(puddle_noise, v_xz * 0.014).r;
	float m2 = texture(puddle_noise, v_xz * 0.067 + vec2(0.37, 0.11)).r;
	// grass sampled twice at unrelated scales and blended by the noise
	// hides the tile's repeat
	vec3 ga = texture(grass_tex, UV).rgb;
	vec3 gb = texture(grass_tex, UV * 0.37 + vec2(0.21, 0.63)).rgb;
	vec3 g = mix(ga, gb, smoothstep(0.35, 0.65, m2) * 0.6) * COLOR.rgb;
	// lush hollows and sun-dried rises
	vec3 dry = g * vec3(1.18, 1.04, 0.62);
	vec3 lush = g * vec3(0.82, 0.95, 0.78);
	g = mix(lush, dry, smoothstep(0.3, 0.75, m1));
	g *= 0.88 + 0.24 * m2;
	vec3 r = texture(rock_tex, UV * 0.6).rgb * rock_tint * 1.35;
	float grain = dot(texture(rock_tex, UV * 2.7).rgb, vec3(0.333));
	vec3 s = sand_tint * (0.78 + 0.45 * grain);
	float wet = 1.0 - smoothstep(sea_level, sea_level + wet_band, v_height);
	s *= mix(1.0, 0.68, wet);
	// Bare earth where the grass wears thin, and stony ground at the
	// foot of slopes: patches, not a pattern.
	float earth = smoothstep(0.6, 0.78, m2 * 0.65 + m1 * 0.35 + grain * 0.12) * (1.0 - sw);
	float stony = smoothstep(0.15, 0.45, rw) * (1.0 - smoothstep(0.55, 0.9, rw)) * 0.6;
	vec3 soil = vec3(0.4, 0.31, 0.22) * (0.62 + 0.7 * grain);
	vec3 pebbles = mix(soil, r * 1.1, smoothstep(0.45, 0.7, grain));
	g = mix(g, soil, earth * 0.85);
	g = mix(g, pebbles, stony);
	// Worn ground along paths and roads (vertex alpha, set by RegionBuilder
	// from the paths): packed earth with a little grit, the grass trodden away.
	float worn = (1.0 - clamp(COLOR.a, 0.0, 1.0)) * (1.0 - sw);
	vec3 trodden = mix(soil * vec3(1.1, 1.05, 0.98), pebbles, 0.25 * smoothstep(0.4, 0.8, grain));
	g = mix(g, trodden, smoothstep(0.0, 1.0, worn) * 0.92);
	vec3 alb = mix(mix(g, r, rw), s, sw);
	vec3 n = mix(texture(grass_nrm, UV).rgb, texture(rock_nrm, UV * 0.6).rgb, max(rw, max(max(earth * 0.7, stony), worn * 0.8)));
	n = mix(n, vec3(0.5, 0.5, 1.0), sw * 0.7);
	float rough = mix(0.95, 0.55, wet * sw);
	float spec = mix(0.3, 0.5, wet * sw);
	vec3 el = texture(elements_map, v_xz / elements_size + 0.5).rgb;
	if (el.r > 0.001) {
		// burnt ground: charcoal and grey ash, the grass gone
		// the ground's own texture shows through, blackened; drifts of pale
		// ash lie in patches, and the edge of the burn is only singed
		float patch = smoothstep(0.45, 0.85, texture(puddle_noise, v_xz * 0.23).r + grain * 0.3);
		vec3 coal = alb * vec3(0.2, 0.18, 0.16) + vec3(0.015);
		vec3 ash = vec3(0.19, 0.18, 0.17) * (0.8 + 0.4 * grain);
		vec3 burnt = mix(coal, ash, patch * 0.55);
		alb = mix(alb, burnt, smoothstep(0.0, 0.7, el.r) * (1.0 - sw));
		rough = mix(rough, 0.98, el.r);
	}
	if (snow_cover > 0.001) {
		// Drifts: the snow line wanders with noise; rock shows through on
		// slopes, and the shingle at the waterline stays dark and wet.
		float drift = texture(puddle_noise, v_xz * 0.02).r;
		float above = smoothstep(sea_level + 0.3, sea_level + 0.9 + drift * 0.7, v_height);
		float sn = snow_cover * above * (1.0 - smoothstep(0.35, 0.85, rw - drift * 0.25)) * (1.0 - el.g);
		vec3 white = vec3(0.9, 0.93, 0.98) * (0.88 + 0.16 * grain);
		// faint blue in the hollows between drifts
		white = mix(white, vec3(0.74, 0.8, 0.92), smoothstep(0.55, 0.2, drift) * 0.5);
		alb = mix(alb, white, sn);
		n = mix(n, vec3(0.5, 0.5, 1.0), sn * 0.6);
		rough = mix(rough, 0.72, sn);
		spec = mix(spec, 0.42, sn);
	}
	if (wetness > 0.001) {
		// Soaked ground: darker and glossier; rock and sand gloss most.
		alb *= mix(vec3(1.0), vec3(0.6, 0.64, 0.6), wetness);
		rough = mix(rough, mix(0.82, 0.4, max(rw, sw)), wetness);
		spec = mix(spec, mix(0.22, 0.45, max(rw, sw)), wetness);
		// Puddles fill in over the rain on flat, non-sand ground.
		float pn = texture(puddle_noise, v_xz * 0.045).r;
		float fill = smoothstep(0.72, 0.8, pn + 0.05 * wetness) * smoothstep(0.35, 1.0, wetness);
		float puddle = fill * (1.0 - rw) * (1.0 - sw);
		float ring = rain_rings(v_xz * 3.0) * puddle * wetness;
		alb = mix(alb, alb * 0.3, puddle);
		rough = mix(rough, 0.04, puddle);
		spec = mix(spec, 0.42, puddle);
		n = mix(n, vec3(0.5, 0.5, 1.0), puddle * 0.9);
		n.xy += vec2(ring) * 0.2;
	}
	if (el.b > 0.001) {
		// a frozen puddle: pale, glassy, smooth
		alb = mix(alb, vec3(0.7, 0.8, 0.9), el.b * 0.55);
		rough = mix(rough, 0.06, el.b);
		spec = mix(spec, 0.55, el.b);
		n = mix(n, vec3(0.5, 0.5, 1.0), el.b);
	}
	ALBEDO = alb;
	NORMAL_MAP = n;
	ROUGHNESS = rough;
	SPECULAR = spec;
}
