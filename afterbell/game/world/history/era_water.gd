class_name EraWater
extends RefCounted
## The rivers and lakes of the history chapters: the Rojan river's own water
## (RojanRiver.SHADER) on another bed, and a plain sheet for a far lake.

static var _river: ShaderMaterial
static var _lake: ShaderMaterial


static func _make() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = RojanRiver.SHADER
	mat.shader = sh
	var noise := FastNoiseLite.new()
	noise.frequency = 0.02
	var tex := NoiseTexture2D.new()
	tex.noise = noise
	tex.seamless = true
	tex.as_normal_map = true
	tex.bump_strength = 6.0
	tex.width = 256
	tex.height = 256
	mat.set_shader_parameter("ripples", tex)
	return mat


static func material() -> ShaderMaterial:
	if _river == null:
		_river = _make()
	return _river


const LAKE := """
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx, world_vertex_coords;
uniform vec3 deep : source_color = vec3(0.30, 0.40, 0.44);
global uniform vec4 air_colour;
varying vec3 w;
void vertex() { w = VERTEX; }
void fragment() {
	float d = length(w - CAMERA_POSITION_WORLD);
	float a = sin(w.x * 0.05 + TIME * 0.4) * sin(w.z * 0.031 - TIME * 0.3);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(a * 0.02, 1.0, a * 0.015)), 0.0)).xyz);
	ALBEDO = mix(deep, air_colour.rgb, air_colour.a * 0.7) * (0.95 + 0.05 * a);
	ROUGHNESS = mix(0.18, 0.4, smoothstep(200.0, 2000.0, d));
	SPECULAR = 0.5;
}
"""


## Salt water to the horizon.
static func lake() -> ShaderMaterial:
	if _lake == null:
		_lake = ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = LAKE
		_lake.shader = sh
	return _lake
