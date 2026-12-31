class_name PlayerFirearm
extends Node
## The player's guns: aims (lock-on, else a narrow soft aim, else
## straight ahead), fires a ray, applies a Firearm's damage at that range,
## and draws the shot, recoil and gun. On the map (`gun_first`) the rounds
## are Bullets, which fly and fall. A gunshot is loud: soldiers within
## GUNSHOT_HEARD metres learn where the shooter is.

signal fired(target: Node3D, damage: float)
signal dry_fired
signal swapped(id: String)
## The grenade key or button (Rojan; RojanGrenades throws).
signal throw_asked

const HOLSTER_AFTER := 3.0    # seconds the gun stays in hand after a shot
const GUNSHOT_HEARD := 30.0
const MUZZLE_HEIGHT := 1.35
const PRONE_MUZZLE := 0.42
const TRACER := Color(1.0, 0.92, 0.7)
const HEAD_RADIUS := 0.17     # a shot this close to a target's head_point is a head shot

var steady := 1.0             # shots stray this share as far (Rojan: a sling)
var player: Player
var gun := Firearm.new("sidearm")
## Set by the map that hands the player its guns.
var granted := false
## The guns there are to take out; empty for all of them (Rojan: Purse.guns).
var carried: Array[String] = []
## What every gun is loaded from (Rojan: the backpack); null for no end.
var pouch: RefCounted: set = load_from
var _sent_left := -2
## The last hit of a round that flew: {target, damage, distance}.
var landed := {}
var sight := GunSight.new(self)
var sway := ScopeSway.new()
var handling := PlayerHandling.new(self)     ## how it is held (Rojan)
var _dropped := false
## Looking through the gun's scope (a gun whose kind has "scope").
var scoped := false
var rng := RandomNumberGenerator.new()
var shots := 0
var _kept := {}               # guns put away: kind -> Firearm
var _shown := 0.0
var _was_reloading := false
var _loaded_to := 0.0          ## how far through the reload it has been heard
var _sent_ammo := -1
var _sent_frac := -1.0
var _model: BoneAttachment3D
## A mode where the gun is the player's main weapon (Rojan): shots go where
## the camera looks, the fire button may be held, the camera kicks.
var gun_first := false
## The fire button or mouse button is down (held: fires again when ready).
var trigger_held := false
## What friends' devices are told when a rifle fires, sent as an animation
## name through Net.send_action: a picture only, never damage.
const SHOT_WORD := &"Pistol_Shoot"
## Sent when a player takes out another gun, with its kind after it.
const SWAP_WORD := "Gun_"
const SWAP_TIME := 0.45       # seconds before a gun just taken out can fire
const VIEW_KICK := 1.5        # degrees the camera jumps, half that scoped


func setup(p: Player) -> void:
	player = p
	rng.seed = 0x5EED   # deterministic spread (the test runner seeds the rest)


func owned() -> bool:
	return granted


## Handed a gun for a while, with an end to its rounds or none (a chapter's fight).
func hand(id: String, rounds: RefCounted = null) -> void:
	carried = [id]
	granted = true
	gun_first = true
	load_from(rounds)
	equip(id)


## And given back: nothing is left in the hands.
func give_back() -> void:
	set_scoped(false)
	trigger_held = false
	granted = false
	gun_first = false
	_shown = 0.0
	load_from(null)
	var hold := RojanKit.hold_of(player.model)
	if hold:
		hold.name = "OldHold"
		hold.queue_free()
	if _model:
		_model.queue_free()
		_model = null


## Swaps the gun in hand for a fresh one of kind `id` (full magazine).
func equip(id: String) -> void:
	_kept.erase(id)
	swap_to(id)


