class_name PhysicsProp
extends RigidBody3D
## A loose prop with real physics: the player pushes it by walking into it,
## hits knock it about and break it into splinters that tumble and fade,
## blasts throw it (Reactions.blast), and it floats in water.
##
## Like Breakable it joins the combatant group on the enemy team so player
## attacks reach it (enemies never target it), but it marks its candidate
## as a prop so lock-on and soft aim skip it.
##
## Hands (PropSync): a "box" can be picked up, carried and thrown; a crate
## or barrel can be grabbed and dragged (pushed or pulled); a "cache" opens
## once for loot. In co-op the host owns every prop: a client's props are
## puppets (frozen, following the host's snapshots) and everything a
## client does to one goes to the host as a request (PropSync).

signal broken(p: PhysicsProp)
signal opened(p: PhysicsProp)

const GROUP := &"physics_prop"
## Physics layer 6 ("prop"): water volumes watch it. Props are also on the
## world layer so characters collide with them.
const PROP_LAYER := 1 << 5
## Kinds: mass kg, health, half size (m), wood colour for the splinters
## hold: "carry" lifts it, "drag" holds it at arm's length; health 0 never
## breaks.
const KINDS := {
	"crate": {"mass": 14.0, "health": 30.0, "half": Vector3(0.46, 0.45, 0.46), "wood": Color(0.55, 0.38, 0.22), "hold": "drag"},
	"barrel": {"mass": 18.0, "health": 40.0, "half": Vector3(0.36, 0.5, 0.36), "wood": Color(0.5, 0.32, 0.18), "hold": "drag"},
	"box": {"mass": 5.0, "health": 14.0, "half": Vector3(0.27, 0.26, 0.27), "wood": Color(0.6, 0.44, 0.26), "hold": "carry"},
	"cache": {"mass": 90.0, "health": 0.0, "half": Vector3(0.55, 0.36, 0.38), "wood": Color(0.36, 0.22, 0.12), "hold": ""},
}
## Prompts on each kind's handle.
const PROMPTS := {"carry": "Pick up", "drag": "Grab", "open": "Open"}
## A thrown prop: speed (m/s) forward and up, and the blow it lands.
const THROW_SPEED := 9.5
const THROW_LIFT := 3.2
const THROW_DAMAGE := 18.0
## Puppets follow the host's snapshots this fast (1/s).
const FOLLOW := 14.0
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
## Co-op identity: the host's number for this prop (0 = not shared yet) and
## a key that survives saves ("region/index") for things that stay done.
var net_id := 0
var key := ""
## A client's copy of a host prop: frozen and moved by snapshots.
var puppet := false
## Who holds it: a peer id (1 is the host, or the player offline), 0 nobody.
var holder := 0
## Where it is held relative to the holder (drag), in the holder's frame.
var hold_offset := Vector3.ZERO
var is_open := false
var handle: Interactable
var lid: Node3D
var _to := Transform3D()
var _thrown := 0.0       # seconds of flight left in which it can strike
var _thrower: Node3D
var _struck := {}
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
	if p.kind == "cache":
		p.lid = Node3D.new()
		p.lid.name = "Lid"
		p.lid.position = Vector3(0, p.half.y * 2.0, -p.half.z)
		var lm := MeshInstance3D.new()
		lm.mesh = _mesh("cache_lid")
		p.lid.add_child(lm)
		p.add_child(p.lid)
	var act := p.action_name()
	if act != "":
		p.handle = Interactable.create(PROMPTS[act], maxf(p.half.x, p.half.z) + 1.0, p.half.y * 2.0 + 0.6)
		p.handle.name = "Handle"
		p.add_child(p.handle)
	return p


## "carry", "drag" or "" for this kind.
func hold_kind() -> String:
	return str(KINDS.get(kind, {}).get("hold", ""))


## What the handle does: "carry", "drag", "open" or "" (nothing).
func action_name() -> String:
	if kind == "cache":
		return "" if is_open else "open"
	return hold_kind()


func breakable() -> bool:
	return float(KINDS.get(kind, {}).get("health", 1.0)) > 0.0


func _ready() -> void:
	add_to_group(GROUP)
	if breakable():
		add_to_group(PlayerCombat.COMBATANT_GROUP)
	if handle:
		handle.interacted.connect(func(_p: Node) -> void:
			if PropSync.current:
				PropSync.current.use(self))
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
	if not _alive or puppet or holder != 0:
		return
	sleeping = false
	apply_central_impulse(dv * mass)
	apply_torque_impulse(Vector3(dv.z, 0.0, -dv.x) * mass * 0.06)


## A character leaning on the prop: `dir` the horizontal push direction.
func push_from(dir: Vector3, delta: float, strength := 1.0) -> void:
	var d := Vector3(dir.x, 0.0, dir.z)
	if d.length_squared() < 0.0001 or not _alive or holder != 0:
		return
	if puppet:
		if PropSync.current:
			PropSync.current.forward_push(self, d.normalized(), delta, strength)
		return
	sleeping = false
	apply_central_impulse(d.normalized() * PUSH_FORCE * strength * delta)


