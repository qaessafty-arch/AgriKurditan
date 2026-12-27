class_name Player
extends CharacterBody3D
## Third-person player controller.
##
## Camera-relative movement with short acceleration and turning times so the
## character answers the stick immediately; analogue stick magnitude chooses
## walk -> jog; sprint costs stamina. Jump has coyote time and an input
## buffer; dodge is a roll with a short burst. Abilities (Blink) are child
## nodes that ask the player for state. Gameplay never reads touch input
## directly: everything arrives through InputMap actions, set by the HUD,
## a keyboard or a gamepad.

signal landed(fall_speed: float)
signal respawned
signal jumped
## Crouched (true) or stood up (false).
signal crouch_changed(on: bool)
## Hopped over a low obstacle (false) or up onto it (true).
signal vaulted(onto: bool)
## Moved further than a Blink in one go (fast travel, respawn, a vault
## door): co-op tells the host so its MoveGuard takes the jump.
signal warped(to: Vector3)
## A foot came down on the ground: where, and the ground it struck
## (&"" hard, &"sand", &"ash", &"mud", &"snow"; see Reactions).
signal stepped(pos: Vector3, surface: StringName)
signal toll_changed(value: float)

const WALK_SPEED := 2.0
const JOG_SPEED := 4.6
const SPRINT_SPEED := 7.2
## Crouched: slow, low and quiet (EnemySenses halves sight and hearing).
const CROUCH_SPEED := 1.6
const STAND_HEIGHT := 1.72
const CROUCH_HEIGHT := 1.1
const ACCEL := 26.0
const DECEL := 34.0
const AIR_CONTROL := 0.35
const TURN_SPEED := 14.0
const GRAVITY := 22.0
const JUMP_VELOCITY := 7.0
const COYOTE_TIME := 0.12
const JUMP_BUFFER := 0.15
const DODGE_SPEED := 8.5
const LAND_SOFT := 5.0        # m/s of fall before a landing makes a sound
const LAND_HARD := 9.0        # the knees take it: a short stop
const LAND_HARD_MAX := 16.0
const DODGE_TIME := 0.45
const DODGE_STAMINA := 18.0
const SPRINT_STAMINA_PER_S := 16.0
const KILL_Y := -14.0
const TOLL_MAX := 100.0
const TOLL_PER_HIT := 2.2
const TOLL_PER_KILL := 6.0
## Power id -> script. Pulse is built in (Player.pulse).
const POWER_SCRIPTS := {
	"crescent": preload("res://abilities/powers/crescent.gd"),
	"thorn_snare": preload("res://abilities/powers/thorn_snare.gd"),
	"shatter_dash": preload("res://abilities/powers/shatter_dash.gd"),
	"ember_ward": preload("res://abilities/powers/ember_ward.gd"),
	"lantern_flare": preload("res://abilities/powers/lantern_flare.gd"),
	"warbrand": preload("res://abilities/powers/warbrand.gd"),
	"ink_stillness": preload("res://abilities/powers/ink_stillness.gd"),
	"mirror_double": preload("res://abilities/powers/mirror_double.gd"),
	"storm_call": preload("res://abilities/powers/storm_call.gd"),
	"afterbell_toll": preload("res://abilities/powers/afterbell_toll.gd"),
}

@export var camera_path: NodePath

## What the player wears (CharacterModel): the winged hero in the story,
## a side's field clothes in Rojan. Set before adding to the tree.
var outfit := "huntress"
var outfit_look := "hero"
var outfit_head := ""        ## another head than the outfit's own (FieldClothes)
var peaceful := false        ## carries nothing to fight with and strikes nobody (the story)
var person := ""             ## Rojan: a PersonLook code from the fitting room
var model: CharacterModel
## The sidearm (Phase 4): inert until Equipment says it is owned.
var firearm: PlayerFirearm
## The car being driven (Phase 6), or null.
var vehicle: Car
var _enter_t := 1.0            ## 0..1 from beside an off-roader into its seat
var _enter_from := Vector3.ZERO
var animator: PlayerAnimator
var stats: PlayerStats
var blink: Blink
## The old story's supernatural powers. Off on Rojan (owner, 2026-12-27).
var powers := true
## What the quick-item key does where there is a backpack (RojanPack); else a potion.
var quick_item := Callable()
var pulse: Pulse
var combat: PlayerCombat
var sword: Sword
## Directional lean when a blow lands (PlayerCombat.take_hit).
var flinch := HitFlinch.new()
var momentum := Momentum.new()        # Rojan: the body leans with its pace
var _leaning := false
var ward: EmberWard                   # set while an Ember Ward is up
## Equipped powers (Campaign slots). Null when the slot is empty.
var power_a: Ability
var power_b: Ability
var power_ult: Ability
var toll := 0.0                       # ultimate gauge, 0..TOLL_MAX
var _powers := {}                     # id -> Ability (pulse included)
var team: StringName = &"player"
var interaction: InteractionDetector
var traversal := PlayerTraversal.new(self)   # swimming and climbing
var seat := PlayerSeat.new(self)              # sitting down (tea)
var saddle := PlayerSaddle.new(self)          # on a Rojan ride (horse, eagle)
var mount_rider := MountRider.new(self)       # in the saddle of a bonded mount
var titan: TitanController
var camera_yaw := 0.0                 # set by the camera rig every frame
var input_enabled := true
var sprint_toggled := false           # touch HUD sprint toggle
## Hands full (PropSync): "carry" a box, "drag" a crate, or "" free.
var hold_mode := ""
const CARRY_SPEED := 0.78
## Deep snow off the paths slows every gait; ice keeps your speed but
## takes away your grip, so starting, stopping and turning slide.
const SNOW_SPEED := 0.8
const ICE_GRIP := 0.14
## What the ground underfoot is (Reactions surfaces: &"snow", &"ice"...),
## read a few times a second while on the floor.
var footing := &""
var _footing_t := 0.0
const DRAG_SPEED := 0.7
var move_override := Vector2.INF      # tests: forced stick vector
var facing := Vector3.FORWARD
var last_safe_position := Vector3.ZERO
var _coyote := 0.0
var _jump_buffer := 0.0
var _dodge_time := 0.0
var _dodge_dir := Vector3.ZERO
var _was_on_floor := true
var _air_peak_speed := 0.0
var _safe_timer := 0.0
var _body_shape: CollisionShape3D
var _busy := 0.0                      # seconds of locked movement (casting etc.)
## Down: the death clip plays and the body stays where it fell until the
## scene calls revive().
var dead := false
## Low walk: a shorter capsule, the crouch clips, harder to see and hear.
var crouching := false
var low := PlayerLow.new(self)
## Flat on the ground (PlayerLow).
var prone: bool:
	get:
		return low.prone
