class_name RojanHorse
extends RideMount
## The horse at the forward base (docs/ROJAN.md, F47).
##
## In the saddle the stick says where to go, relative to the camera: pushed
## a little it walks, half way it trots, all the way it canters, and SPRINT
## held gallops while its stamina lasts. DODGE holds it to a slower gait
## (keyboards have no half stick). It turns at a horse's rate, slower the
## faster it goes; it takes hills slower, refuses walls, cliffs and deep
## water, and jumps on JUMP. A bad landing or running into a wall brings it
## to its knees for a moment.
##
## Off duty it stands, looks about and swishes its tail, shies from gunfire,
## and comes when whistled for.

const DIR := "res://assets/mounts/horse"
const WALK := 1.8
const TROT := 4.2
const CANTER := 7.6
const GALLOP := 13.5
const BACK := 1.0
const TURN := 2.3              ## radians a second at a walk
const TURN_FAST := 0.95        ## at a gallop
const CLIMB := 0.85            ## steepest rise it takes (metres up a metre)
const JUMP_V := 5.4
const JUMP_COST := 10.0
const GALLOP_COST := 6.5
const REGEN := 7.0
const DROP_HURT := 3.0         ## metres it can come down without harm
const KNEEL := 1.1             ## seconds to get up from a stumble
const DOWN_TIME := 40.0        ## seconds it lies when worn out by wounds
const CALL_FAR := 500.0
const GAIT_NAMES := {"walk": "Walk", "trot": "Trot", "canter": "Canter", "gallop": "Gallop"}

const COATS := ["", "Grey", "Black", "Chestnut"]   ## "" is the bay

signal called

var coat := ""

var pose := HorsePose.new()
var cap := 3                   ## 1 walk, 2 trot, 3 canter: what a full stick asks
var kneel := 0.0               ## seconds of a stumble left
var down_t := 0.0              ## seconds it still lies
var caller: Node3D
var refused := ""              ## why it will not go on, for the panel
var jumps := 0
var stumbles := 0
var hooves := 0

var _fall_from := 0.0
var _vy := 0.0
var _air := Vector3.ZERO
var _tuck := 0.0
var _spook := 0.0
var _spook_from := Vector3.ZERO
var _look := Vector2.ZERO
var _look_to := Vector2.ZERO
var _look_t := 0.0
var _snort := 6.0
var _body: CollisionShape3D
var _frame := 0
var _skip := 0.0
var _around := 0.0             ## which way it goes round what is in its way
var _rng := RandomNumberGenerator.new()


## The coat a horse of this kind has ("horse_grey": "Grey").
static func coat_of(id: String) -> String:
	var c := id.trim_prefix("horse").trim_prefix("_").capitalize()
	return c if COATS.has(c) else ""


static func files() -> Array:
	return [DIR + "/horse.glb"]


func _init() -> void:
	kind = "horse"
	title = "Horse"
	medium = "land"
	max_health = 220.0
	health = max_health


func _ready() -> void:
	SmoothStep.on(self)
	_rng.seed = hash(name)
	add_to_group(&"rojan_ride")
	if not puppet:
		add_to_group(&"rojan_ears")
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	collision_layer = 4
	collision_mask = 1
	var cap_shape := CapsuleShape3D.new()
	cap_shape.radius = 0.36
	cap_shape.height = 2.0
	_body = CollisionShape3D.new()
	_body.shape = cap_shape
	_body.basis = Basis(Vector3.RIGHT, PI * 0.5)
	_body.position = Vector3(0.0, 1.12, 0.05)
	add_child(_body)
	_build()
	if not puppet:
		door = Interactable.create("Ride", 1.9)
		add_child(door)
		door.interacted.connect(func(p: Player) -> void: p.saddle.get_on(self))