## Puts the gun away and takes out `id`. Each gun keeps the rounds it had;
## a reload that was not finished starts again when it is next empty.
func swap_to(id: String) -> void:
	if not Firearm.KINDS.has(id):
		return
	set_scoped(false)
	gun.reloading = 0.0
	if id != gun.id:
		handling.last_gun = gun.id
	_kept[gun.id] = gun
	gun = _kept[id] if _kept.has(id) else Firearm.new(id)
	gun.pouch = pouch
	gun.cooldown = maxf(gun.cooldown, Handling.swap_time(gun.id) if gun_first else SWAP_TIME)
	_sent_ammo = -1
	_was_reloading = false
	var hold := RojanKit.hold_of(player.model) if player else null
	if hold and gun_first:
		hold.take(gun.id)
	elif _model:
		if hold:
			hold.queue_free()
			hold.name = "OldHold"
		_model.queue_free()
		_model = null
	swapped.emit(gun.id)


## The number keys take out a gun directly; the wheel goes through them.
func _unhandled_input(event: InputEvent) -> void:
	if not gun_first or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_WHEEL_UP:
		swap_next(-1)
	elif event is InputEventKey:
		var n := (event as InputEventKey).physical_keycode - KEY_1
		if n >= 0 and n < GunModels.ORDER.size() and GunModels.ORDER[n] != gun.id:
			swap_next(n - GunModels.ORDER.find(gun.id))


## The next gun the player carries.
func swap_next(step := 1) -> void:
	if not can_shoot():
		return
	if absi(step) > 1:       # a number key: that gun, if it is carried
		take_out(GunModels.next(gun.id, step))
		return
	var id := GunModels.next(gun.id, step)
	while not has(id) and id != gun.id:
		id = GunModels.next(id, step)
	take_out(id)


func has(id: String) -> bool:
	return carried.is_empty() or id in carried


## The gun before this one, or the next when there was none.
func swap_last() -> void:
	if handling.last_gun == "" or handling.last_gun == gun.id:
		swap_next()
	elif can_shoot():
		take_out(handling.last_gun)


## The other way to hold it (Handling).
func change_hold() -> void:
	if gun_first and hands_free():
		var word := handling.cycle()
		if player.saddle.on:
			return
		Events.toast_requested.emit(word)


## At the shoulder, at the hip or to the eye now.
func is_up() -> bool:
	return _shown > 0.0 or scoped or _first_person() or handling.keeps_up()


## Takes out one of the guns carried, with the move for it.
func take_out(id: String) -> void:
	if gun_first and id != gun.id and has(id) and hands_free():
		swap_to(id)
		if player.animator:
			player.animator.action_played.emit(StringName(SWAP_WORD + gun.id), 1.0)


## Rounds in every gun carried, for the save: {kind: rounds}.
func rounds() -> Dictionary:
	var out := {}
	for id: String in _kept:
		out[id] = (_kept[id] as Firearm).ammo
	out[gun.id] = gun.ammo
	return out


func set_rounds(d: Dictionary) -> void:
	for id: String in d:
		if Firearm.KINDS.has(id):
			var g: Firearm = gun if id == gun.id else _kept.get(id, Firearm.new(id))
			g.ammo = clampi(int(d[id]), 0, g.magazine())
			g.pouch = pouch
			_kept[id] = g


func load_from(from: RefCounted) -> void:
	pouch = from
	gun.pouch = from
	for g: Firearm in _kept.values():
		g.pouch = from


func has_scope() -> bool:
	return owned() and gun.scope_zoom() > 1.0


func toggle_scope() -> void:
	set_scoped(not scoped)


func set_scoped(on: bool) -> void:
	on = on and has_scope() and can_shoot() and not player.saddle.on
	if on == scoped:
		return
	scoped = on
	var rig := _rig()
	if rig:
		rig.scope = gun.scope_zoom() if on else 1.0
		rig.sway = Vector2.ZERO


func _rig() -> CameraRig:
	if player == null or not player.is_inside_tree():
		return null
	var n: Node = player.get_viewport().get_camera_3d()
	while n and not n is CameraRig:
		n = n.get_parent()
	return n as CameraRig


func can_shoot() -> bool:
	return player.input_enabled and hands_free()


## Nothing else in hand or under way: a gun could be taken out.
func hands_free() -> bool:
	return owned() and not player.stats.is_down() and player.vehicle == null \
		and not player.traversal.busy() \
		and (player.hold_mode == "" or player.saddle.armed()) \
		and not player.combat.is_attacking() and not player.is_dodging()