## The physics death while down (Ragdoll.fall); null standing or on low.
var ragdoll: Ragdoll
var _bullet := 0.0                    # Matrix style: enemy slow-down after a dodge
var _step_i := 0
var _step_accum := 0.0
## Footsteps taken (tests).
var steps := 0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 4   # world, enemies
	add_to_group(PlayerCombat.COMBATANT_GROUP)
	add_to_group(&"player")
	add_to_group(Reactions.GROUP)   # grass parts around the player
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(48.0)
	safe_margin = 0.02
	var shape := CapsuleShape3D.new()
	shape.radius = 0.3
	shape.height = 1.72
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position.y = 0.86
	add_child(cs)
	_body_shape = cs
	model = CharacterModel.new()
	model.name = "Model"
	# a crimson tunic reads against stone, grass and dusk, and marks the
	# hero apart from the villagers (who wear the forest and scholar looks)
	model.outfit = outfit
	model.outfit_variant = outfit_look
	model.head = outfit_head
	model.person = PersonLook.read(person)
	add_child(model)
	stats = PlayerStats.new()
	stats.name = "Stats"
	add_child(stats)
	animator = PlayerAnimator.new()
	animator.name = "Animator"
	add_child(animator)
	animator.setup(model, true)
	blink = Blink.new()
	blink.name = "Blink"
	add_child(blink)
	pulse = Pulse.new()
	pulse.name = "Pulse"
	add_child(pulse)
	combat = PlayerCombat.new()
	combat.name = "Combat"
	add_child(combat)
	firearm = PlayerFirearm.new()
	firearm.name = "Firearm"
	add_child(firearm)
	firearm.setup(self)
	interaction = InteractionDetector.new()
	interaction.name = "Interaction"
	add_child(interaction)
	last_safe_position = global_position
	_powers["pulse"] = pulse
	sword = Sword.attach(model)
	titan = TitanController.new()
	titan.name = "Titan"
	add_child(titan)
	titan.setup(self, _body_shape)
	combat.landed_hit.connect(func(_t: Node3D, _h: Hit) -> void: add_toll(TOLL_PER_HIT))
	combat.downed.connect(_on_downed)
	apply_campaign()
	Campaign.loadout_changed.connect(apply_campaign)


## Applies the campaign's loadout and skill bonuses: blade, power slots,
## maxima, armour, dodge window, Blink range.
func apply_campaign() -> void:
	sword.set_weapon(Campaign.weapon)
	var bonus := {}
	for k in ["max_health", "max_energy", "stamina_regen", "energy_regen"]:
		bonus[k] = Campaign.stat(k)
	stats.apply_skills(bonus)
	combat.armor = Campaign.stat("armor")
	combat.iframe_bonus = Campaign.stat("dodge_iframes")
	blink.range_bonus = Campaign.stat("blink_range")
	power_a = _power(Campaign.slot_a)
	power_b = _power(Campaign.slot_b)
	power_ult = _power(Campaign.ultimate)
	Events.power_slots_changed.emit()


func _power(id: String) -> Ability:
	if id == "":
		return null
	if _powers.has(id):
		return _powers[id]
	if not POWER_SCRIPTS.has(id):
		return null
	var a: Ability = POWER_SCRIPTS[id].new()
	a.name = id.to_pascal_case()
	add_child(a)
	_powers[id] = a
	return a


func add_toll(amount: float) -> void:
	if Campaign.ultimate == "":
		return
	var before := toll
	toll = minf(TOLL_MAX, toll + amount * (1.0 + Campaign.stat("toll_gain")) * float(ArtStyle.rule("toll")))
	if toll != before:
		toll_changed.emit(toll)
		Events.toll_changed.emit(toll / TOLL_MAX)


