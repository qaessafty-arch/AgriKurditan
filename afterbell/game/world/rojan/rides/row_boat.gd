class_name RowBoat
extends RideMount
## A rowing boat on the Long Lake (F77). The rower faces the bow and pushes
## the oars, stroke by stroke: the boat surges with each and glides between.
## The stick says where to go, SPRINT pulls harder while strength lasts. It
## is a ride like the horse, so the saddle, the save and a friend's puppet
## work as they do there; it takes the ground at the shore and goes no
## further. Anyone may use it.

const PULL := 2.6              ## m/s² at the middle of a stroke
const PULL_HARD := 4.2
const DRAG := 0.42
const TURN := 1.05             ## radians a second, turning on the spot
const STROKE := 1.75           ## seconds
const STROKE_HARD := 1.2
const DRAUGHT := 0.32          ## it needs this much water
const TIRES := 7.0
const REST := 5.0
const FLOATS := 0.10           ## how high the keel line rides over the surface
const DECK := 1.0              ## a jetty this far above the water can be stepped onto

var stroke := 0.0              ## 0..1 through one; the first half is in the water
var aground := false
var strokes := 0
var _oars: Array[Node3D] = []
var _grips: Array[Node3D] = []
var _pulls := [0.0, 0.0]       ## how hard each oar works, left and right
var _t := 0.0
var _wake := 0.0


func _init() -> void:
	kind = "boat"
	title = "Rowing boat"
	medium = "water"
	max_health = 300.0
	health = max_health


func _ready() -> void:
	SmoothStep.on(self)
	collision_layer = 1
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(BoatShape.BEAM * 0.86, 0.36, BoatShape.LONG * 0.86)
	cs.shape = box
	cs.position.y = 0.06
	add_child(cs)
	model = Node3D.new()
	add_child(model)
	var mi := MeshInstance3D.new()
	mi.name = "Hull"
	mi.mesh = BoatShape.hull()
	mi.visibility_range_end = 420.0
	model.add_child(mi)
	for s: int in [1, -1]:
		var o := Node3D.new()
		o.position = BoatShape.LOCK * Vector3(s, 1, 1)
		model.add_child(o)
		var shaft := MeshInstance3D.new()
		shaft.mesh = BoatShape.oar()
		shaft.rotation.y = 0.0 if s == 1 else PI
		shaft.visibility_range_end = 160.0
		o.add_child(shaft)
		var grip := Node3D.new()
		grip.position = Vector3(-(BoatShape.OAR_IN - 0.09) * s, 0, 0)
		o.add_child(grip)
		_oars.append(o)
		_grips.append(grip)
	if not puppet:
		door = Interactable.create("Row the boat", 2.3)
		add_child(door)
		door.interacted.connect(func(p: Player) -> void: p.saddle.get_on(self))
	_ship(0.0)


## The lake's surface where there is water enough, else the ground.
func ground_at(x: float, z: float, from_y: float) -> float:
	if terrain == null:
		return from_y
	var p := Vector2(x, z)
	if RojanLake.off(p) < 0.0:
		return maxf(terrain.lake2_level + FLOATS, terrain.height(x, z) + 0.14)
	return terrain.height(x, z) + 0.14


func seat() -> Transform3D:
	var b := model.global_basis.orthonormalized()
	return Transform3D(b, model.global_transform * Vector3(0, BoatShape.SEAT_Y + 0.10, BoatShape.SEAT_Z))


func stirrup(s: int) -> Vector3:
	return model.global_transform * Vector3(0.17 * s, 0.0, BoatShape.SEAT_Z + 0.62)


func rein(s: int) -> Vector3:
	return _grips[0 if s == 1 else 1].global_position


func can_mount(_p: Player) -> bool:
	return rider == null and not puppet


