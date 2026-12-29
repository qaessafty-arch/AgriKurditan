class_name Speedboat
extends Offroader
## The motor boat on the Long Lake (F111). It is driven, sat in, mended, kept
## in the save and shown to friends as the cars are; only what is under it is
## other: it floats, lifts its bow and then planes as it gathers way, leans
## into a turn and slides wide of it, drags on the bottom at the shore and
## goes no further. JUMP and the handbrake do nothing.

const PUSH := 4.6              ## m/s² the motor gives at best
const TOP := 15.0              ## m/s: where the water's drag is as much
const ASTERN := 0.35           ## of the push, backwards
const HUMP := 5.0              ## m/s at which it climbs over its own bow wave
const SIDE := 1.5              ## how soon a slide sideways dies, 1/s
const TURN := 0.95             ## radians a second at its best
const DRAUGHT := 0.50          ## it needs this much water
const LOW := 0.13              ## how deep it lies at rest under its marks, m
const OUT := 1.15              ## m beside it one steps out to

var throw := 0.0               ## how hard the water flies, 0..1
var aground := false
var _motor: Node3D
var _prop: Node3D
var _wash_t := 0.0
var _wave := 0.0
var wake: BoatWake
var _foam: Array[GPUParticles3D] = []


func _build_look(_k: Dictionary) -> void:
	ride = 0.0
	drive = Drivetrain.new({"redline": 5600.0, "idle": 750.0})
	model = Node3D.new()
	model.name = "Model"
	add_child(model)
	var made := SpeedboatShape.parts()
	_piece(model, "Hull", made.hull, 700.0)
	_motor = Node3D.new()
	_motor.position = SpeedboatShape.MOTOR
	model.add_child(_motor)
	_piece(_motor, "Motor", made.motor, 420.0)
	_prop = _piece(_motor, "Prop", made.prop, 60.0)
	_prop.position = SpeedboatShape.PROP
	_steer = _piece(model, "Steer", made.wheel, 60.0)
	_steer.position = SpeedboatShape.HUB
	var glass := MeshInstance3D.new()
	glass.name = "Glass"
	glass.mesh = SpeedboatShape.glass()
	var g := StandardMaterial3D.new()
	g.albedo_color = Color(0.12, 0.16, 0.17, 0.30)
	g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	g.cull_mode = BaseMaterial3D.CULL_DISABLED
	g.roughness = 0.06
	glass.material_override = g
	glass.visibility_range_end = 160.0
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.add_child(glass)
	_dry()
	_beam = SpotLight3D.new()
	_beam.position = Vector3(0, 1.05, -1.9)
	_beam.rotation.x = -0.07
	_beam.spot_range = 55.0
	_beam.spot_angle = 24.0
	_beam.light_energy = 8.0
	_beam.light_color = Color(1.0, 0.95, 0.84)
	_beam.visible = false
	add_child(_beam)


## The floor lies lower than the lake's face, as a boat's does. A clear lid
## that only marks its depth is drawn before any water, so none is seen inside.
func _dry() -> void:
	var lid := MeshInstance3D.new()
	lid.name = "Lid"
	lid.mesh = SpeedboatShape.lid()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0, 0, 0, 0)
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.render_priority = -20
	lid.material_override = m
	lid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lid.visibility_range_end = 700.0
	model.add_child(lid)


func _piece(to: Node3D, named: String, mesh: Mesh, seen: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = named
	mi.mesh = mesh
	for i in mesh.get_surface_count():
		var src := mesh.surface_get_material(i)
		mi.set_surface_override_material(i, _surface(src.resource_name, src))
	mi.visibility_range_end = seen
	to.add_child(mi)
	return mi


## No wheels: a hull that floats.
func _build() -> void:
	var k := def()
	name = str(k.name)
	mass = float(k.mass)
	collision_layer = 1
	collision_mask = 1
	set_meta(&"struck", "metal")
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, 0.05, 0.3)
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp = 0.0
	for b: Array in k.solid:
		_collider(b[0], b[1])
	_build_look(k)
	contact_monitor = true
	max_contacts_reported = 4
	door = Interactable.create("Drive", 2.4, 1.6)
	door.position = Vector3(-0.2, 0.5, 0.4)
	add_child(door)
	door.interacted.connect(func(p: Player) -> void: p.enter_vehicle(self))