func _build() -> void:
	var ps := load(files()[0]) as PackedScene
	if ps == null:
		push_error("RojanHorse: no model")
		return
	model = ps.instantiate() as Node3D
	model.name = "Model"
	add_child(model)
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	var hide := ShaderMaterial.new()
	hide.shader = preload("res://world/rojan/rides/coat.gdshader")
	hide.set_shader_parameter("hide", load("%s/T_Horse%s.webp" % [DIR, "_" + coat if coat != "" else ""]))
	hide.set_shader_parameter("orm", load(DIR + "/T_Horse_ORM.webp"))
	hide.set_shader_parameter("shape", load(DIR + "/T_Horse_Normal.webp"))
	hide.set_shader_parameter("strands", load(DIR + "/T_Horse_Strands.png"))
	if coat == "":
		hide.set_shader_parameter("tint", Vector3(0.50, 0.62, 0.72))   # a darker, browner bay (linear)
	var hair := StandardMaterial3D.new()
	hair.albedo_texture = load(DIR + ("/T_Horse_Hair_%s.webp" % coat if coat in ["Grey", "Chestnut"] else "/T_Horse_Hair.webp"))
	hair.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	hair.alpha_scissor_threshold = 0.32
	hair.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
	hair.cull_mode = BaseMaterial3D.CULL_DISABLED
	hair.roughness = 0.62
	hair.metallic_specular = 0.25
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = hair if String(mi.name).begins_with("Hair") else hide
		mi.visibility_range_end = 320.0
		mi.extra_cull_margin = 1.5
	pose.setup(skeleton, hash(name))
	pose.hoof_down.connect(_hoof)


# --- the rider's places ---------------------------------------------------

func _carried(bone: String, at: Vector3) -> Vector3:
	return skeleton.global_transform * pose.carried(bone, at)


func seat() -> Transform3D:
	var b := skeleton.global_basis.orthonormalized() * Basis(Vector3.RIGHT, float(pose._turn.spine2))
	return Transform3D(b, _carried("spine2", Vector3(0.0, 1.515, -0.01)))


func stirrup(side: int) -> Vector3:
	return _carried("spine2", Vector3(0.335 * side, 0.668, 0.035))


func rein(side: int) -> Vector3:
	return _carried("neck1", Vector3(0.055 * side, 1.655, 0.31))


func can_mount(p: Player) -> bool:
	return super.can_mount(p) and down_t <= 0.0 and kneel <= 0.0


func can_dismount() -> bool:
	return phase == "ground"


# --- riding -----------------------------------------------------------------

## The pace a stick asks for, before the ground has its say.
func asked(mag: float, spur: bool) -> float:
	if mag < 0.08:
		return 0.0
	if spur and stamina > 1.0:
		return GALLOP
	var by_stick := 1 if mag < 0.45 else (2 if mag < 0.8 else 3)
	return [WALK, TROT, CANTER][mini(by_stick, cap) - 1]


func ride_step(delta: float, wish: Vector3, spur: bool) -> void:
	coming = false
	if phase == "leap":
		_leap_step(delta, wish)
		return
	if kneel > 0.0 or down_t > 0.0:
		speed = move_toward(speed, 0.0, 14.0 * delta)
		_walk_on(delta)
		return
	var mag := minf(wish.length(), 1.0)
	var way := Vector3(wish.x, 0.0, wish.z).normalized() if mag > 0.08 else forward()
	var off := forward().signed_angle_to(way, Vector3.UP)
	# a pull straight back from a stand backs it up
	var backing := mag > 0.3 and absf(off) > 2.6 and speed < 0.4 and not spur
	_steer(delta, way, mag, backing)
	var want := asked(mag, spur) * clampf(cos(off) * 1.15, 0.12, 1.0)
	if backing:
		want = -BACK
	_go(delta, want)
	if speed > CANTER + 1.0:
		stamina = maxf(0.0, stamina - GALLOP_COST * delta)
	else:
		stamina = minf(max_stamina, stamina + REGEN * (1.0 if speed < TROT + 0.5 else 0.35) * delta)


func _steer(delta: float, way: Vector3, mag: float, backing: bool) -> void:
	var rate := lerpf(TURN, TURN_FAST, clampf(absf(speed) / GALLOP, 0.0, 1.0))
	var to := atan2(way.x, way.z)
	if backing:
		to += PI
	var by := 0.0
	if mag > 0.08:
		by = clampf(wrapf(to - yaw, -PI, PI) * 3.5, -rate, rate)
	yaw_rate = lerpf(yaw_rate, by, 1.0 - exp(-7.0 * delta))
	yaw = wrapf(yaw + yaw_rate * delta, -PI, PI)