## The gun's keys while on a horse; the mount has the others.
func saddle_input(event: InputEvent) -> bool:
	if event.is_action_pressed(InputActions.RELOAD):
		reload()
	elif event.is_action_pressed(InputActions.SHOOT):
		shoot()
	elif event.is_action_pressed(InputActions.SWAP_GUN):
		swap_next()
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION \
			and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		trigger_held = event.is_pressed()
		if trigger_held:
			shoot()
	elif event is InputEventJoypadMotion and (event as InputEventJoypadMotion).axis == JOY_AXIS_TRIGGER_RIGHT:
		var pulled := (event as InputEventJoypadMotion).axis_value > 0.4
		if pulled and not trigger_held:
			shoot()
		trigger_held = pulled
	else:
		return false
	return true


## Fired in the last `within` seconds: still up behind the sights.
func just_fired(within: float) -> bool:
	return _shown > HOLSTER_AFTER - within


## Up, or being loaded.
func in_use() -> bool:
	return _shown > 0.0 or gun.reloading > 0.0


## The view points where a rider cannot turn the gun to.
func out_of_reach() -> bool:
	if not player.saddle.armed():
		return false
	var cam := player.get_viewport().get_camera_3d()
	return cam != null and not player.saddle.reaches(-cam.global_basis.z)


func reload() -> bool:
	if not can_shoot() or not gun.start_reload():
		return false
	set_scoped(false)
	return true


## How far (degrees) the next shot may stray now: steadier standing still
## and crouched, wilder on the run.
func current_spread() -> float:
	var base := float(gun.def().get("scoped_spread", gun.def().spread)) if scoped else float(gun.def().spread)
	return (base + (gun.kick * 0.25 if scoped else gun.kick)) * stance()


## Where the rifle points along the ground while it is up; ZERO when it is
## not. The player backs away from it rather than turning round (Footwork).
func aiming_along() -> Vector3:
	if not gun_first or not is_up():
		return Vector3.ZERO
	var cam := player.get_viewport().get_camera_3d()
	if cam == null:
		return Vector3.ZERO
	var d := -cam.global_basis.z
	return Vector3(d.x, 0.0, d.z).normalized()


## Through the player's own eyes the gun is up and the body faces the view.
func _first_person() -> bool:
	var rig := _rig()
	return rig != null and rig.first_person()


func stance() -> float:
	if not gun_first or scoped:
		return steady * handling.times("spread")
	var v := Vector2(player.velocity.x, player.velocity.z).length()
	var m := lerpf(0.3, 1.0, clampf(v / 4.0, 0.0, 1.0)) + maxf(0.0, v - 5.0) * 0.2
	return m * (0.4 if player.prone else (0.65 if player.crouching else 1.0)) * steady * handling.times("spread")


