class_name Blast
extends RefCounted
## What a grenade going off looks and sounds like: a flash of a frame or
## two, earth thrown up in clods, a brown column that hangs and thins, and
## the sound arriving after the light when it is far. Flat colours, no
## lights. A picture only: the hurt is Grenade's.

const FAR := 260.0
const HEARD := 700.0
const SOUND := 343.0

static var _clod: ArrayMesh
static var _smoke_mat: StandardMaterial3D
static var _earth_mat: StandardMaterial3D


static func show(parent: Node, at: Vector3) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var cam := parent.get_viewport().get_camera_3d()
	var far := cam.global_position.distance_to(at) if cam else 0.0
	_sound(parent, at, far)
	if far < 45.0:
		Events.camera_shake_requested.emit(clampf(1.1 - far / 40.0, 0.05, 0.9))
		if far < 18.0:
			Events.haptic_requested.emit("heavy")
	if far > FAR:
		return
	var kind: Dictionary = GunImpact.KINDS.soil
	if Reactions.ground_at(at) == &"snow":
		kind = GunImpact.KINDS.snow
	GroundBend.blow(at, 14.0)
	HitMarks.scorch(parent, at)
	_flash(parent, at)
	_earth(parent, at, kind.chip)
	_smoke(parent, at, (kind.puff as Color).lerp(Color(0.25, 0.2, 0.15), 0.75))


static func _flash(parent: Node, at: Vector3) -> void:
	var mi := GunFx._place(parent, _dot_quad())
	var m := GunFx._flat(Color(1.0, 0.82, 0.5))
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.albedo_texture = VFX.soft_dot()
	mi.material_override = m
	mi.global_position = at + Vector3.UP * 0.5
	mi.scale = Vector3.ONE * 4.0
	var tw := mi.create_tween()
	tw.tween_interval(0.06)
	tw.tween_callback(mi.queue_free)


static func _dot_quad() -> QuadMesh:
	if GunFx._puff == null:
		GunFx._puff = QuadMesh.new()
		GunFx._puff.size = Vector2.ONE
	return GunFx._puff


## Clods of earth: up, out and down again.
static func _earth(parent: Node, at: Vector3, colour: Color) -> void:
	var p := GPUParticles3D.new()
	p.amount = maxi(14, int(48 * VFX._q()))
	p.lifetime = 1.5
	p.one_shot = true
	p.explosiveness = 0.98
	p.fixed_fps = 0
	p.visibility_aabb = AABB(Vector3(-9, -2, -9), Vector3(18, 12, 18))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.35
	pm.direction = Vector3.UP
	pm.spread = 52.0
	pm.initial_velocity_min = 4.0
	pm.initial_velocity_max = 12.5
	pm.gravity = Vector3(0, -12.0, 0)
	pm.angle_min = -180.0
	pm.angle_max = 180.0
	pm.scale_min = 0.6
	pm.scale_max = 2.6
	p.process_material = pm
	if _clod == null:
		_clod = _clod_mesh()
	p.draw_pass_1 = _clod
	if _earth_mat == null:
		_earth_mat = StandardMaterial3D.new()
		_earth_mat.roughness = 1.0
	_earth_mat.albedo_color = colour
	p.material_override = _earth_mat
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_run(parent, p, at, 1.8)


