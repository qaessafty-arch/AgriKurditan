shader_type spatial;
// A mythic creature's aura: a glowing shell drawn as a second pass over
// its body (Creature sets it as next_pass on every surface). The shell is
// pushed out a little along the normal and lights up where the surface
// turns away from the camera (a Fresnel rim), so the creature reads as
// wrapped in light without hiding its texture. It breathes slowly, flares
// when the creature attacks or is hit (flare), and fades as it dies
// (fade). Additive, unshaded, no depth write: cheap on a phone.
render_mode blend_add, unshaded, cull_back, depth_draw_never, shadows_disabled;

uniform vec4 aura_color : source_color = vec4(1.0, 0.45, 0.1, 1.0);
uniform float grow = 0.02;
uniform float power = 2.2;
uniform float strength = 1.3;
uniform float flare = 0.0;
uniform float fade = 1.0;
uniform float phase = 0.0;

void vertex() {
	VERTEX += NORMAL * grow;
}

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), power);
	float breathe = 0.78 + 0.22 * sin(TIME * 1.7 + phase);
	float k = rim * strength * breathe * (1.0 + flare * 1.6) * fade;
	ALBEDO = aura_color.rgb * k;
}