## Pulls the trigger. Returns {target, damage, distance} for a hit, {} for a
## miss, no shot (empty, reloading, not allowed) or a round still flying
## (Rojan: see `landed`).
func shoot() -> Dictionary:
	if not can_shoot() or out_of_reach():
		return {}
	var hold_still := stance()
	var spread := gun.trigger(scoped) * hold_still
	if spread < 0.0:
		if gun.reloading <= 0.0 or gun.ammo <= 0:
			Sfx.play_at(&"gun_dry", player.global_position + Vector3.UP, -6.0)
			dry_fired.emit()
		return {}
	shots += 1
	_shown = HOLSTER_AFTER
	_ensure_model()
	var muzzle := player.global_position + Vector3.UP * (PRONE_MUZZLE if player.prone else MUZZLE_HEIGHT)
	var dir := aim_direction(muzzle)
	var cam := player.get_viewport().get_camera_3d() if scoped else null
	if cam:
		# Through the scope the shot leaves along the line of sight.
		muzzle = cam.global_position
		dir = Bullets.lifted(-cam.global_basis.z, GunSight.ZERO, Bullets.speed_of(gun.id))
	dir = Firearm.spread_dir(dir, spread, rng)
	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.length() > 0.05:
		player.facing = flat.normalized()
	var fx_parent := _fx_parent()
	var hold := RojanKit.hold_of(player.model)
	var out := {}
	if gun_first:
		var tip := hold.muzzle() if hold and not scoped else muzzle + dir * 0.9 - Vector3.UP * 0.12
		out = _loose_rounds(muzzle, dir, tip)
		if GunFx._seen(fx_parent, tip):
			MuzzleFx.show(fx_parent, gun.id, tip, dir)
		var rig := _rig()
		if rig:
			rig.recoil(VIEW_KICK * handling.times("kick") * (0.5 if scoped else 1.0) * clampf(float(gun.def().kick) / 4.0, 0.3, 1.2))
	else:
		var ends: Array[Array] = []
		out = _strike_at_once(muzzle, dir, ends)
		VFX.streak(fx_parent, muzzle + dir * 0.5, ends[0][0], TRACER, 0.08)
	GunModels.report(gun.id, muzzle)
	Events.camera_shake_requested.emit(0.12)
	Events.haptic_requested.emit("light")
	if hold:
		hold.fire()
		player.animator.action_played.emit(SHOT_WORD, 1.0)
	else:
		player.animator.play_upper(&"Pistol_Shoot", 1.6)
	for s: Node in get_tree().get_nodes_in_group(&"rojan_ears"):
		s.call(&"heard_shot", player, muzzle, float(gun.def().get("heard", GUNSHOT_HEARD)))
	fired.emit(out.get("target"), float(out.get("damage", 0.0)))
	return out


## A gun that is not the main weapon: a ray that strikes at once. Fills `ends` with where
## the rounds went.
func _strike_at_once(muzzle: Vector3, dir: Vector3, ends: Array[Array]) -> Dictionary:
	var flat := Vector3(dir.x, 0.0, dir.z)
	var reach := float(gun.def().range)
	var wall := _wall_distance(muzzle, dir, reach)
	var cands := PlayerCombat.candidates_for(get_tree(), player.team if player else &"player").filter(
		func(c: Dictionary) -> bool: return not c.get("prop", false))
	var nodes: Array = cands.map(func(c: Dictionary) -> Node3D: return c.id as Node3D)
	var struck := {}   # target -> [damage, point, head]: one blow each, however many pellets
	var out := {}
	var n := gun.pellets()
	for i in n:
		var way := dir if n == 1 else Firearm.spread_dir(dir, float(gun.def().pattern), rng)
		var stop := wall
		if n > 1:
			stop = _wall_distance(muzzle, way, reach)
		var picked := Firearm.pick(muzzle, way, minf(reach, stop), nodes, 0.6 if n == 1 else 0.42, 1.1, BodyShape.wide())
		ends.append([muzzle + way * minf(reach, stop) if picked.is_empty() else picked.point, not picked.is_empty() or stop < reach])
		if picked.is_empty():
			continue
		var target := picked.node as Node3D
		var dmg := gun.damage_at(float(picked.distance)) / n
		var head := target.has_method(&"head_point") and gun.def().has("head") \
				and Firearm.ray_distance(muzzle, way, target.call(&"head_point")) <= HEAD_RADIUS
		if head:
			dmg *= float(gun.def().head)
		if struck.has(target):
			struck[target][0] += dmg
		else:
			struck[target] = [dmg, picked.point, head, picked.distance]
	for target: Node3D in struck:
		var b: Array = struck[target]
		_strike(target, b, flat.normalized())
		if out.is_empty() or float(b[0]) > float(out.damage):
			out = {"target": target, "damage": b[0], "distance": b[3]}
	return out


