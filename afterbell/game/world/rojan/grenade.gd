class_name Grenade
extends Node3D
## A hand grenade in flight (Rojan): thrown in an arc, it bounces, rolls and
## goes off when its fuse has burnt. Whoever runs it says whom it can hurt:
## the machine of the player who threw it when alone, the host in co-op. A
## grenade with nobody to hurt is only the picture of one (the clients').

signal burst(at: Vector3)

const GROUP := &"rojan_grenade"
const FUSE := 3.4              ## seconds from the hand to the blast
const FALL := 9.8
const MAX_SPEED := 17.0        ## the hardest throw, m/s: some 29 m on the flat
const BOUNCE := 0.34
const GRIP := 0.55             ## how much of its speed along the ground a bounce keeps
const SIZE := 0.05             ## its radius, for lying on the ground
const DEADLY := 2.0            ## metres within which the blast is at its full
const REACH := 9.0             ## and past which it does nothing
const DAMAGE := 130.0
const HEARD := 300.0

var velocity := Vector3.ZERO
var fuse := FUSE
var thrower: Node3D
var team: StringName = &"player"
## () -> Array of nodes the blast can hurt. Not set: a picture only.
var foes := Callable()
var damage := DAMAGE
var landed := false            ## has touched something
var exclude: Array[RID] = []
var _spin := Vector3.ZERO
var _tick := 0.0

static var _mesh: ArrayMesh


## Throws one from `from` at `vel`.
static func launch(parent: Node, from: Vector3, vel: Vector3, by: Node3D = null, hurts := Callable(), p_damage := DAMAGE) -> Grenade:
	var g := Grenade.new()
	g.name = "Grenade"
	g.velocity = vel.limit_length(MAX_SPEED)
	g.thrower = by
	g.foes = hurts
	g.damage = p_damage
	if by and by.get(&"team") != null:
		g.team = by.get(&"team")
	if by is CollisionObject3D:
		g.exclude = [(by as CollisionObject3D).get_rid()]
	g.position = from
	parent.add_child(g)
	return g


## The throw that carries from `from` to `to`, in a natural arc; short of it
## when it is further than an arm can throw.
static func lob(from: Vector3, to: Vector3) -> Vector3:
	var d := to - from
	var t := clampf(d.length() / 11.0, 0.45, 2.1)
	var v := d / t + Vector3.UP * (0.5 * FALL * t)
	if v.length() <= MAX_SPEED:
		return v
	var flat := Vector3(d.x, 0.0, d.z).normalized()
	return (flat + Vector3.UP * 0.9).normalized() * MAX_SPEED


## How hard the blast is `d` metres off, 0..1.
static func force_at(d: float) -> float:
	return pow(clampf(1.0 - (d - DEADLY) / (REACH - DEADLY), 0.0, 1.0), 1.4)


func _ready() -> void:
	add_to_group(GROUP)
	var mi := MeshInstance3D.new()
	mi.name = "Body"
	mi.mesh = mesh()
	mi.visibility_range_end = 60.0
	add_child(mi)
	_spin = Vector3(randf_range(6, 11), randf_range(-3, 3), randf_range(-3, 3))


func _physics_process(delta: float) -> void:
	fuse -= delta
	if fuse <= 0.0:
		_go_off()
		return
	_fly(delta)
	rotation += _spin * delta


func _fly(delta: float) -> void:
	if landed and velocity.length() < 0.25:
		velocity = Vector3.ZERO
		_spin = Vector3.ZERO
		return
	velocity.y -= FALL * delta
	var to := global_position + velocity * delta
	var q := PhysicsRayQueryParameters3D.create(global_position, to + velocity.normalized() * SIZE, 1)
	q.exclude = exclude
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		global_position = (hit.position as Vector3) + (hit.normal as Vector3) * SIZE
		_strike(hit.normal)
		return
	var t := RojanSoldier.terrain
	if t:      # the ground is only solid near the player
		var floor_y := t.height(to.x, to.z) + SIZE
		if to.y < floor_y and global_position.y > floor_y - 1.5:
			to.y = floor_y
			global_position = to
			_strike(t.normal(to.x, to.z))
			return
	global_position = to


func _strike(n: Vector3) -> void:
	var into := velocity.dot(n)
	if into >= 0.0:
		return
	var along := velocity - n * into
	velocity = along * GRIP - n * into * BOUNCE
	if -into > 1.2:
		Sfx.play_at(&"grenade_bounce", global_position, -10.0 + minf(-into, 8.0), randf_range(0.9, 1.1))
	_spin *= 0.6
	landed = true


