class_name VFX
extends RefCounted
## Effect factory. Every effect has a start, active and end phase, a fixed
## lifetime after which it frees itself, and particle counts scaled by the
## quality preset (graphics/quality). Effects use additive unshaded
## materials so they read clearly against both realities.

static func _q() -> float:
	return Settings.quality_value(0.45, 1.0, 1.5)


static func additive(color: Color, energy := 2.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(color.r * energy, color.g * energy, color.b * energy, 1.0)
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = false
	return m


static func _spark_mesh(color: Color, size := 0.08) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := additive(color)
	m.albedo_texture = soft_dot()
	q.material = m
	return q


static var _dot: Texture2D
static func soft_dot() -> Texture2D:
	if _dot:
		return _dot
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var d := Vector2(x - 15.5, y - 15.5).length() / 15.5
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	_dot = ImageTexture.create_from_image(img)
	return _dot


static func _fade_gradient(color: Color) -> GradientTexture1D:
	var g := Gradient.new()
	g.set_color(0, Color(color, 1.0))
	g.set_color(1, Color(color.darkened(0.3), 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	return gt


## Burst of sparks: used at both ends of a Blink and for pickups.
static func burst(parent: Node, pos: Vector3, color: Color, amount := 40, speed := 4.0, lifetime := 0.6) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = maxi(4, int(amount * _q()))
	p.one_shot = true
	p.explosiveness = 0.92
	p.lifetime = lifetime
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.35
	pm.direction = Vector3.UP
	pm.spread = 180.0
	pm.initial_velocity_min = speed * 0.4
	pm.initial_velocity_max = speed
	pm.gravity = Vector3(0, -2.0, 0)
	pm.damping_min = 2.0
	pm.damping_max = 4.0
	pm.scale_min = 0.6
	pm.scale_max = 1.6
	pm.color_ramp = _fade_gradient(color)
	p.process_material = pm
	p.draw_pass_1 = _spark_mesh(color, 0.12)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	p.layers = 1 << 19
	_free_after(p, lifetime + 0.2)
	return p


## A low ring of dust kicked out along the ground (giant footfalls,
## landings). Alpha-blended, lit-looking brown puffs that rise a little
## and fade.
static func dust(parent: Node, pos: Vector3, radius := 1.0, color := Color(0.55, 0.48, 0.38)) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = maxi(6, int(18 * _q()))
	p.one_shot = true
	p.explosiveness = 0.95
	p.lifetime = 1.1
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3.UP
	pm.emission_ring_radius = radius * 0.5
	pm.emission_ring_inner_radius = radius * 0.3
	pm.emission_ring_height = 0.05
	pm.direction = Vector3(1, 0.25, 0)
	pm.spread = 180.0
	pm.flatness = 0.85
	pm.initial_velocity_min = radius * 1.2
	pm.initial_velocity_max = radius * 2.4
	pm.gravity = Vector3(0, 0.35, 0)
	pm.damping_min = radius * 2.0
	pm.damping_max = radius * 3.0
	pm.scale_min = 1.0
	pm.scale_max = 1.8
	var g := Gradient.new()
	g.set_color(0, Color(color, 0.55))
	g.set_color(1, Color(color.lightened(0.15), 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	var sc := Curve.new()
	sc.add_point(Vector2(0, 0.5))
	sc.add_point(Vector2(1, 1.6))
	var st := CurveTexture.new()
	st.curve = sc
	pm.scale_curve = st
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2.ONE * maxf(0.5, radius * 0.9)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_texture = soft_dot()
	q.material = m
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.global_position = pos + Vector3.UP * 0.15
	p.emitting = true
	_free_after(p, 1.4)
	return p


## Stretched streak of light between two points (Blink trail).
static func streak(parent: Node, from: Vector3, to: Vector3, color: Color, life := 0.35) -> void:
	var mi := MeshInstance3D.new()
	var len := from.distance_to(to)
	var box := BoxMesh.new()
	box.size = Vector3(0.12, 1.2, len)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(color, 0.8)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	box.material = m
	mi.mesh = box
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = 1 << 19
	parent.add_child(mi)
	mi.global_position = (from + to) * 0.5 + Vector3.UP * 0.9
	if len > 0.01:
		mi.look_at(to + Vector3.UP * 0.9, Vector3.UP)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3(0.1, 0.2, 1.0), life).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(m, "albedo_color:a", 0.0, life)
	tw.tween_callback(mi.queue_free)


## Expanding ground ring (landing of a Blink, shard pickup).
static func shockwave(parent: Node, pos: Vector3, color: Color, radius := 1.6, life := 0.45) -> void:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.42
	tm.outer_radius = 0.5
	tm.rings = 24
	tm.ring_segments = 6
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(color, 1.0)
	tm.material = m
	mi.mesh = tm
	mi.scale = Vector3(0.3, 0.15, 0.3)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = 1 << 19
	parent.add_child(mi)
	mi.global_position = pos + Vector3.UP * 0.06
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3(radius * 2, 0.15, radius * 2), life).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(m, "albedo_color:a", 0.0, life)
	tw.tween_callback(mi.queue_free)


## Flash of light (short-lived OmniLight).
static func flash(parent: Node, pos: Vector3, color: Color, energy := 3.0, life := 0.3) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = 5.0
	parent.add_child(l)
	l.global_position = pos
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, life)
	tw.tween_callback(l.queue_free)


## Spiral motes drawn into an open portal (continuous).
static func portal_particles(color: Color) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = maxi(16, int(70 * _q()))
	p.lifetime = 2.2
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3(0, 0, 1)
	pm.emission_ring_radius = 2.9
	pm.emission_ring_inner_radius = 2.3
	pm.emission_ring_height = 0.6
	pm.radial_accel_min = -2.6
	pm.radial_accel_max = -1.6
	pm.orbit_velocity_min = 0.12
	pm.orbit_velocity_max = 0.25
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.5
	pm.scale_max = 1.4
	pm.color_ramp = _fade_gradient(color)
	p.process_material = pm
	p.draw_pass_1 = _spark_mesh(color, 0.1)
	p.visibility_aabb = AABB(Vector3(-4, -4, -2), Vector3(8, 8, 4))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## Floating motes that fill the Veil's air around the camera.
static func ambient_motes(color: Color) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = maxi(24, int(160 * _q()))
	p.lifetime = 7.0
	p.preprocess = 7.0
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(18, 6, 18)
	pm.direction = Vector3.UP
	pm.spread = 40.0
	pm.initial_velocity_min = 0.1
	pm.initial_velocity_max = 0.5
	pm.gravity = Vector3(0, 0.05, 0)
	pm.turbulence_enabled = Settings.get_value("graphics/quality") == "high"
	pm.scale_min = 0.4
	pm.scale_max = 1.2
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.2, 0.8, 1.0])
	g.colors = PackedColorArray([Color(color, 0), Color(color, 1), Color(color, 1), Color(color, 0)])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	p.process_material = pm
	p.draw_pass_1 = _spark_mesh(color, 0.07)
	p.visibility_aabb = AABB(Vector3(-20, -8, -20), Vector3(40, 16, 40))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


