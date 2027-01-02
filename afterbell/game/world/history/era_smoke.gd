class_name EraSmoke
extends Node3D
## Straw smoke filling a room below ground: thick grey rolls that hang under
## the roof, thin air near the floor. Whoever stands in it runs out of
## breath, twice as slowly when low; the scene decides what then.

signal choked

const BREATH := 16.0             ## seconds standing
const LOW := 0.28                ## of that, when crouched

var reach := 9.0
var high := 6.0
var breath := 1.0
var on := false
static var _puff: ImageTexture


func _init() -> void:
	name = "Smoke"


func setup(at: Vector3, r: float, h: float) -> EraSmoke:
	position = at
	reach = r
	high = h
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.60, 0.58, 0.53, 0.70)
	mat.albedo_texture = puff()
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.proximity_fade_enabled = bool(Settings.phone_value(false, true))
	mat.proximity_fade_distance = 1.2
	var out := mat.duplicate() as StandardMaterial3D      # against the sky it is dark
	out.albedo_color = Color(0.36, 0.34, 0.30, 0.95)
	out.proximity_fade_enabled = false
	for part: Array in [[Vector3(0, h * 0.62, 0), Vector3(r * 0.8, h * 0.22, r * 0.8), 34, 5.0, 0.25, mat], [Vector3(r + 0.8, 2.6, 0), Vector3(0.6, 0.4, 0.9), 40, 3.6, 2.6, out]]:
		var p := GPUParticles3D.new()
		p.amount = maxi(8, int(int(part[2]) * VFX._q()))
		p.lifetime = 7.0
		p.preprocess = 7.0
		p.position = part[0]
		p.visibility_aabb = AABB(Vector3(-r - 6, -4, -r - 6), Vector3(r * 2 + 12, 26, r * 2 + 12))
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = part[1]
		pm.direction = Vector3.UP
		pm.spread = 40.0 if part[5] == mat else 14.0
		pm.initial_velocity_min = part[4] * 0.5
		pm.initial_velocity_max = part[4]
		pm.gravity = Vector3.ZERO
		pm.angle_min = -180.0
		pm.angle_max = 180.0
		pm.scale_min = 0.8
		pm.scale_max = 1.3
		var fade := Gradient.new()
		fade.offsets = PackedFloat32Array([0.0, 0.25, 0.7, 1.0])
		fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0.8), Color(1, 1, 1, 0)])
		var ramp := GradientTexture1D.new()
		ramp.gradient = fade
		pm.color_ramp = ramp
		p.process_material = pm
		var q := QuadMesh.new()
		q.size = Vector2.ONE * float(part[3])
		q.material = part[5]
		p.draw_pass_1 = q
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
	return self


## A torn round puff, in place of a smooth dot.
static func puff() -> Texture2D:
	if _puff == null:
		var noise := FastNoiseLite.new()
		noise.frequency = 0.045
		noise.fractal_octaves = 3
		var img := Image.create(64, 64, true, Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				var d := Vector2(x - 31.5, y - 31.5).length() / 31.5
				var a := smoothstep(0.98, 0.25, d + noise.get_noise_2d(x, y) * 0.55)
				var k := 0.84 + 0.16 * noise.get_noise_2d(x * 1.7 + 90.0, y * 1.7)
				img.set_pixel(x, y, Color(k, k, k, a * smoothstep(1.0, 0.8, d)))
		img.generate_mipmaps()
		_puff = ImageTexture.create_from_image(img)
	return _puff


## How deep in it `p` is: 0 outside, 1 well inside.
func depth(p: Vector3) -> float:
	var d := p - global_position
	if d.y < -1.0 or d.y > high:
		return 0.0
	return 1.0 - smoothstep(reach - 1.5, reach + 0.5, Vector2(d.x, d.z).length())


## One frame of breathing at `p`. The share of breath left.
func breathe(p: Vector3, low: bool, delta: float) -> float:
	if not on:
		return 1.0
	if depth(p) > 0.4:
		breath = maxf(0.0, breath - delta / BREATH * (LOW if low else 1.0))
		if breath <= 0.0:
			breath = 1.0
			choked.emit()
	else:
		breath = minf(1.0, breath + delta / 3.0)
	return breath


func set_on(yes: bool) -> void:
	on = yes
	breath = 1.0
	visible = yes
	for c in get_children():
		if c is GPUParticles3D:
			(c as GPUParticles3D).emitting = yes
			if yes:
				(c as GPUParticles3D).restart()      # full at once, not filling while one looks
