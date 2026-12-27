class_name GroundBend
extends Node
## Plants give way (F102): grass, herbs, crops and tussocks lie down under
## feet, hooves and wheels and rise again: in seconds after a person, in
## about a minute after a wheel. A blast lays them outward and shakes the
## leaves near it. One small map of the ground round the player, read by the
## plants' own shaders (shaders/bend.gdshaderinc). A picture only: nothing is
## decided by it and nothing of it is sent to friends.

const SIDE := 128               ## texels a side
const CELL := 0.36              ## metres of one
const REACH := SIDE * CELL * 0.5
const EVERY := 1.0 / 15.0       ## seconds between looks at who stands where
const FOOT := 0.62              ## how far a person presses
const WHEEL := 1.0
const HEAVY := 0.66             ## pressed beyond this it stays down long
const RISES := 0.05             ## a second, after feet
const RISES_SLOW := 0.007       ## a second, after wheels
const ROWS := 32                ## rows looked over each time (the rest wait their turn)
const JOLT_ENDS := 1.6

static var now: GroundBend

var focus: Node3D
var stamps := 0                 ## cells pressed since made (tests)
var _map := PackedByteArray()
var _image: Image
var _tex: ImageTexture
var _at := Vector2i(1 << 20, 0)     ## the middle's cell
var _t := 0.0
var _row := 0
var _changed := true
var _alive := false             ## something may still lie down
var _jolt := Vector4.ZERO
var _jolt_t := 0.0


func setup(p_focus: Node3D) -> GroundBend:
	focus = p_focus
	name = "GroundBend"
	return self


func _init() -> void:
	_map.resize(SIDE * SIDE * 4)
	_image = Image.create_from_data(SIDE, SIDE, false, Image.FORMAT_RGBA8, _map)
	_tex = ImageTexture.create_from_image(_image)


func _enter_tree() -> void:
	now = self
	RenderingServer.global_shader_parameter_set(&"bend_map", _tex.get_rid())


func _exit_tree() -> void:
	if now == self:
		now = null
		RenderingServer.global_shader_parameter_set(&"bend_at", Vector4.ZERO)
		RenderingServer.global_shader_parameter_set(&"jolt", Vector4.ZERO)


func _physics_process(delta: float) -> void:
	_shake(delta)
	_t += delta
	if _t < EVERY or not is_instance_valid(focus):
		return
	centre(Vector2(focus.global_position.x, focus.global_position.z))
	_walkers()
	settle(_t)
	_t = 0.0
	if _changed:
		_changed = false
		_image.set_data(SIDE, SIDE, false, Image.FORMAT_RGBA8, _map)
		_tex.update(_image)


## Moves the map's middle; ground that comes in new stands upright.
func centre(p: Vector2) -> void:
	var c := Vector2i(floori(p.x / CELL), floori(p.y / CELL))
	if c == _at:
		return
	var by := c - _at
	if absi(by.x) >= SIDE or absi(by.y) >= SIDE:
		_map.fill(0)
	else:
		for i in absi(by.x):
			var x := posmod((_at.x + SIDE / 2 + i) if by.x > 0 else (_at.x - SIDE / 2 - 1 - i), SIDE)
			for y in SIDE:
				_map[(y * SIDE + x) * 4 + 2] = 0
		for i in absi(by.y):
			var y := posmod((_at.y + SIDE / 2 + i) if by.y > 0 else (_at.y - SIDE / 2 - 1 - i), SIDE)
			for x in SIDE:
				_map[(y * SIDE + x) * 4 + 2] = 0
	_at = c
	_changed = true
	RenderingServer.global_shader_parameter_set(&"bend_at", Vector4((c.x + 0.5) * CELL, (c.y + 0.5) * CELL, REACH, 0.0))


