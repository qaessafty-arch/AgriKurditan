class_name MountRider
extends RefCounted
## The player in the saddle of a bonded mount (a Creature with "ride").
##
## While riding, this drives the mount's body and the player sits on it:
## on the ground the stick sets where it walks (walk, trot, gallop with
## SPRINT), turning at the mount's own rate so it cannot strafe or spin on
## the spot; JUMP takes off. In the air it keeps flying where it faces and
## the stick steers; JUMP held climbs, DODGE held dives, SPRINT boosts.
## Climbing, galloping and boosting spend the mount's stamina, which comes
## back while it walks or glides; a spent mount cannot take off or climb and
## sinks as it glides. Low over dry ground and descending it lands; over
## water it skims the surface. INTERACT dismounts (on the ground only).
## The rider's device runs the mount (as it runs its own player); co-op
## friends see it through the rider's state.

signal changed(phase: String)

var p: Player
var mount: Creature
## "" not riding; "ground", "takeoff", "air", "landing", "leap" (a land
## mount's jump); at sea "sea" (along the surface), "deep" (under, on the
## rider's breath), "breach" (leapt clear of the water).
var phase := ""
var stamina := 100.0
var climb_held := false
var dive_held := false
var _t := 0.0
var _speed := 0.0          # forward speed, m/s
var _splash_t := 0.0
var _strike_cd := 0.0
var _bite_t := 0.0          # the bite clip plays out before the gait takes over
var _saved_layer := 0
var _saved_mask := 0
## Counters for tests.
var takeoffs := 0
var landings := 0
var max_height := 0.0
var leaps := 0
var breaches := 0
var dives := 0
var max_depth := 0.0
var _forced_up := false
## Seconds of air the rider has, under the water (the swimmer's own meter).
const BREATH_LOW := 5.0


func _init(player: Player) -> void:
	p = player


func riding() -> bool:
	return mount != null and is_instance_valid(mount) and phase != ""


func flying() -> bool:
	return riding() and phase in ["takeoff", "air", "landing", "leap"]


func at_sea() -> bool:
	return riding() and mount.medium == "water"


## Sprint held with the stick pushed: gallop on the ground, boost in the
## air. The rider's own stamina and footing play no part (the mount's do).
func spurring() -> bool:
	var held := p.input_enabled and (Input.is_action_pressed(InputActions.SPRINT) or p.sprint_toggled)
	return held and p.move_input().length() > 0.3


func ride() -> Dictionary:
	return mount.def.ride if riding() else {}


func mount_on(c: Creature) -> bool:
	if c == null:
		return false
	var sea := c.medium == "water"
	var footing := p.is_on_floor() or p.global_position.y - c._ground(p.global_position.x, p.global_position.z) < 0.6
	if sea:
		footing = p.traversal.swimming and not p.traversal.diving   # from the water, at the surface
	var busy := p.traversal.busy() and not sea
	if riding() or not c.bonded or c.rider != null or not footing \
			or p.hold_mode != "" or p.titan.is_giant() or busy:
		return false
	if sea:
		p.traversal.swimming = false   # the mount carries us now
		p.traversal.diving = false
	mount = c
	c.rider = p
	c.velocity = Vector3.ZERO
	stamina = float(c.def.ride.stamina)
	phase = "sea" if sea else "ground"
	_forced_up = false
	_speed = 0.0
	_saved_layer = p.collision_layer
	_saved_mask = p.collision_mask
	p.collision_layer = 0
	p.collision_mask = 0
	p.velocity = Vector3.ZERO
	p.animator.set_mode("ride")
	Sfx.play_at(&"pickup", c.global_position, -6.0, 0.7)
	_emit()
	return true


## Off on the ground beside it. Not in the air.
func dismount() -> bool:
	if not riding():
		return false
	if phase == "sea":
		return _off_into_sea()
	if phase != "ground":
		Events.toast_requested.emit("Surface first" if at_sea() else "Land first")
		return false
	var c := mount
	var side := c.facing.cross(Vector3.UP).normalized()
	var at := c.global_position + side * (float(c.def.radius) + 0.8)
	at.y = c._ground(at.x, at.z) + 0.2
	_leave()
	p.global_position = at
	p.reset_physics_interpolation()
	p.facing = c.facing
	c.ground_phase = "ground"
	return true


