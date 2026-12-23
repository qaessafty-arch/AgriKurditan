class_name PlayerFirearm
extends Node
## The player's guns: aims (lock-on, else a narrow soft aim, else
## straight ahead), fires a ray, applies a Firearm's damage at that range,
## and draws the shot, recoil and gun. Phase 4.
##
## Owned through Equipment ("gear_sidearm" world flag). A gunshot is loud:
## enemies within GUNSHOT_HEARD metres learn where the shooter is.

signal fired(target: Node3D, damage: float)
signal dry_fired
signal swapped(id: String)

const AIM_RANGE := 30.0       # soft aim reaches this far
const AIM_ARC := 40.0         # degrees either side of facing, scaled by aim assist
const HOLSTER_AFTER := 3.0    # seconds the gun stays in hand after a shot
const GUNSHOT_HEARD := 30.0
const MUZZLE_HEIGHT := 1.35
const TRACER := Color(1.0, 0.92, 0.7)
const HEAD_RADIUS := 0.17     # a shot this close to a target's head_point is a head shot

var steady := 1.0             # shots stray this share as far (Rojan: a sling)
var player: Player
var gun := Firearm.new("sidearm")
## Set by a mode that hands the player its own gun (Rojan) without touching
## the campaign's gear flags or the save.
var granted := false
## Looking through the gun's scope (a gun whose kind has "scope").
var scoped := false
var rng := RandomNumberGenerator.new()
var shots := 0
var _kept := {}               # guns put away: kind -> Firearm
var _shown := 0.0
var _was_reloading := false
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
const ASSIST_CONE := 3.5      # degrees round the centre at full aim assist
const VIEW_KICK := 1.5        # degrees the camera jumps, half that scoped


func setup(p: Player) -> void:
	player = p
	rng.seed = 0x5EED   # deterministic spread (the test runner seeds the rest)


func owned() -> bool:
	return granted or Equipment.owns(Campaign.world.flags, gun.id)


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
	_kept[gun.id] = gun
	gun = _kept[id] if _kept.has(id) else Firearm.new(id)
	gun.cooldown = maxf(gun.cooldown, SWAP_TIME)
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


## The next gun the player carries (Rojan: all of them).
func swap_next(step := 1) -> void:
	if gun_first and can_shoot():
		swap_to(GunModels.next(gun.id, step))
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
			_kept[id] = g


func has_scope() -> bool:
	return owned() and gun.scope_zoom() > 1.0


func toggle_scope() -> void:
	set_scoped(not scoped)


func set_scoped(on: bool) -> void:
	on = on and has_scope() and can_shoot()
	if on == scoped:
		return
	scoped = on
	var rig := _rig()
	if rig:
		rig.scope = gun.scope_zoom() if on else 1.0


func _rig() -> CameraRig:
	if player == null or not player.is_inside_tree():
		return null
	var n: Node = player.get_viewport().get_camera_3d()
	while n and not n is CameraRig:
		n = n.get_parent()
	return n as CameraRig


func can_shoot() -> bool:
	return owned() and player.input_enabled and not player.stats.is_down() \
		and not player.mount_rider.riding() and not player.traversal.busy() \
		and not player.titan.is_giant() and player.hold_mode == "" \
		and not player.combat.is_attacking() and not player.is_dodging()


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
	if not gun_first or not (_shown > 0.0 or scoped):
		return Vector3.ZERO
	var cam := player.get_viewport().get_camera_3d()
	if cam == null:
		return Vector3.ZERO
	var d := -cam.global_basis.z
	return Vector3(d.x, 0.0, d.z).normalized()


func stance() -> float:
	if not gun_first or scoped:
		return steady
	var v := Vector2(player.velocity.x, player.velocity.z).length()
	var m := lerpf(0.3, 1.0, clampf(v / 4.0, 0.0, 1.0)) + maxf(0.0, v - 5.0) * 0.2
	return m * (0.65 if player.crouching else 1.0) * steady


