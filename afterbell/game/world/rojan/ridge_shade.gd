class_name RidgeShade
extends RefCounted
## The mountains' shadow on whatever the engine's own materials draw: people,
## animals, cars, things. The ground, rock, walls and plants ask the bake
## (shaders/mountain_sun.gdshaderinc); these cannot, so a coarse copy of the
## ridges is drawn into the sun's shadow map and nowhere else. One draw, no
## node, no collision; cosmetic, each machine its own.

const STEP := 96.0              ## metres between its points
const SUNK := 8.0               ## it lies this far under the land
const NEAR := 160.0             ## round the eye it is taken down altogether: a
const WHOLE := 420.0            ## coarse hill would shade the real one's hollows
const CODE := """
shader_type spatial;
render_mode cull_disabled;
uniform vec2 eye = vec2(0.0);
void vertex() {
	VERTEX.y -= 600.0 * (1.0 - smoothstep(%.1f, %.1f, distance(VERTEX.xz, eye)));
}
void fragment() { ALBEDO = vec3(0.0); }
"""

var mesh: ArrayMesh
var _mat := ShaderMaterial.new()
var _instance: RID


func _init(t: RojanTerrain, scenario: RID) -> void:
	mesh = _ridges(t)
	_mat.shader = Shader.new()
	_mat.shader.code = CODE % [NEAR, WHOLE]
	mesh.surface_set_material(0, _mat)
	_instance = RenderingServer.instance_create2(mesh.get_rid(), scenario)
	RenderingServer.instance_geometry_set_cast_shadows_setting(_instance, RenderingServer.SHADOW_CASTING_SETTING_SHADOWS_ONLY)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _instance.is_valid():
		RenderingServer.free_rid(_instance)


func look_from(at: Vector2) -> void:
	_mat.set_shader_parameter("eye", at)


static func _ridges(t: RojanTerrain) -> ArrayMesh:
	var n := int(RojanTerrain.SIZE / STEP) + 1
	var v := PackedVector3Array()
	var idx := PackedInt32Array()
	for z in n:
		for x in n:
			var p := Vector2(x, z) * STEP - Vector2.ONE * RojanTerrain.HALF
			v.append(Vector3(p.x, t.height(p.x, p.y) - SUNK, p.y))
			if x > 0 and z > 0:
				var i := z * n + x
				idx.append_array(PackedInt32Array([i - n - 1, i - n, i, i - n - 1, i, i - 1]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m
