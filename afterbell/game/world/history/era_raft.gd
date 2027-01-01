class_name EraRaft
extends Node3D
## A raft on blown skins, taken over the river by the player: the water
## carries it along, the paddle drives it, stones stand in it. It is landed at
## a place on the other bank, or carried past and towed back up.

signal landed

const DECK := 0.42
const PUSH := 2.3                  ## m/s2 of the paddle
const DRAG := 0.95
const PAST := 26.0                 ## metres below the landing at which it is lost
const NEAR := 6.5
const KNOCK := 1.9

var scene: EraScene
var land: EraValley
var from := Vector3.ZERO
var to := Vector3.ZERO
var stones: Array = []             ## [place, radius]
var with: Array = []               ## EraPerson who ride along
var velocity := Vector2.ZERO
var knocks := 0
var over := false
var _raft: MeshInstance3D
var _paddle: MeshInstance3D
var _stroke := 0.0
var _side := 1.0
var _spin := 0.0
var _t := 0.0
var _was := {}                     ## who -> [place, turn] before it


## `flow`: m/s in the middle of the river.
var flow := 2.0


func setup(p_scene: EraScene, p_from: Vector3, p_to: Vector3, p_stones: Array, p_with: Array) -> EraRaft:
	scene = p_scene
	land = scene.place.land as EraValley
	from = p_from
	to = p_to
	stones = p_stones
	with = p_with
	name = "Raft"
	return self


func _ready() -> void:
	_raft = EraThings.make("raft", 400.0)
	add_child(_raft)
	_paddle = EraThings.make("paddle", 60.0)
	_raft.add_child(_paddle)
	for s: Array in stones:
		var mi := MeshInstance3D.new()
		mi.mesh = load(EraMason.ROCK % ["boulder_01", "boulder_01"])
		var a := mi.mesh.get_aabb()
		mi.scale = Vector3.ONE * float(s[1]) * 2.3 / maxf(a.size.x, a.size.z)
		add_child(mi)
		mi.global_position = Vector3(s[0].x, _water(s[0]) - a.size.y * mi.scale.y * 0.45, s[0].y)
		mi.rotation.y = float(s[0].x)
	for p: EraPerson in with:
		_was[p] = [p.global_position, p.rotation.y]
		p.process_mode = Node.PROCESS_MODE_DISABLED
	scene.player.set_physics_process(false)
	scene.player.velocity = Vector3.ZERO
	_start()


func _start() -> void:
	_raft.global_position = Vector3(from.x, _water(Vector2(from.x, from.z)), from.z)
	velocity = Vector2.ZERO
	var d := to - from
	_raft.rotation.y = atan2(d.x, d.z)
	_carry()
	scene.rig.yaw = _raft.rotation.y + PI
	scene.rig.snap()


func _water(p: Vector2) -> float:
	return EraLand.along(land.valley, p.x, p.y).y + 0.02


## Which way the river runs there, and how hard: least by the banks.
func current(p: Vector2) -> Vector2:
	var line := land.valley
	var best := INF
	var way := Vector2.RIGHT
	for i in line.size() - 1:
		var a := Vector2(line[i].x, line[i].z)
		var b := Vector2(line[i + 1].x, line[i + 1].z)
		var d := Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p)
		if d < best:
			best = d
			way = (b - a).normalized()
	return way * flow * lerpf(1.0, 0.18, smoothstep(land.river.x * 0.45, land.river.x, best))


## One step of the raft over the water: pure but for its own place and speed.
static func drift(v: Vector2, wish: Vector2, water: Vector2, delta: float) -> Vector2:
	var through := v - water
	through += wish.limit_length(1.0) * PUSH * delta
	through *= maxf(0.0, 1.0 - DRAG * delta)
	return through + water


