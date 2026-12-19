class_name Portal
extends Node3D
## An ancient stone ring that can open into the other reality.
##
## States: dormant (faint runes, can be awakened) -> opening -> open.
## While open, walking through the ring plane emits `traversed`. The world
## script decides what traversal means (DimensionManager switches reality).

signal traversed(portal: Portal)
signal opened

enum State { DORMANT, OPENING, OPEN }

const RING_RADIUS := 2.2
const CENTER_Y := 2.55

var dimension: StringName = &"academy"
## A gate ring (region waystones, chapter exits) is not tied to the academy
## and veil pair: crossing it only emits `traversed`.
var standalone := false
var tint := Color(0, 0, 0, 0)
var state := State.DORMANT
var surface: MeshInstance3D
var surface_mat: ShaderMaterial
var light: OmniLight3D
var particles: GPUParticles3D
var trigger: Area3D
var awaken_point: Interactable
var hum: AudioStreamPlayer3D
var _open_t := 0.0
var _ignore_left := 0.0   # game seconds; counts down only while the portal runs
var _player_side := {}


## The same ring as the starter portal, for any other way between places:
## tinted with the destination's accent, dormant until touched unless it
## starts open. `prompt` is what touching the dormant ring says.
func setup_gate(accent: Color, start_open: bool, prompt := "Touch the ring") -> void:
	standalone = true
	tint = accent
	var mats: Dictionary = WorldMaterials.get_all(&"academy").duplicate()
	mats[&"rune"] = WorldMaterials._emissive(accent.lightened(0.25), 3.0)
	setup(&"", mats, start_open)
	if awaken_point:
		awaken_point.prompt = prompt


func setup(p_dimension: StringName, mats: Dictionary, start_open: bool) -> void:
	dimension = p_dimension
	_build_ring(mats)
	_build_surface()
	_build_fx()
	_build_trigger()
	if start_open:
		state = State.OPEN
		_open_t = 1.0
		_apply_open(1.0)
	else:
		_apply_open(0.0)
		awaken_point = Interactable.create("Touch the ring", 1.6)
		awaken_point.position = Vector3(0, 0, 1.8)
		awaken_point.interact_priority = 2
		add_child(awaken_point)


func _build_ring(mats: Dictionary) -> void:
	var kit := MeshKit.new()
	WorldMaterials.configure_kit(kit)
	var body := StaticBody3D.new()
	body.name = "RingBody"
	add_child(body)
	# two worn steps
	kit.block(&"limestone", Vector3.ZERO, Vector3(6.6, 0.18, 3.4))
	kit.block(&"limestone", Vector3(0, 0.18, 0), Vector3(5.4, 0.16, 2.2))
	# ring of wedge stones (gaps between blocks read as masonry)
	var n := 18
	var r_in := RING_RADIUS
	var r_out := RING_RADIUS + 0.55
	for i in n:
		var a0 := TAU * (i + 0.04) / n
		var a1 := TAU * (i + 0.96) / n
		var pts := PackedVector2Array([Vector2(cos(a0), sin(a0)) * r_in, Vector2(cos(a0), sin(a0)) * r_out,
			Vector2(cos(a1), sin(a1)) * r_out, Vector2(cos(a1), sin(a1)) * r_in])
		# (inner a0, outer a0, outer a1, inner a1) is counter-clockwise
		kit.xform = Transform3D(Basis(), Vector3(0, CENTER_Y, -0.35))
		kit.extrude(&"rock", pts, 0.0, 0.7, true)
		# rune on the keystone face
		var am := (a0 + a1) * 0.5
		var rp := Vector2(cos(am), sin(am)) * (r_in + 0.27)
		kit.xform = Transform3D(Basis(Vector3.BACK, am), Vector3(rp.x, CENTER_Y + rp.y, 0.36))
		kit.box(&"rune", Vector3(-0.05, -0.12, 0), Vector3(0.1, 0.24, 0.03))
		kit.xform = Transform3D(Basis(Vector3.BACK, am), Vector3(rp.x, CENTER_Y + rp.y, -0.39))
		kit.box(&"rune", Vector3(-0.05, -0.12, 0), Vector3(0.1, 0.24, 0.03))
	kit.xform = Transform3D.IDENTITY
	var mi := MeshInstance3D.new()
	mi.name = "Ring"
	mi.mesh = kit.commit(mats)
	add_child(mi)
	# collision: the stone ring as boxes around the opening, plus the steps
	for i in 12:
		var a := TAU * (i + 0.5) / 12
		var c := Vector3(cos(a), sin(a), 0) * (r_in + 0.27) + Vector3(0, CENTER_Y, 0)
		if c.y < 0.9:
			continue   # the bottom stones are set into the steps; walk over them
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(1.2, 0.55, 0.7)
		cs.shape = b
		cs.position = c
		cs.rotation.z = a + PI * 0.5
		body.add_child(cs)
	# Steps collide as gentle ramps (about 24 degrees) so the capsule walks
	# up them instead of catching on a vertical ledge.
	for st in [[3.3, 1.7, 0.18, 0.0], [2.7, 1.1, 0.34, 0.18]]:
		var hw: float = st[0]
		var hd: float = st[1]
		var top: float = st[2]
		var base: float = st[3]
		var run := (top - base) / 0.45 + 0.02
		var pts := PackedVector3Array()
		for x in [-hw, hw]:
			pts.append(Vector3(x, base, -hd))
			pts.append(Vector3(x, base, hd))
			pts.append(Vector3(x, top, -hd + run))
			pts.append(Vector3(x, top, hd - run))
		var cs := CollisionShape3D.new()
		var shape := ConvexPolygonShape3D.new()
		shape.points = pts
		cs.shape = shape
		body.add_child(cs)


