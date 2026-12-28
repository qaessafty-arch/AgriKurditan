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

const MADE := ["offroader", "pickup", "truck", "speedboat"]   ## what a rider drives, and friends see
const GROUP := &"rojan_car"
const DIR := "res://assets/vehicles/%s/%s.glb"
const WHEEL_TURN := 7.0        ## turns of the steering wheel to one of the road wheels
const OPEN := 1.05             ## radians the door swings
const WADE := 0.85             ## water over this drowns the engine
const HULL := 1000.0           ## what it can take
const ROLL := 0.80             ## how much of a corner's push leans the body (0..1)
const ROUGH := 7.0             ## m/s at which the ground's bumps are felt most
const AIR := 0.90              ## N for each (m/s)²: with it the top speed is the one on its dial
const RIM_DRAG := 1.3          ## N a kg on a wheel that runs flat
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
var snowed := 0.0
var model: Node3D
var drowned := 0.0
var dead := false              ## too broken to run

var bench_ground := &"-"       ## what the wheels stand on, whatever the map says (tests)
var puppet := false            ## a friend's, moved by their word
var _mats := {}                ## material name -> ShaderMaterial
var _door: Array[Node3D] = []
var _steer: Node3D
var _beam: SpotLight3D
var _axles: Array[Node3D] = []
var voice: CarVoice
var spray: WheelSpray
var hurt: CarHurt              ## knocks, holes, flat tyres, smoke
var feel := SteerFeel.new()    ## the hands on the wheel
var held_still := false        ## it holds itself on a hill
var spin := 0.0                ## how much more it is given than its tyres hold, 0..1
var _gas := 0.0
var slip := 0.0                ## how much the wheels spin or slide, 0..1
var wading := 0.0              ## metres of water over the ground here
var _swing := 0.0
var _swing_to := 0.0
var _starting := 0.0
var _look_t := 0.0
var _on_side := 0.0
var _load := 0.0
var _hud_t := 0.0
var _braking := false


static func files() -> Array:
	return MADE.filter(func(k: String) -> bool: return k != "speedboat").map(func(k: String) -> String: return DIR % [k, k])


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
	_beam.distance_fade_enabled = true      # far off only the lamps themselves are seen
	_beam.distance_fade_begin = Settings.phone_value(70.0, 160.0)
	_beam.distance_fade_length = 25.0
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
		w.wheel_roll_influence = ROLL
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
	add_to_group(GROUP)
	entered.connect(_on_entered)
	exited.connect(_on_exited)
	voice = CarVoice.new().setup(kind)
	add_child(voice)
	var spots: Array[Vector3] = []
	for w in wheels.slice(2):
		spots.append(Vector3(w.position.x, -ride + 0.04, w.position.z))
	spray = WheelSpray.new().setup(spots, 1.35 if kind == "truck" else 1.0)
	add_child(spray)
	hurt = CarHurt.new().setup(self)
	add_child(hurt)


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
		Sfx.play_at(voice.word("stop"), global_position, -6.0)
	drive.running = false
	_starting = 0.0
	set_lamps(false)
	Events.ride_changed.emit({})


func set_lamps(v: bool) -> void:
	lamps = v
	_beam.visible = v and not hurt.dark
	for id: String in ["headlamp", "gauge"]:
		_mats[id].set_shader_parameter("lit", (2.4 if id == "headlamp" else 0.5) if v and not (hurt.dark and id == "headlamp") else 0.0)
	_tail()


func _tail() -> void:
	if _mats.has("taillamp"):
		_mats["taillamp"].set_shader_parameter("lit", 2.2 if _braking else (0.7 if lamps else 0.0))
		_mats["reverse"].set_shader_parameter("lit", 1.4 if drive.running and drive.gear < 0 else 0.0)


## In co-op each player has their own, so it can be driven there too.
func can_enter() -> bool:
	return driver == null and not wreck and not puppet


## Where somebody at `from` stands to mend it: before the bonnet.
func mending_spot(_from: Vector3) -> Vector3:
	return global_transform * Vector3(0.0, -ride, -(def().body as Vector3).z * 0.5 - 0.75)


## A friend's: its wheels turn and its engine is heard, nothing is reckoned.
func puppet_step(delta: float, v: float) -> void:
	for w in wheels:
		(w.get_child(0) as Node3D).rotate_object_local(Vector3.RIGHT, (1.0 if w.position.x > 0.0 else -1.0) * v * delta / float(def().wheel_radius))
	drive.running = v >= 0.0
	var s := _under(wheels[2])
	if v < 0.0:            # left standing
		voice.step(delta, drive, 0.0, 0.0, 0.0, s, false)
		spray.step(delta, 0.0, 0.0, s, false)
		return
	drive.rpm = lerpf(drive.rpm, 900.0 + fmod(v, 8.0) * 300.0, 1.0 - exp(-4.0 * delta))
	voice.step(delta, drive, v, 0.5, 0.0, s, true)
	spray.step(delta, v, 0.0, s, true, global_basis.y, WheelSpray.under(wheels, ride))