## Gets into a car's driving seat (Phase 6). Not while riding, holding
## something, in a traversal, as the giant, or down.
func enter_vehicle(car: Car) -> bool:
	if vehicle or saddle.on or car == null or not car.can_enter() or dead or stats.is_down() \
			or mount_rider.riding() or traversal.busy() or titan.is_giant() or hold_mode != "":
		return false
	_drop_crouch()
	combat.cancel_attack()
	vehicle = car
	WheelHands.take(model, car)
	_enter_t = 0.0
	_enter_from = global_position
	car.driver = self
	_body_shape.disabled = true
	velocity = Vector3.ZERO
	animator.set_mode("ride")
	_fold_wings(true)
	_drive_step()
	car.entered.emit(self)
	return true


## Steps out beside the door. `force` (downed) leaves even when both sides
## are blocked, landing on the roof's height.
func exit_vehicle(force := false) -> bool:
	if vehicle == null:
		return false
	var car := vehicle
	if not is_inside_tree() or not car.is_inside_tree():
		car.driver = null   # the whole land is going: nothing to stand on
		vehicle = null
		_body_shape.disabled = false
		_fold_wings(false)
		return true
	var at := car.exit_point()
	if at == Vector3.INF:
		if not force:
			Events.toast_requested.emit("No room to get out")
			return false
		at = car.global_position + Vector3.UP * 2.0
	car.drive_input(0.0, 0.0, true)
	car.driver = null
	vehicle = null
	WheelHands.take(model, null)
	_body_shape.disabled = false
	global_position = at
	model.rotation = Vector3(0.0, model.rotation.y, 0.0)
	velocity = car.linear_velocity * Vector3(1, 0, 1) * 0.3
	last_safe_position = at
	animator.set_mode("crouch" if crouching else "ground")
	_fold_wings(false)
	car.exited.emit(self)
	return true


## Wings tucked in while seated in a car (WingFold), spread again after.
func _fold_wings(on: bool) -> void:
	if model == null or model.skeleton == null:
		return
	var fold := model.skeleton.get_node_or_null("WingFold") as WingFold
	if fold == null:
		if not on:
			return
		fold = WingFold.new()
		fold.name = "WingFold"
		model.skeleton.add_child(fold)
		fold.setup()
	fold.active = on


## In the seat: the stick drives (forward/back throttle, left/right steer),
## jump is the handbrake, and the player rides along in the seat.
func _drive_step() -> void:
	var v := move_input()
	var hb := move_override == Vector2.INF and input_enabled and Input.is_action_pressed(InputActions.JUMP)
	var gas := -v.y
	if vehicle is Offroader and input_enabled:
		# GO and BRAKE, or a pad's triggers, with the stick left to steer
		gas = clampf(gas + maxf(Input.get_action_strength(InputActions.SHOOT), Input.get_action_strength(InputActions.ULT))
			- maxf(Input.get_action_strength(InputActions.ATTACK), Input.get_action_strength(InputActions.POWER2)), -1.0, 1.0)
	vehicle.drive_input(gas, -v.x, hb)
	var seat := vehicle.seat_transform()
	global_position = seat.origin
	if vehicle is Offroader and _enter_t < 1.0:
		# through the door: in and then down into the seat
		_enter_t = minf(1.0, _enter_t + get_physics_process_delta_time() / 0.65)
		var k := smoothstep(0.0, 1.0, _enter_t)
		global_position = _enter_from.lerp(seat.origin, k) + Vector3.UP * sin(PI * k) * 0.12
	velocity = vehicle.linear_velocity
	var fwd := -vehicle.global_basis.z
	fwd.y = 0.0
	if fwd.length() > 0.05:
		facing = fwd.normalized()
		model.rotation.y = atan2(facing.x, facing.z)
	if vehicle is Offroader:
		model.rotation = (seat.basis.orthonormalized() * Basis(Vector3.UP, PI)).get_euler()   # leaning with it on a slope
	animator.update_locomotion(0.0, true, 0.0)


func _blink() -> void:
	if powers:
		blink.try_activate()


func use_power(slot: String) -> void:
	if not powers:
		return
	var a: Ability = {"a": power_a, "b": power_b, "ult": power_ult}.get(slot)
	if a == null:
		Events.ability_failed.emit(StringName(slot), "empty")
		return
	a.try_activate()


## World-space desired move direction (length 0..1) from the stick, relative
## to the camera yaw.
## Drinks the potion the moment calls for (Satchel.quick_pick).
func use_quick_item() -> String:
	if quick_item.is_valid():
		return quick_item.call()
	var id := Campaign.satchel.quick_pick(stats)
	var msg := Campaign.satchel.use(id, stats) if id != "" else ""
	if msg != "":
		Sfx.play_ui(&"pickup", -6.0)
		Events.satchel_changed.emit()
	Events.toast_requested.emit(msg if msg != "" else "Nothing to drink")
	return msg


func move_input() -> Vector2:
	if move_override != Vector2.INF:
		return move_override.limit_length(1.0)
	if not input_enabled:
		return Vector2.ZERO
	return Input.get_vector(InputActions.MOVE_LEFT, InputActions.MOVE_RIGHT, InputActions.MOVE_FORWARD, InputActions.MOVE_BACK)


func wish_direction() -> Vector3:
	var v := move_input()
	var d := Vector3(v.x, 0, v.y).rotated(Vector3.UP, camera_yaw)
	return d


