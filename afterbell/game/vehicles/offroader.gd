class_name Offroader
extends Car
## Rojan's vehicles (F47): the off-roader, the pickup made from its parts,
## and the cargo truck. The door, the seat, the save and the
## mission are Car's own; this adds the made model (assets/vehicles/
## offroader), an engine with gears (Drivetrain) driving all four wheels,
## grip and drag by what each wheel stands on, lamps, a door that opens,
## knocks that cost it, mud that gathers on it, and its sounds.
##
## The stick steers and gives gas or brake; the GO and BRAKE buttons, or a
## pad's triggers, do the same with the stick left to steer. JUMP is the
## handbrake, DODGE the lamps.

const MADE := ["offroader", "pickup", "truck"]   ## the kinds with a made model
const DIR := "res://assets/vehicles/%s/%s.glb"
const WHEEL_TURN := 7.0        ## turns of the steering wheel to one of the road wheels
const OPEN := 1.05             ## radians the door swings
const WADE := 0.85             ## water over this drowns the engine
const HULL := 1000.0           ## what it can take
## grip of the tread, and what the ground takes off its way (N a kg)
const GROUND := {
	&"road": [1.0, 0.12], &"": [0.86, 0.32], &"dust": [0.80, 0.30], &"mud": [0.56, 1.05], &"snow": [0.42, 0.75],
	&"rock": [0.92, 0.45],
}
const LOOK := {
	"paint": {"r": 0.42, "coat": 0.55}, "plastic": {"r": 0.72, "g": 0.6}, "black": {"r": 0.6, "g": 0.4}, "steel": {"r": 0.5, "g": 0.4},
	"chrome": {"r": 0.14, "m": 1.0}, "rubber": {"r": 0.9, "g": 0.8}, "amber": {"r": 0.2, "glow": "ff8a1e"}, "taillamp": {"r": 0.18, "glow": "ff1a0c"},
	"reverse": {"r": 0.2, "glow": "ffffff"}, "headlamp": {"r": 0.1, "glow": "fff0cf"}, "spot": {"r": 0.12, "glow": "fff0cf"}, "tow": {"r": 0.45},
	"wood": {"r": 0.92, "g": 1.0}, "canvas": {"r": 0.95, "g": 1.0}, "cloth": {"r": 0.96, "g": 1.0}, "carpet": {"r": 1.0, "g": 1.0}, "gauge": {"r": 0.3, "glow": "bcd2e6"}, "rim": {"r": 0.45, "m": 0.35}, "can": {"r": 0.55},
}

var ride := 0.62              ## the body's origin over the ground
var drive := Drivetrain.new()
var lamps := false
var health := HULL
var on := ""                   ## what most wheels stand on
var knocks := 0
var mud := 0.0
var model: Node3D
var drowned := 0.0
var dead := false              ## too broken to run

var puppet := false            ## a friend's, moved by their word
var _mats := {}                ## material name -> ShaderMaterial
var _door: Array[Node3D] = []
var _steer: Node3D
var _beam: SpotLight3D
var _axles: Array[Node3D] = []
var _engine: AudioStreamPlayer3D
var _tyres: AudioStreamPlayer3D
var _swing := 0.0
var _swing_to := 0.0
var _starting := 0.0
var _was := Vector3.ZERO
var _look_t := 0.0
var _on_side := 0.0
var _load := 0.0
var _hud_t := 0.0
var _slip_t := 0.0
var _braking := false
var _grace := 0.6


static func files() -> Array:
	return MADE.map(func(k: String) -> String: return DIR % [k, k])


func _build_look(k: Dictionary) -> void:
	ride = float(k.ride)
	drive = Drivetrain.new(k.get("gears", {}))
	var lift := float(k.get("lift", 0.0))
	model = (load(DIR % [kind, kind]) as PackedScene).instantiate() as Node3D
	model.name = "Model"
	model.rotation.y = PI            # made nose +Z; a car's nose is -Z
	model.position.y = -ride
	add_child(model)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.10, 0.13, 0.13, 0.34)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.06
	glass.metallic_specular = 0.8
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			var id := src.resource_name if src else "plastic"
			mi.set_surface_override_material(i, glass if id == "glass" else _surface(id, src))
		if String(mi.name).contains("Glass"):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for n: String in ["Door", "DoorGlass"]:
		_door.append(model.find_child(n, true, false) as Node3D)
	_steer = model.find_child("Steer", true, false) as Node3D
	_steer.position = Vector3(0.40, 1.13 + lift, 0.25)
	_beam = SpotLight3D.new()
	_beam.position = Vector3(0, 0.93 + lift - ride, -2.2 - lift)
	_beam.rotation.x = -0.09
	_beam.spot_range = 48.0
	_beam.spot_angle = 34.0
	_beam.spot_attenuation = 0.9
	_beam.light_energy = 9.0
	_beam.light_color = Color(1.0, 0.94, 0.80)
	_beam.visible = false
	add_child(_beam)


