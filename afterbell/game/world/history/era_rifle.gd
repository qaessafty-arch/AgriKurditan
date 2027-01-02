class_name EraRifle
extends EraFighter
## Somebody of a history chapter who fights with a rifle: goes from stone to
## stone, comes up, takes aim, fires and goes down again (RifleRules has the
## numbers). EraFight keeps the turns as it does for blades.

const EYE := 1.42
const LOW := 0.62              ## what is hidden behind a low wall, kneeling
const LOOKS := 9               ## places looked at before a rush

var hold: RifleHold
var goal := Vector3.INF        ## where this rush ends
var low := false
var rounds := 0
var fired := 0                 ## rounds, ever
var _to_fire := 0
var _next := 0.0
var _turn_is_mine := false
var _cowed := 0.0
var _here := 0.0               ## how long at this stone
var _fired_here := 0
var _sees := false
var _glint: MeshInstance3D
var _at_them := Vector3.INF    ## where they were when he found the range
var _times := 0                ## how often he has fired at them there
var _used := 0.0
var _dice := RandomNumberGenerator.new()


func setup(p_kind: String, looks: Array, at: Vector3, to: Vector3, p_team: StringName) -> EraFighter:
	kind = p_kind
	n = RifleRules.numbers(kind)
	team = p_team
	health = n.health
	rounds = int(n.magazine)
	position = at
	var d := to - at
	facing = Vector3(d.x, 0, d.z).normalized() if Vector2(d.x, d.z).length() > 0.05 else Vector3.BACK
	model = CharacterModel.new()
	model.outfit = looks[0]
	model.outfit_variant = str(looks[1])
	model.head = looks[2] if looks.size() > 2 and looks[2] != "" else FieldClothes.others_head(looks[0], int(looks[1]))
	_side = 1.0 if int(at.x * 7.0 + at.z * 3.0) % 2 == 0 else -1.0
	_next = randf_range(0.0, 0.8)
	name = kind.capitalize()
	return self


func _ready() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	collision_layer = 4
	collision_mask = 1
	add_to_group(PlayerCombat.COMBATANT_GROUP)
	add_to_group(&"rojan_ears")
	var cs := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.3
	shape.height = 1.2
	cs.shape = shape
	cs.position.y = 1.15
	add_child(cs)
	add_child(model)
	model.rotation.y = atan2(facing.x, facing.z)
	animator = PlayerAnimator.new()
	add_child(animator)
	animator.setup(model)
	RojanHouse.light_people(model)
	RojanKit.rifle_attachment(model, n.gun)
	hold = RojanKit.hold_of(model)


func head_point() -> Vector3:
	if model and model.skeleton:
		return model.bone_global_position("Head") + Vector3.UP * 0.06
	return global_position + Vector3.UP * (1.05 if low else 1.62)


func aim_point() -> Vector3:
	return global_position + Vector3.UP * (0.72 if low else 1.15)


## Up, and about to fire at somebody.
func threatens() -> bool:
	return state in [Is.AIM, Is.STRIKE]


func rise() -> void:
	super()
	if state == Is.WAIT:
		animator.stand_as(&"")
		_bend(false)


func leave(to: Vector3) -> void:
	super(to)
	_bend(false)


# --- being fired at ----------------------------------------------------------------

func take_hit(hit: Hit) -> bool:
	if not is_alive():
		return false
	health -= hit.amount
	Sfx.play_at(&"impact_body", global_position + Vector3.UP, -3.0, randf_range(0.9, 1.1))
	_flinch.kick(HitFlinch.push_of(hit, self), atan2(facing.x, facing.z), HitFlinch.HEAVY if hit.crit or hit.amount > 40.0 else HitFlinch.LIGHT)
	if hold:
		hold.struck(HitFlinch.push_of(hit, self), hit.point, hit.crit or hit.amount > 40.0)
	if health <= 0.0:
		_bend(false)
		if hold and not (spare or team == &"player"):
			hold.let_go(true, get_parent(), velocity + hit.knockback * 0.5)
			hold.queue_free()
			hold = null
		_fall(hit)
		return true
	_cower(0.7)
	return true


