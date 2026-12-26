class_name RemotePlayer
extends Node3D
## Another player in a co-op session, as this device sees them: their
## character, name and health, moved smoothly toward the positions they
## send. On the host they are also something enemies can fight: a blow
## that lands on them is sent to that player's device, which applies it
## (so their own dodge frames and guard still count).

const LOOKS := [["hero", Color(0.55, 0.16, 0.08)], ["shadow", Color(0.12, 0.1, 0.1)],
	["forest", Color(0.85, 0.66, 0.32)], ["scholar", Color(0.3, 0.18, 0.1)]]
const FOLLOW := 12.0

var peer_id := 0
## Rojan (Stage 4): a client forwards its shots at other players through
## this to the host. It is not set outside the Rojan map.
static var net_hit_hook: Callable
var team: StringName = &"player"
var display_name := "Wanderer"
var health := 1.0
var region := ""
var model: CharacterModel
var animator: PlayerAnimator
var label: Label3D
var hold: RifleHold           ## Rojan: their rifle, in both hands
var _aiming := 0.0
var _rounds := Firearm.new("rifle")   ## their magazine as counted here from their shots: only the picture of a reload
var _to := Vector3.ZERO
var _yaw := 0.0
var _speed := 0.0
var _grounded := true
var _vy := 0.0
var _placed := false
var _step_accum := 0.0
var _step_i := 0
var _last := Vector3.INF
var steps := 0                # footfalls worked out here (tests)
## Their bonded mount, drawn here as a puppet from what their device sends.
var mount: Creature
var ride_phase := ""
var carrier: Offroader           ## the vehicle they ride along in (RojanSeats)
var carried_at := 0
var _sat := false
var ride := RemoteRide.new(self)   ## Rojan: their horse, eagle or vehicle


## `side`: in Rojan, whose field clothes they wear; "" in the story. `person`:
## the PersonLook code they chose for Rojan.
func setup(id: int, p_name: String, look: int, side := "", person := "") -> RemotePlayer:
	peer_id = id
	display_name = p_name
	name = "Remote_%d" % id
	model = CharacterModel.new()
	model.name = "Model"
	model.outfit = "huntress"   # every player is the hero
	var l: Array = LOOKS[clampi(look, 0, LOOKS.size() - 1)]
	model.outfit_variant = l[0]
	model.hair_color = l[1]
	if FieldClothes.is_field(side):
		model.outfit = side
		model.outfit_variant = str(clampi(look, 0, FieldClothes.LOOKS - 1))
		model.person = PersonLook.read(person)
	return self


func _ready() -> void:
	add_to_group(&"net_player")
	# Grass bends around friends too: each device bends its own blades from
	# this replicated position; no blade state crosses the network.
	add_to_group(Reactions.GROUP)
	if Net.is_host():
		add_to_group(PlayerCombat.COMBATANT_GROUP)
	add_child(model)
	animator = PlayerAnimator.new()
	animator.name = "Animator"
	add_child(animator)
	animator.setup(model)
	if FieldClothes.is_field(model.outfit):
		RojanKit.rifle_attachment(model)
		hold = RojanKit.hold_of(model)
	label = Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.fixed_size = true
	label.pixel_size = 0.0011
	label.font_size = 26
	label.outline_size = 8
	label.position.y = 2.15
	label.modulate = Color(0.75, 0.92, 1.0)
	add_child(label)
	_refresh_label()


## Sent when a player starts to throw a grenade: a picture only.
const TOSS_WORD := &"Grenade_Throw"
## Sent when a player crouches, lies down or stands, with 0, 1 or 2 after it.
const LOW_WORD := "Low_"
var crouching := false
var prone := false


func set_state(pos: Vector3, yaw: float, speed: float, grounded: bool, vy: float, p_health: float, p_region: String) -> void:
	_to = pos
	_yaw = yaw
	_speed = speed
	_grounded = grounded
	_vy = vy
	region = p_region
	if absf(p_health - health) > 0.001:
		health = p_health
		_refresh_label()
	if not _placed or global_position.distance_to(pos) > 12.0:
		global_position = pos   # first sight, or a teleport / fast travel
		_placed = true