func is_sprinting() -> bool:
	return is_on_floor() and sprint_held()


## Sprint is held (or toggled on touch) with the stick pushed, whether or
## not the feet are on the ground (swimming uses this).
func sprint_held() -> bool:
	if stats.exhausted:
		return false
	var held := input_enabled and (Input.is_action_pressed(InputActions.SPRINT) or sprint_toggled)
	return held and move_input().length() > 0.3


func is_dodging() -> bool:
	return _dodge_time > 0.0


func lock_movement(seconds: float) -> void:
	_busy = maxf(_busy, seconds)


func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled:
		return
	if vehicle:
		if event.is_action_pressed(InputActions.INTERACT):
			exit_vehicle()
		elif vehicle is Offroader:
			(vehicle as Offroader).drive_event(event)
		return
	if seat.on:
		if event.is_action_pressed(InputActions.INTERACT) and seat.prompt != "":
			seat.used.emit()
			if seat.carried:
				seat.leave()
		return
	if saddle.on:
		saddle.input(event)
		return
	# a gamepad button Rojan shares with the story does Rojan's part there
	var pad := event is InputEventJoypadButton
	if event.is_action_pressed(InputActions.WHISTLE) and hold_mode == "" and (firearm.gun_first or not pad):
		saddle.whistle()
		return
	if powers and event.is_action_pressed(InputActions.TITAN) and not (firearm.gun_first and ((pad and event.is_action(InputActions.VIEW)) or event.is_action(InputActions.LAST_GUN))):
		_drop_crouch()   # the giant form sizes the standing capsule
		titan.press()
		return
	if event.is_action_released(InputActions.TITAN):
		titan.release()
		return
	if mount_rider.riding():
		_ride_input(event)
		return
	if titan.is_giant():
		_titan_input(event)
		return
	if peaceful and FIGHTING.any(func(a: StringName) -> bool: return event.is_action(a)):
		return
	if firearm.gun_first and _gun_input(event):
		return
	if firearm.gun_first and event.is_action(InputActions.CROUCH) and not event.is_echo():
		if event.is_pressed():
			low.press()
		else:
			low.release()
		return
	if event.is_action_pressed(InputActions.JUMP):
		if crouching:
			set_crouch(false)   # jump stands you up first
			return
		request_jump()
		return
	if event.is_action_pressed(InputActions.CROUCH):
		toggle_crouch()
		return
	if traversal.busy():
		_traversal_input(event)
		return
	if event.is_action_pressed(InputActions.DODGE):
		request_dodge()
	elif event.is_action_pressed(InputActions.BLINK):
		_blink()
	elif event.is_action_pressed(InputActions.INTERACT):
		if hold_mode != "" and PropSync.current:
			PropSync.current.release_local(false)   # set it down / let go
		elif is_on_floor() and _busy <= 0.0:
			interaction.interact()
	elif event.is_action_pressed(InputActions.ATTACK) and hold_mode != "" and PropSync.current:
		PropSync.current.release_local(hold_mode == "carry")   # throw a box, let go of a crate
	elif event.is_action_pressed(InputActions.ATTACK):
		combat.request_attack()
	elif event.is_action_pressed(InputActions.SHOOT):
		firearm.shoot()
	elif event.is_action_pressed(InputActions.SWAP_GUN) and firearm.gun_first:
		firearm.swap_next()
	elif event.is_action_released(InputActions.ATTACK):
		combat.release_attack()
	elif event.is_action_pressed(InputActions.GUARD):
		combat.set_guard(true)
	elif event.is_action_released(InputActions.GUARD):
		combat.set_guard(false)
	elif event.is_action_pressed(InputActions.POWER):
		use_power("a")
	elif event.is_action_pressed(InputActions.POWER2):
		use_power("b")
	elif event.is_action_pressed(InputActions.ULT):
		use_power("ult")
	elif event.is_action_pressed(InputActions.ITEM):
		use_quick_item()
	elif event.is_action_pressed(InputActions.LOCK):
		if firearm.has_scope():
			firearm.toggle_scope()   # a scoped rifle: lock-on aims through the scope
		else:
			combat.toggle_lock(view_direction())
	elif event is InputEventMouseButton:
		# A real mouse click attacks; clicks emulated from touch never do.
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.device != InputEvent.DEVICE_ID_EMULATION:
			if mb.pressed:
				combat.request_attack()
			else:
				combat.release_attack()


## What a peaceful player's hands do not do.
const FIGHTING: Array[StringName] = [InputActions.ATTACK, InputActions.SHOOT, InputActions.SWAP_GUN, InputActions.LAST_GUN, InputActions.RELOAD, InputActions.HOLD,
	InputActions.GUARD, InputActions.POWER, InputActions.POWER2, InputActions.ULT, InputActions.LOCK, InputActions.BLINK]

## Rojan's tracking view is held, and long enough to be meant.
const TRACK_HOLD := 220
var _track_ms := -1


func tracking_held() -> bool:
	return _track_ms >= 0 and Input.is_action_pressed(InputActions.TRACK) and Time.get_ticks_msec() - _track_ms >= TRACK_HOLD


