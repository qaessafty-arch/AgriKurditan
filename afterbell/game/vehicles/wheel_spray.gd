class_name WheelSpray
extends Node3D
## What a vehicle throws up behind it and leaves on the ground: a cloud of
## dust or powder snow that hangs and drifts, clods of mud, stones and water
## that fly and fall, and its tracks. Two emitters of each at the back
## wheels, kept for as long as the vehicle is there; when it stands still or
## is far off they are off and cost nothing.

const SEEN := 160.0
const DUST_MOST := 84
const CLODS_MOST := 80

static var _puff: Texture2D
static var _lump: Texture2D

var dust: Array[GPUParticles3D] = []
var clods: Array[GPUParticles3D] = []
var amount := 0.0              ## of dust now, 0..1
var flying := 0.0              ## of clods now, 0..1
var _spots: Array[Vector3] = []
var _last: Array[Vector3] = [Vector3.INF, Vector3.INF]
var _on := &"-"
var _t := 0.0
var _wide := 1.0


## `spots`: where the back tyres meet the ground, in the vehicle's frame;
## `size`: 1 for the off-roader, more for a truck.
func setup(spots: Array[Vector3], size := 1.0) -> WheelSpray:
	name = "Spray"
	_spots = spots
	_wide = size
	for p in spots:
		dust.append(_emitter(p, _dust_way(size), DUST_MOST, 2.8, _quad(_dust_mat(cloud(), 0.36), 1.0)))
		clods.append(_emitter(p, _clod_way(size), CLODS_MOST, 0.9, _quad(_dust_mat(lump()), 0.10)))
	return self


func _emitter(at: Vector3, way: ParticleProcessMaterial, n: int, life: float, mesh: Mesh) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.position = at
	p.amount = maxi(8, int(n * Settings.quality_value(0.5, 1.0, 1.4)))
	p.lifetime = life
	p.local_coords = false
	p.emitting = false
	p.process_material = way
	p.draw_pass_1 = mesh
	p.fixed_fps = 30
	p.visibility_aabb = AABB(Vector3(-45, -8, -45), Vector3(90, 30, 90))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p


static func _quad(m: Material, size: float) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	q.material = m
	return q