func drive_event(event: InputEvent) -> void:
	if event.is_action_pressed(InputActions.DODGE):
		set_lamps(not lamps)
		Sfx.play_at(&"gear_clunk", global_position, -16.0, 1.9)
	elif event.is_action_pressed(InputActions.RELOAD):
		hurt.horn()


# --- driving ------------------------------------------------------------------

## What a wheel stands on.
func _under(w: VehicleWheel3D) -> StringName:
	if bench_ground != &"-":
		return bench_ground
	var p := w.global_position
	var t := RideMount.terrain
	if t == null or not RideMount.surface_of.is_valid():
		return &"road"
	if wading > 0.05:
		return &"water"
	var s: StringName = TyreGrip.wetted(RideMount.surface_of.call(p), Weather.wetness)
	if s != &"snow" and t.road_distance(Vector2(p.x, p.z)) < 3.5:
		return &"road"
	if s == &"" and w.is_in_contact() and w.get_contact_normal().y < 0.80:
		return &"rock"
	return s


## How far the wheels turn at a speed: all the way when slow, a little when fast.
static func steer_limit(v: float) -> float:
	return SteerFeel.lock(v)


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
	# a button is all or nothing; a foot is not
	_gas = move_toward(_gas, maxf(0.0, throttle), (4.0 if throttle > _gas else 10.0) * delta)
	var gas := _gas
	var back := maxf(0.0, -throttle)
	var reversing := back > 0.0 and v < 0.6
	var force := 0.0
	if driver:
		force = drive.step(delta, back if reversing else gas, v, reversing)
		force *= hurt.pull()
	else:
		drive.step(delta, 0.0, v, false)
	# each wheel by its own ground: its hold, its drag, how far it sinks and
	# the bumps under it
	var drag := 0.0
	var worst := &"road"
	var held := 0
	var loose := 0.0
	var front := 0.0           # the hold of the two that steer
	var bite := 0.0            # what the tyres can push with, N
	var up := Vector3.ZERO
	var touch: Array[Vector3] = []
	var k := def()
	for i in wheels.size():
		var w := wheels[i]
		var s := _under(w)
		if TyreGrip.hold(s) < TyreGrip.hold(worst):
			worst = s
		var g := TyreGrip.hold_in(s, Weather.wetness) * float(k.friction) * hurt.hold_of(i)
		if handbrake and not w.use_as_steering:
			g *= 0.42           # the back steps out
		elif not w.use_as_steering:
			g *= 1.0 - (0.18 if SteerFeel.helped() else 0.38) * spin      # so it does with too much gas
		else:
			front += g * 0.5
		w.wheel_friction_slip = g
		bite += g * mass * 9.8 * 0.25
		var pace := clampf(absf(v) / ROUGH, 0.0, 1.0)
		var at := Vector2(w.global_position.x, w.global_position.z)
		var lift := TyreGrip.bump(at) * float(TyreGrip.of(s).rough) * pace - TyreGrip.sink(s, v, slip) - hurt.sag(i)
		w.wheel_rest_length = move_toward(w.wheel_rest_length, float(k.rest) + lift, 0.9 * delta)
		drag += TyreGrip.drag(s) * mass * 0.25 * (1.0 + 0.7 * TyreGrip.sink(s, v, slip) / 0.1 + 2.0 * hurt.sag(i) / CarHurt.SAG) + RIM_DRAG * mass * 0.25 * hurt.sag(i) / CarHurt.SAG
		if w.is_in_contact():
			held += 1
			if not w.use_as_steering:
				touch.append(w.get_contact_point())
			up += w.get_contact_normal()
			loose = maxf(loose, 1.0 - w.get_skidinfo())
	# a tyre pushes no harder than it holds: the rest of the pull spins it.
	# Dug into soft ground, a deep tread pulls better than it slides
	bite *= clampf(global_basis.y.y, 0.2, 1.0)
	var pull := bite * (1.0 + 4.0 * float(TyreGrip.of(worst).sink))
	var spun := 0.0
	if absf(force) > pull:
		loose = maxf(loose, minf(0.6, absf(force) / maxf(pull, 1.0) - 0.95))
		force = signf(force) * pull
		spun = clampf(loose * 1.8, 0.0, 1.0)
	spin = lerpf(spin, spun, 1.0 - exp(-7.0 * delta))
	slip = lerpf(slip, clampf(loose * 1.6, 0.0, 1.0) if absf(v) > 0.8 or absf(throttle) > 0.3 else 0.0, 1.0 - exp(-9.0 * delta))
	on = String(worst)
	var stopping := 0.0
	if driver == null:
		stopping = 60.0
	elif back > 0.0 and v > 0.6:
		stopping = back * float(def().brake)
	elif gas > 0.0 and v < -0.6:
		stopping = gas * float(def().brake)
	# left standing with nobody on a pedal it stays where it is, hill or not
	held_still = driver != null and gas < 0.05 and back < 0.05 and absf(v) < (0.7 if held_still else 0.45) and held > 1
	if held_still:
		stopping = float(def().brake)
	# and stops no shorter than it holds (a brake is counted by the step)
	var most := bite * 0.25 * delta
	if stopping > most and absf(v) > 2.0:
		slip = maxf(slip, 0.45)
	for w in wheels:
		w.brake = minf(stopping, most) if driver else stopping
		if handbrake and not w.use_as_steering:
			w.brake = float(def().brake) * 1.4
		# VehicleBody3D drives towards +Z, and forgets a brake while it drives
		w.engine_force = 0.0 if w.brake > 0.0 else -force * 0.25
	if held > 0 and absf(v) > 0.3:
		apply_central_force(-linear_velocity.normalized() * (drag * clampf(absf(v) / 2.0, 0.0, 1.0) + AIR * v * v))
	var flat := linear_velocity - global_basis.y * linear_velocity.dot(global_basis.y)
	var out := (-global_basis.z).signed_angle_to(flat, global_basis.y) if v > 1.0 else 0.0
	steering = feel.step(delta, steer_input, v, out, SteerFeel.lock(v, float(k.base), front, float(k.steer), handbrake), SteerFeel.helped() and not handbrake)
	var b := driver != null and (stopping > 0.0 or handbrake) and not held_still
	if b != _braking:
		_braking = b
	_tail()
	hurt.step(delta, v)
	_upright(delta)
	_wash(delta, v)
	spray.step(delta, v, slip, worst, held > 1, up.normalized(), touch)
	_shown(delta, v)
	voice.step(delta, drive, v, _load, slip, worst, held > 0, _braking)


