class_name MuzzleFx
extends RefCounted
## The gas at a muzzle: a ragged ball of fire for a twentieth of a second,
## then grey smoke that drifts off, more of it from a shotgun and a rifle
## than from a pistol; and a kick of dust off the ground when a long gun is
## fired low. Made of soft pictures drawn once; no lights.

const SIZE := {"rifle": 1.0, "automatic": 0.85, "carbine": 0.9, "shotgun": 1.35, "sidearm": 0.55, "compact": 0.45, "revolver": 0.8}
const NEAR := 60.0             ## smoke nearer than this only
const LOW := 0.75              ## metres: a muzzle this low stirs the ground

static var _fire: Texture2D
static var _quad: QuadMesh


## A burst of hot gas: white in the middle, orange at ragged ends.
static func fire() -> Texture2D:
	if _fire == null:
		var rng := RandomNumberGenerator.new()
		rng.seed = 19
		var rays := PackedFloat32Array()
		for i in 13:
			rays.append(rng.randf_range(0.35, 1.0))
		var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				var p := (Vector2(x, y) - Vector2(31.5, 31.5)) / 32.0
				var a := (p.angle() + PI) / TAU * 13.0
				var i := int(a) % 13
				var edge := lerpf(rays[i], rays[(i + 1) % 13], smoothstep(0.0, 1.0, a - floorf(a)))
				var k := clampf(1.0 - p.length() / maxf(edge, 0.05), 0.0, 1.0)
				img.set_pixel(x, y, Color(1.0, lerpf(0.42, 0.96, k), lerpf(0.10, 0.82, k * k), minf(1.0, k * 2.4)))
		img.generate_mipmaps()
		_fire = ImageTexture.create_from_image(img)
	return _fire


static func _card(parent: Node, t: Texture2D, c: Color) -> MeshInstance3D:
	if _quad == null:
		_quad = QuadMesh.new()
	var mi := GunFx._place(parent, _quad)
	var m := GunFx._flat(c)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.albedo_texture = t
	mi.material_override = m
	return mi


static func show(parent: Node, gun: String, at: Vector3, dir: Vector3) -> void:
	if parent == null or not parent.is_inside_tree() or not GunFx._seen(parent, at):
		return
	var k: float = SIZE.get(gun, 1.0)
	GunFx.flash(parent, at, dir, k)
	var ball := _card(parent, fire(), Color.WHITE)
	(ball.material_override as StandardMaterial3D).blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ball.global_position = at + dir * 0.10 * k
	ball.scale = Vector3.ONE * randf_range(0.30, 0.42) * k
	ball.rotate_z(randf() * TAU)
	var tw := ball.create_tween()
	tw.tween_property(ball, "scale", ball.scale * 1.35, 0.05)
	tw.tween_callback(ball.queue_free)
	var cam := parent.get_viewport().get_camera_3d()
	if cam.global_position.distance_to(at) > NEAR or not Settings.quality_at_least("medium"):
		return
	_smoke(parent, at + dir * 0.18, dir * 1.1 * k + Vector3(0.15, 0.35, 0.1), 0.20 * k, 1.05 * k, Color(0.62, 0.61, 0.59, 0.30), 0.85)
	var t := RojanSoldier.terrain
	if t and SIZE.get(gun, 1.0) > 0.8 and at.y - t.height(at.x, at.z) < LOW:
		var g := Vector3(at.x, t.height(at.x, at.z) + 0.1, at.z) + Vector3(dir.x, 0, dir.z) * 0.5
		var s := Reactions.ground_at(g)
		if TyreGrip.dust_of(s, Weather.wetness) > 0.2:
			_smoke(parent, g, Vector3(dir.x, 0.35, dir.z) * 0.9, 0.35, 1.7, Color(TyreGrip.DUST.get(s, TyreGrip.DUST[&""]), 0.36), 1.1)


static func _smoke(parent: Node, at: Vector3, v: Vector3, from: float, to: float, c: Color, life: float) -> void:
	var p := _card(parent, WheelSpray.cloud(), Color(c.r, c.g, c.b, c.a))
	(p.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	(p.material_override as StandardMaterial3D).albedo_texture = VFX.soft_dot()
	p.global_position = at
	p.scale = Vector3.ONE * from
	var tw := p.create_tween()
	tw.tween_property(p, "scale", Vector3.ONE * to, life).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(p, "global_position", at + v * life * 0.7, life).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(p.material_override, "albedo_color:a", 0.0, life)
	tw.tween_callback(p.queue_free)
