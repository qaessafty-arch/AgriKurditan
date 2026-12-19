extends Node
## World reactions (autoload `Reactions`): how the ground, the plants and
## loose props answer the bodies that move through them.
##
##  - Grass and plants bend away from bodies walking through them (the
##    player, co-op peers, enemies: group `bends_grass`) and are flattened by
##    blasts (Pulse, slams, a Titan's stomp), then spring back. The foliage
##    shader reads up to BODY_SLOTS bodies and BLAST_SLOTS blasts from global
##    uniforms (`bend_p0..7` position + radius, `bend_s0/1` strengths).
##  - Blasts shove loose props (PhysicsProp) outward.
##  - A giant's footfall jolts props near it and parts the grass.
##  - Footprints are left on soft ground (sand, ash, mud after rain); the
##    scene says what the ground is (see `surface_source`).

const GROUP := &"bends_grass"
const BODY_SLOTS := 4
const BLAST_SLOTS := 4
## Bodies farther than this from the camera do not bend anything.
const BODY_RANGE := 45.0
## A blast's flattening grows to full size in this time, then fades.
const BLAST_GROW := 0.15

## The scene's ground: an object with `ground_surface(pos: Vector3) -> StringName`
## (&"" for hard ground, else &"sand", &"ash", &"mud", &"snow" or &"ice"). Regions set
## this; the academy's stone courtyard leaves it empty (no prints).
var surface_source: Object

## [pos, radius, strength, age, life] per active blast.
var _blasts: Array = []
var _prints: Footprints
## The values last sent to the shader globals (name -> Vector4), kept on the
## CPU because the headless renderer used by tests does not store them.
var written := {}
var _globals_ok := false


func _ready() -> void:
	process_priority = 100   # after bodies have moved this frame
	# The globals are declared in project.godot; a test or tool scene run
	# without them must not spam errors.
	_globals_ok = ProjectSettings.has_setting("shader_globals/bend_p0")
	_write()


func _process(delta: float) -> void:
	for b: Array in _blasts:
		b[3] = float(b[3]) + delta
	_blasts = _blasts.filter(func(b: Array) -> bool: return float(b[3]) < float(b[4]))
	_write()


## Clears blasts, prints and the ground source (tests; a new scene sets its own).
func reset() -> void:
	_blasts.clear()
	surface_source = null
	if _prints != null and is_instance_valid(_prints):
		_prints.queue_free()   # and clean ground: no prints carried over
	_prints = null
	_write()


## Flattens plants and shoves loose props around `pos`. `force` is the speed
## (m/s) given to a prop at the centre; 0 moves no props. Props already
## struck by a hit this frame are not shoved twice.
func blast(pos: Vector3, radius: float, force := 0.0, life := 0.9) -> void:
	_blasts.append([pos, maxf(radius, 0.5), 1.0, 0.0, maxf(life, 0.2)])
	while _blasts.size() > BLAST_SLOTS:
		_blasts.pop_front()   # the oldest gives way
	if force <= 0.0:
		return
	for n: Node in get_tree().get_nodes_in_group(PhysicsProp.GROUP):
		var p := n as PhysicsProp
		var to := p.global_position - pos
		var d := to.length()
		if d > radius or p.struck_this_frame():
			continue
		var k := 1.0 - d / radius
		p.shove((Vector3(to.x, 0.0, to.z).normalized() + Vector3.UP * 0.45).normalized() * force * k)


## A heavy footfall (a Titan, later the big creatures): props near it hop
## and the grass parts. `weight` 1 is a giant.
func footfall(pos: Vector3, weight := 1.0) -> void:
	blast(pos, 2.5 + 2.0 * weight, 0.0, 0.6)
	for n: Node in get_tree().get_nodes_in_group(PhysicsProp.GROUP):
		var p := n as PhysicsProp
		var d := p.global_position.distance_to(pos)
		var r := 6.0 * weight
		if d < r:
			p.shove(Vector3(randf_range(-0.3, 0.3), 1.0, randf_range(-0.3, 0.3)) * 2.2 * weight * (1.0 - d / r))


