class_name Car
extends VehicleBody3D
## A wheeled vehicle (Phase 6): Godot's VehicleBody3D with four wheels,
## engine, brakes and suspension set from data (KINDS), and a door the
## player uses with the contextual button. Modelled in code (no imported
## model): a side profile with wheel arches swept into the body, a glass
## cabin with pillars and roof, seats, a steering wheel, lights and
## bumpers, in flat colours. The driver sits low inside, seen through the
## glass.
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
		"body": Vector3(1.8, 0.7, 3.8), "color": "5d7482"},
	"offroader": {"name": "Off-roader", "mass": 1950.0, "engine": 0.0, "brake": 58.0, "steer": 0.58,
		"max_speed": 36.0, "reverse": 0.3, "travel": 0.30, "stiffness": 21.0, "damping": 2.3,
		"rest": 0.38, "wheel_radius": 0.405, "track": 1.56, "base": 2.75, "friction": 1.12,
		"body": Vector3(1.84, 0.7, 4.4), "color": "6b7257", "ride": 0.62, "hang": 0.055},
	"pickup": {"name": "Pickup", "mass": 1880.0, "engine": 0.0, "brake": 58.0, "steer": 0.58,
		"max_speed": 36.0, "reverse": 0.3, "travel": 0.30, "stiffness": 21.0, "damping": 2.3,
		"rest": 0.38, "wheel_radius": 0.405, "track": 1.56, "base": 2.75, "friction": 1.06,
		"body": Vector3(1.84, 0.7, 4.6), "color": "aaa798", "ride": 0.62, "hang": 0.055, "roof_back": 0.3},
	"wagon": {"name": "Family 4x4", "mass": 2300.0, "engine": 0.0, "brake": 68.0, "steer": 0.58,
		"max_speed": 36.0, "reverse": 0.3, "travel": 0.32, "stiffness": 18.0, "damping": 2.3,
		"rest": 0.465, "wheel_radius": 0.405, "track": 1.56, "base": 2.95, "friction": 1.08,
		"body": Vector3(1.84, 0.7, 4.8), "color": "8f8468", "ride": 0.62, "hang": 0.055, "middle": 0.095,
		"gears": {"torque": 400.0},
		"solid": [[Vector3(1.84, 0.58, 4.77), Vector3(0, 0.27, 0.215)], [Vector3(1.62, 0.76, 2.86), Vector3(0, 0.94, 1.05)]]},
	"truck": {"name": "Truck", "mass": 4100.0, "engine": 0.0, "brake": 105.0, "steer": 0.52,
		"max_speed": 24.0, "reverse": 0.3, "travel": 0.32, "stiffness": 20.0, "damping": 2.4,
		"rest": 0.46, "wheel_radius": 0.486, "track": 1.70, "base": 3.50, "friction": 1.0,
		"body": Vector3(2.1, 0.7, 5.8), "color": "56604a", "ride": 0.80, "hang": -0.04, "lift": 0.42, "middle": 0.20,
		"gears": {"ratios": [5.2, 2.9, 1.7, 1.0], "reverse": 5.0, "final": 5.6, "torque": 470.0, "redline": 3000.0, "idle": 650.0, "low": 1.9, "wheel_radius": 0.486},
		"solid": [[Vector3(2.0, 0.40, 5.7), Vector3(0, 0.18, 0.36)], [Vector3(1.9, 0.45, 1.7), Vector3(0, 0.55, -1.55)],
			[Vector3(1.74, 1.15, 1.2), Vector3(0, 0.93, -0.05)], [Vector3(0.10, 0.80, 2.5), Vector3(1.05, 0.72, 1.94)],
			[Vector3(0.10, 0.80, 2.5), Vector3(-1.05, 0.72, 1.94)], [Vector3(2.1, 0.80, 0.10), Vector3(0, 0.72, 0.68)],
			[Vector3(2.1, 0.80, 0.10), Vector3(0, 0.72, 3.20)]]},
	"speedboat": {"name": "Motor boat", "mass": 950.0, "engine": 0.0, "brake": 0.0, "steer": 0.5, "max_speed": 15.0,
		"wheel_radius": 0.4, "base": 2.0, "friction": 1.0, "body": Vector3(2.14, 0.9, 5.8), "color": "e4e0d6",
		"solid": [[Vector3(1.90, 0.34, 4.4), Vector3(0, -0.08, 0.6)], [Vector3(1.0, 0.7, 1.5), Vector3(0, 0.45, -2.1)],
			[Vector3(0.12, 0.6, 4.3), Vector3(1.0, 0.35, 0.7)], [Vector3(0.12, 0.6, 4.3), Vector3(-1.0, 0.35, 0.7)],
			[Vector3(1.9, 0.5, 0.2), Vector3(0, 0.3, 2.8)]]},
}
const STEER_RATE := 2.5       # radians a second the wheels turn
const DOOR_RANGE := 1.4
# Heights and lengths in the car's own frame. Its origin rides 0.42 m above
# the ground on the springs; -Z is forward.
const FLOOR := -0.02          # collision underside (0.4 m above the ground)
const SILL := -0.14           # the drawn body's lowest edge
const BELT := 0.56            # top of the doors, and the bonnet's rear edge
const ROOF := 1.06            # roof top, about 1.5 m above the ground
const ROOF_FRONT := -0.2
const ROOF_BACK := 1.15
const SEAT := Vector3(-0.38, -0.49, 0.0)   # the driver's origin: hips low, head under the roof
const STEERING := Vector3(-0.38, 0.52, -0.2)
const HIPS_BACK := 0.35   # the seated model's hips sit this far behind its origin