func _go_off() -> void:
	set_physics_process(false)
	var at := global_position
	if foes.is_valid():
		_hurt(at)
	for c: Node in get_tree().get_nodes_in_group(Offroader.GROUP):
		(c as Offroader).hurt.blast(at)
	Blast.show(get_parent(), at)
	for s: Node in get_tree().get_nodes_in_group(&"rojan_ears"):
		if thrower and is_instance_valid(thrower) and foes.is_valid():
			s.call(&"heard_shot", thrower, at, HEARD)
	burst.emit(at)
	queue_free()


## Everyone the blast can hurt within its reach, and whoever threw it. A
## wall or a bank of earth between keeps it off.
func _hurt(at: Vector3) -> void:
	var by := thrower if is_instance_valid(thrower) else null
	var near: Array = foes.call()
	if by and not near.has(by) and by.has_method(&"take_hit"):
		near.append(by)
	for n: Node3D in near:
		if not is_instance_valid(n) or not n.is_inside_tree() or not n.has_method(&"take_hit"):
			continue
		var d := n.global_position.distance_to(at)
		var k := force_at(d) * (0.6 if n.get(&"prone") == true and d > DEADLY else 1.0)
		if k <= 0.0 or not reaches(at, n):
			continue
		var way := Vector3(n.global_position.x - at.x, 0.0, n.global_position.z - at.z).normalized()
		var hit := Hit.make(damage * k, Hit.Kind.HEAVY if k > 0.3 else Hit.Kind.LIGHT, by, way * (3.0 + 6.0 * k), 0.3 + 0.5 * k)
		hit.point = n.global_position + Vector3.UP * 0.9 - way * 0.2
		hit.gun = "grenade"
		if n.call(&"take_hit", hit) and by is Player and n != by:
			(by as Player).combat.landed_hit.emit(n, hit)


func reaches(at: Vector3, n: Node3D) -> bool:
	var space := get_world_3d().direct_space_state
	var from := at + Vector3.UP * 0.35
	for h: float in [0.3, 1.1]:
		var to := n.global_position + Vector3.UP * h
		var q := PhysicsRayQueryParameters3D.create(from, to, 1)
		if n is CollisionObject3D:
			q.exclude = [(n as CollisionObject3D).get_rid()]
		if space.intersect_ray(q).is_empty() and RojanSoldier.clear_terrain(from, to):
			return true
	return false


## Seconds until it could be dangerous to stand at `p`: INF when it is far.
func danger(p: Vector3) -> float:
	return fuse if p.distance_to(global_position) < REACH else INF


## The grenade itself, our own shape: a round ribbed body, the fuse's
## collar and the lever down its side. 312 triangles.
static func mesh() -> ArrayMesh:
	if _mesh:
		return _mesh
	var rings: Array[Vector2] = [Vector2(0.0, -0.047), Vector2(0.014, -0.046), Vector2(0.024, -0.038), Vector2(0.0305, -0.022), Vector2(0.0318, -0.004),
		Vector2(0.0295, 0.014), Vector2(0.022, 0.028), Vector2(0.0125, 0.034), Vector2(0.0125, 0.05), Vector2(0.009, 0.052), Vector2(0.0, 0.052)]
	const SIDES := 14
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in rings.size() - 1:
		var steel := rings[r].y >= 0.03
		for i in SIDES:
			var quad: Array[Vector3] = []
			for c: Vector2i in [Vector2i(r, i), Vector2i(r + 1, i), Vector2i(r + 1, i + 1), Vector2i(r, i + 1)]:
				var a := TAU * c.y / SIDES
				var rib := 1.0 - (0.07 if c.x in [3, 5] and c.y % 2 == 0 else 0.0)
				quad.append(Vector3(cos(a) * rings[c.x].x * rib, rings[c.x].y, sin(a) * rings[c.x].x * rib))
			st.set_color(Color(0.42, 0.42, 0.4) if steel else Color(0.16, 0.18, 0.12))
			for k: int in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(quad[k])
	# the lever, bent over the shoulder of the body
	var bend: Array[Vector3] = [Vector3(0.0, 0.055, 0.004), Vector3(0.018, 0.053, 0.0), Vector3(0.0345, 0.03, 0.0), Vector3(0.0375, -0.012, 0.0)]
	st.set_color(Color(0.36, 0.36, 0.33))
	for i in bend.size() - 1:
		var w := Vector3(0, 0, 0.0055)
		var q: Array[Vector3] = [bend[i] - w, bend[i + 1] - w, bend[i + 1] + w, bend[i] + w]
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.add_vertex(q[k])
	st.generate_normals()
	_mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.62
	m.metallic = 0.25
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mesh.surface_set_material(0, m)
	return _mesh