## Rojan's guns: rounds that fly there (Bullets). Returns what was hit
## already, at close quarters; the rest is told by `landed`.
func _loose_rounds(muzzle: Vector3, dir: Vector3, tip: Vector3) -> Dictionary:
	var n := gun.pellets()
	var with := gun
	var v := Bullets.Volley.new()
	v.shooter = player
	v.radius = 0.6 if n == 1 else 0.42
	v.body = BodyShape.wide()
	v.share = 1.0 / n
	v.targets = func() -> Array:
		return PlayerCombat.candidates_for(get_tree(), player.team).filter(
			func(c: Dictionary) -> bool: return not c.get("prop", false)).map(func(c: Dictionary) -> Node3D: return c.id as Node3D)
	var now := {}
	v.strike = func(blows: Dictionary, way: Vector3) -> void:
		var flat := Vector3(way.x, 0.0, way.z).normalized()
		for target: Node3D in blows:
			var b: Array = blows[target]
			b[0] = _damage(with, float(b[3]), bool(b[2])) * float(b[0]) * BodyShape.share(target, b[1])
			_strike(target, b, flat, with)
			landed = {"target": target, "damage": b[0], "distance": b[3]}
			now["hit"] = landed
	v.ended = _round_passed
	var fx := _fx_parent()
	var flying := Bullets.of(fx)
	for i in n:
		var way := dir if n == 1 else Firearm.spread_dir(dir, float(gun.def().pattern), rng)
		flying.fire(v, muzzle, way, Bullets.speed_of(gun.id), float(gun.def().range), tip)
	flying.loose(v)
	return now.get("hit", {})


func _fx_parent() -> Node:
	return get_tree().current_scene if get_tree().current_scene else player.get_parent()


func _damage(with: Firearm, distance: float, head: bool) -> float:
	return with.damage_at(distance) \
			* (float(with.def().get("head", 1.0)) if head else 1.0)


func _strike(target: Node3D, b: Array, way: Vector3, with := gun) -> void:
	var hit := Hit.make(b[0], Hit.Kind.LIGHT, player, way * float(with.def().knockback), float(with.def().stagger))
	hit.point = b[1]
	hit.crit = bool(b[2]) and with.def().has("head")
	hit.ranged = true
	hit.gun = with.id
	if target.call(&"take_hit", hit):
		player.combat.landed_hit.emit(target, hit)
		if not gun_first:   # there, the round's own impact shows it
			VFX.impact(_fx_parent(), hit.point, TRACER, false)


## A round's flight is over: those it went by keep their heads down.
func _round_passed(from: Vector3, to: Vector3) -> void:
	for s: Node in get_tree().get_nodes_in_group(&"rojan_ears"):
		if s.has_method(&"shot_passed"):
			s.call(&"shot_passed", player, from, to)


## Where a shot goes before spread (GunSight).
func aim_direction(muzzle: Vector3) -> Vector3:
	return sight.aim_direction(muzzle)


func _wall_distance(from: Vector3, dir: Vector3, reach: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * reach, 1)
	q.exclude = [player.get_rid()]
	var r := player.get_world_3d().direct_space_state.intersect_ray(q)
	return from.distance_to(r.position) if not r.is_empty() else reach


## The rifle at the shoulder for a while after a shot and through the scope,
## pointing where the camera looks; the arms are the clip's own while the
## body is busy with something else.
func _hold_rifle(delta: float) -> void:
	var hold := RojanKit.hold_of(player.model)
	if hold == null:
		return
	# in the saddle it comes off the back only to be used
	var riding := player.saddle.armed() and in_use()
	hold.turn = RifleHold.SADDLE_TURN if riding else RifleHold.TURN
	hold.held = not player.stats.is_down() and player.animator.hands_free() and (player.hold_mode == "" or riding) \
			and not player.traversal.busy() and player.vehicle == null
	hold.style = handling.style
	hold.raised = ((_shown > 0.0 or handling.keeps_up() or (_first_person() and not player.saddle.on)) and (riding or not (player.is_sprinting() and player.velocity.length() > 5.5))) or scoped or player.prone
	hold.reloading = gun.reload_share()
	var cam := player.get_viewport().get_camera_3d()
	hold.aim_dir = -cam.global_basis.z if cam and gun_first else player.facing
	if gun_first and hold.raised and cam and hold.held and not riding:
		var flat := Vector3(hold.aim_dir.x, 0.0, hold.aim_dir.z).normalized()
		if Vector2(player.velocity.x, player.velocity.z).length() < 0.6 and flat != Vector3.ZERO:
			player.facing = player.facing.slerp(flat, clampf(delta * 10.0, 0.0, 1.0)).normalized()


