class_name Casings
extends Node3D
## Spent brass: thrown out to the right of a gun, it falls, bounces and
## lies a while. Reckoned here rather than as bodies in the physics engine,
## since a magazine throws thirty of them.

const MOST := 40
const NEAR := 22.0             ## none for guns further from the camera
const LAST := 12.0
const SIZE := {"rifle": Vector2(0.006, 0.054), "automatic": Vector2(0.0055, 0.039), "carbine": Vector2(0.0055, 0.039),
	"shotgun": Vector2(0.0105, 0.066), "sidearm": Vector2(0.005, 0.02), "compact": Vector2(0.005, 0.019), "revolver": Vector2(0.0055, 0.03)}
## Kept in the gun when it fires: thrown out as it is loaded again.
const KEPT := ["shotgun", "revolver"]

static var _meshes := {}
var lying: Array = []          ## [node, velocity, spin, floor height, age, on something hard, has rung]


static func of(parent: Node) -> Casings:
	var c := parent.get_node_or_null(^"Casings") as Casings
	if c == null:
		c = Casings.new()
		c.name = "Casings"
		parent.add_child(c)
	return c


## One case of `gun` from the breech at `at`, thrown towards `out`.
static func eject(parent: Node, gun: String, at: Vector3, out: Vector3) -> void:
	if parent == null or not parent.is_inside_tree() or not SIZE.has(gun):
		return
	var cam := parent.get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_to(at) > NEAR:
		return
	of(parent)._throw(gun, at, out)


func _throw(gun: String, at: Vector3, out: Vector3) -> void:
	while lying.size() >= MOST:
		(lying.pop_front()[0] as Node).queue_free()
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh(gun)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = at
	var floor_y := at.y - 6.0
	var hard := false
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * 6.0, 1))
	if not hit.is_empty():
		floor_y = (hit.position as Vector3).y
		hard = RojanSoldier.terrain == null or floor_y > RojanSoldier.terrain.height(at.x, at.z) + 0.08
	elif RojanSoldier.terrain:
		floor_y = RojanSoldier.terrain.height(at.x, at.z)
	var v := out.normalized() * randf_range(1.6, 2.6) + Vector3.UP * randf_range(1.2, 2.2)
	lying.append([mi, v, Vector3(randf_range(-20, 20), randf_range(-20, 20), randf_range(-20, 20)), floor_y + 0.006, 0.0, hard, false])


static func _mesh(gun: String) -> Mesh:
	if not _meshes.has(gun):
		var s: Vector2 = SIZE[gun]
		var c := CylinderMesh.new()
		c.top_radius = s.x * 0.86
		c.bottom_radius = s.x
		c.height = s.y
		c.radial_segments = 8
		c.rings = 1
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("7d2f22") if gun == "shotgun" else Color("b08d4a")
		m.metallic = 0.0 if gun == "shotgun" else 0.85
		m.roughness = 0.38
		c.material = m
		_meshes[gun] = c
	return _meshes[gun]


func _process(delta: float) -> void:
	for c: Array in lying:
		c[4] = float(c[4]) + delta
		var n := c[0] as MeshInstance3D
		var v: Vector3 = c[1]
		if v == Vector3.ZERO:
			continue
		v.y -= Bullets.FALL * delta
		n.global_position += v * delta
		var spin: Vector3 = c[2]
		n.rotation += spin * delta
		if n.global_position.y <= float(c[3]) and v.y < 0.0:
			n.global_position.y = c[3]
			if not c[6]:
				c[6] = true
				GunVoice.brass(n.global_position, c[5])
			v = Vector3(v.x * 0.45, -v.y * 0.32, v.z * 0.45)
			c[2] = spin * 0.45
			if v.y < 0.35:
				v = Vector3.ZERO
				n.rotation = Vector3(PI * 0.5, n.rotation.y, 0.0)   # on its side
		c[1] = v
	while not lying.is_empty() and float(lying[0][4]) > LAST:
		(lying.pop_front()[0] as Node).queue_free()