func heard_shot(_who: Node3D, _at: Vector3, _reach: float) -> void:
	pass


## A round went by (PlayerFirearm): whoever is not in the middle of his own fire goes down.
func shot_passed(who: Node3D, from: Vector3, to: Vector3) -> void:
	if not is_alive() or (who is Player) == (team == &"player"):
		return
	if _used <= 0.0 and GunFx.passes(from, to, aim_point()) < RifleRules.NEAR_MISS:
		_used = RifleRules.USED_TO
		_cower(RifleRules.COWED)


func _cower(time: float) -> void:
	_cowed = maxf(_cowed, time)
	if state in [Is.AIM, Is.WAIT] or (state == Is.STRIKE and _to_fire <= 0):
		_down_again()


func _down_again() -> void:
	_be(Is.WAIT)
	_bend(true)
	_next = randf_range(0.25, 0.7)
	_glow(false)


# --- fighting ----------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_t += delta
	_here += delta
	_next -= delta
	_cowed = maxf(0.0, _cowed - delta)
	_used = maxf(0.0, _used - delta)
	_look_t -= delta
	if _look_t <= 0.0 and is_alive():
		_look_t = 0.3
		target = fight.whom(self) if fight else target
		_sees = is_instance_valid(target) and _line(global_position + Vector3.UP * EYE, _point(target))
	var go := Vector3.ZERO
	match state:
		Is.COME:
			go = _rush()
		Is.WAIT:
			_wait()
		Is.AIM:
			_aim()
		Is.STRIKE:
			_burst(delta)
		Is.REST:
			if _t >= float(n.reload):
				rounds = int(n.magazine)
				_be(Is.WAIT)
		Is.REEL, Is.OPEN:
			_be(Is.WAIT)
		Is.LEAVE:
			go = _flat(_leave_to - global_position)
			if go.length() < 1.5 or _t > 14.0:
				queue_free()
			go = go.normalized() * 5.2
	_move(go, delta)
	_pose(delta)


## From one stone to the next, bent and quick.
func _rush() -> Vector3:
	if goal == Vector3.INF:
		goal = _choose()
	var way := _flat(goal - global_position)
	if way.length() < 0.7 or _t > 7.0:
		_be(Is.WAIT)
		_here = 0.0
		_fired_here = 0
		_bend(true)
		_next = randf_range(0.3, 1.0)
		return Vector3.ZERO
	_bend(false)
	_turn(way, 9.0)
	return way.normalized() * float(n.speed) * (1.15 if way.length() > 3.0 else 0.8)


func _wait() -> void:
	if rounds <= 0:
		_be(Is.REST)
		_bend(true)
		return
	if is_instance_valid(target):
		_turn(_to(), 6.0)
	if _cowed > 0.0 or _next > 0.0:
		return
	var far := _to().length() if is_instance_valid(target) else INF
	var sent := goes_to != Vector3.INF and _flat(goes_to - global_position).length() > 2.0
	if goes_to != Vector3.INF and not sent and (not _sees or far > float(n.far)):
		# whoever takes what is held is on his feet there, not out of sight behind a stone
		_bend(false)
		_next = 0.4
		return
	var done_here := _fired_here >= 2 or _here > 6.5 or not _sees
	var stays: bool = n.has("stays") and not (fight.last_one(self) and _here > 9.0 and (not _sees or far > float(n.far)))
	if not stays and done_here and (sent or far > float(n.near) or not _sees):
		goal = Vector3.INF
		_be(Is.COME)
		return
	if not is_instance_valid(target) or not _sees or far > float(n.far):
		_next = 0.4
		return
	# he comes up; whether this one is meant for the player goes by turns
	_turn_is_mine = not target is Player or fight.may_strike(self)
	if target is Player and not _turn_is_mine and randf() < 0.45:
		_next = randf_range(0.4, 0.9)
		return
	_be(Is.AIM)
	_bend(false)
	_glow(true)
	if _turn_is_mine:
		fight.struck_at(target)