const TRIM := 1.3             ## parts shorter than this, corner to corner (m)
const TRIM_SEEN := 220.0       ## are drawn from this near only

var _was_at := Vector3.INF
var kind := "runabout"
var paint := ""
var wreck := false            ## stands where it was left: nobody drives it
var driver: Player
var throttle := 0.0           # -1 .. 1 (negative: reverse)
var steer_input := 0.0        # -1 (right) .. 1 (left)
var handbrake := false
var door: Interactable
## Says whether the ground at (x, z) is solid; a car over ground that is not
## loaded waits, frozen, instead of falling. Unset: always solid.
var solid := Callable()
## The drawn ground's height at (x, z), for keeping a car above it (B30).
var ground_height := Callable()
var wheels: Array[VehicleWheel3D] = []


## `p_paint`: another colour for the body, as "rrggbb".
static func make(p_kind := "runabout", p_paint := "") -> Car:
	var c: Car = load("res://vehicles/speedboat.gd").new() if p_kind == "speedboat" else load("res://vehicles/offroader.gd").new() if p_kind in Offroader.MADE else Car.new()
	c.kind = p_kind if KINDS.has(p_kind) else "runabout"
	c.paint = p_paint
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
	set_meta(&"struck", "metal")   # GunImpact
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, -0.15, 0)
	var size: Vector3 = k.body
	# Solid where the body is: the lower body, and the cabin under the roof.
	# `solid` gives the boxes of one that is built otherwise: [size, middle].
	for b: Array in k.get("solid", []):
		_collider(b[0], b[1])
	if not k.has("solid"):
		_collider(Vector3(size.x, BELT - FLOOR, size.z), Vector3(0, (BELT + FLOOR) * 0.5, 0))
		var back := float(k.get("roof_back", ROOF_BACK))
		_collider(Vector3(size.x - 0.2, ROOF - BELT, back - ROOF_FRONT + 0.4), Vector3(0, (ROOF + BELT) * 0.5, (ROOF_FRONT + back) * 0.5))
	_build_look(k)
	var half_track := float(k.track) * 0.5
	var half_base := float(k.base) * 0.5
	var hang := float(k.get("hang", 0.3))
	var mid := float(k.get("middle", 0.0))   # the axles' middle, behind the origin
	for spot: Array in [[Vector3(half_track, hang, mid - half_base), true], [Vector3(-half_track, hang, mid - half_base), true],
			[Vector3(half_track, hang, mid + half_base), false], [Vector3(-half_track, hang, mid + half_base), false]]:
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
		cyl.height = 0.24
		tyre.mesh = cyl
		tyre.rotation_degrees = Vector3(0, 0, 90)
		tyre.material_override = _mat(Color(0.1, 0.1, 0.1), 0.95)
		w.add_child(tyre)
		var hub := MeshInstance3D.new()
		var hc := CylinderMesh.new()
		hc.top_radius = float(k.wheel_radius) * 0.55
		hc.bottom_radius = hc.top_radius
		hc.height = 0.04
		hub.mesh = hc
		hub.rotation_degrees = Vector3(0, 0, 90)
		hub.position = Vector3(signf(spot[0].x) * 0.12, 0, 0)
		hub.material_override = _mat(Color(0.62, 0.62, 0.6), 0.5)
		w.add_child(hub)
		add_child(w)
		wheels.append(w)
	door = Interactable.create("Drive", DOOR_RANGE, 1.8)
	door.position = Vector3(-size.x * 0.5 - 0.4, 0, -0.2)
	add_child(door)
	door.interacted.connect(func(p: Player) -> void: p.enter_vehicle(self))
	_drop_trim_far_off()


