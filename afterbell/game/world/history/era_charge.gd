class_name EraCharge
extends RefCounted
## A rider of a history chapter in the saddle (EraFighter): rides at his man
## with the sabre up, cuts as he goes by on the right-hand side, turns in the
## open and comes again. Any blow that lands, or a cut that is turned, has him
## out of the saddle, and he goes on fighting on foot. The horse is never hurt:
## it runs from the noise.

const FAST := 9.2              ## metres a second at his man
const ROUND := 5.4             ## and while he turns
const TURN := 1.9              ## radians a second
const BESIDE := 1.25           ## how far to the side he aims to pass
const PAST := 11.0             ## rides on this far before he turns
const RAISES := 9.5            ## the sabre goes up this far off: a second's warning
const CUTS := 2.7
const PASSES := 3              ## then he gets down himself
const LANDS := 1.25            ## what a cut from the saddle counts for

var who: EraFighter
var horse: RojanHorse
var pose: RiderPose
var passes := 0
var _past := false
var _cut := false
var _speed := 3.0
var _yaw := 0.0


func _init(p_who: EraFighter) -> void:
	who = p_who
	horse = RojanHorse.new()
	horse.puppet = true
	horse.coat = RojanHorse.COATS[(p_who.get_instance_id() >> 4) % 2 + 2]      # black or chestnut
	who.get_parent().add_child(horse)
	EraBeast.harness(horse)
	horse.collision_layer = 0
	horse.collision_mask = 0
	_yaw = atan2(who.facing.x, who.facing.z)
	horse.global_position = who.global_position
	horse.yaw = _yaw
	pose = RiderPose.give(who.model)
	pose.free_side = -1                  # the sword hand is not on the reins
	pose.begin(horse, 1)
	who.animator.set_mode("ride")
	who.collision_layer = 0


func step(delta: float) -> void:
	var t := who.target
	if not is_instance_valid(t):
		_ride(_yaw, ROUND, delta)
		return
	var to := t.global_position - horse.global_position
	to.y = 0.0
	var far := to.length()
	var way := Vector3(sin(_yaw), 0.0, cos(_yaw))
	if _past:
		var on := far < PAST or not who.fight.within(horse.global_position)
		_ride(atan2(to.x, to.z) if not on or not who.fight.within(horse.global_position) else _yaw, FAST if on else ROUND, delta)
		if not on and way.angle_to(to) < 0.35:
			passes += 1
			if passes >= PASSES:
				throw_off(false)
				return
			_past = false
			_cut = false
		return
	# he aims to go by with the man at his right hand
	var right := Vector3(-way.z, 0.0, way.x)
	var aim := to - right * BESIDE
	if far > 3.0:
		_ride(atan2(aim.x, aim.z), FAST, delta)
	else:
		_ride(_yaw, FAST, delta)
	if who.state != EraFighter.Is.RAISE and not _cut and far < RAISES:
		who._be(EraFighter.Is.RAISE)
		who.struck_out += 1
		who.animator.play_upper(&"Blade_Raise", 1.0)
		Sfx.play_at(&"horse_snort", horse.global_position, 0.0)
	if not _cut and far < CUTS + FAST * 0.12:
		_cut = true
		who._be(EraFighter.Is.STRIKE)
		who._hit_done = false
		who.animator.play_upper(&"Blade_Fall", 1.3)
		Sfx.play_at(&"whoosh_1", who.global_position + Vector3.UP, -3.0, 0.8)
	if _cut and not who._hit_done and who._t > 0.12:
		who._hit_done = true
		if far < CUTS:
			var hit := Hit.make(float(who.n.damage) * LANDS, Hit.Kind.HEAVY, who, way * 5.0, 0.6)
			hit.point = t.global_position + Vector3.UP * 1.3
			if t.call(&"take_hit", hit):
				who.landed += 1
	if (_cut and who._hit_done and who._t > 0.3) or way.dot(to) < -1.5:
		_past = true
		who._be(EraFighter.Is.COME)


func _ride(yaw: float, fast: float, delta: float) -> void:
	_speed = move_toward(_speed, fast, 7.0 * delta)
	_yaw = rotate_toward(_yaw, yaw, TURN * delta * (1.0 if _speed < 7.0 else 0.75))
	var way := Vector3(sin(_yaw), 0.0, cos(_yaw))
	var at := horse.global_position + way * _speed * delta
	var y := who.ground(at)
	at.y = y if y != -INF else at.y
	horse.global_position = Vector3(at.x, lerpf(horse.global_position.y, at.y, minf(1.0, delta * 9.0)), at.z)
	horse.net_update(horse.global_position, _yaw, 0.0, 0.0, "ground", _speed)
	horse.yaw = _yaw
	sit(delta)


## The rider's body goes with the horse's back.
func sit(delta: float) -> void:
	who.facing = Vector3(sin(_yaw), 0.0, cos(_yaw))
	who.global_position = horse.global_position
	who.model.rotation = Vector3(0.0, _yaw, 0.0)
	pose.ride(delta)
	who.animator.update_locomotion(0.0, true, 0.0)


## Out of the saddle: thrown by a blow, or getting down of himself.
func throw_off(thrown := true) -> void:
	pose.end()
	pose.queue_free()
	who.animator.stop_upper()
	who.animator.set_mode("ground")
	who.collision_layer = 4 if who.is_alive() else 0
	who.global_position += Vector3(-cos(_yaw), 0.0, sin(_yaw)) * 0.9
	who.charge = null
	if thrown and who.is_alive():
		who._open(1.5)
		who.animator.play_action(&"Jump_Land", 0.7)
		Sfx.play_at(&"impact_soil", who.global_position, 2.0, 0.8)
	Sfx.play_at(&"horse_neigh", horse.global_position, 0.0)
	var run := Vector3(sin(_yaw), 0.0, cos(_yaw))
	var tw := horse.create_tween()
	var h := horse
	var fighter := who
	tw.tween_method(func(k: float) -> void:
		var at := h.global_position + run * lerpf(6.0, 10.0, k) * h.get_process_delta_time()
		if is_instance_valid(fighter):
			var y := fighter.ground(at)
			at.y = lerpf(h.global_position.y, y, 0.2) if y != -INF else at.y
		h.global_position = at
		h.net_update(at, atan2(run.x, run.z), 0.0, 0.0, "ground", lerpf(6.0, 10.0, k)), 0.0, 1.0, 7.0)
	tw.tween_callback(h.queue_free)


func gone() -> void:
	if is_instance_valid(horse):
		horse.queue_free()