## Off a sea mount: into the water beside it, swimming.
func _off_into_sea() -> bool:
	var c := mount
	var side := c.facing.cross(Vector3.UP).normalized()
	var at := c.global_position + side * (float(c.def.radius) + 1.0)
	at.y = c.sea_top() - PlayerTraversal.FLOAT_DEPTH
	_leave()
	c.home = c.global_position   # it waits here while you are off
	c.ground_phase = "ground"
	p.global_position = at
	p.reset_physics_interpolation()
	p.velocity = Vector3.ZERO
	p.facing = c.facing
	return true


## Off at once, wherever we are (the mount is gone, the player died).
func _leave() -> void:
	if mount and is_instance_valid(mount):
		mount.rider = null
		mount.follow_target = p
	mount = null
	phase = ""
	climb_held = false
	dive_held = false
	p.collision_layer = _saved_layer
	p.collision_mask = _saved_mask
	p.animator.set_mode("ground")
	p.model.rotation = Vector3(0.0, p.model.rotation.y, 0.0)   # sit up straight again
	_emit()


func force_off() -> void:
	if mount != null:
		var at := p.global_position
		_leave()
		p.global_position = at + Vector3.UP * 0.3


## JUMP pressed: take off from the ground (a flyer), or climb in the air.
func jump() -> void:
	if not riding():
		return
	if at_sea():
		if phase == "sea":
			_breach()
		return   # under the water JUMP held rises (climb_held)
	if phase == "ground" and mount.medium != "air":
		_leap()
		return
	if phase == "ground":
		if stamina < float(ride().takeoff_cost):
			Events.toast_requested.emit("%s is too tired to fly" % mount.display_name())
			return
		stamina -= float(ride().takeoff_cost)
		phase = "takeoff"
		_t = 0.0
		takeoffs += 1
		Reactions.blast(mount.global_position, 3.2, 0.0, 0.8)
		Sfx.play_at(&"whoosh_1", mount.global_position, -4.0, 0.8)
		_emit()


## A sea mount breaches: up out of the water in an arc, back in with a
## splash. It costs its stamina.
func _breach() -> void:
	var r := ride()
	if stamina < float(r.breach_cost):
		Events.toast_requested.emit("%s is too tired to breach" % mount.display_name())
		return
	stamina -= float(r.breach_cost)
	phase = "breach"
	_t = 0.0
	breaches += 1
	var c := mount
	c.velocity = c.facing * maxf(_speed, 6.0) + Vector3.UP * float(r.breach_v)
	c._play_if("run", 1.6)
	WaterFx.splash(c.get_parent(), Vector3(c.global_position.x, c.sea_top(), c.global_position.z), 1.6)
	Sfx.play_at(&"splash", c.global_position, -2.0, 0.8)
	_emit()


## A land mount's leap: up and forward on its own stamina, the jump clip,
## then back on its feet wherever it comes down.
func _leap() -> void:
	var r := ride()
	if not r.has("leap_v"):
		return
	if stamina < float(r.leap_cost):
		Events.toast_requested.emit("%s is too tired to leap" % mount.display_name())
		return
	stamina -= float(r.leap_cost)
	phase = "leap"
	_t = 0.0
	leaps += 1
	mount.velocity = mount.facing * maxf(_speed, 4.0) + Vector3.UP * float(r.leap_v)
	mount._play_if("leap", 1.0)
	Sfx.play_at(&"whoosh_0", mount.global_position, -6.0, 0.7)
	_emit()