func _surface(id: String, src: Material) -> ShaderMaterial:
	if _mats.has(id):
		return _mats[id]
	var l: Dictionary = LOOK.get(id, {})
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/vehicle.gdshader")
	var c := (src as BaseMaterial3D).albedo_color if src is BaseMaterial3D else Color(0.2, 0.2, 0.2)
	if id == "paint":
		c = Color(paint if paint != "" else str(def().color))
	m.set_shader_parameter("albedo", c)
	m.set_shader_parameter("roughness_base", float(l.get("r", 0.6)))
	m.set_shader_parameter("metallic_base", float(l.get("m", 0.0)))
	m.set_shader_parameter("coat", float(l.get("coat", 0.0)))
	m.set_shader_parameter("grain", float(l.get("g", 0.0)))
	m.set_shader_parameter("glow", Color(str(l.get("glow", "000000"))))
	_mats[id] = m
	return m


## The wheels: Car hangs the springs, the made wheel turns on each; the
## axles follow the two wheels they join.
func _build() -> void:
	super._build()
	center_of_mass = Vector3(0, -0.18, 0.05 + 1.5 * float(def().get("middle", 0.0)))
	angular_damp = 0.6
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE   # the drag below is the car's own
	linear_damp = 0.0
	var wheel := model.find_child("Wheel", true, false) as Node3D
	var axle := model.find_child("Axle", true, false) as Node3D
	for w in wheels:
		w.use_as_traction = true
		for c in w.get_children():
			c.free()
		var look := wheel.duplicate() as Node3D
		look.transform = Transform3D(Basis(Vector3.UP, 0.0 if w.position.x > 0.0 else PI), Vector3.ZERO)
		w.add_child(look)
	for i in 2:
		var a := axle.duplicate() as Node3D
		add_child(a)
		_axles.append(a)
	wheel.free()
	axle.free()
	contact_monitor = true
	max_contacts_reported = 4
	door.position = Vector3(-1.45 - 0.2 * float(def().get("lift", 0.0)), -0.2, -0.1)


func _drop_trim_far_off() -> void:
	for mi: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		mi.visibility_range_end = 700.0
		if String(mi.name) in ["Steer", "Axle"]:
			mi.visibility_range_end = 90.0


func _ready() -> void:
	entered.connect(_on_entered)
	exited.connect(_on_exited)
	_engine = _voice(&"engine_loop")
	_tyres = _voice(&"tyres_loop")
	_was = linear_velocity


func _voice(id: StringName) -> AudioStreamPlayer3D:
	var a := AudioStreamPlayer3D.new()
	a.stream = Sfx.stream(id)
	a.max_distance = 140.0
	a.unit_size = 7.0
	a.volume_db = -80.0
	add_child(a)
	return a


# --- getting in and out ---------------------------------------------------

func _on_entered(_p: Player) -> void:
	_swing_to = 1.0
	Sfx.play_at(&"car_door", global_position, -8.0, 1.25)
	_starting = 1.5
	_hud_t = 0.0


func _on_exited(_p: Player) -> void:
	_swing = 1.0
	_swing_to = 0.0
	Sfx.play_at(&"car_door", global_position, -6.0)
	if drive.running:
		Sfx.play_at(&"engine_stop", global_position, -6.0)
	drive.running = false
	_starting = 0.0
	set_lamps(false)
	Events.ride_changed.emit({})


func set_lamps(v: bool) -> void:
	lamps = v
	_beam.visible = v
	for id: String in ["headlamp", "gauge"]:
		_mats[id].set_shader_parameter("lit", (2.4 if id == "headlamp" else 0.5) if v else 0.0)
	_tail()


func _tail() -> void:
	if _mats.has("taillamp"):
		_mats["taillamp"].set_shader_parameter("lit", 2.2 if _braking else (0.7 if lamps else 0.0))
		_mats["reverse"].set_shader_parameter("lit", 1.4 if drive.running and drive.gear < 0 else 0.0)