## Takes up `want` metres a second as the ground and what is ahead allow.
func _go(delta: float, want: float) -> void:
	refused = ""
	var ahead := forward() * signf(want if want != 0.0 else 1.0)
	var here := global_position
	if want != 0.0:
		var look := 1.5 + absf(speed) * 0.25
		var p := here + ahead * look
		var climb := (ground_at(p.x, p.z, here.y + 1.0) - here.y) / look
		if climb > CLIMB:
			want = 0.0
			refused = "Too steep"
		elif climb < -1.3 and absf(speed) < TROT:
			want = 0.0
			refused = "Too steep"
		else:
			want *= clampf(1.0 - climb * 0.75, 0.45, 1.08)
		if water_depth(p.x, p.z) > WADE:
			want = 0.0
			refused = "Too deep"
		elif water_depth(here.x, here.z) > 0.25:
			want *= 0.45
		want *= RideMount.going(surface())
		var clear := _clear_ahead(ahead)
		var stop := speed * speed / 14.0 + 1.5
		if clear < stop:
			want = clampf(want, -0.8, 0.8) if clear > 1.5 else 0.0
			refused = "Blocked"
	var rate := 3.6 if absf(want) > absf(speed) else 6.0
	if refused != "":
		rate = 11.0
	speed = move_toward(speed, want, rate * delta)
	_walk_on(delta)


func _walk_on(delta: float) -> void:
	var was := global_position
	velocity = forward() * speed
	move_and_slide()
	var went := Vector2(global_position.x - was.x, global_position.z - was.z).length() / maxf(delta, 0.0001)
	if absf(speed) > 1.0 and went < absf(speed) * 0.4:
		if absf(speed) > CANTER * 0.9:
			_fall_down(absf(speed) * 1.6)
		speed = signf(speed) * went
	var g := ground_at(global_position.x, global_position.z, global_position.y)
	if global_position.y - g > 0.55 and absf(speed) > 1.0:
		_vy = 0.0
		_air = velocity
		_fall_from = global_position.y
		_set_phase("leap")
		return
	global_position.y = lerpf(global_position.y, g, 1.0 - exp(-16.0 * delta))
	_lie_to_slope(delta)


func _lie_to_slope(delta: float) -> void:
	var f := forward() * 0.62
	var r := Vector3(f.z, 0.0, -f.x) * 0.5
	var p := global_position
	var a := ground_at(p.x + f.x, p.z + f.z, p.y) - ground_at(p.x - f.x, p.z - f.z, p.y)
	var b := ground_at(p.x + r.x, p.z + r.z, p.y) - ground_at(p.x - r.x, p.z - r.z, p.y)
	var k := 1.0 - exp(-7.0 * delta)
	pitch = lerpf(pitch, clampf(-atan2(a, 1.24), -0.62, 0.62), k)
	# it leans into a turn, and a little with the ground
	roll = lerpf(roll, clampf(atan2(b, 0.62) * 0.3 - yaw_rate * absf(speed) * 0.012, -0.2, 0.2), k)


func leap() -> bool:
	if phase != "ground" or kneel > 0.0 or down_t > 0.0 or not is_alive():
		return false
	if stamina < JUMP_COST:
		Events.toast_requested.emit("The horse is too tired to jump")
		return false
	stamina -= JUMP_COST
	jumps += 1
	_vy = JUMP_V
	_air = forward() * maxf(speed, 1.5)
	_fall_from = global_position.y
	_set_phase("leap")
	Sfx.play_at(&"horse_breath", global_position + Vector3.UP * 1.4, -8.0, 0.8)
	return true


func _leap_step(delta: float, wish: Vector3) -> void:
	_vy -= GRAVITY * delta
	if wish.length() > 0.2:
		_steer(delta, wish.normalized(), 0.4, false)
	velocity = Vector3(_air.x, _vy, _air.z)
	move_and_slide()
	_fall_from = maxf(_fall_from, global_position.y)
	pitch = lerpf(pitch, clampf(-_vy * 0.045, -0.3, 0.25), 1.0 - exp(-6.0 * delta))
	var g := ground_at(global_position.x, global_position.z, global_position.y)
	if _vy <= 0.0 and global_position.y <= g + 0.06:
		global_position.y = g
		speed = Vector2(velocity.x, velocity.z).length()
		_set_phase("ground")
		var drop := _fall_from - g
		for i in 2:
			_hoof(Vector3(0.0, 0.0, 0.5), 1 + i * 2)
		Events.camera_shake_requested.emit(clampf(drop * 0.06, 0.03, 0.3))
		if drop > DROP_HURT:
			_fall_down((drop - DROP_HURT) * 22.0)


## Down on its knees, hurt by `amount`; the rider stays on unless it is out.
func _fall_down(amount: float) -> void:
	stumbles += 1
	kneel = KNEEL
	speed *= 0.3
	Sfx.play_at(&"horse_snort", global_position + Vector3.UP * 1.5, -2.0, 0.8)
	Events.camera_shake_requested.emit(0.35)
	hurt(amount)