## Onto a jetty beside it, or the bed where that is shallow, or into the water.
func beside(side: int, out := 1.25) -> Vector3:
	var left := Vector3(cos(yaw), 0.0, -sin(yaw))
	var at := global_position + left * out * float(side) + forward() * -0.35
	var top := terrain.lake2_level if terrain else global_position.y
	var bed := terrain.height(at.x, at.z) if terrain else at.y
	at.y = maxf(bed, top - 1.25)
	if is_inside_tree():
		var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * (top + 2.0 - at.y), at, 1, [get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty() and (hit.position as Vector3).y < top + DECK + 0.3:
			at.y = maxf(at.y, (hit.position as Vector3).y)
	return at


## The better side to step out on: the jetty's, or the shallower.
func best_side(now: int) -> int:
	return -now if beside(-now).y > beside(now).y + 0.15 else now


func water_depth(_x: float, _z: float) -> float:
	return 0.0                 # its rider steps into water gladly


func ride_step(delta: float, wish: Vector3, spur: bool) -> void:
	var hard := spur and stamina > 1.0 and wish.length() > 0.2
	var on := wish.length() > 0.12
	var ahead := 0.0
	var aside := 0.0
	if on:
		var off := wrapf(atan2(wish.x, wish.z) - yaw, -PI, PI)
		if absf(off) > 2.5 and speed < 0.6:
			ahead = -0.5             # straight back: back water
			aside = clampf(-wrapf(off - PI, -PI, PI) * -1.2, -0.6, 0.6)
		else:
			ahead = maxf(0.0, cos(off)) * wish.length()
			aside = clampf(off * 1.6, -1.0, 1.0)
	_pulls[0] = lerpf(_pulls[0], clampf(ahead - aside * 0.8, -1.0, 1.0), 1.0 - exp(-5.0 * delta))
	_pulls[1] = lerpf(_pulls[1], clampf(ahead + aside * 0.8, -1.0, 1.0), 1.0 - exp(-5.0 * delta))
	var work := maxf(absf(_pulls[0]), absf(_pulls[1]))
	var was := stroke
	if work > 0.08:
		stroke = fposmod(stroke + delta / (STROKE_HARD if hard else STROKE), 1.0)
		if stroke < was:
			strokes += 1
		if was < 0.06 and stroke >= 0.06:
			_dip()
	elif stroke > 0.02:
		stroke = minf(1.0, stroke + delta / STROKE)      # the oars come up and rest
		if stroke >= 1.0:
			stroke = 0.0
	stamina = clampf(stamina + (-TIRES if hard else REST) * delta, 0.0, max_stamina)
	var bite := maxf(0.0, sin(stroke * TAU)) if work > 0.08 else 0.0
	var push := bite * (PULL_HARD if hard else PULL) * PI * 0.5
	speed += push * 0.5 * (_pulls[0] + _pulls[1]) * delta
	speed -= speed * DRAG * (1.0 + absf(speed) * 0.35) * delta
	var spin: float = (_pulls[1] - _pulls[0]) * 0.5 * TURN * (0.45 + 0.9 * bite)
	yaw_rate = lerpf(yaw_rate, spin, 1.0 - exp(-2.2 * delta))
	yaw = wrapf(yaw + yaw_rate * delta, -PI, PI)
	_go(delta)
	_float(delta)
	_ship(bite)


## Forward as far as there is water, sliding along what it meets.
func _go(delta: float) -> void:
	var way := forward() * speed
	aground = false
	if absf(speed) > 0.01 and terrain:
		var tip := global_position + forward() * (BoatShape.LONG * 0.42) * signf(speed)
		var deep := terrain.lake2_level - terrain.height(tip.x, tip.z)
		if deep < DRAUGHT:
			var slope := terrain.normal(tip.x, tip.z)
			if way.dot(Vector3(slope.x, 0, slope.z)) < 0.0:
				if absf(speed) > 0.7:
					Sfx.play_at(&"impact_wood", tip, -14.0, 0.7)
				speed = move_toward(speed, 0.0, 9.0 * delta)
				way = Vector3.ZERO
				aground = true
	velocity = way
	if is_inside_tree():
		move_and_slide()
		var kept := Vector2(velocity.x, velocity.z).dot(Vector2(forward().x, forward().z))
		if absf(kept) < absf(speed) * 0.6:
			speed = kept
	_wake -= delta
	if absf(speed) > 1.0 and _wake <= 0.0:
		_wake = 0.5
		WaterFx.ring(get_parent(), Vector3(global_position.x, terrain.lake2_level + 0.02, global_position.z) + forward() * 1.8, 0.55, 1.6, 0.16)


## It lies on the water, rocking a little, more under way.
func _float(delta: float) -> void:
	_t += delta
	var y := ground_at(global_position.x, global_position.z, global_position.y)
	global_position.y = lerpf(global_position.y, y, 1.0 - exp(-6.0 * delta))
	var rock := 1.0 + absf(speed) * 0.5
	pitch = sin(_t * 1.3) * 0.010 * rock - sin(stroke * TAU) * 0.012 * absf(_pulls[0] + _pulls[1])
	roll = sin(_t * 0.9 + 1.0) * 0.014 * rock + yaw_rate * 0.05
	rotation.y = yaw
	model.position.y = sin(_t * 1.1) * 0.018
	model.rotation = Vector3(pitch, 0.0, roll)


## The blades: forward through the air, down, back through the water, up.
func _ship(bite: float) -> void:
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		var works := clampf(absf(_pulls[i]), 0.0, 1.0)
		var sweep := cos(stroke * TAU) * 0.48 * works * signf(_pulls[i] if _pulls[i] != 0.0 else 1.0)
		var low := 0.27 if bite > 0.0 and works > 0.08 else lerpf(0.05, -0.02, works)
		var o := _oars[i]
		o.rotation = Vector3(0.0, -sweep * s, lerpf(o.rotation.z * -s, low, 0.25) * -s)


func _dip() -> void:
	for i in 2:
		if absf(_pulls[i]) > 0.15:
			var tip := _oars[i].global_transform * Vector3((BoatShape.OAR - BoatShape.OAR_IN - 0.2) * (1.0 if i == 0 else -1.0), 0, 0)
			WaterFx.ring(get_parent(), Vector3(tip.x, terrain.lake2_level + 0.02, tip.z), 0.3, 1.1, 0.3)
	Sfx.play_at(&"splash", global_position, -19.0, randf_range(1.25, 1.5))


func _physics_process(delta: float) -> void:
	_was_at = SmoothStep.moved(self, _was_at)
	_measure_far()
	if puppet:
		_follow_word(delta)
		if puppet_ridden and absf(speed) > 0.3:
			stroke = fposmod(stroke + delta / STROKE, 1.0)
			_pulls = [1.0, 1.0]
		rotation.y = yaw
		_ship(maxf(0.0, sin(stroke * TAU)) if absf(speed) > 0.3 else 0.0)
		return
	if door:
		door.enabled = rider == null
	if rider == null and far < 220.0:
		speed = move_toward(speed, 0.0, 0.5 * delta)
		_pulls = [0.0, 0.0]
		stroke = 0.0
		_float(delta)
		_ship(0.0)


func hud_state() -> Dictionary:
	var d := super.hud_state()
	d.mode = "Aground" if aground else "Rowing" if maxf(absf(_pulls[0]), absf(_pulls[1])) > 0.1 else "Drifting"
	d.warn = ""
	d.top = 18.0
	d.keys = "Stick to row, sprint to pull harder"
	return d
