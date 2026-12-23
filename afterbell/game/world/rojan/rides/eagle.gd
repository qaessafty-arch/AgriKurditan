class_name RojanEagle
extends RideMount
## The giant eagle of the Rojan map (docs/ROJAN.md, F47): walks, takes off,
## flies, glides, dives, lands and rests, with a rider or on its own.
##
## In the saddle the stick says where to go, relative to the camera, as on
## the horse. JUMP takes off, and held in the air climbs; CROUCH held dives;
## SPRINT beats harder for speed; DODGE lands, or in a landing goes round
## again. With the stick let go it glides, sinking a little and getting its
## breath back.
##
## Flight keeps its momentum: thrust from the beats, drag by the square of
## the speed, height traded for speed along the way it points. It turns by
## banking. It will only come down on ground it can stand on.

const DIR := "res://assets/mounts/eagle"
const WALK := 1.7
const RUN := 4.6
const CRUISE := 16.0
const FAST := 25.0
const TOP := 38.0
const STALL := 7.5
const G := 9.8
const DRAG := 0.0037           ## glides about 12 m for each it sinks
const MAX_BANK := 1.0
const CEILING := 260.0         ## metres over the land it will climb to
const TAKEOFF_COST := 12.0
const CLIMB_COST := 5.0
const FAST_COST := 6.0
const CRUISE_COST := 0.7
const REGEN := 5.0
const CROUCH_TIME := 0.5       ## of the take-off: gathering itself
const LEAVE_TIME := 1.7        ## and when it is flying
const SLOPE := 0.55            ## steepest ground it stands on (metres a metre)
const DOWN_TIME := 40.0
const CALL_FAR := 1500.0

var pose := EaglePose.new()
var gamma := 0.0               ## the way it goes: radians above level
var bank := 0.0
var up_held := false
var down_held := false
var boosting := false
var beats := 0
var landings := 0
var crashes := 0
var refused := ""
var caller: Node3D
var down_t := 0.0              ## seconds it lies, worn out
var height := 0.0              ## over what is under it

var _phase_t := 0.0
var _vy := 0.0
var _bout := 0.0               ## beats and glides by turns when cruising
var _beating := true
var _hover := 0.0
var _idle := 0.0
var _look_t := 0.0
var _still := 0.0
var _wind: AudioStreamPlayer3D
var _rng := RandomNumberGenerator.new()
var _warned := 0.0


static func files() -> Array:
	return [DIR + "/eagle.glb", DIR + "/T_Eagle_Plumes.webp"]


func _init() -> void:
	kind = "eagle"
	title = "Giant eagle"
	medium = "air"
	max_health = 260.0
	health = max_health


func _ready() -> void:
	_rng.seed = hash(name)
	add_to_group(&"rojan_ride")
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	collision_layer = 4
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.6
	cap.height = 2.9
	cs.shape = cap
	cs.basis = Basis(Vector3.RIGHT, PI * 0.5)
	cs.position = Vector3(0.0, 1.95, 0.1)
	add_child(cs)
	_build()
	if not puppet:
		door = Interactable.create("Ride", 2.4)
		add_child(door)
		door.interacted.connect(func(p: Player) -> void: p.saddle.get_on(self))


func _build() -> void:
	var ps := load(files()[0]) as PackedScene
	if ps == null:
		push_error("RojanEagle: no model")
		return
	model = ps.instantiate() as Node3D
	model.name = "Model"
	add_child(model)
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		# colour and tint are the model's own; the feathers' shape and bars
		# come from one texture
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.roughness = 0.6
		if String(mi.name).begins_with("Plumes"):
			m.albedo_texture = load(files()[1])
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			m.alpha_scissor_threshold = 0.36
			m.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.albedo_color = Color(1.35, 1.3, 1.25)
			m.roughness = 0.74
			m.metallic_specular = 0.3
		mi.material_override = m
		mi.visibility_range_end = 700.0
		mi.extra_cull_margin = 4.0
	pose.setup(skeleton, hash(name))
	pose.beat_down.connect(_on_beat)
	pose.step_down.connect(func(_s: int) -> void:
		if far < 40.0:
			Sfx.play_at(&"hoof_soft", global_position, -20.0, 0.7))
	_wind = AudioStreamPlayer3D.new()
	_wind.stream = Sfx.stream(&"amb_wind")
	_wind.volume_db = -60.0
	_wind.max_distance = 60.0
	_wind.position = Vector3(0, 2.6, 0.6)
	add_child(_wind)


