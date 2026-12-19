class_name Car
extends VehicleBody3D
## A wheeled vehicle (Phase 6): Godot's VehicleBody3D with four wheels,
## engine, brakes and suspension set from data (KINDS), and a door the
## player uses with the contextual button. Built from boxes and cylinders
## (no imported model), in flat colours.
##
## The player drives with the move stick: forward/back is throttle and
## reverse, left/right steers; jump is the handbrake. Single-player for
## now: in co-op the door stays shut, since the host would have to own and
## sync the car as it does props.

signal entered(driver: Player)
signal exited(driver: Player)

const KINDS := {
	"runabout": {"name": "Runabout", "mass": 900.0, "engine": 2600.0, "brake": 25.0, "steer": 0.5,
		"max_speed": 22.0, "reverse": 0.45, "travel": 0.25, "stiffness": 40.0, "damping": 2.2,
		"rest": 0.45, "wheel_radius": 0.36, "track": 1.5, "base": 2.4, "friction": 4.0,
		"body": Vector3(1.8, 0.7, 3.8), "color": "6f6a5c"},
}
const STEER_RATE := 2.5       # radians a second the wheels turn
const DOOR_RANGE := 1.4
const CLEARANCE := 0.45       # body underside above the car's origin

var kind := "runabout"
var driver: Player
var throttle := 0.0           # -1 .. 1 (negative: reverse)
var steer_input := 0.0        # -1 (right) .. 1 (left)
var handbrake := false
var door: Interactable
var wheels: Array[VehicleWheel3D] = []


static func make(p_kind := "runabout") -> Car:
	var c := Car.new()
	c.kind = p_kind if KINDS.has(p_kind) else "runabout"
	c._build()
	return c


func def() -> Dictionary:
	return KINDS[kind]


func _build() -> void:
	var k := def()
	name = str(k.name)
	mass = float(k.mass)
	collision_layer = 1
	collision_mask = 1
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, -0.15, 0)
	var size: Vector3 = k.body
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	cs.position = Vector3(0, size.y * 0.5 + CLEARANCE, 0)
	add_child(cs)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(str(k.color))
	paint.roughness = 0.75
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.12, 0.12, 0.12)
	dark.roughness = 0.9
	_box(Vector3(size.x, size.y, size.z), Vector3(0, size.y * 0.5 + CLEARANCE, 0), paint)
	_box(Vector3(size.x * 0.9, 0.5, size.z * 0.45), Vector3(0, size.y + CLEARANCE + 0.25, -0.2), paint)   # cabin
	var half_track := float(k.track) * 0.5
	var half_base := float(k.base) * 0.5
	for spot: Array in [[Vector3(half_track, 0.3, -half_base), true], [Vector3(-half_track, 0.3, -half_base), true],
			[Vector3(half_track, 0.3, half_base), false], [Vector3(-half_track, 0.3, half_base), false]]:
		var w := VehicleWheel3D.new()
		w.position = spot[0]
		w.use_as_steering = spot[1]          # the front pair steers (-Z is forward)
		w.use_as_traction = not spot[1]      # the rear pair drives
		w.wheel_radius = float(k.wheel_radius)
		w.wheel_rest_length = float(k.rest)
		w.suspension_travel = float(k.travel)
		w.suspension_stiffness = float(k.stiffness)
		w.damping_compression = float(k.damping) * 0.6
		w.damping_relaxation = float(k.damping)
		w.wheel_friction_slip = float(k.friction)
		w.suspension_max_force = float(k.mass) * 20.0
		var tyre := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = float(k.wheel_radius)
		cyl.bottom_radius = float(k.wheel_radius)
		cyl.height = 0.25
		tyre.mesh = cyl
		tyre.rotation_degrees = Vector3(0, 0, 90)
		tyre.material_override = dark
		w.add_child(tyre)
		add_child(w)
		wheels.append(w)
	door = Interactable.create("Drive", DOOR_RANGE, 1.8)
	door.position = Vector3(-size.x * 0.5 - 0.4, 0, -0.2)
	add_child(door)
	door.interacted.connect(func(p: Player) -> void: p.enter_vehicle(self))


func _box(size: Vector3, pos: Vector3, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.position = pos
	m.material_override = mat
	add_child(m)


## Forward speed in m/s (negative when reversing).
func forward_speed() -> float:
	return linear_velocity.dot(-global_basis.z)


func can_enter() -> bool:
	return driver == null and not Net.active()


func drive_input(p_throttle: float, p_steer: float, p_handbrake: bool) -> void:
	throttle = clampf(p_throttle, -1.0, 1.0)
	steer_input = clampf(p_steer, -1.0, 1.0)
	handbrake = p_handbrake
	if throttle != 0.0 or steer_input != 0.0:
		sleeping = false   # a parked car falls asleep; the engine wakes it


func _physics_process(delta: float) -> void:
	var k := def()
	steering = move_toward(steering, steer_input * float(k.steer), STEER_RATE * delta)
	var v := forward_speed()
	var force := 0.0
	brake = 0.0
	if driver == null:
		brake = float(k.brake) * 0.4   # parked
	elif handbrake:
		brake = float(k.brake)
	elif throttle > 0.0:
		if v < -0.5:
			brake = float(k.brake) * throttle   # moving backwards: brake first
		elif v < float(k.max_speed):
			force = float(k.engine) * throttle
	elif throttle < 0.0:
		if v > 0.5:
			brake = float(k.brake) * -throttle
		elif v > -float(k.max_speed) * float(k.reverse):
			force = float(k.engine) * throttle * 0.6
	engine_force = -force   # VehicleBody3D drives towards +Z; ours faces -Z
	door.enabled = can_enter()


## Where the driver sits, in world space.
func seat_transform() -> Transform3D:
	var size: Vector3 = def().body
	return global_transform * Transform3D(Basis.IDENTITY, Vector3(-size.x * 0.2, size.y * 0.5 + CLEARANCE - 0.25, -0.1))


## A clear spot beside the door to step out to, or INF if blocked.
func exit_point() -> Vector3:
	var size: Vector3 = def().body
	var space := get_world_3d().direct_space_state
	for side: float in [-1.0, 1.0]:
		var p := global_transform * Vector3(side * (size.x * 0.5 + 0.8), 0.9, -0.2)
		var q := PhysicsShapeQueryParameters3D.new()
		var s := CapsuleShape3D.new()
		s.radius = 0.35
		s.height = 1.6
		q.shape = s
		q.transform = Transform3D(Basis.IDENTITY, p)
		q.exclude = [get_rid()]
		if space.intersect_shape(q, 1).is_empty():
			return p + Vector3.DOWN * 0.8
	return Vector3.INF