## Pulls the trigger. Returns {target, damage, distance} for a hit, {} for a
## miss or no shot (empty, reloading, not allowed).
func shoot() -> Dictionary:
	if not can_shoot():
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
	var muzzle := player.global_position + Vector3.UP * MUZZLE_HEIGHT
	var dir := aim_direction(muzzle)
	var cam := player.get_viewport().get_camera_3d() if scoped else null
	if cam:
		# Through the scope the shot leaves along the line of sight.
		muzzle = cam.global_position
		dir = -cam.global_basis.z
	dir = Firearm.spread_dir(dir, spread, rng)
	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.length() > 0.05:
		player.facing = flat.normalized()
	var reach := float(gun.def().range)
	var wall := _wall_distance(muzzle, dir, reach)
	if gun_first:
		wall = minf(wall, ground_distance(muzzle, dir, minf(reach, wall)))
	var cands := PlayerCombat.candidates_for(get_tree(), player.team if player else &"player").filter(
		func(c: Dictionary) -> bool: return not c.get("prop", false))
	var nodes: Array = cands.map(func(c: Dictionary) -> Node3D: return c.id as Node3D)
	var fx_parent: Node = get_tree().current_scene if get_tree().current_scene else player.get_parent()
	var struck := {}   # target -> [damage, point, head]: one blow each, however many pellets
	var ends: Array[Array] = []
	var out := {}
	var n := gun.pellets()
	for i in n:
		var way := dir if n == 1 else Firearm.spread_dir(dir, float(gun.def().pattern), rng)
		var stop := wall
		if n > 1:
			stop = _wall_distance(muzzle, way, reach)
			if gun_first:
				stop = minf(stop, ground_distance(muzzle, way, minf(reach, stop)))
		var picked := Firearm.pick(muzzle, way, minf(reach, stop), nodes, 0.6 if n == 1 else 0.42)
		ends.append([muzzle + way * minf(reach, stop) if picked.is_empty() else picked.point, not picked.is_empty() or stop < reach])
		if picked.is_empty():
			continue
		var target := picked.node as Node3D
		var dmg := gun.damage_at(float(picked.distance)) / n * float(ArtStyle.rule("damage_out")) * player.stats.buff_value("damage")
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
		var hit := Hit.make(b[0], Hit.Kind.LIGHT, player, flat.normalized() * float(gun.def().knockback), float(gun.def().stagger))
		hit.point = b[1]
		hit.crit = b[2]
		hit.ranged = true
		if target.call(&"take_hit", hit):
			player.combat.landed_hit.emit(target, hit)
			if not gun_first:   # there, GunFx shows it
				VFX.impact(fx_parent, hit.point, TRACER, false)
		if out.is_empty() or float(b[0]) > float(out.damage):
			out = {"target": target, "damage": b[0], "distance": b[3]}
	var hold := RojanKit.hold_of(player.model)
	if gun_first:
		var tip := hold.muzzle() if hold and not scoped else muzzle + dir * 0.9 - Vector3.UP * 0.12
		for e: Array in ends:
			GunFx.shot(fx_parent, tip, e[0], e[1])
		var rig := _rig()
		if rig:
			rig.recoil(VIEW_KICK * (0.5 if scoped else 1.0) * clampf(float(gun.def().kick) / 4.0, 0.3, 1.2))
	else:
		VFX.streak(fx_parent, muzzle + dir * 0.5, ends[0][0], TRACER, 0.08)
	GunModels.report(gun.id, muzzle)
	Events.camera_shake_requested.emit(0.12)
	Events.haptic_requested.emit("light")
	if hold:
		hold.fire()
		player.animator.action_played.emit(SHOT_WORD, 1.0)
	else:
		player.animator.play_upper(&"Pistol_Shoot", 1.6)
	_alert_enemies(player.global_position)
	for s: Node in get_tree().get_nodes_in_group(&"rojan_ears"):
		s.call(&"heard_shot", player, muzzle, float(gun.def().get("heard", GUNSHOT_HEARD)))
		if s is RojanSoldier:
			(s as RojanSoldier).shot_passed(player, muzzle, ends[0][0])
	fired.emit(out.get("target"), float(out.get("damage", 0.0)))
	return out


## Where a shot goes before spread: at the locked target, else at the
## nearest enemy in a narrow cone (scaled by aim assist), else straight
## along the player's facing.
func aim_direction(muzzle: Vector3) -> Vector3:
	if gun_first:
		var cam := player.get_viewport().get_camera_3d()
		if cam:
			var to_view := view_target(cam, muzzle) - muzzle
			return to_view.normalized() if to_view.length() > 0.5 else -cam.global_basis.z
	var tgt: Node3D = null
	var lock: Node3D = player.combat.lock_target
	if lock and is_instance_valid(lock):
		tgt = lock
	else:
		var assist: float = Settings.get_value("gameplay/aim_assist")
		if assist > 0.01:
			var cands := PlayerCombat.candidates_for(get_tree(), player.team if player else &"player").filter(
				func(c: Dictionary) -> bool: return not c.get("prop", false))
			var hits := CombatResolver.cone_targets(player.global_position, player.facing, AIM_RANGE, AIM_ARC * assist, cands)
			if not hits.is_empty():
				tgt = hits[0].id as Node3D
	if tgt:
		var to := tgt.global_position + Vector3.UP * 1.1 - muzzle
		if to.length() > 0.1:
			return to.normalized()
	return player.facing.normalized()