## ATTACK in the saddle: a rear and kick on the ground, a wing buffet in the
## air. Real hits on what stands in front, through each target's take_hit.
func strike() -> int:
	if not riding() or _strike_cd > 0.0:
		return 0
	_strike_cd = 0.9
	var c := mount
	var origin := c.global_position + c.facing * (float(c.def.radius) + 0.9)
	var reach := 2.6 if phase == "ground" else 3.4
	if at_sea():
		reach = float(c.def.reach) + 0.4
	var hit_n := 0
	for n: Node in p.get_tree().get_nodes_in_group(PlayerCombat.COMBATANT_GROUP):
		if n == p or n == c or not (n is Node3D) or not n.has_method(&"take_hit"):
			continue
		if n.has_method(&"is_alive") and not n.call(&"is_alive"):
			continue
		if str(n.get(&"team")) == "player" or str(n.get(&"team")) == "ally":
			continue
		var tp := (n as Node3D).global_position
		if tp.distance_to(origin) > reach + 0.6 or (tp - c.global_position).normalized().dot(c.facing) < 0.2:
			continue
		# the mount's own blow, a little stronger as the rider grows (damage bonus)
		var base := 22.0 if phase == "ground" else 16.0
		if at_sea():
			base = float(c.def.damage)   # its own bite
		var amount := base * (1.0 + Campaign.stat("blade_damage") * 0.5)
		var kb := c.facing * (7.0 if phase == "ground" else 10.0) + Vector3.UP * 3.0
		if n.call(&"take_hit", Hit.make(amount, Hit.Kind.HEAVY, p, kb)):
			hit_n += 1
	if c.has_clip("attack") and phase in ["ground", "sea", "deep"]:
		c._play("attack", 1.3, 0.1)   # the mount's own blow (a bite)
		_bite_t = 0.55
	Reactions.blast(origin, reach, 0.0, 0.9)
	Sfx.play_at(&"whoosh_0", origin, -2.0, 0.7)
	if hit_n > 0:
		Sfx.play_at(&"hit_heavy", origin, -2.0, 0.9)
		Events.camera_shake_requested.emit(0.25)
	return hit_n


## One physics step while riding. True while we are in the saddle (the
## player's own movement is skipped).
func step(delta: float, wish: Vector3) -> bool:
	if mount != null and (not is_instance_valid(mount) or mount.state == Creature.State.DEAD):
		force_off()
		return false
	if not riding():
		return false
	_strike_cd = maxf(0.0, _strike_cd - delta)
	var c := mount
	var r: Dictionary = c.def.ride
	var pos := c.global_position
	var g := c._ground(pos.x, pos.z)
	match phase:
		"sea", "deep":
			_sea_step(delta, wish, r)
		"breach":
			_t += delta
			var hv := Vector3(c.velocity.x, 0.0, c.velocity.z)
			if wish.length() > 0.05:
				c._turn_to(wish, delta, float(r.turn) * 0.4)
				hv = c.facing * hv.length()
			c.velocity = Vector3(hv.x, c.velocity.y - 22.0 * delta, hv.z)
			c._pitch = lerpf(c._pitch, clampf(-c.velocity.y * 0.08, -0.8, 0.8), 6.0 * delta)
			c._slide()
			max_height = maxf(max_height, c.global_position.y - c.sea_top())
			var fy := c.sea_top() - float(r.float)
			if _t > 0.2 and c.velocity.y < 0.0 and c.global_position.y <= fy:
				phase = "sea"
				_speed = hv.length()
				c.velocity = Vector3(hv.x, 0.0, hv.z)
				WaterFx.splash(c.get_parent(), Vector3(c.global_position.x, c.sea_top(), c.global_position.z), 2.2)
				Sfx.play_at(&"splash", c.global_position, 0.0, 0.7)
				c.splashes_made += 1
				_emit()
		"ground":
			_ground_step(delta, wish, r, g)
		"takeoff":
			_t += delta
			var fwd := c.facing * maxf(_speed, 3.0)
			c.velocity = c.velocity.move_toward(fwd + Vector3.UP * float(r.climb) * 1.2, 14.0 * delta)
			c._pitch = lerpf(c._pitch, -0.4, 4.0 * delta)
			c._slide()
			c._play_if("move", 1.8)
			if _t > 0.7 and c.global_position.y - g > 2.5:
				phase = "air"
				_speed = maxf(_speed, float(r.fly) * 0.6)
				_emit()
		"air":
			_air_step(delta, wish, r, g)
		"leap":
			_t += delta
			var hv := Vector3(c.velocity.x, 0.0, c.velocity.z)
			if wish.length() > 0.05:
				c._turn_to(wish, delta, float(r.turn) * 0.5)
				hv = c.facing * hv.length()
			c.velocity = Vector3(hv.x, c.velocity.y - 22.0 * delta, hv.z)
			c._slide()
			if _t > 0.2 and c.velocity.y <= 0.0 and (c.is_on_floor() or c.global_position.y - g < 0.08):
				phase = "ground"
				_speed = hv.length()
				c._touchdown()
				c.velocity = hv
				_emit()
		"landing":
			if g < RegionBuilder.SEA_LEVEL - 0.9:
				# drifted off the shore over deep water: fly on, skimming the sea
				phase = "air"
				_emit()
				_air_step(delta, wish, r, g)
			else:
				_landing_step(delta, g)
	c._pose(delta)
	if not at_sea():
		max_height = maxf(max_height, c.global_position.y - c._ground(c.global_position.x, c.global_position.z))
	_seat()
	if at_sea():
		_breathe(delta)
	p.emit_mount_state()
	return true