static func _smoke(parent: Node, at: Vector3, colour: Color) -> void:
	var p := GPUParticles3D.new()
	p.amount = maxi(8, int(20 * VFX._q()))
	p.lifetime = 4.2
	p.one_shot = true
	p.explosiveness = 0.94
	p.fixed_fps = 0
	p.visibility_aabb = AABB(Vector3(-8, -2, -8), Vector3(16, 13, 16))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.6
	pm.direction = Vector3.UP
	pm.spread = 42.0
	pm.initial_velocity_min = 1.6
	pm.initial_velocity_max = 7.5
	pm.damping_min = 3.2
	pm.damping_max = 5.0
	var wind := Weather.WIND_DIR * Weather.WIND
	pm.gravity = Vector3(wind.x * 0.5, 0.35, wind.y * 0.5)
	pm.angle_min = -180.0
	pm.angle_max = 180.0
	pm.angular_velocity_min = -14.0
	pm.angular_velocity_max = 14.0
	pm.scale_min = 0.8
	pm.scale_max = 1.5
	var grow := Curve.new()
	grow.max_value = 3.0
	grow.add_point(Vector2(0, 0.55))
	grow.add_point(Vector2(0.18, 1.5))
	grow.add_point(Vector2(1, 2.7))
	var gt := CurveTexture.new()
	gt.curve = grow
	pm.scale_curve = gt
	var g := Gradient.new()
	g.set_color(0, Color(colour.darkened(0.35), 0.85))
	g.add_point(0.35, Color(colour, 0.5))
	g.set_color(g.get_point_count() - 1, Color(colour.lightened(0.1), 0.0))
	var ramp := GradientTexture1D.new()
	ramp.gradient = g
	pm.color_ramp = ramp
	p.process_material = pm
	p.draw_pass_1 = _dot_quad()
	if _smoke_mat == null:
		_smoke_mat = StandardMaterial3D.new()
		_smoke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_smoke_mat.vertex_color_use_as_albedo = true
		_smoke_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_smoke_mat.billboard_keep_scale = true
		_smoke_mat.albedo_texture = _cloud()
		_smoke_mat.roughness = 1.0
		_smoke_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	p.material_override = _smoke_mat
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_run(parent, p, at + Vector3.UP * 0.2, 4.6)


static func _run(parent: Node, p: GPUParticles3D, at: Vector3, life: float) -> void:
	parent.add_child(p)
	p.global_position = at
	p.emitting = true
	VFX._free_after(p, life)


## A ragged puff (noise in a soft circle), made once.
static var _puff_tex: Texture2D
static func _cloud() -> Texture2D:
	if _puff_tex:
		return _puff_tex
	var n := FastNoiseLite.new()
	n.seed = 11
	n.frequency = 0.045
	n.fractal_octaves = 3
	const S := 64
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	for y in S:
		for x in S:
			var d := Vector2(x - S * 0.5 + 0.5, y - S * 0.5 + 0.5).length() / (S * 0.5)
			var v := n.get_noise_2d(x, y)
			var a := smoothstep(1.0, 0.25, d + v * 0.45) * smoothstep(1.0, 0.82, d)
			var l := 0.86 + 0.28 * n.get_noise_2d(x + 40, y - 18)
			img.set_pixel(x, y, Color(l, l, l, a))
	_puff_tex = ImageTexture.create_from_image(img)
	return _puff_tex


static func _clod_mesh() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p: Array[Vector3] = []
	for v: Vector3 in [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		p.append(v * 0.06 * rng.randf_range(0.7, 1.3))
	for f: Array in [[0, 3, 4], [0, 4, 2], [0, 2, 5], [0, 5, 3], [1, 4, 3], [1, 2, 4], [1, 5, 2], [1, 3, 5]]:
		for i: int in f:
			st.add_vertex(p[i])
	st.generate_normals()
	return st.commit()


## Heard far off, and later the further it is.
static func _sound(parent: Node, at: Vector3, far: float) -> void:
	if far > HEARD:
		return
	var a := AudioStreamPlayer3D.new()
	a.bus = &"SFX"
	a.stream = Sfx.stream(&"grenade_blast")
	a.unit_size = 28.0
	a.max_distance = HEARD
	a.attenuation_filter_cutoff_hz = 3500.0
	a.pitch_scale = randf_range(0.94, 1.05)
	parent.add_child(a)
	a.global_position = at
	a.finished.connect(a.queue_free)
	var late := far / SOUND
	if late < 0.03:
		a.play()
	else:
		var tw := a.create_tween()
		tw.tween_interval(late)
		tw.tween_callback(a.play)