func _physics_process(delta: float) -> void:
	if over:
		return
	_t += delta
	var p := Vector2(_raft.global_position.x, _raft.global_position.z)
	var w := scene.player.wish_direction()
	velocity = drift(velocity, Vector2(w.x, w.z), current(p), delta)
	p += velocity * delta
	for s: Array in stones:
		var d: Vector2 = p - (s[0] as Vector2)
		var far := float(s[1]) + KNOCK
		if d.length() < far:
			p = (s[0] as Vector2) + d.normalized() * far
			var into := -velocity.dot(d.normalized())
			if into <= 0.0:
				continue
			velocity = velocity.slide(d.normalized())      # it grinds round, it does not stick
			if into > 0.9:
				knocks += 1
				velocity *= 0.5
				_spin += 0.5 * signf(d.x)
				Events.camera_shake_requested.emit(0.35)
				Events.haptic_requested.emit("heavy")
				Sfx.play_at(&"impact_wood", _raft.global_position, 2.0, 0.6)
				Sfx.play_at(&"splash", _raft.global_position, 0.0, 0.8)
	# it does not climb the banks
	var middle := EraLand.along(land.valley, p.x, p.y).x
	var edge := land.river.x - 0.6
	if middle > edge:
		var line := land.line_z(p.x)
		p.y = move_toward(p.y, line, middle - edge)
		velocity *= 0.9
	_raft.global_position = Vector3(p.x, _water(p) + 0.05 * sin(_t * 1.7), p.y)
	_spin = move_toward(_spin, 0.0, delta * 0.12)
	_raft.rotation = Vector3(0.018 * sin(_t * 1.3), _raft.rotation.y + _spin * delta, 0.022 * sin(_t * 1.05 + 1.0))
	_row(delta, Vector2(w.x, w.z))
	_carry()
	var way := current(Vector2(to.x, to.z)).normalized()
	var goal := Vector2(to.x, to.z)
	if p.distance_to(goal) < NEAR:
		_land()
	elif (p - goal).dot(way) > PAST:
		scene.hud.toast("The water has taken you past it. They tow the raft back up. Start higher, and keep her nose to the stream", 5.0)
		_start()


func _row(delta: float, w: Vector2) -> void:
	if w.length() > 0.2:
		var was := _stroke
		_stroke = fposmod(_stroke + delta * 0.75, 1.0)
		if was > _stroke:
			_side = -_side
			Sfx.play_at(&"splash", _raft.global_position, -11.0, randf_range(1.2, 1.5))
	var k := sin(_stroke * TAU)
	_paddle.position = Vector3(0.95 * _side, 1.35, 0.35 + 0.30 * k)
	_paddle.rotation = Vector3(0.55 * k, 0.0, 0.34 * _side)


## Everybody on it goes where it goes.
func _carry() -> void:
	var up := _raft.global_transform
	var me := scene.player
	me.global_position = up * Vector3(0.45 * _side * 0.0, DECK, 0.35)
	me.facing = up.basis.z
	me.velocity = Vector3.ZERO
	if me.model:
		me.model.rotation.y = atan2(me.facing.x, me.facing.z) - me.rotation.y
	for i in with.size():
		var p: EraPerson = with[i]
		if is_instance_valid(p):
			p.global_position = up * Vector3(-0.75 + 1.5 * (i % 2), DECK, -0.75 - 0.7 * (i / 2))
			p.rotation.y = _raft.rotation.y + PI + 0.6 * (0.5 - i % 2)


func _land() -> void:
	over = true
	end()
	landed.emit()


## Everybody ashore.
func end() -> void:
	over = true
	var me := scene.player
	me.set_physics_process(true)
	scene.put_player(scene.stage.settled(_shore()), scene.rig.yaw + PI)
	for i in with.size():
		var p: EraPerson = with[i]
		if is_instance_valid(p):
			var q := _shore() + Vector3(1.6 + 1.1 * i, 0.0, 0.8 * (i % 2))
			q.y = scene.place.floor_at(q.x, q.z)
			p.global_position = q
			p.process_mode = Node.PROCESS_MODE_INHERIT


## The dry ground behind the landing.
func _shore() -> Vector3:
	var goal := Vector2(to.x, to.z)
	var out := Vector2(0.0, signf(goal.y - land.line_z(goal.x)))
	var p := goal
	for i in 24:
		if land.from_water(p.x, p.y) > 2.5:
			break
		p += out
	return Vector3(p.x, scene.place.floor_at(p.x, p.y), p.y)
