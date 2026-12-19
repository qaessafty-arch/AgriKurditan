class_name PlayerFirearm
extends Node
## The player's sidearm: aims (lock-on, else a narrow soft aim, else
## straight ahead), fires a ray, applies a Firearm's damage at that range,
## and draws the shot, recoil and gun. Phase 4.
##
## Owned through Equipment ("gear_sidearm" world flag). A gunshot is loud:
## enemies within GUNSHOT_HEARD metres learn where the shooter is.

signal fired(target: Node3D, damage: float)
signal dry_fired

const AIM_RANGE := 30.0       # soft aim reaches this far
const AIM_ARC := 40.0         # degrees either side of facing, scaled by aim assist
const HOLSTER_AFTER := 3.0    # seconds the gun stays in hand after a shot
const GUNSHOT_HEARD := 30.0
const MUZZLE_HEIGHT := 1.35
const TRACER := Color(1.0, 0.92, 0.7)

var player: Player
var gun := Firearm.new("sidearm")
var rng := RandomNumberGenerator.new()
var shots := 0
var _shown := 0.0
var _was_reloading := false
var _sent_ammo := -1
var _sent_frac := -1.0
var _model: BoneAttachment3D


func setup(p: Player) -> void:
	player = p
	rng.seed = 0x5EED   # deterministic spread (the test runner seeds the rest)


func owned() -> bool:
	return Equipment.owns(Campaign.world.flags, gun.id)


func can_shoot() -> bool:
	return owned() and player.input_enabled and not player.stats.is_down() \
		and not player.mount_rider.riding() and not player.traversal.busy() \
		and not player.titan.is_giant() and player.hold_mode == "" \
		and not player.combat.is_attacking() and not player.is_dodging()


## Pulls the trigger. Returns {target, damage, distance} for a hit, {} for a
## miss or no shot (empty, reloading, not allowed).
func shoot() -> Dictionary:
	if not can_shoot():
		return {}
	var spread := gun.trigger()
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
	dir = Firearm.spread_dir(dir, spread, rng)
	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.length() > 0.05:
		player.facing = flat.normalized()
	var reach := float(gun.def().range)
	var wall := _wall_distance(muzzle, dir, reach)
	var cands := PlayerCombat.candidates_for(get_tree(), &"player").filter(
		func(c: Dictionary) -> bool: return not c.get("prop", false))
	var nodes: Array = cands.map(func(c: Dictionary) -> Node3D: return c.id as Node3D)
	var picked := Firearm.pick(muzzle, dir, minf(reach, wall), nodes)
	var end := muzzle + dir * minf(reach, wall)
	var out := {}
	var fx_parent: Node = get_tree().current_scene if get_tree().current_scene else player.get_parent()
	if not picked.is_empty():
		var target := picked.node as Node3D
		end = picked.point
		var dmg := gun.damage_at(float(picked.distance)) * float(ArtStyle.rule("damage_out")) * player.stats.buff_value("damage")
		var hit := Hit.make(dmg, Hit.Kind.LIGHT, player, flat.normalized() * float(gun.def().knockback), float(gun.def().stagger))
		hit.point = picked.point
		hit.ranged = true
		if target.call(&"take_hit", hit):
			player.combat.landed_hit.emit(target, hit)
			VFX.impact(fx_parent, hit.point, TRACER, false)
		out = {"target": target, "damage": dmg, "distance": picked.distance}
	VFX.streak(fx_parent, muzzle + dir * 0.5, end, TRACER, 0.08)
	Sfx.play_at(&"gun_shot", muzzle, -1.0, rng.randf_range(0.96, 1.04))
	Events.camera_shake_requested.emit(0.12)
	Events.haptic_requested.emit("light")
	player.animator.play_upper(&"Pistol_Shoot", 1.6)
	_alert_enemies(player.global_position)
	fired.emit(out.get("target"), float(out.get("damage", 0.0)))
	return out


## Where a shot goes before spread: at the locked target, else at the
## nearest enemy in a narrow cone (scaled by aim assist), else straight
## along the player's facing.
func aim_direction(muzzle: Vector3) -> Vector3:
	var tgt: Node3D = null
	var lock: Node3D = player.combat.lock_target
	if lock and is_instance_valid(lock):
		tgt = lock
	else:
		var assist: float = Settings.get_value("gameplay/aim_assist")
		if assist > 0.01:
			var cands := PlayerCombat.candidates_for(get_tree(), &"player").filter(
				func(c: Dictionary) -> bool: return not c.get("prop", false))
			var hits := CombatResolver.cone_targets(player.global_position, player.facing, AIM_RANGE, AIM_ARC * assist, cands)
			if not hits.is_empty():
				tgt = hits[0].id as Node3D
	if tgt:
		var to := tgt.global_position + Vector3.UP * 1.1 - muzzle
		if to.length() > 0.1:
			return to.normalized()
	return player.facing.normalized()


func _wall_distance(from: Vector3, dir: Vector3, reach: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * reach, 1)
	q.exclude = [player.get_rid()]
	var r := player.get_world_3d().direct_space_state.intersect_ray(q)
	return from.distance_to(r.position) if not r.is_empty() else reach


func _alert_enemies(at: Vector3) -> void:
	for e: Node in get_tree().get_nodes_in_group(&"enemy"):
		if e is Enemy and (e as Enemy).is_alive() and (e as Enemy).global_position.distance_to(at) <= GUNSHOT_HEARD:
			(e as Enemy).senses.alert(at)


func _physics_process(delta: float) -> void:
	gun.step(delta)
	if gun.reloading > 0.0 and not _was_reloading:
		Sfx.play_at(&"gun_reload", player.global_position + Vector3.UP, -6.0)
		if _shown > 0.0:
			player.animator.play_upper(&"Pistol_Reload", 1.0)
	_was_reloading = gun.reloading > 0.0
	var frac := gun.reloading / float(gun.def().reload) if gun.reloading > 0.0 else 0.0
	if gun.ammo != _sent_ammo or not is_equal_approx(frac, _sent_frac):
		_sent_ammo = gun.ammo
		_sent_frac = frac
		Events.firearm_changed.emit(gun.ammo, gun.magazine(), frac)
	if _shown > 0.0:
		_shown -= delta
	if _model:
		_model.visible = _shown > 0.0 or gun.reloading > 0.0


## A plain dark sidearm in the left hand, built from boxes (no imported
## model); shown while shooting or reloading.
func _ensure_model() -> void:
	if _model or player.model == null or player.model.skeleton == null:
		return
	_model = BoneAttachment3D.new()
	_model.name = "GunModel"
	_model.bone_name = player.model.bone("hand_l")
	player.model.skeleton.add_child(_model)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.16, 0.16, 0.17)
	mat.roughness = 0.6
	var pivot := Node3D.new()
	pivot.position = Vector3(0.0, 0.08, 0.03)
	_model.add_child(pivot)
	for part: Array in [[Vector3(0.035, 0.05, 0.2), Vector3(0, 0, 0.06)], [Vector3(0.03, 0.11, 0.045), Vector3(0, -0.06, -0.02)]]:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = part[0]
		m.mesh = b
		m.position = part[1]
		m.material_override = mat
		pivot.add_child(m)