func _physics_process(delta: float) -> void:
	gun.step(delta)
	if gun_first:
		handling.step(delta)
		if trigger_held and not player.input_enabled:
			trigger_held = false
		if (trigger_held or Input.is_action_pressed(InputActions.SHOOT)) and gun.can_fire():
			shoot()
		_hold_rifle(delta)
	if scoped:
		_drift(delta)
	if gun_first:
		_let_go()
	if gun.reloading > 0.0 and not _was_reloading:
		if gun_first and gun.id in Casings.KEPT:
			var kept := RojanKit.hold_of(player.model)
			for i in gun.magazine() - gun.ammo:
				if kept:
					kept.eject()
		_loaded_to = 0.0
		if _shown > 0.0 and not gun_first:
			player.animator.play_upper(&"Pistol_Reload", 1.0)
	if gun.reloading > 0.0 or _was_reloading:   # each part as the hands do it
		var share := gun.reload_share() if gun.reloading > 0.0 else 1.0
		for id in GunVoice.loading(gun.id, _loaded_to, share):
			Sfx.play_at(id, player.global_position + Vector3.UP * 1.2, -7.0, randf_range(0.96, 1.04))
		_loaded_to = share
	_was_reloading = gun.reloading > 0.0
	var frac := gun.reloading / float(gun.def().reload) if gun.reloading > 0.0 else 0.0
	var left := gun.reserve()
	if gun.ammo != _sent_ammo or not is_equal_approx(frac, _sent_frac) or left != _sent_left:
		_sent_left = left
		_sent_ammo = gun.ammo
		_sent_frac = frac
		Events.firearm_changed.emit(gun.ammo, gun.magazine(), frac)
	if _shown > 0.0:
		_shown -= delta
		if _shown <= 0.0 and gun_first and gun.ammo < int(gun.def().magazine):
			gun.start_reload()   # a quiet moment: top up
	if scoped and not can_shoot():
		set_scoped(false)
	if gun_first and owned():
		_ensure_model()   # there the gun stays in hand
	if _model:
		_model.visible = _shown > 0.0 or gun.reloading > 0.0 or gun_first
		if player.vehicle:
			_model.visible = false   # laid down in the car, not across the wheel
		elif player.seat.on and player.seat.lying:
			_model.visible = false   # stood by the bed


## The scope's drift; Shift holds the breath. On a touch screen, with no
## key for it, the drift is simply small.
func _drift(delta: float) -> void:
	var rig := _rig()
	if rig == null:
		return
	var pace := Vector2(player.velocity.x, player.velocity.z).length()
	var by := sway.step(delta, player.crouching, pace, Input.is_action_pressed(InputActions.SPRINT))
	rig.sway = by * handling.times("sway") * (0.45 if player.prone else 1.0) * (0.35 if Settings.touch_controls_visible() else 1.0) * steady


## Knocked down, the gun falls from the hands; back up, it is there again.
func _let_go() -> void:
	var down := player.stats.is_down()
	if down == _dropped:
		return
	_dropped = down
	var hold := RojanKit.hold_of(player.model)
	if hold:
		hold.let_go(down, _fx_parent(), player.velocity)


## The gun itself: in both hands where it is the main weapon (Rojan), else
## in the left hand, shown while shooting or reloading.
func _ensure_model() -> void:
	if _model or player.model == null or player.model.skeleton == null:
		return
	if gun_first:
		_model = RojanKit.rifle_attachment(player.model, gun.id)
		return
	_model = BoneAttachment3D.new()
	_model.name = "GunModel"
	_model.bone_name = "hand_l"
	player.model.skeleton.add_child(_model)
	var m := MeshInstance3D.new()
	m.name = "Gun"
	m.mesh = GunModels.mesh(gun.id)
	# the hand's fingers run along +Y; the barrel lies along +Z there
	m.basis = Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT)
	m.position = Vector3(0.0, 0.09, 0.05)
	_model.add_child(m)