func _ready() -> void:
	add_to_group(GROUP)
	entered.connect(_on_entered)
	exited.connect(_on_exited)
	voice = CarVoice.new().setup(kind)
	add_child(voice)
	hurt = CarHurt.new().setup(self)
	add_child(hurt)
	var way := ParticleProcessMaterial.new()
	way.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	way.emission_box_extents = Vector3(0.10, 0.05, 0.55)
	way.gravity = Vector3(0, -7.0, 0)
	way.inherit_velocity_ratio = 0.45
	way.spread = 20.0
	way.angle_min = -180.0
	way.angle_max = 180.0
	way.scale_min = 0.45
	way.scale_max = 1.25
	way.scale_curve = WheelSpray._grow([[0.0, 0.5], [0.4, 1.1], [1.0, 1.5]])
	way.color_ramp = WheelSpray._ramp([[0.0, 0.5], [0.12, 0.85], [0.6, 0.45], [1.0, 0.0]])
	way.color = Color(0.86, 0.91, 0.94)
	for s: float in [1.0, -1.0, 0.0]:
		var p := GPUParticles3D.new()
		var w := way.duplicate() as ParticleProcessMaterial
		w.direction = Vector3(s, 0.45, 0.2) if s != 0.0 else Vector3(0, 0.7, 1.0)
		p.position = Vector3(s * 0.85, 0.0, -0.4 if s != 0.0 else 3.35)
		p.amount = maxi(10, int(46 * Settings.quality_value(0.5, 1.0, 1.4)))
		p.lifetime = 0.5
		p.local_coords = false
		p.emitting = false
		p.process_material = w
		p.draw_pass_1 = WheelSpray._quad(WheelSpray._dust_mat(BoatWake.drops(), 0.25), 0.62)
		p.fixed_fps = 30
		p.visibility_aabb = AABB(Vector3(-20, -4, -20), Vector3(40, 14, 40))
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
		_foam.append(p)
	wake = BoatWake.new()
	wake.name = "Wake"
	add_child(wake)


func _on_entered(p: Player) -> void:
	super._on_entered(p)
	_swing_to = 0.0


func _tail() -> void:
	pass


## The lake's surface where a boat can float, or NAN.
static func surface_at(p: Vector2) -> float:
	var t := RideMount.terrain
	return t.lake2_level if t and RojanLake.off(p) < 0.0 else NAN


static func depth_at(p: Vector2) -> float:
	var y := surface_at(p)
	return 0.0 if is_nan(y) else y - RideMount.terrain.height(p.x, p.y)


## Lays it on the water at `at`; where there is none, at its own mooring.
func moor(at: Vector3, yaw: float) -> void:
	var p := Vector2(at.x, at.z)
	if depth_at(p) < DRAUGHT:
		var home := mooring()
		p = Vector2(home.origin.x, home.origin.z)
		yaw = home.basis.get_euler().y
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	var y := surface_at(p)
	global_transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, 0.0 if is_nan(y) else y, p.y))
	reset_physics_interpolation()


## Alongside the landing's jetty, across from the rowing boat, its bow out.
static func mooring() -> Transform3D:
	var j: Dictionary = RojanShore.jetties()[0]
	var dir: Vector2 = j.dir
	var at: Vector2 = (j.base as Vector2) + dir * (float(j.long) - 3.2) - dir.orthogonal() * (RojanShore.WIDE * 0.5 + SpeedboatShape.BEAM * 0.5 + 0.35)
	return Transform3D(Basis(Vector3.UP, atan2(-dir.x, -dir.y)), Vector3(at.x, 0.0, at.y))


# --- on the water ------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_was_at = SmoothStep.moved(self, _was_at)
	if puppet:
		door.enabled = false
		return
	door.enabled = can_enter()
	if solid.is_valid():
		freeze = driver == null and not solid.call(global_position.x, global_position.z)
	if freeze:
		return
	var v := forward_speed()
	_run(delta)
	_gas = move_toward(_gas, throttle if driver else 0.0, 2.4 * delta)
	var push := 0.0
	if drive.running:
		push = _gas * PUSH * hurt.pull() * (1.0 if _gas > 0.0 else ASTERN)
	var share := absf(_gas) if drive.running else 0.0
	drive.gear = -1 if _gas < -0.05 else (1 if _gas > 0.05 else 0)
	drive.rpm = lerpf(drive.rpm, (drive.idle + (drive.redline * 0.94 - drive.idle) * (0.62 * share + 0.36 * share * clampf(absf(v) / TOP, 0.0, 1.0))) if drive.running else 0.0, 1.0 - exp(-3.2 * delta))
	feel.share = move_toward(feel.share, steer_input if driver else 0.0, (2.2 if absf(steer_input) > absf(feel.share) else 3.4) * delta)
	steering = feel.share * 0.5
	_swim(delta, v, push)
	on = "water"
	slip = 0.0
	hurt.step(delta, v)
	_load = lerpf(_load, share, 1.0 - exp(-6.0 * delta))
	voice.step(delta, drive, 0.0, _load, 0.0, &"water", false)
	_seen(delta, v)
	if driver:
		_hud_t -= delta
		if _hud_t <= 0.0:
			_hud_t = 0.1
			Events.ride_changed.emit(hud_state(v))