## In co-op each player has their own, so it can be driven there too.
func can_enter() -> bool:
	return driver == null and not wreck and not puppet


## A friend's: its wheels turn and its engine is heard, nothing is reckoned.
func puppet_step(delta: float, v: float) -> void:
	for w in wheels:
		(w.get_child(0) as Node3D).rotate_object_local(Vector3.RIGHT, (1.0 if w.position.x > 0.0 else -1.0) * v * delta / float(def().wheel_radius))
	drive.running = v >= 0.0
	if v < 0.0:
		_heard(delta, 0.0, 4)   # left standing
		return
	drive.rpm = lerpf(drive.rpm, 900.0 + fmod(v, 8.0) * 300.0, 1.0 - exp(-4.0 * delta))
	_heard(delta, v, 4)


func drive_event(event: InputEvent) -> void:
	if event.is_action_pressed(InputActions.DODGE):
		set_lamps(not lamps)
		Sfx.play_at(&"gear_clunk", global_position, -16.0, 1.9)


# --- driving ------------------------------------------------------------------

## What a wheel stands on.
func _under(w: VehicleWheel3D) -> StringName:
	var p := w.global_position
	var t := RideMount.terrain
	if t == null or not RideMount.surface_of.is_valid():
		return &"road"
	if t.road_distance(Vector2(p.x, p.z)) < 3.5:
		return &"road"
	var s: StringName = RideMount.surface_of.call(p)
	if s == &"" and w.is_in_contact() and w.get_contact_normal().y < 0.80:
		return &"rock"
	return s


static func grip_of(s: StringName) -> float:
	return (GROUND.get(s, GROUND[&""]) as Array)[0]


static func drag_of(s: StringName) -> float:
	return (GROUND.get(s, GROUND[&""]) as Array)[1]


## How far the wheels turn at a speed: all the way when slow, a little when fast.
static func steer_limit(v: float) -> float:
	return lerpf(0.58, 0.075, clampf(absf(v) / 28.0, 0.0, 1.0) ** 0.6)


func _physics_process(delta: float) -> void:
	if puppet:
		door.enabled = false
		return
	super._physics_process(delta)
	if wreck or freeze:
		engine_force = 0.0
		return
	var v := forward_speed()
	_run(delta)
	var gas := maxf(0.0, throttle)
	var back := maxf(0.0, -throttle)
	var reversing := back > 0.0 and v < 0.6
	var force := 0.0
	if driver:
		force = drive.step(delta, back if reversing else gas, v, reversing)
		if health < HULL * 0.3:
			force *= 0.8          # slower, but still up every road there is
	else:
		drive.step(delta, 0.0, v, false)
	# each wheel by its own ground
	var drag := 0.0
	var worst := &"road"
	var held := 0
	for w in wheels:
		var s := _under(w)
		if grip_of(s) < grip_of(worst):
			worst = s
		var g := grip_of(s) * float(def().friction)
		if handbrake and not w.use_as_steering:
			g *= 0.45            # the back steps out
		w.wheel_friction_slip = g
		drag += drag_of(s) * mass * 0.25
		held += int(w.is_in_contact())
	on = String(worst)
	var stopping := 0.0
	if driver == null:
		stopping = 60.0
	elif back > 0.0 and v > 0.6:
		stopping = back * float(def().brake)
	elif gas > 0.0 and v < -0.6:
		stopping = gas * float(def().brake)
	for w in wheels:
		w.brake = stopping
		if handbrake and not w.use_as_steering:
			w.brake = float(def().brake) * 1.4
		# VehicleBody3D drives towards +Z, and forgets a brake while it drives
		w.engine_force = 0.0 if w.brake > 0.0 else -force * 0.25
	if held > 0 and absf(v) > 0.3:
		apply_central_force(-linear_velocity.normalized() * (drag * clampf(absf(v) / 2.0, 0.0, 1.0) + 0.55 * v * v))
	var lim := steer_limit(v)
	steering = move_toward(steering, clampf(steer_input, -1.0, 1.0) * lim, (1.6 if absf(steer_input) > 0.05 else 2.6) * delta * (1.0 - 0.55 * clampf(absf(v) / 28.0, 0.0, 1.0)))
	var b := driver != null and (stopping > 0.0 or handbrake)
	if b != _braking:
		_braking = b
	_tail()
	_knock(delta)
	_upright(delta)
	_wash(delta, v, held)
	_shown(delta, v)
	_heard(delta, v, held)