func hurt(amount: float) -> void:
	super.hurt(amount)
	if is_alive() and amount > 12.0:
		Sfx.play_at(&"horse_neigh", global_position + Vector3.UP * 1.7, -2.0, _rng.randf_range(1.0, 1.15))


## Worn out by its wounds it lies down, and gets up again after a while.
func _give_out() -> void:
	down_t = DOWN_TIME
	coming = false
	super._give_out()


func ride_input(event: InputEvent) -> void:
	if event.is_action_pressed(InputActions.JUMP):
		leap()
	elif event.is_action_pressed(InputActions.DODGE):
		cap = 3 if cap == 1 else cap - 1
		Events.toast_requested.emit("Held to a %s" % ["walk", "trot", "canter"][cap - 1])


func hud_state() -> Dictionary:
	var d := super.hud_state()
	d.warn = refused
	d.top = GALLOP * 3.6
	d.mode = GAIT_NAMES[HorsePose.gait_for(absf(speed))] if absf(speed) > 0.3 else "Standing"
	if phase == "leap":
		d.mode = "Jump"
	elif speed < -0.2:
		d.mode = "Backing"
	d.tired = stamina < 15.0
	d.words = {"jump": "LEAP", "dodge": "GAIT", "sprint": "GALLOP", "shoot": "SHOOT", "swap": "NEXT GUN", "reload": "RELOAD"}
	d.chips = [["Walk", cap == 1], ["Trot", cap == 2], ["Canter", cap == 3], ["Gallop", speed > CANTER + 1.0]]
	return d


# --- off duty ----------------------------------------------------------------

## Whistled for: it comes to `who`, if it hears.
func call_to(who: Node3D) -> bool:
	if coming or rider or puppet or not is_alive() or down_t > 0.0 or global_position.distance_to(who.global_position) > CALL_FAR:
		return false
	caller = who
	coming = true
	_around = 0.0
	called.emit()
	return true


func heard_shot(shooter: Node3D, at: Vector3, reach: float) -> void:
	if puppet or rider or global_position.distance_to(at) > minf(reach, 60.0) or not is_alive() or shooter == self:
		return
	if _spook <= 0.0 and _rng.randf() < 0.6:
		Sfx.play_at(&"horse_neigh", global_position + Vector3.UP * 1.7, -4.0)
	_spook = 1.6
	_spook_from = at


func _off_duty(delta: float) -> void:
	stamina = minf(max_stamina, stamina + REGEN * delta)
	health = minf(max_health, health + 0.8 * delta) if is_alive() else health
	if phase == "leap":
		_leap_step(delta, Vector3.ZERO)
		return
	var way := Vector3.ZERO
	var want := 0.0
	if kneel > 0.0 or down_t > 0.0:
		pass
	elif _spook > 0.0:
		_spook -= delta
		way = global_position - _spook_from
		want = TROT * 1.2
	elif coming and is_instance_valid(caller):
		way = caller.global_position - global_position
		way.y = 0.0
		var d := way.length()
		if d < 3.2:
			coming = false
			way = Vector3.ZERO
		else:
			want = CANTER if d > 25.0 else (TROT if d > 8.0 else WALK)
			if _around == 0.0 and _clear_ahead(way.normalized()) < 4.0:
				_around = 1.0 if _rng.randf() < 0.5 else -1.0
				_skip = 1.4
			if _around != 0.0:
				_skip -= delta
				way = way.rotated(Vector3.UP, _around * 1.1)
				if _skip <= 0.0:
					_around = 0.0
	way.y = 0.0
	_steer(delta, way.normalized() if way.length() > 0.1 else forward(), 1.0 if way.length() > 0.1 else 0.0, false)
	if want > 0.0 or absf(speed) > 0.01:
		if way.length() > 0.1:
			want *= clampf(cos(forward().signed_angle_to(way.normalized(), Vector3.UP)) * 1.2, 0.1, 1.0)
		_go(delta, want)


func _physics_process(delta: float) -> void:
	_was_at = SmoothStep.moved(self, _was_at)
	if puppet:
		_follow_word(delta)
	else:
		kneel = maxf(0.0, kneel - delta)
		if down_t > 0.0:
			down_t -= delta
			if down_t <= 0.0:
				health = max_health * 0.5
		if rider == null:
			_off_duty(delta)
	hurt_t = maxf(0.0, hurt_t - delta)
	if door:
		door.enabled = rider == null and can_mount(null)
	_pose_now(delta)