## Everyone on foot or hoof near the player.
func _walkers() -> void:
	for group: StringName in [&"player", &"net_player", &"rojan_ears", &"rojan_ride"]:
		for n: Node in get_tree().get_nodes_in_group(group):
			var b := n as CharacterBody3D
			if b == null or not b.is_inside_tree() or not b.visible:
				continue
			var p := b.global_position
			if absf(p.x - focus.global_position.x) > REACH or absf(p.z - focus.global_position.z) > REACH:
				continue
			if b is Player and ((b as Player).vehicle or (b as Player).saddle.on) or not b.is_on_floor() and b.velocity.length_squared() > 1.0:
				continue
			var v := Vector2(b.velocity.x, b.velocity.z)
			if v.length_squared() < 0.04 and stamps_here(Vector2(p.x, p.z)) >= FOOT - 0.06:
				continue            # stands where it stood
			press(Vector2(p.x, p.z), 0.75 if group == &"rojan_ride" else 0.62, v, FOOT)


## How far the ground at `p` is pressed now, 0..1.
func stamps_here(p: Vector2) -> float:
	var i := _index(floori(p.x / CELL), floori(p.y / CELL))
	return _map[i + 2] / 255.0 if i >= 0 else 0.0


func _index(x: int, y: int) -> int:
	if absi(x - _at.x) >= SIDE / 2 or absi(y - _at.y) >= SIDE / 2:
		return -1
	return (posmod(y, SIDE) * SIDE + posmod(x, SIDE)) * 4


## Presses a round of ground down. The stalks lean outward from its middle
## and along `way`; what lies lower already stays so.
func press(p: Vector2, r: float, way: Vector2, how: float) -> void:
	var reach := ceili(r / CELL)
	var mid := Vector2i(floori(p.x / CELL), floori(p.y / CELL))
	var along := way.limit_length(1.0) * 0.8
	for dy in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			var i := _index(mid.x + dx, mid.y + dy)
			if i < 0:
				continue
			var from := Vector2(mid.x + dx + 0.5, mid.y + dy + 0.5) * CELL - p
			var d := from.length()
			var k := how * (1.0 - smoothstep(r * 0.55, r + CELL * 0.5, d))
			if k * 255.0 <= _map[i + 2]:
				continue
			var lean := (from / maxf(r, 0.01) + along).limit_length(1.0)
			_map[i] = int((lean.x * 0.5 + 0.5) * 255.0)
			_map[i + 1] = int((lean.y * 0.5 + 0.5) * 255.0)
			_map[i + 2] = int(k * 255.0)
			stamps += 1
			_changed = true
			_alive = true


## The stalks rise. A share of the rows each time, by the time a full round takes.
func settle(delta: float) -> void:
	if not _alive:
		return
	var round_s := delta * SIDE / ROWS
	var quick := maxi(1, roundi(RISES * round_s * 255.0))
	var slow := RISES_SLOW * round_s * 255.0
	var heavy := int(HEAVY * 255.0)
	for y in range(_row, _row + ROWS):
		for i in range(y * SIDE * 4 + 2, (y + 1) * SIDE * 4, 4):
			var b := _map[i]
			if b == 0:
				continue
			_left = true
			if b > heavy:
				if randf() < slow:
					_map[i] = b - 1
			else:
				_map[i] = maxi(0, b - quick)
	_changed = true
	_row += ROWS
	if _row >= SIDE:
		_row = 0
		_alive = _left
		_left = false

var _left := false


## A blow at `at` that lays the grass outward and shakes the leaves within `r`.
static func blow(at: Vector3, r: float, how := 1.0) -> void:
	if now == null:
		return
	if how >= 0.8:
		now.press(Vector2(at.x, at.z), r * 0.45, Vector2.ZERO, WHEEL)
	if how >= now._jolt.w:      # a small knock does not end a great one
		now._jolt = Vector4(at.x, at.z, r, how)
		now._jolt_t = 0.0


## A wheel rolling over the ground.
static func roll(at: Vector3, way: Vector3, wide := 0.42) -> void:
	if now:
		now.press(Vector2(at.x, at.z), wide, Vector2(way.x, way.z), WHEEL)


func _shake(delta: float) -> void:
	if _jolt.w <= 0.0:
		return
	_jolt_t += delta
	var j := _jolt
	j.w *= exp(-2.6 * _jolt_t)
	if _jolt_t >= JOLT_ENDS:
		_jolt = Vector4.ZERO
		j = Vector4.ZERO
	RenderingServer.global_shader_parameter_set(&"jolt", j)