## How high the bow rides over level at a speed, radians: up over the hump,
## then nearly flat on the plane.
static func trim(v: float) -> float:
	var x := maxf(0.0, v) / HUMP
	return 0.125 * x * x * exp(1.0 - x * x) + 0.035 * smoothstep(HUMP, TOP, v)


## How fast it comes round, radians a second to the left, with the helm at
## `helm` (-1..1): the motor's own push turns it even as it lies still.
static func turning(helm: float, v: float, gas: float) -> float:
	var pace := clampf(v / 4.0, -1.0, 1.0)
	return helm * TURN * (pace * lerpf(1.0, 0.72, clampf(absf(v) / TOP, 0.0, 1.0)) + 0.30 * gas * (1.0 - absf(pace)))


func _swim(delta: float, v: float, push: float) -> void:
	var p := Vector2(global_position.x, global_position.z)
	var top := surface_at(p)
	if RideMount.terrain == null:    # no lake about: it lies where it is
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
		apply_central_force(Vector3.UP * 9.8 * gravity_scale * mass)
		return
	if is_nan(top):                  # lifted out of the lake: back to the mooring
		moor(global_position, rotation.y)
		return
	var ahead := -global_basis.z
	ahead.y = 0.0
	ahead = ahead.normalized()
	var left := Vector3(ahead.z, 0.0, -ahead.x)
	var flat := Vector3(linear_velocity.x, 0.0, linear_velocity.z)
	var pull := ahead * (push - PUSH / (TOP * TOP) * v * absf(v) - 0.10 * v)
	pull -= left * flat.dot(left) * SIDE
	# the bottom takes hold of it, and it slides back to where it floats
	aground = false
	for end: float in [1.0, -1.0]:
		var tip := p + Vector2(ahead.x, ahead.z) * SpeedboatShape.LONG * 0.44 * end
		var short := DRAUGHT - depth_at(tip)
		if short > 0.0:
			aground = true
			var in_way := (RojanLake.AT - tip).normalized()
			var off := Vector3(in_way.x, 0.0, in_way.y)
			pull += off * minf(short, 0.6) * 14.0 - off * minf(0.0, flat.dot(off)) * 6.0 - flat * 0.8
	_wave += delta
	var pace := clampf(absf(v) / TOP, 0.0, 1.0)
	var rough := 0.02 + 0.035 * pace
	var to_y := top - LOW + 0.09 * smoothstep(HUMP, TOP, v) + rough * sin(_wave * (1.4 + 7.0 * pace))
	pull.y = (to_y - global_position.y) * 26.0 - linear_velocity.y * 8.5
	apply_central_force((pull + Vector3.UP * 9.8 * gravity_scale) * mass)
	# its attitude: up at the bow, leaning into the turn
	var rate := turning(feel.share, v, _gas if drive.running else 0.0)
	var want_up := (Vector3.UP + ahead * (-trim(v) + 0.012 * sin(_wave * (1.1 + 8.0 * pace)))
			+ left * (clampf(rate * v * 0.028, -0.30, 0.30) + 0.014 * sin(_wave * 0.9))).normalized()
	var turn := global_basis.y.cross(want_up) * 5.0
	angular_velocity = angular_velocity.lerp(Vector3(turn.x, rate, turn.z), 1.0 - exp(-4.0 * delta))
	sleeping = false if driver or absf(to_y - global_position.y) > 0.1 else sleeping


func _run(delta: float) -> void:
	dead = health <= 0.0
	if drive.running and dead:
		drive.running = false
		Sfx.play_at(voice.word("stop"), global_position, -2.0)
		Events.toast_requested.emit("The engine has stopped")
	if driver == null or drive.running or dead:
		return
	if _starting > 0.0:
		var was := _starting
		_starting -= delta
		if was > 0.95 and _starting <= 0.95:
			Sfx.play_at(voice.word("start"), global_position, -3.0)
		if _starting <= 0.0:
			drive.running = true
			drive.rpm = drive.idle
	elif throttle != 0.0:
		_starting = 0.96