func _aim() -> void:
	if not is_instance_valid(target) or not target.call(&"is_alive"):
		_down_again()
		return
	if _t < float(n.aim) - RifleRules.HEAR_AIM:
		_turn(_to(), 8.0)
	if not _sees and _t > 0.5:
		_down_again()
		return
	if _t >= float(n.aim):
		_glow(false)
		_be(Is.STRIKE)
		_find_range()
		_to_fire = int(n.burst)
		_next = 0.0


## Whoever stays in one place is hit sooner or later.
func _find_range() -> void:
	if _at_them.distance_to(target.global_position) > RifleRules.MOVED:
		_at_them = target.global_position
		_times = 0
	else:
		_times += 1


func _burst(_delta: float) -> void:
	if _to_fire > 0 and rounds > 0:
		if _next <= 0.0:
			_shoot()
			_to_fire -= 1
			_next = float(n.gap)
		return
	if _t < 0.35:
		return
	_fired_here += 1
	_be(Is.WAIT)
	_bend(true)
	_next = float(n.pause) * randf_range(0.8, 1.25)


func _shoot() -> void:
	if not is_instance_valid(target):
		_to_fire = 0
		return
	rounds -= 1
	fired += 1
	var muzzle := global_position + Vector3.UP * EYE + facing * 0.7
	var at := _point(target)
	var v: Variant = target.get(&"velocity")
	var across := 0.0
	if v is Vector3:
		across = absf(_flat(v).dot(facing.cross(Vector3.UP)))
	var bent: bool = target.get(&"crouching") == true or target.get(&"low") is bool and target.get(&"low")
	var dir := Firearm.spread_dir((at - muzzle).normalized(), RifleRules.stray(n, across, bent, _turn_is_mine, _times) * float(fight.beat.get("dark", 1.0)), _dice)
	var speed := Bullets.speed_of(n.gun)
	var volley := Bullets.Volley.new()
	volley.shooter = self
	volley.radius = 0.36
	volley.height = 1.0
	volley.targets = fight.others_of.bind(self)
	volley.strike = _strikes
	volley.ended = _passed
	var tip := hold.muzzle() if hold else muzzle
	var flying := Bullets.of(get_parent())
	flying.fire(volley, muzzle, Bullets.lifted(dir, muzzle.distance_to(at), speed), speed, float(n.far) * 1.4, tip)
	flying.loose(volley)
	if GunFx._seen(get_parent(), muzzle):
		MuzzleFx.show(get_parent(), n.gun, tip, dir)
	GunModels.report(n.gun, muzzle, 4.0)
	if hold:
		hold.fire()


func _strikes(blows: Dictionary, way: Vector3) -> void:
	for who: Node3D in blows:
		if not is_instance_valid(who):
			continue
		var hit := Hit.make(float(n.damage), Hit.Kind.LIGHT, self, way * 2.0, 0.2)
		hit.point = blows[who][1]
		hit.ranged = true
		hit.gun = n.gun
		if who.call(&"take_hit", hit):
			landed += 1


## The player hears it go by; the other side keeps its head down.
func _passed(from: Vector3, to: Vector3) -> void:
	if fight == null:
		return
	for o: Node3D in fight.others_of(self):
		if o is EraRifle:
			(o as EraRifle).shot_passed(self, from, to)
		elif o is Player:
			var miss := GunFx.passes(from, to, o.global_position + Vector3.UP * 1.3)
			if miss < 2.0:
				Events.camera_shake_requested.emit(0.1 * RojanTactics.pressure(miss))
				Sfx.play_at(&"shot_crack", o.global_position + Vector3.UP * 1.6, -4.0 - 5.0 * miss, randf_range(0.9, 1.15))


# --- where to ----------------------------------------------------------------------

func _point(who: Node3D) -> Vector3:
	if who.has_method(&"aim_point"):
		return who.call(&"aim_point")
	var up := 1.15
	if who.get(&"prone") == true:
		up = 0.3
	elif who.get(&"crouching") == true and not (who is Player and (who as Player).firearm.just_fired(RifleRules.SHOWS)):
		up = 0.75
	return who.global_position + Vector3.UP * up