## Starts the engine once the driver sits; deep water and wounds stop it.
func _run(delta: float) -> void:
	dead = health <= 0.0
	var deep := 0.0
	if RideMount.terrain:
		var p := global_position
		deep = maxf(0.0, RideMount.terrain.water_level(Vector2(p.x, p.z), RojanRiver.WIDTH) - (p.y - ride)) if RideMount.terrain.river_distance(Vector2(p.x, p.z)) < RojanRiver.WIDTH * 0.5 else 0.0
	drowned = 1.0 if deep > WADE else maxf(0.0, drowned - delta)
	if drive.running and (dead or deep > WADE):
		drive.running = false
		Sfx.play_at(&"engine_stop", global_position, -2.0)
		Events.toast_requested.emit("The engine has stopped" if dead else "Too deep: the engine is out")
	if driver == null or drive.running or dead or drowned > 0.0:
		return
	if _starting > 0.0:
		var was := _starting
		_starting -= delta
		if was > 0.95 and _starting <= 0.95:
			_swing_to = 0.0
			Sfx.play_at(&"engine_start", global_position, -3.0)
		if _starting <= 0.0:
			drive.running = true
			drive.rpm = Drivetrain.IDLE
			drive.gear = 1
	elif throttle != 0.0:
		_starting = 0.96


## A sudden stop of the body is a blow: it costs the hull and shakes the
## driver, by how hard it was.
func _knock(delta: float) -> void:
	var jolt := (linear_velocity - _was).length()
	_was = linear_velocity
	_grace = maxf(0.0, _grace - delta)
	if _grace > 0.0 or jolt < 3.4 or get_contact_count() == 0:
		return
	_grace = 0.35
	knocks += 1
	damage((jolt - 2.4) * 34.0)
	Sfx.play_at(&"car_crash" if jolt > 6.0 else &"car_thump", global_position, clampf(-10.0 + jolt, -8.0, 3.0))
	if driver:
		Events.camera_shake_requested.emit(clampf(jolt * 0.05, 0.1, 0.6))
		Events.haptic_requested.emit("heavy")
		if jolt > 9.0:
			driver.stats.damage((jolt - 9.0) * 4.0, true)


func damage(amount: float) -> void:
	health = clampf(health - maxf(0.0, amount), 0.0, HULL)


## On its side or roof and still, it is pushed back on its wheels.
func _upright(delta: float) -> void:
	if global_basis.y.y > 0.45 or linear_velocity.length() > 1.5:
		_on_side = 0.0
		return
	_on_side += delta
	if _on_side > 2.5:
		_on_side = 0.0
		var y := global_rotation.y
		global_transform = Transform3D(Basis(Vector3.UP, y), global_position + Vector3.UP * 1.0)
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
		_was = Vector3.ZERO
		_grace = 1.0
		reset_physics_interpolation()


## Mud gathers off the road and dries off slowly; dust and mud fly behind.
func _wash(delta: float, v: float, held: int) -> void:
	var fast := clampf(absf(v) / 14.0, 0.0, 1.0)
	mud = clampf(mud + delta * (fast * 0.05 if on == "mud" else -0.0015), 0.0, 0.85)
	_slip_t -= delta
	if held == 0 or fast < 0.25 or _slip_t > 0.0 or not is_inside_tree():
		return
	_slip_t = lerpf(0.22, 0.09, fast)
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_to(global_position) > 90.0:
		return
	var c: Color = {"mud": Color(0.24, 0.18, 0.12), "snow": Color(0.92, 0.94, 0.97)}.get(on, Color(0.60, 0.52, 0.40))
	if on == "":
		return
	for x: float in [-0.75, 0.75]:
		VFX.dust(get_parent(), global_transform * Vector3(x, -ride + 0.1, 0.5 + float(def().base) * 0.5), 0.5 + fast * 0.7, c)


func _shown(delta: float, v: float) -> void:
	_swing = move_toward(_swing, _swing_to, delta * 2.6)
	for d in _door:
		if d:
			d.rotation.y = -smoothstep(0.0, 1.0, _swing) * OPEN
	_steer.rotation = Vector3(-0.42, 0.0, 0.0)
	_steer.rotate_object_local(Vector3(0, 0, 1), -steering * WHEEL_TURN)
	for i in 2:
		var a := wheels[i * 2]
		var b := wheels[i * 2 + 1]
		var mid := (a.position + b.position) * 0.5
		_axles[i].transform = Transform3D(Basis(Vector3.BACK, atan2(a.position.y - b.position.y, a.position.x - b.position.x)), mid)
	_look_t -= delta
	if _look_t <= 0.0:
		_look_t = 0.5
		for id: String in _mats:
			_mats[id].set_shader_parameter("mud", mud)
	if driver == null:
		return
	_hud_t -= delta
	if _hud_t <= 0.0:
		_hud_t = 0.1
		Events.ride_changed.emit(hud_state(v))