## Where the body stands and how the skeleton is held. Further off it is
## posed less often, and not at all past sight.
func _pose_now(delta: float) -> void:
	rotation = Vector3(0.0, yaw, 0.0)
	if model == null or not pose.ready():
		return
	_measure_far()
	_frame += 1
	_skip_t += delta
	var every := 1 if far < 45.0 else (2 if far < 110.0 else 6)
	if far > 320.0 or _frame % every != 0:
		return
	var dt := _skip_t
	_skip_t = 0.0
	model.rotation = Vector3(pitch, 0.0, roll)
	_body.basis = Basis(Vector3.RIGHT, PI * 0.5 + pitch)
	_glance(dt)
	var leaping := phase == "leap"
	_tuck = move_toward(_tuck, 1.0 if leaping else 0.0, dt * (5.0 if leaping else 7.0))
	pose.tuck = _tuck
	pose.rise = clampf(_vy / 4.0, -1.0, 1.0) if leaping else pose.rise
	pose.stumble = move_toward(pose.stumble, 1.0 if kneel > KNEEL * 0.45 else 0.0, dt * 3.0)
	pose.lie = move_toward(pose.lie, 1.0 if down_t > 1.5 else 0.0, dt * 0.9)
	pose.ears = move_toward(pose.ears, 1.0 if hurt_t > 0.0 or _spook > 0.0 else 0.0, dt * 4.0)
	pose.look = pose.look.lerp(_look, 1.0 - exp(-3.0 * dt))
	pose.step(dt, speed, yaw_rate, _hoof_ground, pitch)


var _skip_t := 0.0


func _hoof_ground(at: Vector3) -> float:
	if far > 45.0 or terrain == null:
		return at.z * tan(-pitch)
	var w := global_position + Basis(Vector3.UP, yaw) * at
	return ground_at(w.x, w.z, global_position.y) - global_position.y


func _glance(delta: float) -> void:
	_look_t -= delta
	if _look_t <= 0.0:
		_look_t = _rng.randf_range(2.0, 6.0)
		var at_ease := rider == null and absf(speed) < 0.2
		_look_to = Vector2(_rng.randf_range(-0.7, 0.7), _rng.randf_range(-0.12, 0.1)) if at_ease and _rng.randf() < 0.65 else Vector2.ZERO
		pose_neck = _rng.randf_range(0.5, 1.0) if at_ease and _rng.randf() < 0.3 else 0.0
	_look = _look_to
	if absf(speed) > 1.0 or rider:
		_look = Vector2(clampf(yaw_rate * 0.14, -0.3, 0.3), 0.0)
		pose_neck = 0.0
	pose.neck = lerpf(pose.neck, pose_neck, 1.0 - exp(-1.6 * delta))
	_snort -= delta
	if _snort <= 0.0:
		_snort = _rng.randf_range(12.0, 30.0) if absf(speed) < 5.0 else _rng.randf_range(2.6, 4.5)
		if far < 40.0:
			Sfx.play_at(&"horse_snort" if absf(speed) < 5.0 else &"horse_breath", _carried("head", Vector3(0.0, 1.45, 1.15)), -11.0, _rng.randf_range(0.9, 1.1))


var pose_neck := 0.0


## A hoof meets the ground: its sound by the surface, and dust or a splash.
func _hoof(at: Vector3, _leg: int) -> void:
	hooves += 1
	if far > 60.0 or not is_inside_tree():
		return
	var w := global_position + Basis(Vector3.UP, yaw) * at
	var on := surface()
	var fast := clampf(absf(speed) / GALLOP, 0.0, 1.0)
	var wet := water_depth(w.x, w.z) > 0.05
	var hard := on != &"snow" and on != &"mud" and (terrain == null or terrain.road_distance(Vector2(w.x, w.z)) < 4.0)
	var id := &"hoof_hard" if hard else &"hoof_soft"
	if wet:
		id = &"splash"
	Sfx.play_at(id, w, lerpf(-15.0, -5.0, fast) - (6.0 if wet else 0.0), _rng.randf_range(0.88, 1.12) * (1.3 if wet else 1.0))
	if speed > TROT + 0.8 and far < 35.0 and on in [RojanGround.SURFACE_DUST, &"snow"] and hooves % 2 == 0:
		VFX.dust(get_parent(), w + Vector3.UP * 0.05, 0.4 + fast * 0.4, Color(0.62, 0.54, 0.4) if on == RojanGround.SURFACE_DUST else Color(0.9, 0.92, 0.95))