## Where the rifle is the main weapon (Rojan): left mouse fires, right mouse
## scopes while held, R reloads; on a pad the right trigger fires. True when
## the event was used up.
func _gun_input(event: InputEvent) -> bool:
	if event.is_action(InputActions.TRACK):
		if event.is_action_pressed(InputActions.TRACK):
			_track_ms = Time.get_ticks_msec()
		elif event.is_action_released(InputActions.TRACK):
			# a short press of a key both have is the power it always was
			if event.is_action(InputActions.BLINK) and Time.get_ticks_msec() - _track_ms < TRACK_HOLD:
				_blink()
			_track_ms = -1
		return true
	if event.is_action_pressed(InputActions.LAST_GUN) and not event.is_echo():
		firearm.swap_last()
		return true
	if event.is_action_pressed(InputActions.HOLD) and not event.is_echo():
		firearm.change_hold()
		return true
	if event is InputEventJoypadButton and event.is_action_pressed(InputActions.SWAP_GUN):
		firearm.swap_next()
		return true
	if event.is_action_pressed(InputActions.RELOAD):
		firearm.reload()
		return true
	if event.is_action_pressed(InputActions.POWER2):
		firearm.throw_asked.emit()   # there a grenade, not a second power
		return true
	if event is InputEventKey and event.is_action(InputActions.POWER) and KeyBinds.changed(InputActions.RELOAD) \
			and not KeyBinds.changed(InputActions.POWER):
		return true   # R only reloads there; moved away, it does not turn into a power
	if event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			firearm.trigger_held = mb.pressed
			if mb.pressed:
				firearm.shoot()
			return true
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			firearm.set_scoped(mb.pressed)
			return true
	elif event is InputEventJoypadMotion and (event as InputEventJoypadMotion).axis == JOY_AXIS_TRIGGER_RIGHT:
		var pulled := (event as InputEventJoypadMotion).axis_value > 0.4
		if pulled and not firearm.trigger_held:
			firearm.shoot()
		firearm.trigger_held = pulled
		return true
	elif event is InputEventJoypadButton and (event as InputEventJoypadButton).button_index == JOY_BUTTON_BACK:
		return true     # it opens the backpack (Rojan), and is not the old sidearm's
	return false


## In the saddle: JUMP takes off (held: climbs), DODGE held dives, ATTACK
## kicks or buffets, INTERACT dismounts, the quick item still works.
func _ride_input(event: InputEvent) -> void:
	if event.is_action_pressed(InputActions.JUMP):
		mount_rider.climb_held = true
		mount_rider.jump()
	elif event.is_action_released(InputActions.JUMP):
		mount_rider.climb_held = false
	elif event.is_action_pressed(InputActions.DODGE):
		mount_rider.dive_held = true
	elif event.is_action_released(InputActions.DODGE):
		mount_rider.dive_held = false
	elif event.is_action_pressed(InputActions.ATTACK):
		mount_rider.strike()
	elif event.is_action_pressed(InputActions.INTERACT):
		mount_rider.dismount()
	elif event.is_action_pressed(InputActions.ITEM):
		use_quick_item()


## Tells the HUD how the ride goes (phase, the mount's stamina 0..1).
func emit_mount_state() -> void:
	if mount_rider.riding():
		Events.mount_changed.emit(mount_rider.phase, mount_rider.stamina / float(mount_rider.ride().stamina),
			mount_rider.mount.medium)
	else:
		Events.mount_changed.emit("", 0.0, "")
		stats._emit()   # the bar shows our own stamina again


## Swimming or climbing: the quick item works (jump is handled above), and
## at the surface INTERACT reaches what floats beside you (a sea mount).
func _traversal_input(event: InputEvent) -> void:
	if event.is_action_pressed(InputActions.ITEM):
		use_quick_item()
	elif event.is_action_pressed(InputActions.INTERACT) and traversal.swimming and not traversal.diving:
		interaction.interact()


## While giant: attack punches, power stomps, power 2 throws a boulder;
## lock still works. Jump, dodge, Blink, guard and ult are off.
func _titan_input(event: InputEvent) -> void:
	if not titan.is_titan():
		return
	if event.is_action_pressed(InputActions.ATTACK):
		titan.attack()
	elif event.is_action_pressed(InputActions.POWER):
		titan.stomp()
	elif event.is_action_pressed(InputActions.POWER2):
		titan.boulder()
	elif event.is_action_pressed(InputActions.LOCK):
		combat.toggle_lock(view_direction())
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.device != InputEvent.DEVICE_ID_EMULATION and mb.pressed:
			titan.attack()


func view_direction() -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP, camera_yaw)


# --- combatant interface (see PlayerCombat.candidates_for) ---------------

func is_alive() -> bool:
	return not stats.is_down()


func combat_candidate() -> Dictionary:
	return {"pos": global_position, "radius": 0.3 * titan.scale_factor()}


func take_hit(hit: Hit) -> bool:
	if titan.is_giant():
		return titan.absorb(hit)
	return combat.take_hit(hit)


## Crouches or stands. Refused while riding, swimming or climbing, giant,
## down or carrying; standing up is refused under a ceiling too low for the
## standing body. Returns whether the body is now in the asked state.
func set_crouch(on: bool) -> bool:
	if on == crouching:
		return true
	if on and (dead or mount_rider.riding() or traversal.busy() or titan.is_giant() or hold_mode != ""):
		return false
	if not on and not has_headroom():
		return false
	_apply_crouch(on)
	return true