func _ground_step(delta: float, wish: Vector3, r: Dictionary, g: float) -> void:
	var c := mount
	var mag := wish.length()
	var want := 0.0
	var galloping := false
	if mag > 0.05:
		want = float(r.walk) if mag < 0.6 else float(r.trot)
		if spurring() and stamina > 1.0:
			want = float(r.gallop)
			galloping = true
	# turn toward the stick at the mount's rate; slow down to turn sharply
	var dir := Vector3(wish.x, 0.0, wish.z).normalized() if mag > 0.05 else c.facing
	var ang := absf(c.facing.signed_angle_to(dir, Vector3.UP))
	c._turn_to(dir, delta, float(r.turn) * lerpf(1.4, 0.7, clampf(_speed / float(r.gallop), 0.0, 1.0)))
	want *= clampf(cos(ang), 0.15, 1.0) if mag > 0.05 else 0.0
	# too steep or too deep ahead: it will not go
	var ahead := c.global_position + c.facing * (float(c.def.radius) + 0.9)
	var ga := c._ground(ahead.x, ahead.z)
	if ga - g > 1.1 or ga < RegionBuilder.SEA_LEVEL - 0.9:
		want = 0.0
	# uphill slower, downhill a little faster
	want *= clampf(1.0 - (ga - g) * 0.35, 0.6, 1.15)
	_speed = move_toward(_speed, want, float(r.accel) * delta * (1.0 if want > _speed else 1.6))
	if galloping and _speed > float(r.trot):
		stamina = maxf(0.0, stamina - float(r.gallop_cost) * delta)
	else:
		stamina = minf(float(r.stamina), stamina + float(r.regen) * delta)
	var hv := c.facing * _speed
	c.velocity = Vector3(hv.x, (g - c.global_position.y) * 12.0, hv.z)
	c._pitch = lerpf(c._pitch, clampf((g - ga) * 0.25, -0.25, 0.25), 4.0 * delta)
	c._roll = lerpf(c._roll, 0.0, 5.0 * delta)
	c._slide()
	# what it actually covered (walls stop it)
	_speed = minf(_speed, Vector2(c.velocity.x, c.velocity.z).length() + 0.5)
	_bite_t = maxf(0.0, _bite_t - delta)
	if _bite_t <= 0.0:
		c.walk_anim(_speed)
	if _speed > 0.4:
		c._paws_with(delta, _speed, float(r.get("hoof", 1.0)))
	if c.medium == "air" and c.global_position.y < RegionBuilder.SEA_LEVEL - 1.5:
		# slipped into deep water: it beats up out of it
		jump()


