extends Node
## Plays a chapter's fight in the player's place, to find out what it asks of
## them. Three hands:
##   "careful"  looks: shield up as a blow falls, out of a gunner's way, full
##              blows at a raised shield, quick ones at whoever stands open
##   "eager"    looks half the time
##   "hammer"   runs at the nearest and strikes as fast as the button goes

var era: EraScene
var hand := "careful"
var rng := RandomNumberGenerator.new()
var turned := 0
var hurts := 0
var _press := 0.0
var _hold := 0.0
var _shield := 0.0
var _seen := {}
var _was := Vector3.ZERO
var _stuck := 0
var _aside := 0
var _way := 1.0
var _far := INF                ## the nearest it has been to where it goes
var _far_t := 0.0


func setup(p_era: EraScene, p_hand: String, seed_value: int) -> Node:
	era = p_era
	hand = p_hand
	rng.seed = seed_value
	era.player.combat.parried.connect(func(_a: Node) -> void: turned += 1)
	era.player.combat.hurt.connect(func(_h: Hit) -> void: hurts += 1)
	return self


func _exit_tree() -> void:
	if era and is_instance_valid(era.player):
		era.player.move_override = Vector2.INF
		era.player.combat.set_guard(false)


func _physics_process(delta: float) -> void:
	var p := era.player
	var f := era.story.fight
	if f == null or f.over or p.dead or not p.input_enabled:
		return
	_press -= delta
	_shield -= delta
	var c := p.combat
	var near := _nearest(f)
	var goals := era.story.goals()
	var to: Vector3 = (near.global_position if near else goals[0] if goals else p.global_position) - p.global_position
	to.y = 0.0
	if hand != "hammer":
		_burn_what_is_near(f, near, to)
		# no nearer for a while: something is in the way, and it goes round
		_far_t += delta
		if to.length() < _far - 0.4 or to.length() < 1.75 or to.length() > _far + 6.0:
			_far = to.length()
			_far_t = 0.0
		elif _far_t > 2.5:
			_far = INF
			_far_t = 0.0
			_aside = 80
			_way = -_way
	if near == null:
		_walk(to if to.length() > 2.0 else Vector3.ZERO)
		c.set_guard(false)
		# whoever still draws back for the full blow when the last one falls lets go
		if c.charging or c.attack_held:
			c.release_attack()
		return
	if hand == "hammer":
		_walk(to if to.length() > 1.5 else Vector3.ZERO)
		if to.length() < 2.6 and _press <= 0.0:
			_press = 0.12
			c.request_attack()
			c.release_attack()
		return
	# what is about to fall on us
	for o: EraFighter in f.foes:
		if o.target != p:
			continue
		var far := o.global_position.distance_to(p.global_position)
		if o.state == EraFighter.Is.AIM and o._t > float(o.n.aim) - 0.24 and _sees(o):
			p.move_override = Vector2(1.0 if rng.randf() < 0.5 else -1.0, 0.0)
			p.request_dodge()
			return
		if o.threatens() and not o.spent() and far < float(o.n.reach) + 1.6 and (o.state == EraFighter.Is.STRIKE or o._t > float(o.n.raise) * (0.6 if o._in_row > 0 else 1.0) - 0.03) and _sees(o):
			p.facing = (o.global_position - p.global_position).normalized() * Vector3(1, 0, 1)
			c.release_attack()
			c.cancel_attack()
			c.set_guard(true)
			if _shield <= 0.0:
				_shield = 0.26
	if _shield > 0.0 and c.guarding:
		_walk(Vector3.ZERO)
		return
	c.set_guard(false)
	# breath first
	if p.stats.stamina < 26.0 and near.state != EraFighter.Is.OPEN:
		_walk(-to if to.length() < 3.4 else Vector3.ZERO)
		return
	_walk(to if to.length() > 1.75 else Vector3.ZERO)
	if to.length() > 2.3:
		return
	if c.charging:
		if c.charge > 0.35:
			c.release_attack()
		return
	if _press > 0.0:
		return
	# a veteran strikes whoever draws back before him: quick blows, until he is open
	if near.guarding() and near.state != EraFighter.Is.OPEN and not near.n.steady:
		_press = 0.5
		c.request_attack()          # and is held: the full blow
		c.attack_held = true
	else:
		_press = 0.2
		c.request_attack()
		c.attack_held = false


## Whether this blow of theirs was noticed: once for each.
func _sees(o: EraFighter) -> bool:
	if hand == "careful":
		return true
	var id := [o.get_instance_id(), o.struck_out, o._in_row]
	if not _seen.has(id):
		_seen[id] = rng.randf() < 0.5
	return _seen[id]


func _nearest(f: EraFight) -> EraFighter:
	var best: EraFighter = null
	var least := INF
	for o in f.foes:
		var d := o.global_position.distance_to(era.player.global_position) - (2.0 if o.state == EraFighter.Is.OPEN else 0.0)
		if o.goes_to != Vector3.INF and o.global_position.distance_to(o.goes_to) < 8.0:
			d -= 40.0          # the screen says that they are at it: whoever reads it runs back
		if best == null or d < least:
			best = o
			least = d
	return best


func _burn_what_is_near(f: EraFight, near: EraFighter, _to: Vector3) -> void:
	for id: String in era.stage.use:
		var it: Interactable = era.stage.use[id]
		if near == null or near.global_position.distance_to(era.player.global_position) > 4.0:
			if it.global_position.distance_to(era.player.global_position) < 2.6:
				it.use(era.player)
				return


func _walk(way: Vector3) -> void:
	if way == Vector3.ZERO:
		era.player.move_override = Vector2.ZERO
		return
	# round a corner, as anybody would
	if _was.distance_to(era.player.global_position) < 0.012 and _shield <= 0.0:
		_stuck += 1
	else:
		_stuck = maxi(0, _stuck - 1)
	_was = era.player.global_position
	if _stuck > 25:
		_stuck = 0
		_aside = 70
		_way = -_way
	if _aside > 0:
		_aside -= 1
		way = way.rotated(Vector3.UP, 1.45 * _way)
	era.rig.yaw = atan2(-way.x, -way.z)
	era.player.move_override = Vector2(0, -1)