func take_hit(hit: Hit) -> bool:
	if not _alive or not breakable():
		return false
	if puppet:
		_hit_frame = Engine.get_physics_frames()
		if PropSync.current:
			PropSync.current.forward_hit(self, hit)
		Sfx.play_at(&"slam", global_position + Vector3.UP * half.y, -16.0, randf_range(1.5, 1.8))
		return true
	if holder != 0 and PropSync.current:
		PropSync.current.release(self, Vector3.ZERO)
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


## Breaks it where it stands (a client hearing the host's break).
func break_now(away: Vector3) -> void:
	if _alive:
		_break(away)


func _break(away: Vector3) -> void:
	_alive = false
	holder = 0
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
	# counted while in the tree, so a region unloading mid-tumble does not
	# leave the count high
	_debris_alive += 1
	rb.tree_exited.connect(func() -> void: _debris_alive -= 1)
	var tw := rb.create_tween()
	tw.tween_interval(randf_range(3.0, 4.5))
	tw.tween_property(mi, "scale", Vector3.ONE * 0.05, 0.6)
	tw.tween_callback(rb.queue_free)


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


# ---------------------------------------------------------------- hands

## Held by `peer`: carried props stop colliding (they ride in the arms);
## dragged ones keep colliding and are pulled toward the hold point.
func take(peer: int, offset: Vector3) -> void:
	holder = peer
	hold_offset = offset
	_thrown = 0.0
	sleeping = false
	if hold_kind() == "carry":
		collision_layer = 0
		collision_mask = 0
		if not puppet:
			freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
			freeze = true
	if handle:
		handle.enabled = false


## Let go with velocity `v` (a throw if fast).
func drop(v: Vector3, by: Node3D = null) -> void:
	holder = 0
	collision_layer = 1 | PROP_LAYER
	collision_mask = 1
	if handle:
		handle.enabled = true
	if puppet:
		return
	freeze = false
	sleeping = false
	linear_velocity = v
	angular_velocity = Vector3(randf_range(-2, 2), randf_range(-1, 1), randf_range(-2, 2)) if v.length() > 3.0 else Vector3.ZERO
	if v.length() > 3.0:
		_thrown = 1.6
		_thrower = by
		_struck = {}


## Where a holder at `xf` keeps this prop.
func hold_point(xf: Transform3D) -> Vector3:
	return xf.origin + xf.basis * hold_offset


## Host / offline, each physics frame while held: follow the holder.
func follow_holder(xf: Transform3D, delta: float) -> void:
	var at := hold_point(xf)
	if hold_kind() == "carry":
		global_transform = Transform3D(xf.basis, at)
		return
	# drag: a stiff horizontal spring to the hold point, gravity keeps it
	# on the ground; turning with the holder turns the prop slowly
	var to := at - global_position
	to.y = 0.0
	var v := linear_velocity
	var want := to * 9.0
	var dv := Vector3(want.x - v.x, 0.0, want.z - v.z)
	apply_central_impulse(dv.limit_length(12.0 * delta * 60.0 * 0.05) * mass)
	var yaw_err := wrapf(xf.basis.get_euler().y - rotation.y, -PI, PI)
	angular_velocity.y = clampf(yaw_err * 3.0, -2.0, 2.0) if absf(yaw_err) > 0.05 else angular_velocity.y * 0.8
	sleeping = false