func hud_state(v: float) -> Dictionary:
	var names := {"road": "Road", "": "Firm ground", "dust": "Dry ground", "mud": "Mud", "snow": "Snow", "rock": "Rock"}
	return {"title": str(def().name), "speed": absf(v) * 3.6, "gear": drive.gear_name() if drive.running else "-", "health": health / HULL,
		"mode": str(names.get(on, "")), "warn": "" if drive.running or _starting > 0.0 else ("Broken down" if dead else ("Engine flooded" if drowned > 0.0 else "Engine off")),
		"chips": [["Engine", drive.running], ["Lights", lamps], ["Handbrake", handbrake]],
		"words": {"jump": "HANDBRAKE", "dodge": "LIGHTS", "shoot": "GO", "attack": "BRAKE"}}


func _heard(delta: float, v: float, held: int) -> void:
	var cam := get_viewport().get_camera_3d()
	var near := cam != null and cam.global_position.distance_to(global_position) < 140.0
	_load = lerpf(_load, absf(throttle), 1.0 - exp(-6.0 * delta))
	var run := near and drive.rpm > 200.0
	if run != _engine.playing:
		_engine.playing = run
	if run:
		_engine.pitch_scale = clampf(drive.rpm / 1500.0, 0.3, 3.0)
		_engine.volume_db = lerpf(-15.0, -6.0, _load) + clampf((drive.rpm - 1500.0) / 900.0, -2.0, 3.0) if drive.running else -26.0
	var roll := near and held > 0 and absf(v) > 1.0
	if roll != _tyres.playing:
		_tyres.playing = roll
	if roll:
		_tyres.pitch_scale = clampf(0.55 + absf(v) / 26.0, 0.5, 1.7) * (0.75 if on == "mud" else 1.0)
		_tyres.volume_db = lerpf(-30.0, -10.0, clampf(absf(v) / 18.0, 0.0, 1.0))
	if _braking and absf(v) > 9.0 and held > 2 and _grace <= 0.0 and randf() < delta * 1.2:
		Sfx.play_at(&"brake_squeal", global_position, -16.0, randf_range(0.9, 1.1))
	if drive.shifts != _heard_shifts:
		_heard_shifts = drive.shifts
		if near and drive.running:
			Sfx.play_at(&"gear_clunk", global_position, -15.0)


var _heard_shifts := 0


## The steering wheel's plane, not turned: x to the driver's right, y up its
## face, z towards the driver.
func wheel_plane() -> Transform3D:
	var hub := _steer.global_transform
	var face := global_basis.orthonormalized() * Basis(Vector3.RIGHT, -0.42)
	return Transform3D(face, hub.origin)


## Where people sit, in its own frame: the driver, then who rides along
## (SeatTable). The pickup's two sit on the wheel boxes, the truck's on its
## benches, facing each other.
const PLACES := {
	"offroader": [[Vector3(-0.41, 0.235, -0.14), 0.0], [Vector3(0.41, 0.235, -0.14), 0.0], [Vector3(-0.41, 0.235, 0.72), 0.0], [Vector3(0.41, 0.235, 0.72), 0.0]],
	"pickup": [[Vector3(-0.41, 0.235, -0.26), 0.0], [Vector3(0.41, 0.235, -0.26), 0.0], [Vector3(-0.27, 0.40, 1.68), -PI / 2], [Vector3(0.27, 0.40, 1.30), PI / 2]],
	"truck": [[Vector3(-0.41, 0.655, -0.26), 0.0], [Vector3(0.41, 0.655, -0.26), 0.0], [Vector3(-0.50, 0.98, 2.35), -PI / 2], [Vector3(0.50, 0.98, 1.95), PI / 2]],
}


## Place `n` in the world, 0 the driver's.
func place(n: int) -> Transform3D:
	var p: Array = PLACES[kind][clampi(n, 0, 3)]
	return global_transform * Transform3D(Basis(Vector3.UP, p[1]), (p[0] as Vector3) + Vector3.DOWN * ride)


func seat_transform() -> Transform3D:
	return place(0)