## At sea: the stick steers (at its own turning rate, no strafing), SPRINT
## races on its stamina. Along the surface its back stays out; DODGE held
## takes it under, JUMP held brings it up, and with neither it drifts up.
## It will not swim into the shallows nor dive into the bed, and it takes
## you up for air before your breath runs out.
func _sea_step(delta: float, wish: Vector3, r: Dictionary) -> void:
	var c := mount
	var top := c.sea_top()
	var fy := top - float(r.float)
	var mag := wish.length()
	var want := 0.0
	var racing := false
	if mag > 0.05:
		want = float(r.swim) if mag < 0.6 else float(r.cruise)
		if spurring() and stamina > 1.0:
			want = float(r.sprint)
			racing = true
	var dir := Vector3(wish.x, 0.0, wish.z).normalized() if mag > 0.05 else c.facing
	var ang := absf(c.facing.signed_angle_to(dir, Vector3.UP))
	c._turn_to(dir, delta, float(r.turn) * lerpf(1.4, 0.7, clampf(_speed / float(r.sprint), 0.0, 1.0)))
	want *= clampf(cos(ang), 0.2, 1.0) if mag > 0.05 else 0.0
	# look as far ahead as it needs to stop in, so it never runs aground
	var stop := _speed * _speed / (2.0 * float(r.accel) * 1.6)
	var ahead := c.global_position + c.facing * (float(c.def.radius) + 2.0 + stop)
	if not c.sea_deep_at(ahead.x, ahead.z):
		want = 0.0   # the shallows: get off and wade
	_speed = move_toward(_speed, want, float(r.accel) * delta * (1.0 if want > _speed else 1.6))
	if racing and _speed > float(r.cruise):
		stamina = maxf(0.0, stamina - float(r.sprint_cost) * delta)
	else:
		stamina = minf(float(r.stamina), stamina + float(r.regen) * delta)
	var bed := c._ground(c.global_position.x, c.global_position.z) + float(c.def.radius) + 0.6
	var vy := 0.0
	if phase == "sea":
		vy = clampf((fy - c.global_position.y) * 3.0, -4.0, 4.0)
		if dive_held and fy - bed > 1.2:
			phase = "deep"   # under it goes
			_forced_up = false
			dives += 1
			WaterFx.splash(c.get_parent(), Vector3(c.global_position.x, top, c.global_position.z), 1.2)
			_emit()
	if phase == "deep":
		var low := p.traversal.breath < BREATH_LOW
		if low and not _forced_up:
			_forced_up = true
			Events.toast_requested.emit("%s takes you up for air" % c.display_name())
		if _forced_up or climb_held:
			vy = float(r.dive_v) * 1.2
		elif dive_held:
			vy = -float(r.dive_v)
		else:
			vy = 0.8   # drifts up
		if c.global_position.y < bed and vy < 0.0:
			vy = maxf(vy, (bed - c.global_position.y) * 3.0)
		if c.global_position.y >= fy - 0.05 and vy > 0.0:
			phase = "sea"   # back at the surface, a breath
			_forced_up = false
			WaterFx.splash(c.get_parent(), Vector3(c.global_position.x, top, c.global_position.z), 1.4)
			_emit()
		max_depth = maxf(max_depth, fy - c.global_position.y)
	var hv := c.facing * _speed
	c.velocity = Vector3(hv.x, vy, hv.z)
	c._pitch = lerpf(c._pitch, clampf(-vy * 0.09, -0.5, 0.5) if phase == "deep" else 0.0, 4.0 * delta)
	c._roll = lerpf(c._roll, 0.0, 5.0 * delta)
	c._slide()
	_speed = minf(_speed, Vector2(c.velocity.x, c.velocity.z).length() + 0.5)
	_bite_t = maxf(0.0, _bite_t - delta)
	if _bite_t <= 0.0:
		c.sea_anim(_speed, phase == "deep")
	if phase == "sea":
		c.sea_wake(delta, hv, top)


## The rider's breath at sea: it runs while the head is under the water and
## comes back at the surface (the swimmer's own meter and drowning).
func _breathe(delta: float) -> void:
	var tr := p.traversal
	var under := p.global_position.y + PlayerTraversal.HEAD < mount.sea_top() - 0.05
	if under:
		tr.breath = maxf(0.0, tr.breath - delta)
		if tr.breath <= 0.0:
			p.stats.damage(PlayerTraversal.DROWN_DPS * delta, true)
	else:
		tr.breath = minf(PlayerTraversal.BREATH_MAX, tr.breath + PlayerTraversal.BREATH_REFILL * delta)


func rider_under() -> bool:
	return at_sea() and p.global_position.y + PlayerTraversal.HEAD < mount.sea_top() - 0.05


