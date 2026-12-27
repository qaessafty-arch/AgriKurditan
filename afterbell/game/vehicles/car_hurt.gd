class_name CarHurt
extends Node3D
## What a vehicle suffers and shows (F103): knocks dent the body where they
## land and may put the headlamps out; rounds leave holes, wear the engine
## and let the air out of a tyre, which then drags, grips badly and sits
## low; a worn engine steams, then smokes black, coughs and loses its pull;
## what it runs into at speed is hit. It can be mended with tools (RojanRides
## offers it). Each machine keeps it for its own vehicles.

const DENTS := 8
const DENT_FROM := 4.0         ## m/s of a blow that marks the body
const DARK_FROM := 9.0         ## and one that breaks the lamps, from ahead
const SAG := 0.10              ## metres a flat tyre sits lower
const FLAT_HOLD := 0.62        ## share of its hold a flat tyre keeps
const ROUND := 16.0            ## what a round costs the hull
const ROUND_ENGINE := 38.0     ## and through the bonnet
const TYRE_REACH := 0.52       ## a round this near a wheel's middle is in it
const STEAMS := 0.55           ## of the hull: white steam below this
const SMOKES := 0.30           ## black smoke, a coughing engine
const BLAST_REACH := 7.5
const RUN_OVER := 4.5          ## m/s from which it knocks a body down
const MENDS := 0.40            ## of the hull, each turn of work
const TYRES := ["front right", "front left", "back right", "back left"]

var car: Offroader
var flat: Array[bool] = [false, false, false, false]
var dark := false              ## the headlamps are broken
var dents := PackedVector4Array()    ## where in the model's own space, and how deep
var smoke: GPUParticles3D
var _was := Vector3.ZERO
var _grace := 0.6
var _cough := 0.0
var _cough_in := 3.0
var _looks_t := 0.0
var _met := {}                 ## who was run into -> when they may be again
var _horn_t := 0.0


func setup(p_car: Offroader) -> CarHurt:
	car = p_car
	name = "Hurt"
	_was = car.linear_velocity
	return self


## No blow counts for `secs` (it was put somewhere).
func spare(secs: float) -> void:
	_was = car.linear_velocity
	_grace = maxf(_grace, secs)


func share() -> float:
	return car.health / Offroader.HULL


func step(delta: float, v: float) -> void:
	_horn_t = maxf(0.0, _horn_t - delta)
	_knock(delta)
	if car.driver and absf(v) > RUN_OVER:
		_run_into(v)
	if share() < SMOKES and car.drive.running:
		_cough = maxf(0.0, _cough - delta)
		_cough_in -= delta
		if _cough_in <= 0.0:
			_cough_in = randf_range(1.2, 4.5)
			_cough = randf_range(0.12, 0.3)
			Sfx.play_at(&"car_thump", _bonnet(), -14.0, randf_range(1.5, 1.9))
	_looks_t -= delta
	if _looks_t <= 0.0:
		_looks_t = 0.4
		_smoke_now()


# --- how it drives ------------------------------------------------------------

## Share of its pull the engine has left now.
func pull() -> float:
	if share() >= SMOKES:
		return 1.0
	return 0.15 if _cough > 0.0 else 0.8


func hold_of(i: int) -> float:
	return FLAT_HOLD if flat[i] else 1.0


func sag(i: int) -> float:
	return SAG if flat[i] else 0.0


## What the driver is told, or "".
func word() -> String:
	if flat.has(true):
		return "Flat tyre"
	return "Engine failing" if share() < SMOKES else ("Engine hot" if share() < STEAMS else "")


# --- blows --------------------------------------------------------------------

## A sudden stop of the body is a blow: it costs the hull and shakes the
## driver, by how hard it was.
func _knock(delta: float) -> void:
	var change := car.linear_velocity - _was
	var jolt := change.length()
	_was = car.linear_velocity
	_grace = maxf(0.0, _grace - delta)
	if _grace > 0.0 or jolt < 3.4 or car.get_contact_count() == 0:
		return
	_grace = 0.35
	struck(jolt, change / jolt)


## A blow of `jolt` m/s that pushed the car along `way`.
func struck(jolt: float, way: Vector3) -> void:
	car.knocks += 1
	car.damage((jolt - 2.4) * 34.0)
	Sfx.play_at(&"car_crash" if jolt > 6.0 else &"car_thump", car.global_position, clampf(-10.0 + jolt, -8.0, 3.0))
	var from := car.global_basis.inverse() * -way      # the side it came from
	if jolt > DENT_FROM and absf(from.y) < 0.8:
		dent(from, clampf((jolt - 2.0) * 0.022, 0.04, 0.24))
	if jolt > DARK_FROM and from.z < -0.5 and not dark:
		dark = true
		car.set_lamps(car.lamps)
	if car.driver:
		Events.camera_shake_requested.emit(clampf(jolt * 0.05, 0.1, 0.6))
		Events.haptic_requested.emit("heavy")
		if jolt > 9.0:
			car.driver.stats.damage((jolt - 9.0) * 4.0, true)