func toggle_crouch() -> bool:
	return set_crouch(not crouching)


## Room to stand: nothing solid in the world fills a standing capsule here.
func has_headroom() -> bool:
	if not is_inside_tree():
		return true
	var shape := CapsuleShape3D.new()
	shape.radius = 0.28
	shape.height = STAND_HEIGHT - 0.1
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collision_mask = 1
	q.exclude = [get_rid()]
	q.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * (STAND_HEIGHT * 0.5 + 0.05))
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## Stands up without the headroom check (riding, giant form, swimming).
func _drop_crouch() -> void:
	if crouching:
		_apply_crouch(false)


func _apply_crouch(on: bool) -> void:
	crouching = on
	var h := CROUCH_HEIGHT if on else STAND_HEIGHT
	if _body_shape and not titan.is_giant():
		(_body_shape.shape as CapsuleShape3D).height = h
		_body_shape.position.y = h * 0.5
	if animator and animator.mode in ["ground", "crouch"]:
		animator.set_mode("crouch" if on else "ground")
	crouch_changed.emit(on)
	Events.crouch_changed.emit(on)


func request_jump() -> void:
	_jump_buffer = JUMP_BUFFER


func request_dodge() -> bool:
	if traversal.swimming and input_enabled:
		return traversal.request_dive()
	if _dodge_time > 0.0 or not is_on_floor() or not input_enabled or titan.is_giant() or traversal.busy():
		return false
	if prone:
		low.get_up()   # nobody rolls from flat on their front
		return false
	if _busy > 0.0 and not combat.is_attacking():
		return false   # dodge cancels attacks, not stagger
	if not stats.spend_stamina(DODGE_STAMINA):
		return false
	var d := wish_direction()
	_dodge_dir = (d if d.length() > 0.2 else facing).normalized()
	facing = _dodge_dir
	_dodge_time = DODGE_TIME
	_busy = 0.0
	_bullet = float(ArtStyle.rule("bullet_time", 0.0))
	combat.on_dodge()
	animator.play_action(&"Roll", 1.35)
	Events.haptic_requested.emit("light")
	return true