func _on_beat(power: float) -> void:
	beats += 1
	if far < 160.0:
		Sfx.play_at(&"wing_flap", global_position + Vector3.UP * 2.0, lerpf(-14.0, -4.0, power), _rng.randf_range(0.9, 1.05))
	if phase == "takeoff" or (phase == "landing" and height < 3.0):
		if is_inside_tree() and far < 60.0:
			VFX.dust(get_parent(), global_position - Vector3.UP * (height - 0.1), 1.6, Color(0.55, 0.49, 0.38))


# --- the rider's places -------------------------------------------------

func _carried(bone: String, at: Vector3) -> Vector3:
	return skeleton.global_transform * pose.carried(bone, at)


func seat() -> Transform3D:
	return Transform3D(skeleton.global_basis.orthonormalized() * pose.tilt_of("chest"), _carried("chest", Vector3(0.0, 2.56, 0.66)))


func stirrup(side: int) -> Vector3:
	return _carried("chest", Vector3(0.57 * side, 1.80, 0.74))


func rein(side: int) -> Vector3:
	return _carried("chest", Vector3(0.10 * side, 2.70, 1.06))


func beside(side: int, out := 0.85) -> Vector3:
	var left := Vector3(cos(yaw), 0.0, -sin(yaw))
	var at := global_position + left * (out + 0.35) * float(side) + forward() * 0.66
	at.y = ground_at(at.x, at.z, global_position.y)
	return at


func can_mount(p: Player) -> bool:
	return super.can_mount(p) and down_t <= 0.0


func flying() -> bool:
	return phase != "ground"


# --- the controls ---------------------------------------------------------

func ride_step(delta: float, wish: Vector3, spur: bool) -> void:
	coming = false
	_still = 0.0
	var hands := rider != null and rider.input_enabled and rider.saddle.riding()
	up_held = hands and Input.is_action_pressed(InputActions.JUMP)
	down_held = hands and Input.is_action_pressed(InputActions.CROUCH)
	_fly_or_walk(delta, wish, spur)


func ride_input(event: InputEvent) -> void:
	if event.is_action_pressed(InputActions.JUMP):
		if phase == "ground":
			take_off()
		elif phase == "landing":
			_go_round()
	elif event.is_action_pressed(InputActions.DODGE):
		if phase == "landing":
			_go_round()
		elif phase == "air":
			land()


func _fly_or_walk(delta: float, wish: Vector3, spur: bool) -> void:
	_phase_t += delta
	_warned = maxf(0.0, _warned - delta)
	match phase:
		"ground": _on_foot(delta, wish, spur)
		"takeoff": _leave(delta, wish)
		"air": _fly(delta, wish, spur)
		"landing": _come_down(delta, wish)


func _to_phase(p: String) -> void:
	_phase_t = 0.0
	_set_phase(p)


# --- on foot -----------------------------------------------------------------

