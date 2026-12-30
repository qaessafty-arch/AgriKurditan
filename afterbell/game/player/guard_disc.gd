class_name GuardDisc
extends MeshInstance3D
## The disc that shows a guard held up with bare hands (PlayerCombat); a
## shield is its own sign and has none.


func _init() -> void:
	var m := CylinderMesh.new()
	m.top_radius = 0.75
	m.bottom_radius = 0.75
	m.height = 0.04
	m.radial_segments = 24
	mesh = m
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.55, 0.8, 1.0, 0.28)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func hold(player: Player, fresh: bool) -> void:
	visible = true
	global_position = player.global_position + Vector3.UP * 1.0 + player.facing * 0.6
	look_at(global_position + player.facing, Vector3.UP)
	rotate_object_local(Vector3.RIGHT, PI * 0.5)
	(material_override as StandardMaterial3D).albedo_color.a = 0.55 if fresh else 0.28