func _landing_step(delta: float, g: float) -> void:
	var c := mount
	_t += delta
	_speed = move_toward(_speed, 0.0, 14.0 * delta)
	var hv := c.facing * _speed
	c.velocity = Vector3(hv.x, (g - c.global_position.y) * 6.0, hv.z)
	c._pitch = lerpf(c._pitch, 0.1, 5.0 * delta)
	c._roll = lerpf(c._roll, 0.0, 5.0 * delta)
	c._slide()
	c._play_if("move", 1.2)
	if _t > 0.45 and c.global_position.y - g < 0.15:
		phase = "ground"
		landings += 1
		c._touchdown()
		_emit()


func _air_step(delta: float, wish: Vector3, r: Dictionary, g: float) -> void:
	var c := mount
	var cruise := float(r.fly)
	var boosting := spurring() and stamina > 1.0
	if boosting:
		cruise = float(r.boost)
		stamina = maxf(0.0, stamina - float(r.boost_cost) * delta)
	var mag := wish.length()
	if mag > 0.05:
		var dir := Vector3(wish.x, 0.0, wish.z).normalized()
		var back := dir.dot(c.facing) < -0.6
		if back:
			cruise = float(r.walk) * 1.5   # stick pulled back: slow to a hover-glide
		else:
			c._turn_to(dir, delta, float(r.air_turn))
	_speed = move_toward(_speed, cruise, (8.0 if cruise > _speed else 5.0) * delta)
	var vy := -float(r.sink)
	var h := c.global_position.y - g
	if climb_held and stamina > 1.0:
		vy = float(r.climb)
		stamina = maxf(0.0, stamina - float(r.climb_cost) * delta)
	elif dive_held:
		vy = -float(r.dive)
		_speed = minf(_speed + 6.0 * delta, float(r.boost))   # a dive gathers speed
	if not boosting and not climb_held:
		stamina = minf(float(r.stamina), stamina + float(r.regen) * 0.5 * delta)
	if h > float(r.ceiling):
		vy = minf(vy, 0.0)
	var wind := Foliage.wind()
	var wd := Region.WIND_DIR.normalized() * wind * 1.2
	var hv := c.facing * _speed + Vector3(wd.x, 0.0, wd.y)
	c.velocity = c.velocity.move_toward(Vector3(hv.x, vy, hv.z), 9.0 * delta)
	# water: skim the surface, never sink into it
	var sea := RegionBuilder.SEA_LEVEL
	if g < sea and c.global_position.y - sea < 0.7:
		c.velocity.y = maxf(c.velocity.y, (sea + 0.7 - c.global_position.y) * 6.0)
		_splash_t -= delta
		if _splash_t <= 0.0:
			_splash_t = 0.25
			WaterFx.splash(c.get_parent(), Vector3(c.global_position.x, sea, c.global_position.z), 0.8)
			c.splashes_made += 1
	# bank into turns, pitch with the climb
	var lat := c.velocity.normalized().dot(c.facing.cross(Vector3.UP)) if c.velocity.length() > 0.5 else 0.0
	c._roll = lerpf(c._roll, clampf(-lat * 1.4, -0.6, 0.6), 3.0 * delta)
	c._pitch = lerpf(c._pitch, clampf(-c.velocity.y / maxf(4.0, c.velocity.length()), -0.7, 0.5), 3.0 * delta)
	c._slide()
	c._play_if("move", 1.6 if (climb_held or boosting) else (0.7 if vy < 0.0 else 1.1))
	# low, coming down, over dry ground: land
	if h < 1.4 and c.velocity.y <= 0.5 and not climb_held and g > sea + 0.1:
		phase = "landing"
		_t = 0.0
		_emit()


## The player in the saddle: on its back, turned and tilted with it.
func _seat() -> void:
	var c := mount
	var r: Dictionary = c.def.ride
	var b := Basis.from_euler(Vector3(c._pitch, c._yaw, c._roll))
	var seat := c.global_position + b * (r.saddle as Vector3)
	p.global_position = seat - b.y * float(r.seat_drop)
	p.facing = c.facing
	p.velocity = c.velocity
	p.model.rotation = Vector3(c._pitch, c._yaw, c._roll)


func _emit() -> void:
	changed.emit(phase)
	p.emit_mount_state()