func _on_foot(delta: float, wish: Vector3, spur: bool) -> void:
	refused = ""
	var mag := minf(wish.length(), 1.0)
	var way := Vector3(wish.x, 0.0, wish.z).normalized() if mag > 0.08 else forward()
	var off := forward().signed_angle_to(way, Vector3.UP)
	var want := 0.0 if mag < 0.08 or down_t > 0.0 else (RUN if spur else WALK * clampf(mag * 1.3, 0.4, 1.0)) * clampf(cos(off) * 1.2, 0.1, 1.0)
	yaw_rate = lerpf(yaw_rate, clampf(off * 3.0, -1.7, 1.7) if mag > 0.08 else 0.0, 1.0 - exp(-7.0 * delta))
	yaw = wrapf(yaw + yaw_rate * delta, -PI, PI)
	if want > 0.0:
		var p := global_position + forward() * 1.8
		var climb := (ground_at(p.x, p.z, global_position.y + 1.0) - global_position.y) / 1.8
		if climb > 0.8 or climb < -1.2:
			want = 0.0
			refused = "Too steep to walk: take off"
		elif water_depth(p.x, p.z) > 0.7:
			want = 0.0
			refused = "Too deep to walk: take off"
		elif _clear_ahead(forward(), 1.6) < 1.4:
			want = 0.0
			refused = "Blocked"
	speed = move_toward(speed, want, (4.0 if want > speed else 7.0) * delta)
	velocity = forward() * speed
	var was := global_position
	move_and_slide()
	if speed > 1.0 and was.distance_to(global_position) < speed * delta * 0.3:
		speed = 0.0
	var g := ground_at(global_position.x, global_position.z, global_position.y)
	global_position.y = lerpf(global_position.y, g, 1.0 - exp(-14.0 * delta))
	height = 0.0
	var f := forward()
	var slope := (ground_at(was.x + f.x, was.z + f.z, was.y) - ground_at(was.x - f.x, was.z - f.z, was.y)) * 0.5
	var k := 1.0 - exp(-6.0 * delta)
	pitch = lerpf(pitch, clampf(-atan(slope) * 0.5, -0.3, 0.3), k)
	roll = lerpf(roll, 0.0, k)
	bank = 0.0
	stamina = minf(max_stamina, stamina + REGEN * 1.6 * delta)


func take_off() -> bool:
	if phase != "ground" or down_t > 0.0 or not is_alive():
		return false
	if stamina < TAKEOFF_COST:
		_say("The eagle is too tired to fly")
		return false
	if not _room_above():
		_say("No room to spread its wings")
		return false
	stamina -= TAKEOFF_COST
	refused = ""
	_to_phase("takeoff")
	return true


## Open sky over it and ahead.
func _room_above() -> bool:
	return open_sky(global_position)


func open_sky(at: Vector3) -> bool:
	if not is_inside_tree():
		return true
	var from := at + Vector3.UP * 2.4
	var space := get_world_3d().direct_space_state
	for to: Vector3 in [Vector3.UP * 9.0, forward() * 7.0 + Vector3.UP * 5.0]:
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + to, 1, [get_rid()])).is_empty():
			return false
	return true


## Gathers itself, springs, and beats hard until it is flying.
func _leave(delta: float, wish: Vector3) -> void:
	if _phase_t < CROUCH_TIME:
		speed = move_toward(speed, 0.0, 6.0 * delta)
		_vy = 5.2
		return
	if _phase_t - delta < CROUCH_TIME:
		speed = maxf(speed, 5.0)
		Events.camera_shake_requested.emit(0.06 if rider else 0.0)
	speed = move_toward(speed, 11.0, 5.5 * delta)
	_vy = move_toward(_vy, 4.2, 3.0 * delta)
	_bank_to(delta, wish, 0.4)
	velocity = forward() * speed + Vector3.UP * _vy
	move_and_slide()
	_measure_height()
	pitch = lerpf(pitch, -0.42, 1.0 - exp(-5.0 * delta))
	if _phase_t > LEAVE_TIME:
		speed = maxf(9.0, velocity.length())
		gamma = 0.35
		_bout = 3.0
		_beating = true
		_to_phase("air")


# --- in the air ---------------------------------------------------------------