## Pushes the body in on the side `from` (the car's own space, -Z ahead).
func dent(from: Vector3, deep: float) -> void:
	var half: Vector3 = (car.def().body as Vector3) * 0.5
	var flat_way := Vector2(from.x, from.z).normalized()
	var k := minf(half.x / maxf(absf(flat_way.x), 0.001), half.z / maxf(absf(flat_way.y), 0.001))
	var at := Vector3(flat_way.x * k, randf_range(0.10, 0.35), flat_way.y * k)
	if absf(at.z) >= half.z - 0.01:
		at.x = clampf(at.x + randf_range(-0.5, 0.5), -half.x + 0.1, half.x - 0.1)
	# the model's nose is +Z and it stands `ride` lower
	var d := Vector4(-at.x, at.y + car.ride, -at.z, deep)
	if dents.size() < DENTS:
		dents.append(d)
	else:
		dents[randi() % DENTS] = d
	_show_dents()


func _show_dents() -> void:
	var all := dents.duplicate()
	all.resize(DENTS)
	for id: String in ["paint", "plastic", "black", "steel", "chrome", "headlamp", "taillamp", "amber", "reverse", "tow", "wood"]:
		if car._mats.has(id):
			car._mats[id].set_shader_parameter("dents", all)
			car._mats[id].set_shader_parameter("dented", dents.size())


## A round struck the vehicle at `at` in the world.
func shot(at: Vector3) -> void:
	if car.puppet:
		return
	for i in car.wheels.size():
		if car.wheels[i].global_position.distance_to(at) < TYRE_REACH:
			burst(i)
			return
	var p := car.global_transform.affine_inverse() * at
	car.damage(ROUND_ENGINE if p.z < -0.85 and p.y < 0.75 else ROUND)
	if p.z < -(car.def().body as Vector3).z * 0.5 + 0.25 and absf(p.x) > 0.45 and p.y > -0.05 and not dark and randf() < 0.5:
		dark = true
		car.set_lamps(car.lamps)


## A grenade near it: thrown aside, dented, its near tyres gone.
func blast(at: Vector3) -> void:
	if car.puppet or car.freeze:
		return
	var way := car.global_position - at
	var d := way.length()
	if d > BLAST_REACH:
		return
	var k := 1.0 - d / BLAST_REACH
	car.damage(620.0 * k)
	way = (way.normalized() + Vector3.UP * 0.6).normalized()
	_grace = maxf(_grace, 0.3)
	car.sleeping = false
	car.apply_impulse(way * car.mass * 5.5 * k, (at - car.global_position).limit_length(1.0))
	var from := car.global_basis.inverse() * (at - car.global_position).normalized()
	from.y = 0.0
	if from.length() > 0.1:
		dent(from, 0.06 + 0.16 * k)
	for i in car.wheels.size():
		if car.wheels[i].global_position.distance_to(at) < 2.2:
			burst(i)


func burst(i: int) -> void:
	if flat[i]:
		return
	flat[i] = true
	Sfx.play_at(&"tyre_burst", car.wheels[i].global_position, 0.0)
	if car.driver:
		Events.toast_requested.emit("The %s tyre is flat" % TYRES[i])


# --- mending ------------------------------------------------------------------

func needs_mending() -> bool:
	return not car.puppet and not car.wreck and (share() < 0.97 or flat.has(true) or dark or not dents.is_empty())


## One turn of work: a tyre first, then the engine and the body. What was done.
func mend() -> String:
	var i := flat.find(true)
	if i >= 0:
		flat[i] = false
		return "The %s tyre is changed" % TYRES[i]
	car.health = minf(Offroader.HULL, car.health + Offroader.HULL * MENDS)
	dents = dents.slice(0, dents.size() / 2)
	if share() >= 0.97:
		dents = PackedVector4Array()
		dark = false
	_show_dents()
	_smoke_now()
	return "As good as new" if share() >= 0.97 else "Mended to %d%%" % roundi(share() * 100.0)


# --- smoke --------------------------------------------------------------------

func _bonnet() -> Vector3:
	return car.global_transform * _bonnet_here()


