class_name PhysicsProp
extends RigidBody3D
## A loose prop with real physics: the player pushes it by walking into it,
## hits knock it about and break it into splinters that tumble and fade,
## blasts throw it (Reactions.blast), and it floats in water.
##
## Like Breakable it joins the combatant group on the enemy team so player
## attacks reach it (enemies never target it), but it marks its candidate
## as a prop so lock-on and soft aim skip it. Props are scenery: they drop
## nothing, so nothing a prop does needs the host's say in co-op.

signal broken(p: PhysicsProp)

const GROUP := &"physics_prop"
## Physics layer 6 ("prop"): water volumes watch it. Props are also on the
## world layer so characters collide with them.
const PROP_LAYER := 1 << 5
## Kinds: mass kg, health, half size (m), wood colour for the splinters
const KINDS := {
	"crate": {"mass": 14.0, "health": 30.0, "half": Vector3(0.46, 0.45, 0.46), "wood": Color(0.55, 0.38, 0.22)},
	"barrel": {"mass": 18.0, "health": 40.0, "half": Vector3(0.36, 0.5, 0.36), "wood": Color(0.5, 0.32, 0.18)},
}
const MAX_DEBRIS := 32
## Fraction of a hit's knockback turned into speed (m/s per knockback unit).
const HIT_PUSH := 0.32
## How hard a walking player leans on a prop (N while pressing into it).
const PUSH_FORCE := 260.0

static var _debris_alive := 0

var kind := "crate"
var team: StringName = &"enemy"
var health := 30.0
var max_health := 30.0
var half := Vector3(0.45, 0.45, 0.45)
var _alive := true
var _hit_frame := -1
var _waters: Array[WaterVolume] = []
var _was_wet := false


static func make(p_kind: String) -> PhysicsProp:
	var def: Dictionary = KINDS.get(p_kind, KINDS["crate"])
	var p := PhysicsProp.new()
	p.kind = p_kind if KINDS.has(p_kind) else "crate"
	p.name = p.kind.capitalize()
	p.mass = float(def.mass)
	p.health = float(def.health)
	p.max_health = p.health
	p.half = def.half
	p.collision_layer = 1 | PROP_LAYER
	p.collision_mask = 1
	p.continuous_cd = false
	p.can_sleep = true
	var pm := PhysicsMaterial.new()
	pm.friction = 0.8
	pm.bounce = 0.05
	p.physics_material_override = pm
	var cs := CollisionShape3D.new()
	if p.kind == "barrel":
		var cy := CylinderShape3D.new()
		cy.radius = p.half.x
		cy.height = p.half.y * 2.0
		cs.shape = cy
	else:
		var bx := BoxShape3D.new()
		bx.size = p.half * 2.0
		cs.shape = bx
	cs.position.y = p.half.y
	p.add_child(cs)
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = _mesh(p.kind)
	p.add_child(mi)
	return p


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(PlayerCombat.COMBATANT_GROUP)
	# Mass is centred low (the body origin is the prop's foot).
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, half.y * 0.8, 0)


func is_alive() -> bool:
	return _alive


func combat_candidate() -> Dictionary:
	return {"pos": global_position + Vector3.UP * half.y, "radius": half.x, "prop": true}


func struck_this_frame() -> bool:
	return _hit_frame == Engine.get_physics_frames()


## Gives the prop a change of speed `dv` (m/s).
func shove(dv: Vector3) -> void:
	if not _alive:
		return
	sleeping = false
	apply_central_impulse(dv * mass)
	apply_torque_impulse(Vector3(dv.z, 0.0, -dv.x) * mass * 0.06)


## A character leaning on the prop: `dir` the horizontal push direction.
func push_from(dir: Vector3, delta: float, strength := 1.0) -> void:
	var d := Vector3(dir.x, 0.0, dir.z)
	if d.length_squared() < 0.0001 or not _alive:
		return
	sleeping = false
	apply_central_impulse(d.normalized() * PUSH_FORCE * strength * delta)


func take_hit(hit: Hit) -> bool:
	if not _alive:
		return false
	var from := hit.point
	if hit.source is Node3D and is_instance_valid(hit.source):
		from = (hit.source as Node3D).global_position
	var away := global_position - from
	var kb := Vector3(hit.knockback.x, 0.0, hit.knockback.z)
	if kb.length_squared() > 0.0001:
		away = kb   # the hit's own push direction
	away.y = 0.0
	away = away.normalized() if away.length_squared() > 0.0001 else Vector3.FORWARD
	_hit_frame = Engine.get_physics_frames()
	health -= hit.amount
	shove((away + Vector3.UP * 0.35) * (kb.length() + 2.0) * HIT_PUSH)
	Sfx.play_at(&"slam", global_position + Vector3.UP * half.y, -14.0, randf_range(1.5, 1.8))
	if health <= 0.0:
		_break(away)
	return true