## Their mount's word (species "" = none). A puppet that cannot be struck,
## fed or ridden here; their device moves it.
func set_mount(species: String, p_phase: String, pos: Vector3, yaw: float, pitch: float, roll: float, key: String) -> void:
	if species == "" or RemoteRide.KINDS.has(species):
		_drop_mount()
		_set_ride_phase("")
		if species == "":
			ride.drop()
		else:
			ride.word(species, p_phase, pos, yaw, pitch, roll)
		return
	if mount and is_instance_valid(mount) and mount.species != species:
		_drop_mount()
	if mount == null or not is_instance_valid(mount):
		var parent := get_parent()
		if parent == null:
			return
		mount = Creature.make(species)
		mount.puppet = true
		mount.name = "MountOf%d" % peer_id
		parent.add_child(mount)
		mount.bonded = true   # take_hit refuses, as for our own
		mount.team = &"ally"
		mount.remove_from_group(PlayerCombat.COMBATANT_GROUP)
		mount.global_position = pos
	mount.net_update(pos, yaw, pitch, roll, key, 1.0, false)
	_set_ride_phase(p_phase)


## Standing, crouched or flat, as they say they are: how they are drawn,
## and on the host how far off they are seen.
func _set_low(level: int) -> void:
	crouching = level >= 1
	prone = level == 2
	if animator and ride_phase == "" and ride.kind == "":
		animator.set_mode("crouch" if level == 1 else "ground")
	if prone and model and model.skeleton:
		PronePose.of(model)


func _set_ride_phase(p_phase: String) -> void:
	if p_phase == ride_phase:
		return
	ride_phase = p_phase
	if animator:
		animator.set_mode("ride" if p_phase != "" else "ground")
	if p_phase == "" and model:
		model.rotation = Vector3.ZERO


func _drop_mount() -> void:
	if mount and is_instance_valid(mount):
		mount.queue_free()
	mount = null


func _exit_tree() -> void:
	ride.clear()
	_drop_mount()


func play(anim: StringName, speed: float) -> void:
	if anim == TOSS_WORD:
		if hold:
			hold.toss()
		return
	if String(anim).begins_with(LOW_WORD):
		_set_low(clampi(int(String(anim).trim_prefix(LOW_WORD)), 0, 2))
		return
	if hold and String(anim).begins_with(PlayerFirearm.SWAP_WORD):
		# their word is only a name: anything but a known gun is ignored
		var id := String(anim).trim_prefix(PlayerFirearm.SWAP_WORD)
		if GunModels.MODELS.has(id):
			hold.take(id)
			_rounds = Firearm.new(id)
		return
	if hold and anim == PlayerFirearm.SHOT_WORD:
		_aiming = 4.0
		hold.up = 1.0
		hold.fire()
		_rounds.shot_seen()
		var yaw := _yaw if ride.on() else rotation.y
		var dir := Vector3(sin(yaw), 0.0, cos(yaw))
		hold.aim_dir = dir
		var from := hold.muzzle()
		GunFx.shot(get_parent(), from, from + dir * 120.0, false)
		GunModels.report(hold.gun, from, 1.0)
		return
	if animator:
		animator.play_action(anim, speed)


func _refresh_label() -> void:
	if label == null:
		return
	var bars := int(round(health * 10.0))
	label.text = "%s\n%s" % [display_name, "▮".repeat(bars) + "▯".repeat(10 - bars)]
	label.modulate = Color(0.75, 0.92, 1.0) if health > 0.0 else Color(0.6, 0.6, 0.6)


## In somebody's vehicle: set on their place in it.
func _carried() -> bool:
	var on := carrier != null and is_instance_valid(carrier) and carrier.is_inside_tree()
	if on != _sat:
		_sat = on
		animator.set_mode("ride" if on else "ground")
		model.rotation = Vector3.ZERO
	if not on:
		return false
	var at := carrier.place(carried_at)
	global_position = at.origin
	rotation = Vector3.ZERO
	model.rotation = (at.basis.orthonormalized() * Basis(Vector3.UP, PI)).get_euler()
	animator.update_locomotion(0.0, true, 0.0)
	_last = global_position
	return true