func _fly(delta: float, wish: Vector3, spur: bool) -> void:
	refused = ""
	var mag := minf(wish.length(), 1.0)
	var tired := stamina <= 0.5
	boosting = spur and not tired and not down_held
	# where it would point
	var want := 0.0
	var thrust := 0.0
	if down_held:
		want = -0.95
	elif up_held and not tired:
		want = 0.52
		thrust = 5.8
		stamina -= CLIMB_COST * delta
	elif mag > 0.08 or boosting:
		if tired:
			want = -0.10
		else:
			var goal := FAST if boosting else CRUISE
			thrust = clampf((goal - speed) * 1.4 + DRAG * goal * goal, 0.0, 4.4 if boosting else 2.6)
			stamina -= (FAST_COST if boosting else CRUISE_COST) * delta
	else:
		want = -0.085
	if thrust <= 0.0 or (mag <= 0.08 and not up_held and not boosting):
		stamina += REGEN * (1.0 if not down_held else 0.6) * delta
	stamina = clampf(stamina, 0.0, max_stamina)
	if tired and up_held:
		refused = "Tired: let it glide"
	# too slow to hold itself up, the nose falls
	if speed < STALL:
		want = minf(want, lerpf(-0.6, 0.1, clampf(speed / STALL, 0.0, 1.0)))
	want = _mind_the_land(delta, want)
	var room := CEILING - height
	if room < 30.0:
		want = minf(want, room / 60.0)
		if up_held:
			refused = "As high as it will go"
	var agile := clampf(speed / 14.0, 0.45, 1.3)
	gamma = move_toward(gamma, want, clampf(absf(want - gamma) * 2.2, 0.05, 1.25) * agile * delta)
	var drag := DRAG * speed * speed * (1.0 + bank * bank * 0.5)
	if speed > TOP - 4.0:
		drag += (speed - TOP + 4.0) * 2.5
	speed = clampf(speed + (thrust - drag - G * sin(gamma)) * delta, 3.0, TOP)
	_bank_to(delta, wish if mag > 0.08 else Vector3.ZERO, MAX_BANK)
	_move_through()
	pitch = lerpf(pitch, -gamma - 0.10 * clampf((14.0 - speed) / 7.0, 0.0, 1.0), 1.0 - exp(-7.0 * delta))
	# steady flight is some beats, then a glide
	_bout -= delta
	if _bout <= 0.0:
		_beating = not _beating
		_bout = _rng.randf_range(3.0, 5.5) if _beating else _rng.randf_range(1.6, 3.2)
	if thrust > 2.0:
		_beating = true
		_bout = maxf(_bout, 0.8)
	pose.beat = 0.0 if thrust <= 0.0 or not _beating else clampf(0.42 + thrust * 0.11, 0.0, 1.0)


## Leans into a turn towards `wish`, and turns by the lean.
func _bank_to(delta: float, wish: Vector3, most: float) -> void:
	var to := 0.0
	if wish.length() > 0.08:
		var off := forward().signed_angle_to(Vector3(wish.x, 0.0, wish.z).normalized(), Vector3.UP)
		to = clampf(off * 1.5, -most, most)
	var was := bank
	bank = lerpf(bank, to, 1.0 - exp(-2.6 * delta))
	pose.bank_rate = lerpf(pose.bank_rate, (bank - was) / maxf(delta, 0.001), 1.0 - exp(-8.0 * delta))
	yaw_rate = G * tan(bank) / maxf(speed, 7.0)
	yaw = wrapf(yaw + yaw_rate * delta, -PI, PI)
	roll = -bank


## Pulls up before rising ground, and turns back at the edge of the map.
func _mind_the_land(delta: float, want: float) -> float:
	var p := global_position
	var edge := RojanTerrain.HALF - 90.0
	if terrain and maxf(absf(p.x), absf(p.z)) > edge:
		var home := Vector3(-p.x, 0.0, -p.z)
		if forward().dot(home) < 0.0:
			_bank_to(delta, home.normalized(), MAX_BANK)
			refused = "The land ends here"
	if terrain == null:
		return want
	var need := -INF
	for t: float in [0.7, 1.5, 2.6]:
		var d := speed * t
		var q := p + forward() * d
		need = maxf(need, atan2(terrain.height(q.x, q.z) + 5.0 - p.y, d))
	# held in a dive it comes down to skim the ground
	if need > want and height > 1.0:
		if need > 0.75 and _warned <= 0.0:
			refused = "Rock ahead"
		return minf(need, 0.9)
	return want


func _move_through() -> void:
	velocity = Vector3(forward().x * cos(gamma), sin(gamma), forward().z * cos(gamma)) * speed
	var was := velocity
	move_and_slide()
	if get_slide_collision_count() > 0:
		var n := get_slide_collision(0).get_normal()
		_struck(-was.dot(n), n)
	_measure_height()
	if height < 0.25:
		var g := global_position.y - height
		global_position.y = g + 0.25
		height = 0.25
		var into := -was.dot(_land_normal())
		if into > 7.0:
			_struck(into, _land_normal())
		gamma = maxf(gamma, 0.12)
	if not global_position.is_finite():
		global_position = Vector3.ZERO


