class_name GunSight
extends RefCounted
## Where the player's gun is pointed: what the camera looks at on the map
## (`gun_first`), else the lock-on or a narrow soft aim, with the hold for a round's fall
## and a running target's lead made over the sights. Kept by PlayerFirearm.

const AIM_RANGE := 30.0       # soft aim reaches this far
const AIM_ARC := 40.0         # degrees either side of facing, scaled by aim assist
const ASSIST_CONE := 3.5      # degrees round the centre at full aim assist
const ZERO := 100.0            # metres at which the scope's centre is true

var fw: PlayerFirearm


func _init(owner: PlayerFirearm) -> void:
	fw = owner


## Where a shot goes before spread: at the locked target, else at the
## nearest enemy in a narrow cone (scaled by aim assist), else straight
## along the player's facing.
func aim_direction(muzzle: Vector3) -> Vector3:
	if fw.gun_first:
		var cam := fw.player.get_viewport().get_camera_3d()
		if cam:
			# over the sights the hold for the distance is made for the player;
			# through the scope it is theirs to make
			var to_view := view_target(cam, muzzle) - muzzle
			return Bullets.lifted(to_view, to_view.length(), Bullets.speed_of(fw.gun.id)) if to_view.length() > 0.5 else -cam.global_basis.z
	var tgt: Node3D = null
	var lock: Node3D = fw.player.combat.lock_target
	if lock and is_instance_valid(lock):
		tgt = lock
	else:
		var assist: float = Settings.get_value("gameplay/aim_assist")
		if assist > 0.01:
			var cands := PlayerCombat.candidates_for(fw.get_tree(), fw.player.team if fw.player else &"player").filter(
				func(c: Dictionary) -> bool: return not c.get("prop", false))
			var hits := CombatResolver.cone_targets(fw.player.global_position, fw.player.facing, AIM_RANGE, AIM_ARC * assist, cands)
			if not hits.is_empty():
				tgt = hits[0].id as Node3D
	if tgt:
		var to := tgt.global_position + Vector3.UP * 1.1 - muzzle
		if to.length() > 0.1:
			return to.normalized()
	return fw.player.facing.normalized()


## What the centre of the screen looks at: an enemy near it (as far as aim
## assist allows), a wall, the ground, or the end of the gun's reach.
func view_target(cam: Camera3D, muzzle: Vector3) -> Vector3:
	var reach := float(fw.gun.def().range)
	var dir := -cam.global_basis.z
	# start level with the player, so nothing behind them is aimed at
	var from := cam.global_position + dir * maxf(0.0, (muzzle - cam.global_position).dot(dir))
	var far := minf(reach, fw._wall_distance(from, dir, reach))
	far = minf(far, ground_distance(from, dir, far))
	var foes := PlayerCombat.candidates_for(fw.get_tree(), fw.player.team).filter(
		func(c: Dictionary) -> bool: return not c.get("prop", false)).map(func(c: Dictionary) -> Node3D: return c.id as Node3D)
	var straight := Firearm.pick(from, dir, far, foes, 0.45)
	if not straight.is_empty():
		return straight.point + _lead(straight.node, float(straight.distance))
	var cone := ASSIST_CONE * clampf(float(Settings.get_value("gameplay/aim_assist")), 0.0, 1.0)
	var best := from + dir * far
	for f: Node3D in foes:
		var at: Vector3 = f.call(&"aim_point") if f.has_method(&"aim_point") else f.global_position + Vector3.UP * 1.1
		var to := at - from
		var off := rad_to_deg(dir.angle_to(to))
		if off < cone and to.length() < reach and fw._wall_distance(from, to.normalized(), to.length()) >= to.length() - 0.6 \
				and ground_distance(from, to.normalized(), to.length()) >= to.length() - 0.6:
			cone = off
			best = at + _lead(f, to.length())
	return best


## How far ahead of a running target to aim, as far as aim assist helps.
func _lead(target: Node3D, distance: float) -> Vector3:
	var v: Variant = target.get(&"velocity")
	if not v is Vector3:
		return Vector3.ZERO
	var help := clampf(float(Settings.get_value("gameplay/aim_assist")), 0.0, 1.0)
	return Vector3((v as Vector3).x, 0.0, (v as Vector3).z).limit_length(12.0) * distance / Bullets.speed_of(fw.gun.id) * help


## Metres to what the scope's centre is on (the scope's range finder).
func looking_at_distance() -> float:
	var cam := fw.player.get_viewport().get_camera_3d()
	var reach := float(fw.gun.def().range)
	if cam == null:
		return reach
	var from := cam.global_position
	var dir := -cam.global_basis.z
	var far := minf(reach, fw._wall_distance(from, dir, reach))
	far = minf(far, ground_distance(from, dir, far))
	var on := Firearm.pick(from, dir, far, PlayerCombat.candidates_for(fw.get_tree(), fw.player.team).map(
		func(c: Dictionary) -> Node3D: return c.id as Node3D), 0.6)
	return far if on.is_empty() else float(on.distance)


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