## The gun off their back while they shoot from a horse; their word's yaw is
## then the way they aim.
func _shoot_from_saddle(delta: float) -> void:
	if hold == null:
		return
	_aiming = maxf(0.0, _aiming - delta)
	hold.held = _aiming > 0.0 and health > 0.0 and ride.node is RideMount
	hold.raised = hold.held
	hold.turn = RifleHold.SADDLE_TURN if hold.held else RifleHold.TURN
	hold.aim_dir = Vector3(sin(_yaw), 0.0, cos(_yaw))


func _process(delta: float) -> void:
	if not _placed:
		return
	if _carried():
		return
	if ride.step(delta):
		_last = global_position
		_shoot_from_saddle(delta)
		return
	var k := 1.0 - exp(-FOLLOW * delta)
	var step := (_to - global_position) * k
	global_position += step
	rotation.y = lerp_angle(rotation.y, _yaw, k)
	if ride_phase != "":
		# in their saddle: seated on the puppet, tilted with it
		if mount and is_instance_valid(mount) and model:
			model.rotation = Vector3(mount._pitch, 0.0, mount._roll)
		if animator:
			animator.update_locomotion(0.0, true, 0.0)
		_last = global_position
		return
	if animator:
		# a friend backing away from their aim walks backwards here too
		# and one stepping aside steps aside
		var l := Footwork.legs(step / maxf(delta, 0.001), Vector3(sin(rotation.y), 0.0, cos(rotation.y)))
		var going := _speed > 0.3 and (bool(l.back) or absf(float(l.turn)) > 0.25)
		animator.backwards = going and bool(l.back)
		animator.turned = wrapf(float(l.yaw) - rotation.y, -PI, PI) + float(l.turn) if going else 0.0
		animator.set_health(health)
		animator.update_locomotion(0.0 if prone else _speed, _grounded, _vy)
	var flat := model.skeleton.get_node_or_null(^"PronePose") as PronePose if model and model.skeleton else null
	if flat:
		flat.on = prone and health > 0.0
		if _speed > 2.5:
			_set_low(0)   # nobody runs lying down, whatever they say
		flat.pace = _speed if prone else 0.0
	if hold:
		_aiming = maxf(0.0, _aiming - delta)
		hold.held = health > 0.0 and animator.hands_free()
		hold.raised = _aiming > 0.0 or prone
		_rounds.step(delta)
		if _aiming <= 0.0 and _rounds.ammo < _rounds.magazine():
			_rounds.start_reload()
		hold.reloading = _rounds.reload_share()
		hold.turn = RifleHold.TURN
		hold.aim_dir = Vector3(sin(rotation.y), 0.0, cos(rotation.y))
	_footfalls()


## Prints and footstep sounds for a friend, worked out on this device from
## the replicated movement, as for the grass: no print crosses the network.
func _footfalls() -> void:
	var here := global_position
	if _last == Vector3.INF:
		_last = here
		return
	var moved := Vector2(here.x - _last.x, here.z - _last.z)
	_last = here
	if not _grounded or health <= 0.0 or moved.length() > 3.0:
		return   # in the air, down, or a teleport
	var v := maxf(_speed, 0.0)
	if v <= 0.6:
		return
	_step_accum += moved.length()
	var stride := lerpf(0.75, 1.55, clampf(v / Player.SPRINT_SPEED, 0.0, 1.0))
	if _step_accum < stride:
		return
	_step_accum = 0.0
	_step_i += 1
	steps += 1
	var side := 1 if _step_i % 2 == 0 else -1
	var surf := Reactions.step(here, Vector3(moved.x, 0.0, moved.y), side)
	Sfx.play_at(&"step_%d" % (_step_i % 4), here, -16.0 if surf == &"" else -19.0, randf_range(0.92, 1.08))


## How far round it the grass bends (m): a person.
func bend_radius() -> float:
	return 1.0


# --- what enemies on the host see -----------------------------------------

func is_alive() -> bool:
	return health > 0.0


func combat_candidate() -> Dictionary:
	return {"pos": global_position, "radius": 0.4}


func take_hit(hit: Hit) -> bool:
	if health <= 0.0:
		return false
	if not Net.is_host():
		# Rojan PvP (Stage 4): a client's shot at a player of the other
		# side goes to the host, which checks it (RojanNet)
		return net_hit_hook.is_valid() and bool(net_hit_hook.call(self, hit))
	Net.send_damage(peer_id, hit.amount, hit.kind, hit.knockback, hit.point)
	return true