## Opens the cache (lid swings up). Loot is the host's business (PropSync).
func open_now() -> void:
	if is_open:
		return
	is_open = true
	if handle:
		handle.enabled = false
	if lid and lid.is_inside_tree():
		var tw := lid.create_tween()
		tw.tween_property(lid, "rotation:x", -1.9, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	elif lid:
		lid.rotation.x = -1.9
	if is_inside_tree():
		Sfx.play_at(&"unlock", global_position + Vector3.UP * half.y, -4.0)
		VFX.burst(get_parent(), global_position + Vector3.UP * half.y * 2.0, Color(1.0, 0.82, 0.4), 14, 2.0, 0.6)
	opened.emit(self)


## Puppet: where the host says it is.
func net_place(xf: Transform3D, p_holder: int, snap := false) -> void:
	_to = xf
	holder = p_holder
	if snap:
		global_transform = xf


## A puppet: frozen and kinematic, so characters still bump into it.
func make_puppet() -> void:
	puppet = true
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true
	_to = global_transform


func _thrown_strike() -> void:
	if linear_velocity.length() < 3.0 and _thrown < 1.4:
		_thrown = 0.0
		return
	var c := global_position + Vector3.UP * half.y
	for n: Node in get_tree().get_nodes_in_group(PlayerCombat.COMBATANT_GROUP):
		if n == self or n == _thrower or _struck.has(n) or not (n is Node3D):
			continue
		if n is PhysicsProp and (n as PhysicsProp).kind == kind and (n as PhysicsProp).holder != 0:
			continue
		var cand: Dictionary = n.call(&"combat_candidate") if n.has_method(&"combat_candidate") else {}
		if cand.is_empty() or str(n.get(&"team")) == "player":
			continue
		var at: Vector3 = cand.pos
		if at.distance_to(c) > float(cand.get("radius", 0.4)) + half.x + 0.35:
			continue
		_struck[n] = true
		var hit := Hit.make(THROW_DAMAGE, Hit.Kind.HEAVY, _thrower, linear_velocity.normalized() * 4.0)
		hit.point = c
		n.call(&"take_hit", hit)
		linear_velocity *= 0.35
		Sfx.play_at(&"hit_heavy", c, -4.0)
		if is_instance_valid(self) and _alive and breakable():
			health -= THROW_DAMAGE * 0.5
			if health <= 0.0:
				_break(linear_velocity.normalized() if linear_velocity.length() > 0.1 else Vector3.FORWARD)
				return


func _physics_process(delta: float) -> void:
	if puppet:
		if holder == 0 or holder != Net.my_id() or PropSync.current == null:
			var k := 1.0 - exp(-FOLLOW * delta)
			global_position = global_position.lerp(_to.origin, k)
			global_basis = global_basis.orthonormalized().slerp(_to.basis.orthonormalized(), k)
		else:
			# ours: drawn in our own hands straight away (prediction); the
			# host's copy follows our replicated position.
			var k2 := 1.0 - exp(-FOLLOW * delta)
			if hold_kind() == "carry":
				var xf := PropSync.current.holder_transform(holder)
				global_transform = Transform3D(xf.basis, hold_point(xf))
			else:
				global_position = global_position.lerp(_to.origin, k2)
				global_basis = global_basis.orthonormalized().slerp(_to.basis.orthonormalized(), k2)
		return
	if _thrown > 0.0:
		_thrown -= delta
		_thrown_strike()
		if not _alive:
			return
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
	if (p_kind == "crate" or p_kind == "box") and ModuleKit.has_piece("Prop_Crate"):
		# Quaternius Medieval Village kit crate (CC0), 1.08 m; scaled to the
		# collision box (a box is the same crate at half size).
		var sc := 0.85 if p_kind == "crate" else 0.5
		var mk := ModuleKit.new()
		mk.add("Prop_Crate", Transform3D(Basis().scaled(Vector3(sc, sc, sc)), Vector3.ZERO))
		m = mk.commit()
	elif p_kind == "cache" or p_kind == "cache_lid":
		m = _cache_mesh(p_kind == "cache_lid")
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


## The loot cache: a dark wooden chest with iron bands and corners (built
## here; no chest in the licensed kits). The lid is its own mesh, hinged at
## the back edge, so it can swing open.
static func _cache_mesh(lid_only: bool) -> Mesh:
	var h: Vector3 = KINDS["cache"].half
	var kit := MeshKit.new()
	if lid_only:
		# hinge at the origin; the lid reaches forward (+z) from it
		kit.block(&"wood", Vector3(0, 0.07, h.z), Vector3(h.x * 2.0, 0.14, h.z * 2.0))
		kit.block(&"band", Vector3(0, 0.15, h.z), Vector3(h.x * 2.04, 0.03, 0.1))
		for x: float in [-h.x * 0.6, h.x * 0.6]:
			kit.block(&"band", Vector3(x, 0.07, h.z), Vector3(0.08, 0.16, h.z * 2.04))
		kit.block(&"gold", Vector3(0, 0.0, h.z * 2.0 + 0.02), Vector3(0.14, 0.16, 0.04))
	else:
		kit.block(&"wood", Vector3(0, h.y, 0), h * 2.0)
		kit.block(&"dark", Vector3(0, h.y * 2.0 - 0.02, 0), Vector3(h.x * 1.9, 0.04, h.z * 1.9))
		for x: float in [-h.x * 0.6, h.x * 0.6]:
			kit.block(&"band", Vector3(x, h.y, 0), Vector3(0.08, h.y * 2.02, h.z * 2.04))
		for cx: float in [-1.0, 1.0]:
			for cz: float in [-1.0, 1.0]:
				kit.block(&"band", Vector3(cx * (h.x - 0.03), h.y, cz * (h.z - 0.03)), Vector3(0.09, h.y * 2.02, 0.09))
		kit.block(&"gold", Vector3(0, h.y * 1.7, h.z + 0.02), Vector3(0.16, 0.2, 0.04))
	var wood := StandardMaterial3D.new()
	wood.albedo_color = KINDS["cache"].wood
	wood.roughness = 0.85
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.08, 0.06, 0.05)
	var band := StandardMaterial3D.new()
	band.albedo_color = Color(0.2, 0.19, 0.18)
	band.metallic = 0.7
	band.roughness = 0.45
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(0.85, 0.66, 0.28)
	gold.metallic = 0.9
	gold.roughness = 0.3
	return kit.commit({&"wood": wood, &"dark": dark, &"band": band, &"gold": gold})


static func _wood_material(c: Color) -> StandardMaterial3D:
	var k := c.to_html()
	if not _wood_mats.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.9
		_wood_mats[k] = m
	return _wood_mats[k]