func _collider(size: Vector3, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	cs.position = pos
	add_child(cs)


## The body's side profile in (z, y), with an arch over each axle.
func _profile(size: Vector3, half_base: float) -> PackedVector2Array:
	var hz := size.z * 0.5
	var r := 0.47
	var pts := PackedVector2Array()
	pts.append(Vector2(-hz + 0.02, SILL + 0.06))
	for zc: float in [-half_base, half_base]:
		pts.append(Vector2(zc - r, SILL))
		for i in range(1, 12):
			var a := PI - PI * i / 12.0
			pts.append(Vector2(zc + r * cos(a), SILL + r * sin(a)))
		pts.append(Vector2(zc + r, SILL))
	pts.append(Vector2(hz - 0.02, SILL + 0.06))
	pts.append(Vector2(hz + 0.02, 0.3))
	pts.append(Vector2(hz - 0.02, 0.47))
	pts.append(Vector2(hz - 0.12, BELT))
	pts.append(Vector2(-0.8, BELT - 0.02))   # the cowl, below the windscreen
	pts.append(Vector2(-hz + 0.15, 0.42))    # the bonnet slopes to the nose
	pts.append(Vector2(-hz - 0.02, 0.3))
	return pts


func _build_look(k: Dictionary) -> void:
	var size: Vector3 = k.body
	var half_base := float(k.base) * 0.5
	var coat := _mat(Color(paint if paint != "" else str(k.color)), 0.6)
	var trim := _mat(Color(0.16, 0.16, 0.17), 0.85)
	var cloth := _mat(Color(0.24, 0.22, 0.2), 0.95)
	var glass := _mat(Color(0.16, 0.2, 0.24, 0.38), 0.15)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var hz := size.z * 0.5
	# body
	_extrude(_profile(size, half_base), size.x, 0.0, coat)
	for zc: float in [-half_base, half_base]:   # the inside of each arch
		_part(Vector3(size.x - 0.55, 0.45, 0.94), Vector3(0, SILL + 0.24, zc), trim)
	# cabin: glass, roof and pillars
	var g := PackedVector2Array([Vector2(-0.82, BELT - 0.02), Vector2(ROOF_FRONT, ROOF - 0.04),
		Vector2(ROOF_BACK, ROOF - 0.04), Vector2(hz - 0.2, BELT)])
	_extrude(g, size.x - 0.2, 0.0, glass)
	_extrude(PackedVector2Array([Vector2(ROOF_FRONT - 0.04, ROOF - 0.06), Vector2(ROOF_BACK + 0.04, ROOF - 0.06),
		Vector2(ROOF_BACK, ROOF), Vector2(ROOF_FRONT, ROOF)]), size.x - 0.14, 0.0, coat)
	var px := (size.x - 0.2) * 0.5
	for side: float in [-1.0, 1.0]:
		_strut(Vector2(-0.82, BELT - 0.02), Vector2(ROOF_FRONT, ROOF - 0.04), side * px, coat)   # A pillar
		_strut(Vector2(ROOF_BACK, ROOF - 0.04), Vector2(hz - 0.2, BELT), side * px, coat)        # C pillar
		_strut(Vector2(0.72, BELT), Vector2(0.72, ROOF - 0.04), side * px, coat)                    # B pillar
		_part(Vector3(0.12, 0.1, 0.07), Vector3(side * (size.x * 0.5 + 0.06), BELT + 0.07, -0.62), trim)   # mirror
		_part(Vector3(0.34, 0.14, 0.04), Vector3(side * 0.58, 0.33, -hz - 0.01), _mat(Color(0.93, 0.91, 0.82), 0.3))   # headlight
		_part(Vector3(0.3, 0.12, 0.04), Vector3(side * 0.62, 0.4, hz + 0.01), _mat(Color(0.5, 0.1, 0.08), 0.4))       # tail light
	_part(Vector3(0.62, 0.13, 0.03), Vector3(0, 0.28, -hz - 0.02), trim)   # grille
	for z: float in [-hz - 0.03, hz + 0.03]:
		_part(Vector3(size.x + 0.04, 0.13, 0.12), Vector3(0, SILL + 0.14, z), trim)   # bumpers
	# inside: seats, dashboard and the wheel
	for x: float in [SEAT.x, -SEAT.x]:
		_part(Vector3(0.5, 0.14, 0.5), Vector3(x, 0.03, SEAT.z + HIPS_BACK), cloth)
		var back := _part(Vector3(0.5, 0.66, 0.12), Vector3(x, 0.4, SEAT.z + HIPS_BACK + 0.3), cloth)
		back.rotation.x = -0.18
	_part(Vector3(size.x - 0.24, 0.14, 0.3), Vector3(0, BELT - 0.03, -0.66), trim)
	var wheel := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.14
	torus.outer_radius = 0.18
	wheel.mesh = torus
	wheel.material_override = trim
	wheel.position = STEERING
	wheel.rotation.x = deg_to_rad(65.0)
	add_child(wheel)


func _mat(c: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


## Lamps, trim, wheels: a draw each, and nothing to see from across a
## valley. The body and cab stay in sight.
func _drop_trim_far_off() -> void:
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if m.mesh and m.mesh.get_aabb().size.length() < TRIM:
			m.visibility_range_end = TRIM_SEEN


func _part(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.position = pos
	m.material_override = mat
	add_child(m)
	return m


## A thin bar from a to b in the (z, y) plane, at x.
func _strut(a: Vector2, b: Vector2, x: float, mat: Material) -> void:
	var d := b - a
	var m := _part(Vector3(0.07, d.length() + 0.04, 0.08), Vector3(x, (a.y + b.y) * 0.5, (a.x + b.x) * 0.5), mat)
	m.rotation.x = atan2(d.x, d.y)   # the bar's own Y turned onto (z, y) = d


## A flat-shaded solid: the (z, y) outline swept across width w, centred on x0.
func _extrude(outline: PackedVector2Array, w: float, x0: float, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var l := x0 - w * 0.5
	var r := x0 + w * 0.5
	var v := func(x: float, p: Vector2) -> Vector3: return Vector3(x, p.y, p.x)
	var idx := Geometry2D.triangulate_polygon(outline)
	for i in range(0, idx.size(), 3):
		var a: Vector2 = outline[idx[i]]
		var b: Vector2 = outline[idx[i + 1]]
		var c: Vector2 = outline[idx[i + 2]]
		_tri(st, v.call(r, a), v.call(r, b), v.call(r, c), Vector3.RIGHT)
		_tri(st, v.call(l, a), v.call(l, b), v.call(l, c), Vector3.LEFT)
	var cw := Geometry2D.is_polygon_clockwise(outline)
	for i in outline.size():
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % outline.size()]
		var e := b - a
		var n2 := Vector2(e.y, -e.x).normalized()   # outward for a counter-clockwise outline
		if cw:
			n2 = -n2
		var n := Vector3(0, n2.y, n2.x)
		_tri(st, v.call(l, a), v.call(r, a), v.call(r, b), n)
		_tri(st, v.call(l, a), v.call(r, b), v.call(l, b), n)
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = mat
	add_child(m)


## One triangle facing n (Godot draws clockwise triangles as front faces).
func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
	if (b - a).cross(c - a).dot(n) > 0.0:
		var t := b
		b = c
		c = t
	for p: Vector3 in [a, b, c]:
		st.set_normal(n)
		st.add_vertex(p)


## Forward speed in m/s (negative when reversing).
func forward_speed() -> float:
	return linear_velocity.dot(-global_basis.z)


func can_enter() -> bool:
	return driver == null and not wreck and not Net.active()


func drive_input(p_throttle: float, p_steer: float, p_handbrake: bool) -> void:
	throttle = clampf(p_throttle, -1.0, 1.0)
	steer_input = clampf(p_steer, -1.0, 1.0)
	handbrake = p_handbrake
	if throttle != 0.0 or steer_input != 0.0:
		sleeping = false   # a parked car falls asleep; the engine wakes it


func _enter_tree() -> void:
	SmoothStep.on(self)


func _physics_process(delta: float) -> void:
	_was_at = SmoothStep.moved(self, _was_at)
	if wreck:
		freeze = true
		door.enabled = false
		return
	if solid.is_valid():
		var ready: bool = solid.call(global_position.x, global_position.z)
		freeze = driver == null and not ready
		if not freeze and ground_height.is_valid():
			_keep_up(ready)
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


## Never under the map (B30). A driven car is not frozen when the solid ground
## is not there yet, so it is held at its ride height until it is; and a car
## found well under solid ground is put back on it, on its wheels.
func _keep_up(ready: bool) -> void:
	var floor_y: float = ground_height.call(global_position.x, global_position.z)
	if ready and global_position.y < floor_y - 1.0:
		global_transform = Transform3D(Basis(Vector3.UP, global_rotation.y), Vector3(global_position.x, floor_y + 0.75, global_position.z))
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
		reset_physics_interpolation()
	elif not ready and global_position.y < floor_y + float(def().get("ride", 0.42)):
		global_position.y = floor_y + float(def().get("ride", 0.42))
		linear_velocity.y = maxf(0.0, linear_velocity.y)
		angular_velocity = Vector3.ZERO


## Where the driver sits, in world space.
func seat_transform() -> Transform3D:
	return global_transform * Transform3D(Basis.IDENTITY, SEAT)


## A clear spot beside the door to step out to, or INF if blocked. `first`:
## the side tried first, -1 the driver's.
func exit_point(first := -1.0) -> Vector3:
	var size: Vector3 = def().body
	var space := get_world_3d().direct_space_state
	for side: float in [first, -first]:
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