func _bonnet_here() -> Vector3:
	return Vector3(0.0, 0.42 + float(car.def().get("lift", 0.0)), -(car.def().body as Vector3).z * 0.5 + 0.55)


func _smoke_now() -> void:
	var s := share()
	var on := s < STEAMS and (car.drive.running or s <= 0.0) and not car.puppet
	if smoke == null:
		if not on:
			return
		smoke = _smoker()
	smoke.emitting = on
	if on:
		var black := 1.0 - smoothstep(0.12, SMOKES + 0.04, s)
		var c := Color(0.80, 0.81, 0.82).lerp(Color(0.06, 0.055, 0.05), black)
		c.a = lerpf(0.35, 0.95, black)
		(smoke.process_material as ParticleProcessMaterial).color = c
		smoke.amount_ratio = lerpf(0.35, 1.0, black)


func _smoker() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.position = _bonnet_here()
	p.amount = maxi(10, int(26 * Settings.quality_value(0.5, 1.0, 1.4)))
	p.lifetime = 2.6
	p.local_coords = false
	p.fixed_fps = 30
	p.visibility_aabb = AABB(Vector3(-25, -4, -25), Vector3(50, 25, 50))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(0.45, 0.03, 0.25)
	m.direction = Vector3.UP
	m.spread = 16.0
	m.initial_velocity_min = 0.7
	m.initial_velocity_max = 1.6
	m.inherit_velocity_ratio = 0.35
	m.gravity = Vector3(Weather.WIND_DIR.x * 0.6, 0.9, Weather.WIND_DIR.y * 0.6)
	m.angle_min = -180.0
	m.angle_max = 180.0
	m.scale_min = 0.45
	m.scale_max = 0.9
	m.scale_curve = WheelSpray._grow([[0.0, 0.4], [0.3, 1.3], [1.0, 2.9]])
	m.color_ramp = WheelSpray._ramp([[0.0, 0.0], [0.08, 0.6], [0.5, 0.3], [1.0, 0.0]])
	p.process_material = m
	p.draw_pass_1 = WheelSpray._quad(WheelSpray._dust_mat(WheelSpray.cloud()), 1.0)
	add_child(p)
	return p


# --- what it meets --------------------------------------------------------------

## Game and foes in the way of the bumper are struck. Never a friend.
func _run_into(v: float) -> void:
	var half: Vector3 = (car.def().body as Vector3) * 0.5
	var back := car.global_transform.affine_inverse()
	var now := Time.get_ticks_msec()
	for n: Node in get_tree().get_nodes_in_group(PlayerCombat.COMBATANT_GROUP):
		var b := n as Node3D
		if b == null or b == car.driver or b is RemotePlayer or b is Player or not b.is_inside_tree() or not b.has_method(&"take_hit"):
			continue
		if b.global_position.distance_squared_to(car.global_position) > 36.0 or int(_met.get(b.get_instance_id(), 0)) > now:
			continue
		if b.get(&"team") == car.driver.team or b.has_method(&"is_alive") and not b.call(&"is_alive"):
			continue
		var p := back * b.global_position
		if absf(p.x) > half.x + 0.3 or absf(p.z) > half.z + 0.5 or signf(p.z) != -signf(v) or absf(p.y) > 1.6:
			continue
		if _met.size() > 40:
			_met.clear()
		_met[b.get_instance_id()] = now + 900
		var hit := Hit.make(blow_of(v), Hit.Kind.HEAVY, car.driver, car.linear_velocity.normalized() * minf(absf(v) * 0.6, 9.0), 1.0)
		hit.point = b.global_position + Vector3.UP * 0.8
		b.call(&"take_hit", hit)
		car.damage(absf(v) * 1.5)
		if jolt_felt(v):
			Events.camera_shake_requested.emit(0.25)
		Sfx.play_at(&"car_thump", b.global_position, -5.0, 0.8)


static func jolt_felt(v: float) -> bool:
	return absf(v) > 6.0


## What being run into at `v` m/s costs a body.
static func blow_of(v: float) -> float:
	return clampf((absf(v) - 3.0) * 13.0, 0.0, 200.0)


# --- the horn --------------------------------------------------------------------

## Flocks and game make way for it.
func horn() -> void:
	if _horn_t > 0.0:
		return
	_horn_t = 0.55
	Sfx.play_at(&"car_horn", car.global_position, 0.0, 0.82 if car.kind == "truck" else 1.0)
	for n: Node in get_tree().get_nodes_in_group(&"rojan_ears"):
		if n is RojanAnimal or n is RojanFlocks:
			n.call(&"heard_shot", car.driver, car.global_position, 55.0)