func _build_surface() -> void:
	surface = MeshInstance3D.new()
	surface.name = "Surface"
	var q := QuadMesh.new()
	q.size = Vector2(RING_RADIUS * 2.0, RING_RADIUS * 2.0)
	surface.mesh = q
	surface.position = Vector3(0, CENTER_Y, 0)
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	surface_mat = ShaderMaterial.new()
	surface_mat.shader = load("res://shaders/portal.gdshader")
	if dimension == &"veil":
		surface_mat.set_shader_parameter("color_a", Color(1.0, 0.85, 0.5))
		surface_mat.set_shader_parameter("color_b", Color(0.95, 0.45, 0.2))
		surface_mat.set_shader_parameter("color_c", Color(1.0, 0.95, 0.8))
	if tint.a > 0.0:
		surface_mat.set_shader_parameter("color_a", tint.lightened(0.3))
		surface_mat.set_shader_parameter("color_b", tint.darkened(0.35))
		surface_mat.set_shader_parameter("color_c", tint.lerp(Color.WHITE, 0.6))
	surface.material_override = surface_mat
	add_child(surface)


func _build_fx() -> void:
	light = OmniLight3D.new()
	light.position = Vector3(0, CENTER_Y, 0.6)
	light.omni_range = 9.0
	light.light_color = Color(0.4, 0.75, 1.0) if dimension == &"academy" else Color(1.0, 0.75, 0.45)
	if tint.a > 0.0:
		light.light_color = tint.lightened(0.2)
	light.light_energy = 0.0
	light.shadow_enabled = false
	add_child(light)
	particles = VFX.portal_particles(light.light_color)
	particles.position = Vector3(0, CENTER_Y, 0)
	particles.emitting = false
	add_child(particles)
	hum = AudioStreamPlayer3D.new()
	hum.stream = Sfx.stream(&"portal_hum")
	hum.bus = &"SFX"
	hum.unit_size = 4.0
	hum.max_distance = 30.0
	hum.position = Vector3(0, CENTER_Y, 0)
	add_child(hum)


func _build_trigger() -> void:
	trigger = Area3D.new()
	trigger.name = "Trigger"
	trigger.collision_layer = 0
	trigger.collision_mask = 2
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(RING_RADIUS * 1.6, RING_RADIUS * 1.7, 0.6)
	cs.shape = b
	cs.position = Vector3(0, CENTER_Y, 0)
	trigger.add_child(cs)
	add_child(trigger)
	trigger.body_entered.connect(_on_body_entered)
	trigger.body_exited.connect(_on_body_exited)


func awaken() -> void:
	if state != State.DORMANT:
		return
	state = State.OPENING
	_open_t = 0.0
	if awaken_point:
		awaken_point.enabled = false
	particles.emitting = true
	if not hum.playing:
		hum.play()
	Sfx.play_at(&"portal_open", global_position + Vector3.UP * CENTER_Y)


func is_open() -> bool:
	return state == State.OPEN


## Blocks re-triggering right after arriving through it.
func ignore_for(seconds: float) -> void:
	_ignore_left = seconds


func _physics_process(delta: float) -> void:
	if _ignore_left > 0.0:
		_ignore_left -= delta


func _process(delta: float) -> void:
	if state == State.OPENING:
		_open_t = minf(1.0, _open_t + delta / 1.6)
		_apply_open(ease(_open_t, -2.2))
		if _open_t >= 1.0:
			state = State.OPEN
			opened.emit()
	elif state == State.OPEN:
		light.light_energy = 2.2 + sin(Time.get_ticks_msec() / 1000.0 * 3.0) * 0.35


func _apply_open(v: float) -> void:
	surface_mat.set_shader_parameter("open_amount", v)
	surface.visible = v > 0.01
	light.light_energy = v * 2.2
	if v > 0.0 and not particles.emitting:
		particles.emitting = true
	if v > 0.0 and hum and not hum.playing and is_inside_tree():
		hum.play()


func set_view_texture(tex: Texture2D) -> void:
	surface_mat.set_shader_parameter("view_tex", tex)
	surface_mat.set_shader_parameter("has_view", 1.0 if tex else 0.0)


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		_player_side[body.get_instance_id()] = signf(to_local(body.global_position).z)


func _on_body_exited(body: Node3D) -> void:
	if not body is Player or state != State.OPEN:
		return
	var p := body as Player
	if (not standalone and GameState.dimension != dimension) or not p.input_enabled:
		return
	if _ignore_left > 0.0:
		return
	var before: float = _player_side.get(p.get_instance_id(), 0.0)
	var after := signf(to_local(p.global_position).z)
	_player_side.erase(p.get_instance_id())
	# crossed the plane (entered on one side, left on the other)
	if before != 0.0 and after != before:
		traversed.emit(self)