func _physics_process(delta: float) -> void:
	if Cheats.boundless and toll < TOLL_MAX:
		toll = TOLL_MAX
		toll_changed.emit(toll)
	if _bullet > 0.0:
		_bullet -= delta
		Enemy.time_scale = 0.3 if _bullet > 0.0 else 1.0
	if dead and mount_rider.mount != null:
		mount_rider.force_off()
	low.step(delta)
	if dead:
		velocity.x = move_toward(velocity.x, 0.0, DECEL * delta)
		velocity.z = move_toward(velocity.z, 0.0, DECEL * delta)
		if not is_on_floor():
			velocity.y -= GRAVITY * float(ArtStyle.rule("gravity")) * delta
		move_and_slide()
		return
	if vehicle:
		_drive_step()
		return
	if seat.on:
		seat.step(delta, wish_direction())
		return
	if saddle.on:
		saddle.step(delta)
		return
	_busy = maxf(0.0, _busy - delta)
	_jump_buffer = maxf(0.0, _jump_buffer - delta)
	var on_floor := is_on_floor()
	_coyote = COYOTE_TIME if on_floor else maxf(0.0, _coyote - delta)

	if crouching and (mount_rider.riding() or traversal.busy()):
		_drop_crouch()
	var wish := wish_direction()
	if mount_rider.step(delta, wish):
		animator.update_locomotion(0.0, true, 0.0)
		return
	if traversal.step(delta, wish, on_floor):
		_dodge_time = 0.0
		_air_peak_speed = 0.0
		_was_on_floor = false
		model.rotation.y = atan2(facing.x, facing.z)
		return
	if crouching and (titan.is_giant() or hold_mode != ""):
		_drop_crouch()
	if crouching and sprint_held():
		set_crouch(false)   # sprinting stands you up, when there is room
	var speed := 0.0
	if wish.length() > 0.01:
		var mag := wish.length()
		speed = lerpf(WALK_SPEED, JOG_SPEED, smoothstep(0.35, 0.85, mag)) if mag < 0.98 else JOG_SPEED
		if is_sprinting() and not combat.guarding:
			speed = SPRINT_SPEED
			stats.drain_stamina(SPRINT_STAMINA_PER_S * delta)
		speed *= combat.move_factor() * float(ArtStyle.rule("speed")) * stats.buff_value("speed")
		if titan.is_giant():
			speed = float(titan.form.speed) * (0.4 if not titan.is_titan() else 1.0)
		if hold_mode == "carry":
			speed = minf(speed, JOG_SPEED) * CARRY_SPEED
		elif hold_mode == "drag":
			speed = minf(speed, WALK_SPEED) * DRAG_SPEED
		if footing == &"snow" and not titan.is_giant():
			speed *= SNOW_SPEED
		if not titan.is_giant():
			speed *= Storm.wind_factor(wish, Foliage.wind(), Foliage.wind_dir())   # leaning into a storm
		if firearm.gun_first and not is_sprinting():
			speed *= firearm.handling.times("pace")
		if crouching:
			speed = minf(speed, PlayerLow.CRAWL if prone else CROUCH_SPEED)
	# the rifle up and moving away from where it points: back off, facing it
	var aim := firearm.aiming_along() if wish.length() > 0.05 else Vector3.ZERO
	if is_sprinting() or prone:
		aim = Vector3.ZERO   # running flat out, nobody holds an aim
	var legs := Footwork.legs(wish, aim) if aim != Vector3.ZERO else {}
	var backing := not legs.is_empty() and bool(legs.back)
	if not legs.is_empty():
		speed = Footwork.pace(wish, aim, speed)
	animator.backwards = backing and on_floor
	animator.turned = float(legs.turn) if on_floor and not legs.is_empty() else 0.0
	if on_floor:
		_footing_t -= delta
		if _footing_t <= 0.0:
			_footing_t = 0.12
			footing = Reactions.ground_at(global_position)
	var hv := Vector3(velocity.x, 0, velocity.z)
	if _dodge_time > 0.0:
		_dodge_time -= delta
		var k := clampf(_dodge_time / DODGE_TIME, 0.0, 1.0)
		hv = _dodge_dir * DODGE_SPEED * float(ArtStyle.rule("dodge")) * (0.35 + 0.65 * k)
	elif _busy > 0.0:
		hv = hv.move_toward(Vector3.ZERO, DECEL * delta)
	else:
		var target := wish.normalized() * speed
		var rate := (ACCEL if target.length() > hv.length() else DECEL) * (1.0 if on_floor else AIR_CONTROL)
		if on_floor and footing == &"ice":
			rate *= ICE_GRIP
		hv = hv.move_toward(target, rate * delta)
		if wish.length() > 0.05 and hold_mode != "drag":   # dragging: face the load
			# Turn about the up axis (slerp errors on nearly opposite or
			# slightly non-unit vectors and spams the log).
			var ang := Vector3(facing.x, 0.0, facing.z).signed_angle_to(
					Vector3(sin(legs.yaw), 0.0, cos(legs.yaw)) if not legs.is_empty() else Vector3(wish.x, 0.0, wish.z), Vector3.UP)
			facing = Vector3(facing.x, 0.0, facing.z).rotated(Vector3.UP, ang * clampf((PlayerLow.TURN if prone else TURN_SPEED) * delta, 0.0, 1.0)).normalized()
	velocity.x = hv.x
	velocity.z = hv.z

	if not on_floor:
		velocity.y -= GRAVITY * float(ArtStyle.rule("gravity")) * delta
		_air_peak_speed = minf(_air_peak_speed, velocity.y)
	if titan.is_giant():
		_jump_buffer = 0.0
	# running at a low obstacle: JUMP vaults it instead of hopping in place
	if _jump_buffer > 0.0 and on_floor and _dodge_time <= 0.0 and _busy <= 0.0 \
			and wish.length() > 0.5 and traversal.try_vault(wish):
		_jump_buffer = 0.0
		_coyote = 0.0
	if _jump_buffer > 0.0 and _coyote > 0.0 and _dodge_time <= 0.0 and _busy <= 0.0:
		velocity.y = JUMP_VELOCITY * float(ArtStyle.rule("jump"))
		_jump_buffer = 0.0
		_coyote = 0.0
		animator.on_jump()
		jumped.emit()

	move_and_slide()
	_push_props(delta)
	_footsteps(delta)

	if is_on_floor() and not _was_on_floor:
		landed.emit(-_air_peak_speed)
		animator.on_land(-_air_peak_speed, Vector2(velocity.x, velocity.z).length())
		_land_weight(-_air_peak_speed)
		_air_peak_speed = 0.0
	_was_on_floor = is_on_floor()
	model.rotation.y = atan2(facing.x, facing.z)
	# the lean of a blow (HitFlinch); left alone otherwise, so nothing else
	# that tilts the model is overwritten
	var lean := flinch.update(delta)
	if firearm.gun_first:
		var pace := velocity if is_on_floor() and vehicle == null and not mount_rider.riding() else Vector3.ZERO
		lean += momentum.update(pace, model.rotation.y, delta)
	if lean != Vector2.ZERO or _leaning:
		model.rotation.x = lean.x
		model.rotation.z = lean.y
		_leaning = lean != Vector2.ZERO
	_track_safe_ground(delta)
	if global_position.y < KILL_Y:
		respawn()
	# A giant's stride: feed the animator the speed a human-sized body would
	# need to cover the same ground, so the feet don't skate.
	animator.plant_feet = not prone
	animator.set_health(stats.health / stats.max_health)
	animator.update_locomotion(0.0 if prone else Vector3(velocity.x, 0, velocity.z).length() / titan.scale_factor(), is_on_floor(), velocity.y)


## Remembers the last position with solid ground well inside a floor, so a
## fall into the Veil's chasm returns the player to a sensible place.
func _track_safe_ground(delta: float) -> void:
	_safe_timer -= delta
	if _safe_timer > 0.0 or not is_on_floor() or _dodge_time > 0.0:
		return
	_safe_timer = 0.25
	var space := get_world_3d().direct_space_state
	var ok := true
	for off: Vector3 in [Vector3(0.6, 0, 0), Vector3(-0.6, 0, 0), Vector3(0, 0, 0.6), Vector3(0, 0, -0.6)]:
		var from := global_position + off + Vector3.UP * 0.5
		var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 1.2, 1)   # world only
		if space.intersect_ray(q).is_empty():
			ok = false
			break
	if ok:
		last_safe_position = global_position