## Starts the engine once the driver sits; deep water and wounds stop it.
func _run(delta: float) -> void:
	dead = health <= 0.0
	var deep := 0.0
	if RideMount.terrain:
		var p := global_position
		deep = maxf(0.0, RideMount.terrain.water_level(Vector2(p.x, p.z), RojanRiver.WIDTH) - (p.y - ride)) if RideMount.terrain.river_distance(Vector2(p.x, p.z)) < RojanRiver.WIDTH * 0.5 else 0.0
	wading = deep
	drowned = 1.0 if deep > WADE else maxf(0.0, drowned - delta)
	if drive.running and (dead or deep > WADE):
		drive.running = false
		Sfx.play_at(voice.word("stop"), global_position, -2.0)
		Events.toast_requested.emit("The engine has stopped" if dead else "Too deep: the engine is out")
	if driver == null or drive.running or dead or drowned > 0.0:
		return
	if _starting > 0.0:
		var was := _starting
		_starting -= delta
		if was > 0.95 and _starting <= 0.95:
			_swing_to = 0.0
			Sfx.play_at(voice.word("start"), global_position, -3.0)
		if _starting <= 0.0:
			drive.running = true
			drive.rpm = drive.idle
			drive.gear = 1
	elif throttle != 0.0:
		_starting = 0.96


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
		hurt.spare(1.0)
		reset_physics_interpolation()


## Mud gathers off the road and dries off slowly; deep water washes it off.
func _wash(delta: float, v: float) -> void:
	_load = lerpf(_load, absf(throttle), 1.0 - exp(-6.0 * delta))
	var fast := clampf(maxf(absf(v) / 14.0, slip), 0.0, 1.0)
	var by := {"mud": 0.06, "water": -0.10, "snow": -0.004}.get(on, -0.0015) as float
	mud = clampf(mud + delta * by * (fast if by > 0.0 or on == "water" else 1.0), 0.0, 0.9)
	snowed = clampf(snowed + delta * (0.05 * fast if on == "snow" else (-0.2 if on == "water" else -0.012)), 0.0, 1.0)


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
			_mats[id].set_shader_parameter("snow", snowed)
	if driver == null:
		return
	_hud_t -= delta
	if _hud_t <= 0.0:
		_hud_t = 0.1
		Events.ride_changed.emit(hud_state(v))


func hud_state(v: float) -> Dictionary:
	return CarPanel.state(self, v)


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


## Whether place `n` is a seat in the cab, not a bench in the back.
func in_cab(n: int) -> bool:
	return n < 2 or kind == "offroader"


func seat_transform() -> Transform3D:
	return place(0)
