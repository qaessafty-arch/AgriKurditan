class_name RojanFire
extends Node3D
## A burning wood fire: flames, a plume of smoke that leans with the wind,
## charred logs and embers, and a light that flickers near by. Two quads, one
## small mesh and one light without shadows each, so every fire on the map can
## burn. The nearest one is heard (`listen`).

const SHADER := preload("res://world/rojan/fire.gdshader")
const LIGHT_SEEN := 46.0
const HEARD := 14.0             ## m
const GROUP := &"rojan_fire"

static var dark := 0.0          ## 0 noon .. 1 night
static var _flame: ShaderMaterial
static var _smoke: ShaderMaterial
static var _quads: Array[Mesh] = []
static var _logs: Mesh
static var _voice: AudioStreamPlayer3D

var light: OmniLight3D
var big := 1.0
var hour := -1.0               ## how dark it is here, if not as on the map (0 .. 1)
var _phase := 0.0


## A fire in a ring of stones; `size` 1 is a cooking fire. `plume` false: logs
## and light alone (the first screen, which draws its flames flat).
static func light_at(parent: Node3D, at: Vector3, size := 1.0, plume := true) -> RojanFire:
	var f := RojanFire.new()
	f.name = "Fire"
	f.big = size
	f.position = at
	f._make(plume)
	parent.add_child(f)
	return f


static func _materials() -> void:
	if _flame:
		return
	_flame = ShaderMaterial.new()
	_flame.shader = SHADER
	_smoke = ShaderMaterial.new()
	_smoke.shader = SHADER
	_smoke.set_shader_parameter("smoke", true)
	# (drawn before the flames in front of it)
	_smoke.render_priority = -1


## The day's light and the weather, for every fire at once.
static func set_air(p_dark: float, haze: Color, rainy: bool) -> void:
	_materials()
	dark = p_dark
	_flame.set_shader_parameter("strength", 0.35 if rainy else 1.0)
	_smoke.set_shader_parameter("strength", 1.25 if rainy else 1.0)
	_smoke.set_shader_parameter("lit", haze.lerp(Color(0.72, 0.72, 0.74), 0.35) * lerpf(1.0, 0.45, p_dark))
	var w := Foliage.wind_dir() * (0.8 + Foliage.wind() * 5.0)
	_smoke.set_shader_parameter("blow", w)
	_smoke.set_shader_parameter("reach", seen())


static func seen() -> float:
	return Settings.phone_value(260.0, 520.0)


func _make(plume: bool) -> void:
	_materials()
	if _quads.is_empty():
		for q: Array in [[Vector2(1.05, 1.15), 1], [Vector2(4.6, 13.0), 9]]:
			var m := QuadMesh.new()
			m.size = q[0]
			m.subdivide_depth = q[1]
			m.center_offset = Vector3(0, (q[0] as Vector2).y * 0.5, 0)
			_quads.append(m)
		_logs = _wood()
	var parts: Array = [[_logs, null, 45.0]]
	if plume:
		parts.append([_quads[0], _flame, 140.0])
		parts.append([_quads[1], _smoke, seen()])
	for p: Array in parts:
		var mi := MeshInstance3D.new()
		mi.mesh = p[0]
		mi.material_override = p[1]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = p[2]
		mi.scale = Vector3.ONE * (big if p[1] != _smoke else 1.0)
		if p[1] == _smoke:
			mi.position.y = 0.55 * big
			mi.custom_aabb = AABB(Vector3(-9, 0, -9), Vector3(18, 13, 18))
		add_child(mi)
	light = OmniLight3D.new()
	light.light_color = Color(1.0, 0.56, 0.24)
	light.omni_range = 8.5 * big
	light.omni_attenuation = 1.3
	light.position.y = 0.75 * big
	light.distance_fade_enabled = true
	light.distance_fade_begin = LIGHT_SEEN * 0.6
	light.distance_fade_length = LIGHT_SEEN * 0.4
	add_child(light)


func _ready() -> void:
	add_to_group(GROUP)
	_phase = fposmod(global_position.x * 0.7 + global_position.z, 10.0)


func _process(_delta: float) -> void:
	# far fires have no light to flicker
	var cam := get_viewport().get_camera_3d()
	light.visible = cam != null and cam.global_position.distance_squared_to(global_position) < LIGHT_SEEN * LIGHT_SEEN
	if light.visible:
		light.light_energy = energy(Time.get_ticks_msec() * 0.001 + _phase, dark if hour < 0.0 else hour) * big


## The light's strength at time t: never still, and lost in full daylight.
static func energy(t: float, p_dark: float) -> float:
	var f := 0.82 + 0.1 * sin(t * 7.3) + 0.07 * sin(t * 12.7 + 1.3) + 0.05 * sin(t * 23.1)
	return f * lerpf(0.5, 2.4, p_dark)


## The nearest burning fire's crackle, wherever the listener goes.
static func listen(tree: SceneTree, ears: Vector3) -> void:
	var best: Node3D
	var least := HEARD * 1.5
	for f: Node3D in tree.get_nodes_in_group(GROUP):
		var d := f.global_position.distance_to(ears)
		if d < least:
			least = d
			best = f
	if _voice != null and not is_instance_valid(_voice):
		_voice = null
	if best == null:
		if _voice and _voice.playing:
			_voice.stop()
		return
	if _voice == null:
		_voice = AudioStreamPlayer3D.new()
		_voice.stream = Sfx.stream(&"amb_fire")
		_voice.bus = &"SFX"
		_voice.volume_db = -8.0
		_voice.unit_size = 3.0
		_voice.max_distance = HEARD
		tree.current_scene.add_child(_voice)
	_voice.global_position = best.global_position
	if not _voice.playing:
		_voice.play()


## Split logs leaning together, burnt black, over a bed of ash and embers.
static func _wood() -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var w := RojanWares.new(41)
	for i in 6:
		var a := TAU * i / 6.0 + rng.randf_range(-0.25, 0.25)
		var foot := Vector3(cos(a), 0.0, sin(a)) * rng.randf_range(0.26, 0.36)
		var top := Vector3(cos(a + 2.7), 0.0, sin(a + 2.7)) * 0.07 + Vector3.UP * rng.randf_range(0.2, 0.32)
		w._bar(foot + Vector3.UP * 0.05, top, rng.randf_range(0.032, 0.05), Color("2a211c").lerp(Color("4a3a2e"), rng.randf() * 0.6))
	for i in 26:
		var p := Vector3(rng.randf_range(-0.26, 0.26), rng.randf_range(0.02, 0.07), rng.randf_range(-0.26, 0.26))
		w.slab(p, Vector3(0.07, 0.035, 0.05), rng.randf() * TAU, Color("1d1916") if i % 3 else Color("8d3a16"))
	var n := w.node("Logs")
	var m := (n as MeshInstance3D).mesh
	n.free()
	return m