## What it throws up and leaves behind, its wheel, motor and propeller.
func _seen(delta: float, v: float) -> void:
	var pace := clampf(absf(v) / TOP, 0.0, 1.0)
	_steer.rotation = Vector3(-SpeedboatShape.RAKE, 0.0, 0.0)
	_steer.rotate_object_local(Vector3.BACK, steering * WHEEL_TURN)
	_motor.rotation.y = -steering
	_prop.rotate_object_local(Vector3.BACK, drive.rpm * delta * 0.05)
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var near := cam != null and cam.global_position.distance_to(global_position) < 220.0
	throw = smoothstep(2.0, 9.0, absf(v)) if near else 0.0
	for i in _foam.size():
		var strong := throw if i < 2 else maxf(throw, 0.35 * _load if near and drive.running else 0.0)
		if i < 2:        # more on the side it leans to
			strong *= clampf(1.0 + feel.share * (1.0 if i == 1 else -1.0) * 0.7, 0.2, 1.6)
		_foam[i].emitting = strong > 0.05
		_foam[i].amount_ratio = clampf(strong, 0.05, 1.0)
		var way := _foam[i].process_material as ParticleProcessMaterial
		way.initial_velocity_min = 0.8 + 1.6 * pace
		way.initial_velocity_max = 1.6 + 4.2 * pace
	var top := surface_at(Vector2(global_position.x, global_position.z))
	if is_nan(top):
		return
	var stern := global_position + global_basis.z * 2.8
	wake.step(delta, Vector3(stern.x, top + 0.035, stern.z), -global_basis.z, smoothstep(1.2, 8.0, v) if near else 0.0)
	_wash_t -= delta
	if near and absf(v) > 0.6 and absf(v) < 5.0 and _wash_t <= 0.0:      # slow, it only rings the water
		_wash_t = 0.4
		WaterFx.ring(get_parent(), Vector3(stern.x, top + 0.02, stern.z), 0.5 + 0.9 * pace, 1.6 + 1.6 * pace, 0.16)


## Beside it, on the side they are.
func mending_spot(from: Vector3) -> Vector3:
	return global_transform * Vector3(signf(to_local(from).x) * 1.6, 0.3, 0.6)


func puppet_step(delta: float, v: float) -> void:
	drive.running = v >= 0.0
	drive.rpm = lerpf(drive.rpm, 900.0 + maxf(0.0, v) * 280.0, 1.0 - exp(-4.0 * delta))
	voice.step(delta, drive, 0.0, 0.5 if v > 0.5 else 0.0, 0.0, &"water", false)
	if v >= 0.0:
		_load = clampf(v / TOP, 0.0, 1.0)
		_seen(delta, v)
	else:
		for f in _foam:
			f.emitting = false


func set_lamps(v: bool) -> void:
	lamps = v
	_beam.visible = v and not hurt.dark
	_mats["headlamp"].set_shader_parameter("lit", 2.4 if _beam.visible else 0.0)
	_mats["gauge"].set_shader_parameter("lit", 0.5 if v else 0.0)


func hud_state(v: float) -> Dictionary:
	var d := super.hud_state(v)
	d.merge({"gear": {-1: "R", 0: "N", 1: "F"}[clampi(drive.gear, -1, 1)] if drive.running else "-", "boat": true, "low": false, "hold": false,
		"mode": "Aground" if aground else "On the water", "steer": -feel.share,
		"chips": [["Engine", drive.running], ["Lights", lamps]],
		"words": {"dodge": "LIGHTS", "reload": "HORN", "shoot": "GO", "attack": "BRAKE"}}, true)
	return d


func place(n: int) -> Transform3D:
	return global_transform * Transform3D(Basis.IDENTITY, (SpeedboatShape.SEATS[clampi(n, 0, 3)] as Vector3) + Vector3(0, SpeedboatShape.FLOOR - SeatFeet.FLOOR, -0.17))


func in_cab(_n: int) -> bool:
	return true


## Onto the jetty beside it, else over the side into the water.
func exit_point(first := -1.0) -> Vector3:
	var best := Vector3.INF
	var space := get_world_3d().direct_space_state
	for side: float in [first, -first]:
		for z: float in [0.3, 1.6, -1.0]:
			var at := global_transform * Vector3(side * (SpeedboatShape.BEAM * 0.5 + OUT * 0.75), 0.0, z)
			var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.2, at + Vector3.DOWN * 0.3, 1, [get_rid()])
			var hit := space.intersect_ray(q)
			if not hit.is_empty() and (hit.normal as Vector3).y > 0.7 and (hit.position as Vector3).y < global_position.y + 1.4:
				return (hit.position as Vector3) + Vector3.UP * 0.05
			if best == Vector3.INF and hit.is_empty():
				best = at
	if best != Vector3.INF:
		var bed := RideMount.terrain.height(best.x, best.z) if RideMount.terrain else -INF
		best.y = maxf(bed + 0.05, global_position.y - 1.2)
	return best