func _break(away: Vector3) -> void:
	_alive = false
	remove_from_group(PlayerCombat.COMBATANT_GROUP)
	remove_from_group(GROUP)
	var def: Dictionary = KINDS[kind]
	var c := global_position + Vector3.UP * half.y
	var parent := get_parent()
	Sfx.play_at(&"slam", c, -6.0, 1.4)
	VFX.burst(parent, c, def.wood, 18, 3.0, 0.5)
	VFX.dust(parent, global_position, 0.6, Color(def.wood).lightened(0.3))
	Reactions.blast(global_position, 1.6, 0.0, 0.5)
	var n := mini(6, MAX_DEBRIS - _debris_alive)
	for i in n:
		_splinter(parent, c, away, def.wood)
	broken.emit(self)
	queue_free()


## One plank that tumbles, settles and shrinks away. Splinters collide with
## the world but not with characters.
func _splinter(parent: Node, c: Vector3, away: Vector3, wood: Color) -> void:
	var rb := RigidBody3D.new()
	rb.collision_layer = 0
	rb.collision_mask = 1
	rb.mass = 0.6
	var size := Vector3(randf_range(0.08, 0.14), randf_range(0.04, 0.07), randf_range(0.4, 0.75))
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = size
	cs.shape = bx
	rb.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = _wood_material(wood)
	mi.mesh = bm
	rb.add_child(mi)
	parent.add_child(rb)
	rb.global_position = c + Vector3(randf_range(-0.3, 0.3), randf_range(-0.2, 0.3), randf_range(-0.3, 0.3))
	rb.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
	var dv := (away * randf_range(1.0, 3.0) + Vector3(randf_range(-1.5, 1.5), randf_range(2.0, 4.0), randf_range(-1.5, 1.5)))
	rb.apply_central_impulse(dv * rb.mass)
	rb.apply_torque_impulse(Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.08)
	_debris_alive += 1
	var tw := rb.create_tween()
	tw.tween_interval(randf_range(3.0, 4.5))
	tw.tween_property(mi, "scale", Vector3.ONE * 0.05, 0.6)
	tw.tween_callback(func() -> void:
		_debris_alive -= 1
		rb.queue_free())


static func debris_alive() -> int:
	return _debris_alive


# ---------------------------------------------------------------- water

func enter_water(w: WaterVolume) -> void:
	if w not in _waters:
		_waters.append(w)


func leave_water(w: WaterVolume) -> void:
	_waters.erase(w)


func in_water() -> bool:
	return not _waters.is_empty()


func _physics_process(_delta: float) -> void:
	_waters = _waters.filter(func(w: WaterVolume) -> bool: return is_instance_valid(w))
	if _waters.is_empty():
		_was_wet = false
		return
	var w := _waters[0]
	var surface := w.surface + w.wave_at(global_position)
	var depth := surface - global_position.y           # how far the foot is under
	var sub := clampf(depth / (half.y * 2.0), 0.0, 1.0)
	if sub > 0.05 and not _was_wet:
		_was_wet = true
		WaterFx.splash(get_parent(), Vector3(global_position.x, surface, global_position.z),
			clampf(absf(linear_velocity.y) / 5.0, 0.3, 1.4) * (mass / 15.0))
	if sub <= 0.0:
		return
	sleeping = false
	# Wood floats: buoyancy past its weight when half under, and the water
	# drags it to a gentle bob.
	apply_central_force(Vector3.UP * mass * 9.8 * sub * 1.9)
	apply_central_force(-linear_velocity * mass * 1.6 * sub)
	apply_torque(-angular_velocity * mass * 0.4 * sub)


# ---------------------------------------------------------------- looks

static var _meshes := {}
static var _wood_mats := {}


static func _mesh(p_kind: String) -> Mesh:
	if _meshes.has(p_kind):
		return _meshes[p_kind]
	var m: Mesh
	if p_kind == "crate" and ModuleKit.has_piece("Prop_Crate"):
		# Quaternius Medieval Village kit crate (CC0), 1.08 m; scaled to the
		# collision box.
		var mk := ModuleKit.new()
		mk.add("Prop_Crate", Transform3D(Basis().scaled(Vector3(0.85, 0.85, 0.85)), Vector3.ZERO))
		m = mk.commit()
	else:
		var kit := MeshKit.new()
		var def: Dictionary = KINDS.get(p_kind, KINDS["crate"])
		var h: Vector3 = def.half
		if p_kind == "barrel":
			kit.cylinder(&"wood", Vector3.ZERO, h.x * 0.86, h.x, h.y, 14)
			kit.cylinder(&"wood", Vector3(0, h.y, 0), h.x, h.x * 0.86, h.y, 14)
			for y: float in [0.12, h.y, h.y * 2.0 - 0.12]:
				kit.cylinder(&"band", Vector3(0, y - 0.04, 0), h.x * (1.02 if y == h.y else 0.9), h.x * (1.02 if y == h.y else 0.9), 0.08, 14, false)
		else:
			kit.block(&"wood", Vector3(0, h.y, 0), h * 2.0)
		var wood := StandardMaterial3D.new()
		wood.albedo_color = def.wood
		wood.roughness = 0.9
		var band := StandardMaterial3D.new()
		band.albedo_color = Color(0.18, 0.17, 0.16)
		band.metallic = 0.6
		band.roughness = 0.5
		m = kit.commit({&"wood": wood, &"band": band})
	_meshes[p_kind] = m
	return m


static func _wood_material(c: Color) -> StandardMaterial3D:
	var k := c.to_html()
	if not _wood_mats.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.9
		_wood_mats[k] = m
	return _wood_mats[k]