## What the centre of the screen looks at: an enemy near it (as far as aim
## assist allows), a wall, the ground, or the end of the gun's reach.
func view_target(cam: Camera3D, muzzle: Vector3) -> Vector3:
	var reach := float(gun.def().range)
	var dir := -cam.global_basis.z
	# start level with the player, so nothing behind them is aimed at
	var from := cam.global_position + dir * maxf(0.0, (muzzle - cam.global_position).dot(dir))
	var far := minf(reach, _wall_distance(from, dir, reach))
	far = minf(far, ground_distance(from, dir, far))
	var foes := PlayerCombat.candidates_for(get_tree(), player.team).filter(
		func(c: Dictionary) -> bool: return not c.get("prop", false)).map(func(c: Dictionary) -> Node3D: return c.id as Node3D)
	var straight := Firearm.pick(from, dir, far, foes, 0.45)
	if not straight.is_empty():
		return straight.point
	var cone := ASSIST_CONE * clampf(float(Settings.get_value("gameplay/aim_assist")), 0.0, 1.0)
	var best := from + dir * far
	for f: Node3D in foes:
		var at: Vector3 = f.call(&"aim_point") if f.has_method(&"aim_point") else f.global_position + Vector3.UP * 1.1
		var to := at - from
		var off := rad_to_deg(dir.angle_to(to))
		if off < cone and to.length() < reach and _wall_distance(from, to.normalized(), to.length()) >= to.length() - 0.6 \
				and ground_distance(from, to.normalized(), to.length()) >= to.length() - 0.6:
			cone = off
			best = at
	return best


## Metres to the ground along a shot. Rojan's ground is only solid near the
## player, so its height is read from the terrain itself.
static func ground_distance(from: Vector3, dir: Vector3, reach: float) -> float:
	var t := RojanSoldier.terrain
	if t == null:
		return reach
	var d := 2.0
	while d < reach:
		var p := from + dir * d
		var over := p.y - t.height(p.x, p.z)
		if over < 0.0:
			var lo := maxf(0.0, d - maxf(3.0, d * 0.05))
			for i in 6:
				var m := (lo + d) * 0.5
				var q := from + dir * m
				if q.y < t.height(q.x, q.z):
					d = m
				else:
					lo = m
			return d
		d += clampf(over * 0.8, 3.0, 40.0)
	return reach


func _wall_distance(from: Vector3, dir: Vector3, reach: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * reach, 1)
	q.exclude = [player.get_rid()]
	var r := player.get_world_3d().direct_space_state.intersect_ray(q)
	return from.distance_to(r.position) if not r.is_empty() else reach


func _alert_enemies(at: Vector3) -> void:
	for e: Node in get_tree().get_nodes_in_group(&"enemy"):
		if e is Enemy and (e as Enemy).is_alive() and (e as Enemy).global_position.distance_to(at) <= GUNSHOT_HEARD:
			(e as Enemy).senses.alert(at)


## The rifle at the shoulder for a while after a shot and through the scope,
## pointing where the camera looks; the arms are the clip's own while the
## body is busy with something else.
func _hold_rifle(delta: float) -> void:
	var hold := RojanKit.hold_of(player.model)
	if hold == null:
		return
	hold.held = not player.stats.is_down() and player.animator.hands_free() and player.hold_mode == "" \
			and not player.mount_rider.riding() and not player.traversal.busy() and player.vehicle == null
	hold.raised = _shown > 0.0 or scoped
	hold.reloading = clampf(1.0 - gun.reloading / float(gun.def().reload), 0.01, 1.0) if gun.reloading > 0.0 else 0.0
	var cam := player.get_viewport().get_camera_3d()
	hold.aim_dir = -cam.global_basis.z if cam and gun_first else player.facing
	if gun_first and hold.raised and cam and hold.held:
		var flat := Vector3(hold.aim_dir.x, 0.0, hold.aim_dir.z).normalized()
		if Vector2(player.velocity.x, player.velocity.z).length() < 0.6 and flat != Vector3.ZERO:
			player.facing = player.facing.slerp(flat, clampf(delta * 10.0, 0.0, 1.0)).normalized()


func _physics_process(delta: float) -> void:
	gun.step(delta)
	if gun_first:
		if trigger_held and not player.input_enabled:
			trigger_held = false
		if (trigger_held or Input.is_action_pressed(InputActions.SHOOT)) and gun.can_fire():
			shoot()
		_hold_rifle(delta)
	if gun.reloading > 0.0 and not _was_reloading:
		Sfx.play_at(&"gun_reload", player.global_position + Vector3.UP, -6.0)
		if _shown > 0.0 and not gun_first:
			player.animator.play_upper(&"Pistol_Reload", 1.0)
	_was_reloading = gun.reloading > 0.0
	var frac := gun.reloading / float(gun.def().reload) if gun.reloading > 0.0 else 0.0
	if gun.ammo != _sent_ammo or not is_equal_approx(frac, _sent_frac):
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
	_model.bone_name = player.model.bone("hand_l")
	player.model.skeleton.add_child(_model)
	var m := MeshInstance3D.new()
	m.name = "Gun"
	m.mesh = GunModels.mesh(gun.id)
	# the hand's fingers run along +Y; the barrel lies along +Z there
	m.basis = Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT)
	m.position = Vector3(0.0, 0.09, 0.05)
	_model.add_child(m)