## Landing has weight: a thud and a puff of dust from a real drop, and from
## a high one the knees take it (a short stop, a camera jolt, a haptic).
func _land_weight(fall: float) -> void:
	if titan.is_giant() or fall < LAND_SOFT:
		return
	var k := clampf((fall - LAND_SOFT) / (LAND_HARD_MAX - LAND_SOFT), 0.0, 1.0)
	_step_i += 1
	Sfx.play_at(StringName("step_%d" % (_step_i % 4)), global_position, lerpf(-6.0, 2.0, k), lerpf(0.9, 0.65, k))
	if get_parent():
		VFX.dust(get_parent(), global_position, lerpf(0.35, 0.8, k), Color(0.5, 0.46, 0.38))
	Events.camera_shake_requested.emit(lerpf(0.04, 0.35, k))
	if fall >= LAND_HARD:
		_busy = maxf(_busy, lerpf(0.18, 0.45, k))
		Events.haptic_requested.emit("light" if k < 0.6 else "medium")


func _on_downed() -> void:
	if dead:
		return
	if vehicle:
		exit_vehicle(true)
	seat.leave()
	saddle.throw_off()
	_drop_crouch()
	dead = true
	_dodge_time = 0.0
	_busy = 0.0
	animator.play_death()   # the life state; the ragdoll overrides the limbs
	ragdoll = Ragdoll.fall(model, Vector3(velocity.x, 0.5, velocity.z) * 0.6)
	Events.camera_shake_requested.emit(0.3)
	Events.haptic_requested.emit("medium")


## Back on their feet after being downed (the scene has moved them).
func revive() -> void:
	if ragdoll:
		# get up where the body came to rest, not where it first fell
		var h := ragdoll.hips()
		var q := PhysicsRayQueryParameters3D.create(h + Vector3.UP, h + Vector3.DOWN * 2.0, 1)
		var g := get_world_3d().direct_space_state.intersect_ray(q)
		if not g.is_empty() and Vector2(h.x - global_position.x, h.z - global_position.z).length() < 5.0:
			global_position = (g.position as Vector3) + Vector3.UP * 0.05
		ragdoll.stop()
		ragdoll = null
	dead = false
	_busy = 0.6
	velocity = Vector3.ZERO
	animator.revive()


func respawn() -> void:
	global_position = last_safe_position + Vector3.UP * 0.1
	warped.emit(global_position)
	velocity = Vector3.ZERO
	_dodge_time = 0.0
	stats.damage(10.0)
	respawned.emit()


## Teleports (used by Blink and portals). The caller validates the target.
func teleport_to(pos: Vector3) -> void:
	seat.leave()
	exit_vehicle(true)   # a jump takes the person, not the car (B30)
	saddle.throw_off()
	var far := global_position.distance_to(pos) > MoveGuard.SLACK
	global_position = pos
	if far:
		warped.emit(pos)
	velocity = Vector3(velocity.x, 0, velocity.z) * 0.4
	_was_on_floor = false
	_air_peak_speed = 0.0


# --------------------------------------------------------------------------
# weight in the world: steps, prints, pushing props

## How big the player is for the world: 1, or the Titan's size.
func bulk() -> float:
	return titan.scale_factor() if titan != null and titan.is_giant() else 1.0


## Radius of grass parted around the player (Reactions).
func bend_radius() -> float:
	return 1.0 * bulk()


## Walking into a loose prop leans on it (PhysicsProp). A Titan shoves hard.
func _push_props(delta: float) -> void:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var prop := c.get_collider() as PhysicsProp
		if prop == null:
			continue
		var n := -c.get_normal()
		n.y = 0.0
		var into := Vector3(velocity.x, 0.0, velocity.z).dot(n.normalized()) if n.length_squared() > 0.0001 else 0.0
		var wish := wish_direction()
		if into > 0.05 or wish.dot(n) > 0.3:
			prop.push_from(n, delta, 8.0 * bulk() if bulk() > 1.0 else 1.0)


## Footsteps by distance walked: a sound, and a print on soft ground. A
## Titan's steps are its own (TitanController.footfall).
func _footsteps(delta: float) -> void:
	if not is_on_floor() or is_dodging() or dead or bulk() > 1.0:
		return
	var v := Vector2(velocity.x, velocity.z).length()
	if v <= 0.6:
		return
	_step_accum += v * delta
	var stride := lerpf(0.75, 1.55, clampf(v / SPRINT_SPEED, 0.0, 1.0))
	if _step_accum < stride:
		return
	_step_accum = 0.0
	_step_i += 1
	steps += 1
	var side := 1 if _step_i % 2 == 0 else -1
	var surf := Reactions.step(global_position, Vector3(velocity.x, 0.0, velocity.z), side, get_floor_normal())
	Sfx.play_at(&"step_%d" % (_step_i % 4), global_position, -12.0 if surf == &"" else -15.0,
		randf_range(0.92, 1.08) * (0.85 if surf != &"" else 1.0))
	if surf == &"snow" and v > JOG_SPEED * 1.1 and _step_i % 2 == 0:
		VFX.dust(get_parent(), global_position, 0.5, Color(0.92, 0.95, 1.0))   # powder off a running stride
	stepped.emit(global_position, surf)
