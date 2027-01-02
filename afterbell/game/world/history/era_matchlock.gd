class_name EraMatchlock
extends RefCounted
## A gunner's part of EraFighter: keeps away, finds a clear line, aims long
## enough to be seen at it, and fires one ball. Loading takes most of a fight,
## so at arm's length he has only the butt.

var man: EraFighter
var left := 0.0                ## seconds of loading still to do
var _gun: Node3D
var _match: MeshInstance3D


func _init(p_man: EraFighter, gun: Node3D) -> void:
	man = p_man
	_gun = gun


## Where he walks while he is out of reach.
func stand_off(to: Vector3, far: float) -> Vector3:
	var n := man.n
	var clear := man.fight.clear_line(man, man.target)
	if left <= 0.0 and far < float(n.far) and clear and man._cool <= 0.0 and man.fight.may_strike(man):
		man._be(EraFighter.Is.AIM)
		man.animator.play_upper(&"Pistol_Aim_Neutral", 0.02)
		show_match(n.hand == "matchlock")
		Sfx.play_at(&"bolt_back", man.global_position + Vector3.UP, 0.0, 0.7)
		man.fight.struck_at(man.target)
		return Vector3.ZERO
	if far > float(n.far) * 0.8 or not clear:
		return to.normalized() * float(n.speed)
	if far < float(n.near) + 4.0 and man.fight.within(man.global_position - to.normalized() * 3.0):
		return -to.normalized() * float(n.speed) * 0.5
	return Vector3.ZERO


## `t` seconds into taking aim.
func aim(t: float) -> void:
	var n := man.n
	if man.target == null:
		show_match(false)
		man._be(EraFighter.Is.WAIT)
		return
	if t < float(n.aim) - 0.35:          # the last moment is for whoever saw it
		man._turn(man._to(), 8.0)
	if t < float(n.aim):
		return
	show_match(false)
	left = float(n.load)
	man._cool = 1.0
	var muzzle := man.global_position + Vector3.UP * 1.45 + man.facing * 0.9
	if n.has("quiet"):                   # a crossbow: a knock of wood, and nothing to see
		Sfx.play_at(&"impact_wood", muzzle, 2.0, 1.3)
		Sfx.play_at(&"whoosh_1", muzzle, -2.0, 1.5)
	else:
		VFX.dust(man.get_parent(), muzzle, 0.9, Color(0.78, 0.77, 0.75))
		Sfx.play_at(&"shot_shotgun_0", muzzle, 2.0, 0.8)
	man.animator.stop_upper()
	var struck := man.fight.ball(man, muzzle, man.facing)
	if struck:
		var hit := Hit.make(float(n.damage), Hit.Kind.HEAVY, man, man.facing * 3.5, 0.5)
		hit.ranged = true
		hit.gun = "ball"
		hit.point = struck.global_position + Vector3.UP * 1.1
		if struck.call(&"take_hit", hit):
			man.landed += 1
	man._be(EraFighter.Is.REST)


## The burning match by the lock: a point of light while they take aim.
func show_match(on: bool) -> void:
	if _match == null and not on:
		return
	if _match == null:
		_match = MeshInstance3D.new()
		var q := SphereMesh.new()
		q.radius = 0.022
		q.height = 0.044
		q.radial_segments = 8
		q.rings = 4
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(1.0, 0.42, 0.12)
		q.material = m
		_match.mesh = q
		_match.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_match.position = Vector3(0.03, 0.06, -0.34)
		_gun.get_child(0).add_child(_match)
	_match.visible = on