static func _free_after(n: Node, seconds: float) -> void:
	# bound to n itself: if n goes first (a region unloading) the
	# connection goes with it instead of calling into a freed capture
	n.get_tree().create_timer(seconds).timeout.connect(n.queue_free)


## A sword arc in front of a fighter. `facing` is the swing's forward;
## `tilt` rolls the arc (0 = flat, +-1 = diagonal); `flip` mirrors the
## direction of the sweep; `radius` is the reach.
static func slash(parent: Node, origin: Vector3, facing: Vector3, color: Color, radius := 1.8, arc_deg := 150.0, tilt := 0.0, flip := false, life := 0.22, width := 0.75) -> MeshInstance3D:
	var seg := 18
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := deg_to_rad(arc_deg) * 0.5
	var r0 := maxf(0.1, radius - width)
	for i in seg:
		var t0 := float(i) / seg
		var t1 := float(i + 1) / seg
		var a0 := lerpf(-half, half, t0) * (-1.0 if flip else 1.0)
		var a1 := lerpf(-half, half, t1) * (-1.0 if flip else 1.0)
		var d0 := Vector3(sin(a0), 0, cos(a0))
		var d1 := Vector3(sin(a1), 0, cos(a1))
		var p0 := d0 * r0
		var p1 := d1 * r0
		var q0 := d0 * radius
		var q1 := d1 * radius
		for v in [[p0, Vector2(t0, 0)], [q0, Vector2(t0, 1)], [q1, Vector2(t1, 1)], [p0, Vector2(t0, 0)], [q1, Vector2(t1, 1)], [p1, Vector2(t1, 0)]]:
			st.set_uv(v[1])
			st.add_vertex(v[0])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = _slash_shader()
	m.set_shader_parameter("color", color)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = 1 << 19
	parent.add_child(mi)
	var f := Vector3(facing.x, 0, facing.z)
	f = f.normalized() if f.length() > 0.01 else Vector3.FORWARD
	var basis := Basis(Vector3.UP, atan2(f.x, f.z)) * Basis(Vector3.BACK, tilt * 0.7)
	mi.global_transform = Transform3D(basis, origin)
	var tw := mi.create_tween()
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("progress", v), 0.0, 1.0, life * 0.55)
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("fade", v), 1.0, 0.0, life * 0.6)
	tw.tween_callback(mi.queue_free)
	return mi


static var _slash: Shader
static func _slash_shader() -> Shader:
	if _slash == null:
		_slash = load("res://shaders/slash.gdshader")
	return _slash


## Bright cross-shaped hit spark plus sparks, at an impact point.
static func impact(parent: Node, pos: Vector3, color: Color, big := false) -> void:
	burst(parent, pos, color, 26 if big else 14, 6.0 if big else 4.0, 0.3)
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.4, 0.12) * (1.6 if big else 1.0)
	var m := additive(color, 4.0)
	m.vertex_color_use_as_albedo = false
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_texture = soft_dot()
	q.material = m
	mi.mesh = q
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = 1 << 19
	parent.add_child(mi)
	mi.global_position = pos
	mi.rotation.z = randf() * PI
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3(1.6, 0.2, 1), 0.16)
	tw.tween_callback(mi.queue_free)


## A vertical bolt of lightning from the sky to `pos`.
static func lightning(parent: Node, pos: Vector3, color: Color, height := 14.0) -> void:
	var pts: Array[Vector3] = []
	var n := 9
	for i in n + 1:
		var t := float(i) / n
		var jitter := Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6)) * (1.0 - absf(t - 0.5) * 1.4) if i > 0 and i < n else Vector3.ZERO
		pts.append(pos + Vector3.UP * (height * (1.0 - t)) + jitter)
	for i in n:
		streak(parent, pts[i] - Vector3.UP * 0.9, pts[i + 1] - Vector3.UP * 0.9, color, 0.25)
	flash(parent, pos + Vector3.UP, color, 8.0, 0.25)
	shockwave(parent, pos, color, 1.4, 0.3)
	burst(parent, pos + Vector3.UP * 0.3, color, 18, 6.0, 0.35)