## It flew into something: hurt by how hard, and turned off it.
func _struck(into: float, n: Vector3) -> void:
	if into < 3.0 or _warned > 0.0:
		return
	_warned = 0.8
	crashes += 1
	speed = maxf(6.0, speed * 0.55)
	gamma = maxf(gamma, 0.15)
	var out := (forward() + Vector3(n.x, 0.0, n.z) * 1.4)
	if Vector2(out.x, out.z).length() > 0.1:
		yaw = atan2(out.x, out.z)
	Events.camera_shake_requested.emit(clampf(into * 0.03, 0.1, 0.6) if rider else 0.0)
	Sfx.play_at(&"car_thump", global_position, -4.0)
	hurt(maxf(0.0, into - 6.0) * 5.0)


func _land_normal() -> Vector3:
	return terrain.normal(global_position.x, global_position.z) if terrain else Vector3.UP


## What is under it: the land, water's top, or a roof.
func _measure_height() -> void:
	var p := global_position
	var g := terrain.height(p.x, p.z) if terrain else 0.0
	g += water_depth(p.x, p.z)
	if height < 60.0 and is_inside_tree():
		var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.0, Vector3(p.x, minf(g, p.y) - 0.5, p.z), 1, [get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			g = maxf(g, (hit.position as Vector3).y)
	height = p.y - g


# --- coming down --------------------------------------------------------------

## Whether it could stand at a place: "" or why not.
func unfit(at: Vector3) -> String:
	if water_depth(at.x, at.z) > 0.35:
		return "Water below"
	var g := ground_at(at.x, at.z, at.y)
	for d: Vector2 in [Vector2(1.4, 0), Vector2(-1.4, 0), Vector2(0, 1.6), Vector2(0, -1.6)]:
		if absf(ground_at(at.x + d.x, at.z + d.y, maxf(g, at.y)) - g) > SLOPE * 1.5:
			return "Too steep to land"
	if is_inside_tree():
		var shape := SphereShape3D.new()
		shape.radius = 0.9
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = shape
		q.transform.origin = Vector3(at.x, g + 1.9, at.z)
		q.collision_mask = 1
		q.exclude = [get_rid()]
		if not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
			return "No room to land"
	return ""


func land() -> bool:
	if phase != "air":
		return false
	_hover = 0.0
	_to_phase("landing")
	return true


func _go_round() -> void:
	gamma = 0.2
	speed = maxf(speed, 8.0)
	_beating = true
	_bout = 3.0
	_to_phase("air")


## Down in a slowing glide, wings raised at the last, feet first. Over
## ground it cannot stand on it keeps a few metres up and goes on.
func _come_down(delta: float, wish: Vector3) -> void:
	var here := Vector3(global_position.x, global_position.y - height, global_position.z)
	var ahead := here + forward() * clampf(speed * 0.5, 0.0, 4.0)
	ahead.y = here.y
	refused = unfit(ahead) if height < 14.0 else ""
	# fast and high it flies down; near the ground it hangs on its wings
	var near := clampf(height / 16.0, 0.0, 1.0)
	var to_speed := lerpf(2.4, 15.0, near)
	speed = move_toward(speed, to_speed, (6.5 if speed > to_speed else 3.0) * delta)
	var sink := lerpf(-1.5, -0.42 * maxf(speed, 8.0), clampf((height - 2.0) / 12.0, 0.0, 1.0))
	if refused != "" and height < 4.5:
		sink = clampf((3.5 - height) * 1.2, -1.0, 1.6)
		speed = maxf(speed, 4.0)
		_hover += delta
		stamina = maxf(0.0, stamina - 1.5 * delta)
		if _hover > 7.0:
			_say("Nowhere to land here")
			_go_round()
			return
	_vy = lerpf(_vy if _phase_t > 0.05 else velocity.y, sink, 1.0 - exp(-3.0 * delta))
	_bank_to(delta, wish, 0.55)
	velocity = forward() * speed + Vector3.UP * _vy
	move_and_slide()
	_measure_height()
	gamma = atan2(_vy, maxf(speed, 1.0))
	pitch = lerpf(pitch, lerpf(-0.12, clampf(-gamma * 0.8, -0.2, 0.5), near), 1.0 - exp(-4.0 * delta))
	if height < 0.12 and refused == "":
		global_position.y -= height
		landings += 1
		_to_phase("ground")
		speed = minf(speed, WALK)
		Sfx.play_at(&"hoof_soft", global_position, -6.0, 0.8)
		Events.camera_shake_requested.emit(0.08 if rider else 0.0)
		if not is_alive():
			_lie_down()


# --- wounds -------------------------------------------------------------------

func hurt(amount: float) -> void:
	super.hurt(amount)
	if amount > 10.0:
		pose.cry = 1.0
		Sfx.play_at(&"eagle_cry", global_position + Vector3.UP * 2.5, -2.0, _rng.randf_range(0.85, 0.95))


## Spent in the air, it comes down first; the rider is never dropped.
func _give_out() -> void:
	coming = false
	if phase == "ground":
		_lie_down()
	elif phase != "landing":
		_to_phase("landing")
		_say("The eagle can fly no further")


func _lie_down() -> void:
	down_t = DOWN_TIME
	speed = 0.0
	if rider:
		rider.saddle.throw_off()


func _say(words: String) -> void:
	if rider:
		Events.toast_requested.emit(words)


# --- on its own ------------------------------------------------------------------

## Whistled for: it flies to `who`, over anything between.
func call_to(who: Node3D) -> bool:
	if coming or rider or puppet or not is_alive() or down_t > 0.0 or global_position.distance_to(who.global_position) > CALL_FAR:
		return false
	caller = who
	coming = true
	_still = 0.0
	pose.cry = 1.0
	Sfx.play_at(&"eagle_cry", global_position + Vector3.UP * 2.5, 2.0)
	return true


func _off_duty(delta: float) -> void:
	health = minf(max_health, health + 1.0 * delta) if is_alive() else health
	up_held = false
	down_held = false
	var wish := Vector3.ZERO
	if coming and is_instance_valid(caller):
		var to := caller.global_position - global_position
		var flat := Vector2(to.x, to.z).length()
		wish = Vector3(to.x, 0.0, to.z).normalized()
		if phase == "ground":
			if flat < 9.0:
				coming = flat > 5.0
				wish = wish if coming else Vector3.ZERO
			elif not take_off():
				coming = stamina < TAKEOFF_COST
				wish = Vector3.ZERO
		elif phase == "air":
			up_held = height < 18.0 or to.y > -6.0 and flat > 60.0
			if flat < 26.0 + maxf(0.0, height) * 1.2 and forward().dot(wish) > 0.5 and _phase_t > 2.0:
				land()
		elif phase == "landing" and flat < 7.0:
			wish = forward()      # not onto their head
	elif phase == "air":
		land()
	if phase == "ground" and wish == Vector3.ZERO:
		_still += delta
	_fly_or_walk(delta, wish, false)


func _physics_process(delta: float) -> void:
	if down_t > 0.0:
		down_t -= delta
		if down_t <= 0.0:
			health = max_health * 0.4
	hurt_t = maxf(0.0, hurt_t - delta)
	if puppet:
		_follow_word(delta)
		bank = -roll
		gamma = -pitch
		_phase_t += delta
		height = global_position.y - (terrain.height(global_position.x, global_position.z) if terrain else 0.0)
	elif rider == null:
		_off_duty(delta)
	if door:
		door.enabled = rider == null and phase == "ground" and down_t <= 0.0
	_measure_far()
	_show(delta)


## Turns the state into the pose.
func _show(delta: float) -> void:
	rotation = Vector3(pitch, yaw, roll)
	if model == null:
		return
	var aloft := phase != "ground" and not (phase == "takeoff" and _phase_t < CROUCH_TIME)
	pose.air = 1.0 if aloft else 0.0
	pose.nose = pitch
	pose.bank = bank
	pose.walk = speed if phase == "ground" else 0.0
	pose.brake = 0.0
	pose.sit = 0.0
	pose.rate = 1.05
	match phase:
		"ground":
			pose.beat = 0.0
			pose.fold = 1.0 if speed < 3.0 else 0.72
			var getting := rider != null and rider.saddle.state != "on"
			pose.sit = 1.0 if getting or down_t > 0.0 or _still > 25.0 else 0.0
		"takeoff":
			pose.fold = 0.0
			pose.sit = 0.5 if _phase_t < CROUCH_TIME else 0.0
			pose.beat = 0.0 if _phase_t < CROUCH_TIME * 0.7 else 1.0
			pose.rate = 1.75
			if _phase_t < CROUCH_TIME:
				pose.cycle = 0.02          # wings up, ready
				pose.brake = 0.5
		"air":
			pose.fold = clampf((speed - 20.0) / 22.0, 0.0, 0.5) if pose.beat < 0.1 else 0.0
			if down_held:
				pose.fold = 0.52
				pose.beat = 0.0
			pose.rate = 0.95 + pose.beat * 0.55
			if puppet:
				pose.beat = 0.55 if gamma > -0.05 and pitch < 0.05 else 0.0
		"landing":
			pose.fold = 0.0
			var low := 1.0 - clampf((height - 3.0) / 6.0, 0.0, 1.0)
			pose.brake = low
			pose.beat = 0.75 * low
			pose.rate = 1.5
	_mind(delta)
	if far < 50.0 and phase == "ground" and terrain:
		var left := Vector3(cos(yaw), 0.0, -sin(yaw)) * 0.37
		for i in 2:
			var q := global_position + left * (1.0 if i == 0 else -1.0) + forward() * pose.feet[i].z
			pose.foot_y[i] = clampf(ground_at(q.x, q.z, global_position.y) - global_position.y, -0.35, 0.35)
	pose.step(delta)
	pose.wind = clampf(speed / 30.0, 0.0, 1.0) if aloft else 0.0
	var windy := aloft and far < 60.0
	if windy != _wind.playing and _wind.stream:
		_wind.playing = windy
	if windy:
		_wind.volume_db = lerpf(-34.0, -5.0, clampf(speed / 34.0, 0.0, 1.0))
		_wind.pitch_scale = lerpf(0.8, 1.5, clampf(speed / 38.0, 0.0, 1.0))


## Where it looks, and what it does with its bill.
func _mind(delta: float) -> void:
	pose.cry = move_toward(pose.cry, 0.0, delta * 0.9)
	_look_t -= delta
	_idle += delta
	if _look_t > 0.0:
		return
	_look_t = _rng.randf_range(0.7, 2.6)
	pose.preen = 0.0
	if phase == "ground" and speed < 0.5:
		pose.look = Vector2(_rng.randf_range(-1.1, 1.1), _rng.randf_range(-0.15, 0.25))
		if rider == null and _rng.randf() < 0.10:
			pose.preen = 1.0
			_look_t = 3.0
	else:
		pose.look = Vector2(clampf(yaw_rate * 0.6, -0.5, 0.5), 0.0)


func hud_state() -> Dictionary:
	var d := super.hud_state()
	d.warn = refused
	d.tired = stamina < 15.0
	d.altitude = maxf(0.0, height)
	d.heading = rad_to_deg(atan2(forward().x, -forward().z))
	var dive := phase == "air" and down_held
	var glide := phase == "air" and pose.beat < 0.1 and not dive
	d.mode = {"ground": "Walking" if speed > 0.3 else "Standing", "takeoff": "Taking off", "landing": "Landing",
		"air": "Diving" if dive else ("Gliding" if glide else ("Climbing" if gamma > 0.15 else "Flying"))}[phase]
	d.chips = [["Glide", glide], ["Boost", boosting and phase == "air"], ["Dive", dive], ["Land", phase == "landing"]]
	if phase == "ground":
		d.words = {"jump": "FLY", "sprint": "RUN"}
	elif phase == "landing":
		d.words = {"jump": "CLIMB", "dodge": "GO ROUND"}
	else:
		d.words = {"jump": "CLIMB", "dodge": "LAND", "sprint": "BOOST", "crouch": "DIVE"}
	return d