## A footstep at `pos` (the foot on the ground). Leaves a print where the
## ground is soft. `side` -1 left, 1 right. Returns the surface stepped on.
func step(pos: Vector3, facing: Vector3, side: int, normal := Vector3.UP, size := 1.0) -> StringName:
	var surf := ground_at(pos)
	if Footprints.SURFACES.has(surf):   # ice and hard ground keep no prints
		footprints().stamp(pos, facing, side, normal, surf, size)
	return surf


## What the ground at `pos` is, from the scene (&"" if hard or unknown).
func ground_at(pos: Vector3) -> StringName:
	if surface_source == null or not is_instance_valid(surface_source) \
			or not surface_source.has_method(&"ground_surface"):
		return &""
	return surface_source.call(&"ground_surface", pos)


## The footprint layer of the current scene (made on first use, so a new
## scene starts with clean ground).
func footprints() -> Footprints:
	var scene := get_tree().current_scene
	if _prints == null or not is_instance_valid(_prints) or _prints.get_parent() != scene:
		_prints = Footprints.new()
		_prints.name = "Footprints"
		(scene if scene else get_tree().root).add_child(_prints)
	return _prints


## Active blasts and the bodies chosen this frame, for tests and the HUD
## debug view: [[pos, radius, strength], ...].
func sources() -> Array:
	var out := []
	for b: Vector4 in _body_sources():
		out.append([Vector3(b.x, b.y, b.z), b.w, 1.0])
	for b: Array in _blasts:
		out.append([b[0], _blast_radius(b), _blast_strength(b)])
	return out


func _blast_radius(b: Array) -> float:
	return float(b[1]) * clampf(float(b[3]) / BLAST_GROW, 0.25, 1.0)


func _blast_strength(b: Array) -> float:
	var t := clampf((float(b[3]) - BLAST_GROW) / maxf(float(b[4]) - BLAST_GROW, 0.01), 0.0, 1.0)
	return float(b[2]) * (1.0 - t * t)


## How many bodies bend plants: on low quality only the nearest one (the
## player, as a rule), which keeps the grass's vertex work small on weak
## GPUs; blasts always count.
func body_slots() -> int:
	return int(Settings.quality_value(1, BODY_SLOTS, BODY_SLOTS))


## The bodies nearest the camera (or the origin with no camera).
func _body_sources() -> Array[Vector4]:
	var vp := get_viewport()
	var cam := vp.get_camera_3d() if vp else null
	var eye := cam.global_position if cam else Vector3.ZERO
	var found: Array = []
	for n: Node in get_tree().get_nodes_in_group(GROUP):
		var b := n as Node3D
		if b == null or not b.is_inside_tree() or not b.is_visible_in_tree():
			continue
		var d := b.global_position.distance_squared_to(eye)
		if d > BODY_RANGE * BODY_RANGE:
			continue
		var r: float = b.call(&"bend_radius") if b.has_method(&"bend_radius") else 0.8
		found.append([d, Vector4(b.global_position.x, b.global_position.y, b.global_position.z, r)])
	found.sort_custom(func(a: Array, c: Array) -> bool: return float(a[0]) < float(c[0]))
	var out: Array[Vector4] = []
	for i in mini(found.size(), body_slots()):
		out.append(found[i][1])
	return out


func _set_global(name: StringName, v: Vector4) -> void:
	written[name] = v
	if _globals_ok:
		RenderingServer.global_shader_parameter_set(name, v)


func _write() -> void:
	var bodies := _body_sources()
	var s := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	for i in BODY_SLOTS:
		var v := bodies[i] if i < bodies.size() else Vector4(0, -1000, 0, 0.1)
		s[i] = 1.0 if i < bodies.size() else 0.0
		_set_global(StringName("bend_p%d" % i), v)
	for i in BLAST_SLOTS:
		var v := Vector4(0, -1000, 0, 0.1)
		if i < _blasts.size():
			var b: Array = _blasts[i]
			var p: Vector3 = b[0]
			v = Vector4(p.x, p.y, p.z, _blast_radius(b))
			s[BODY_SLOTS + i] = _blast_strength(b)
		_set_global(StringName("bend_p%d" % (BODY_SLOTS + i)), v)
	_set_global(&"bend_s0", Vector4(s[0], s[1], s[2], s[3]))
	_set_global(&"bend_s1", Vector4(s[4], s[5], s[6], s[7]))