func _line(a: Vector3, b: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1)).is_empty()


## The best of a few places a rush away, towards whom he is after or what he
## was sent to take. Behind stone if there is any.
func _choose() -> Vector3:
	var to := goes_to if goes_to != Vector3.INF else (target.global_position if is_instance_valid(target) else global_position + facing * 10.0)
	var here := Vector2(global_position.x, global_position.z)
	var there := Vector2(to.x, to.z)
	if here.distance_to(there) < RifleRules.BOUND.x and goes_to != Vector3.INF:
		return to
	var eye := _point(target) + Vector3.UP * 0.35 if is_instance_valid(target) else to + Vector3.UP * 1.5
	var best := Vector3.INF
	var most := -INF
	# a house is held from inside its walls
	var theirs: Rect2 = fight.beat.get("theirs", Rect2()) if team != &"player" else Rect2()
	_side = -_side
	for i in LOOKS:
		var a := (there - here).angle() + _side * (0.0 if i == 0 else randf_range(0.1, 1.15) * (1.0 if i % 3 else -1.0))
		var p := here + Vector2.from_angle(a) * randf_range(RifleRules.BOUND.x, RifleRules.BOUND.y)
		if theirs.has_area() and not theirs.has_point(p):
			continue
		var y := _ground_far(p)
		if y == -INF or not fight.within(Vector3(p.x, y, p.y)) or (_deep(p) and not _deep(here)):
			continue
		var q := Vector3(p.x, y, p.y)
		var others := INF
		for o in fight.foes + fight.friends:
			if o != self:
				others = minf(others, o.global_position.distance_to(q))
				if o is EraRifle and (o as EraRifle).goal != Vector3.INF:
					others = minf(others, (o as EraRifle).goal.distance_to(q))
		var v := RifleRules.worth(here, there, p, not _line(eye, q + Vector3.UP * LOW), _line(q + Vector3.UP * EYE, eye), others)
		if v > most:
			most = v
			best = q
	if best == Vector3.INF and theirs.has_area() and not theirs.has_point(there):
		return global_position
	return best if best != Vector3.INF else to



## In the bed of a river, under its bank, where nobody is seen and nobody sees.
func _deep(p: Vector2) -> bool:
	var land: Node3D = fight.scene.place.land
	return land is EraValley and (land as EraValley).river.x > 0.0 and (land as EraValley).from_water(p.x, p.y) < 0.5


func _ground_far(p: Vector2) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, global_position.y + 14.0, p.y), Vector3(p.x, global_position.y - 14.0, p.y), 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	# not on top of a boulder or a wall
	if hit.is_empty() or (hit.normal as Vector3).y < 0.6 or fight.scene.place.floor_at(p.x, p.y) < hit.position.y - 0.5:
		return -INF
	return hit.position.y


# --- the body ----------------------------------------------------------------------

func _bend(on: bool) -> void:
	if on == low:
		return
	low = on
	animator.set_mode("crouch" if on else "ground")


func _pose(delta: float) -> void:
	if hold == null:
		return
	hold.held = is_alive() and state != Is.KNEEL
	hold.raised = state in [Is.AIM, Is.STRIKE]
	hold.reloading = clampf(_t / float(n.reload), 0.01, 1.0) if state == Is.REST else 0.0
	var want := facing
	if hold.raised and is_instance_valid(target):
		want = (_point(target) - (global_position + Vector3.UP * EYE)).normalized()
	hold.aim_dir = RojanSoldier.turned(hold.aim_dir, want, delta * 8.0)
	if _glint and _glint.visible:
		_glint.position = Vector3.UP * (EYE + 0.04) + facing * 0.45


## A marksman's glass catches the light while he aims.
func _glow(on: bool) -> void:
	if not n.has("glints"):
		return
	if _glint == null:
		_glint = MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.012, 0.012)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.fixed_size = true
		m.albedo_color = Color(0.95, 0.95, 0.9)
		q.material = m
		_glint.mesh = q
		_glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_glint)
	_glint.visible = on