static func _dust_mat(t: Texture2D, lift := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/wheel_dust.gdshader")
	m.set_shader_parameter("puff", t)
	m.set_shader_parameter("lift", lift)
	return m


static func _ramp(points: Array) -> GradientTexture1D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(points.map(func(p: Array) -> float: return p[0]))
	g.colors = PackedColorArray(points.map(func(p: Array) -> Color: return Color(1, 1, 1, p[1])))
	var t := GradientTexture1D.new()
	t.gradient = g
	return t


static func _grow(points: Array) -> CurveTexture:
	var c := Curve.new()
	c.max_value = 4.0
	for p: Array in points:
		c.add_point(Vector2(p[0], p[1]))
	var t := CurveTexture.new()
	t.curve = c
	return t


## Rolls up off the tread, spreads to a cloud taller than the car, drifts
## with the air and thins out.
static func _dust_way(size: float) -> ParticleProcessMaterial:
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(0.16, 0.05, 0.25) * size
	m.direction = Vector3(0, 0.75, 0.65)
	m.spread = 34.0
	m.inherit_velocity_ratio = 0.22      # it is dragged along in the car's wake
	m.initial_velocity_min = 0.7
	m.initial_velocity_max = 2.2
	m.gravity = Vector3(0.35, 0.12, 0.2)
	m.damping_min = 0.9
	m.damping_max = 1.6
	m.angle_min = -180.0
	m.angle_max = 180.0
	m.angular_velocity_min = -14.0
	m.angular_velocity_max = 14.0
	m.scale_min = 0.9 * size
	m.scale_max = 1.9 * size
	m.scale_curve = _grow([[0.0, 0.6], [0.10, 1.35], [0.45, 2.5], [1.0, 3.6]])
	m.color_ramp = _ramp([[0.0, 0.25], [0.03, 0.62], [0.25, 0.40], [0.60, 0.15], [1.0, 0.0]])
	return m


## Off the tyre up and back in an arc, and down.
static func _clod_way(size: float) -> ParticleProcessMaterial:
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(0.13, 0.04, 0.10) * size
	m.direction = Vector3(0, 1.0, 0.75)
	m.spread = 20.0
	m.inherit_velocity_ratio = 0.35
	m.gravity = Vector3(0, -9.8, 0)
	m.angle_min = -180.0
	m.angle_max = 180.0
	m.scale_min = 0.35 * size
	m.scale_max = 1.5 * size
	m.color_ramp = _ramp([[0.0, 1.0], [0.8, 0.95], [1.0, 0.0]])
	return m


## Told each tick how it goes. `slip` 0..1: how much the wheels spin or
## slide; `held`: they are on the ground; `up`: the ground's facing;
## `on_ground`: where the back tyres touch it.
func step(delta: float, v: float, slip: float, s: StringName, held: bool, up := Vector3.UP, on_ground: Array[Vector3] = []) -> void:
	_tracks(v, slip, s, held, up, on_ground)
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.1
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var near := cam != null and cam.global_position.distance_to(global_position) < SEEN
	var wet := Weather.wetness
	var pace := clampf((absf(v) - 1.5) / 13.0, 0.0, 1.0)
	var stir := maxf(pace, slip * 0.9) if held and near else 0.0
	amount = TyreGrip.dust_of(s, wet) * stir
	flying = TyreGrip.clods_of(s, wet) * maxf(pace * 0.8, slip) if stir > 0.0 else 0.0
	for p in dust:
		p.emitting = amount > 0.03
		p.amount_ratio = clampf(amount, 0.05, 1.0)
	for p in clods:
		p.emitting = flying > 0.05
		p.amount_ratio = clampf(flying, 0.05, 1.0)
		var way := p.process_material as ParticleProcessMaterial
		way.initial_velocity_min = 1.2 + 1.5 * maxf(pace, slip)
		way.initial_velocity_max = 2.4 + 5.0 * maxf(pace, slip)
	if s != _on:
		_on = s
		for p in dust:
			(p.process_material as ParticleProcessMaterial).color = TyreGrip.DUST.get(s, TyreGrip.DUST[&""])
		for p in clods:
			(p.process_material as ParticleProcessMaterial).color = TyreGrip.CLOD.get(s, TyreGrip.CLOD[&""])


## Where the back tyres of a vehicle that is only shown (a friend's) touch.
static func under(wheels: Array[VehicleWheel3D], ride: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for w in wheels:
		if not w.use_as_steering:
			var p: Vector3 = w.global_position
			p.y = RideMount.terrain.height(p.x, p.z) if RideMount.terrain else p.y - ride * 0.6
			out.append(p)
	return out


func _tracks(v: float, slip: float, s: StringName, held: bool, up: Vector3, on_ground: Array[Vector3]) -> void:
	if not held or not is_inside_tree():
		_last = [Vector3.INF, Vector3.INF]
		return
	for i in _spots.size():
		var p := on_ground[i] if i < on_ground.size() else global_transform * _spots[i]
		if not _last[i].is_finite() or p.distance_to(_last[i]) > TyreTracks.STEP * 4.0:
			_last[i] = p
		elif p.distance_to(_last[i]) >= TyreTracks.STEP:
			TyreTracks.of(get_parent().get_parent()).lay(_last[i], p, up, TyreGrip.wetted(s, Weather.wetness), maxf(slip, 0.3 if absf(v) < 3.0 else 0.0), _wide)
			GroundBend.roll(p, p - _last[i], 0.3 * _wide)
			_last[i] = p


## A lumpy cloud, drawn once: many soft balls, thin at the rim. Red is how
## bright each part is.
static func cloud() -> Texture2D:
	if _puff == null:
		_puff = _billow(96)
	return _puff


## Ragged at the rim and uneven within, so that many of them make one cloud.
static func _billow(size: int) -> Texture2D:
	var n := FastNoiseLite.new()
	n.seed = 5
	n.frequency = 0.034
	n.fractal_octaves = 4
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var p := Vector2(x + 0.5, y + 0.5) / size - Vector2(0.5, 0.5)
			var k := n.get_noise_2d(x, y)
			var rim := 1.0 - p.length() / 0.5
			var a := smoothstep(0.0, 0.62, rim + k * 0.75 * smoothstep(0.0, 0.35, rim) - 0.12) * smoothstep(0.0, 0.18, rim)
			img.set_pixel(x, y, Color(clampf(0.5 + k * 1.1 - p.y * 0.7, 0.0, 1.0), 0, 0, clampf(a * (0.75 + k * 0.6), 0.0, 1.0)))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func lump() -> Texture2D:
	if _lump == null:
		_lump = _draw(24, 7, 0.16, 0.30, 7)
	return _lump


static func _draw(size: int, balls: int, out: float, r: float, from: int) -> Texture2D:
	var rng := RandomNumberGenerator.new()
	rng.seed = from
	var at: Array[Vector3] = []
	for i in balls:
		var a := rng.randf() * TAU
		var d := rng.randf() * out
		at.append(Vector3(0.5 + cos(a) * d, 0.5 + sin(a) * d, r * rng.randf_range(0.6, 1.2)))
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var p := Vector2(x + 0.5, y + 0.5) / size
			var a := 0.0
			var lit := 0.0
			for b in at:
				var d := 1.0 - p.distance_to(Vector2(b.x, b.y)) / b.z
				if d > 0.0:
					a += d * 0.34
					lit = maxf(lit, d - (p.y - b.y) * 2.0)
			a *= smoothstep(0.5, 0.18, p.distance_to(Vector2(0.5, 0.5)))
			img.set_pixel(x, y, Color(clampf(lit, 0.0, 1.0), 0, 0, clampf(a, 0.0, 1.0)))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
