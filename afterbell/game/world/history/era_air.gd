class_name EraAir
extends Node3D
## An aeroplane over a history chapter: heard long before it is seen, it comes
## along the valley, dives at a place, fires along the ground and lets go of
## two bombs. Whoever is behind stone or has moved on is not hurt; whoever runs
## straight ahead of it is.
##
## In a state with `air` it goes over now and then and drops them somewhere
## else. In a step with `air` it is after the player: {every, first, down}.
## With `down` it can be brought down by that many rounds, aimed ahead of it.

signal downed

const SPEED := 46.0
const FAR := 760.0                 ## metres from the place at which it comes in, and goes
const HIGH := 150.0
const LOW := 40.0
const BANK := 28.0                 ## and never nearer to the ground than this
const LOCKS := -250.0              ## where on its way it settles for a place
const GUNS := Vector2(-215.0, -95.0)
const DROPS := [-102.0, -86.0]
const FALLS := 2.05                ## seconds a bomb is in the air
const NEAR := 3.4                  ## a bomb this near is the end of it
const REACH := 10.0
const HURT := 88.0
const STRAFE := 21.0
const WIDE := 2.7                  ## metres off its middle a round may go and still tell

var scene: EraScene
var every := 0.0                   ## seconds from one pass to the next; 0: none
var hunting := false
var speed := SPEED
var warning := "An aeroplane. Get behind a wall, or run across its way"
var down := 0                      ## rounds that bring it down; 0: it cannot be
var struck := 0
var passes := 0
var field := Rect2()
var body: Node3D
var _screw: MeshInstance3D
var _disc: MeshInstance3D
var _engine: AudioStreamPlayer3D
var _left := 10.0
var _on := false
var _s := 0.0
var _at := Vector2.ZERO
var _way := Vector2.RIGHT
var _line := PackedFloat32Array()  ## its heights, one every 40 m of the way
var _shots := 0
var _off := 0.0
var _bombs: Array = []             ## [node, from, to, seconds]
var _falling := -1.0
var _fall_from := Vector3.ZERO
var _smoke_t := 0.0
var _rng := RandomNumberGenerator.new()
var _told := false


func setup(p_scene: EraScene) -> EraAir:
	scene = p_scene
	name = "Air"
	_rng.seed = 1932
	add_to_group(&"rojan_ears")
	return self


func _ready() -> void:
	body = Node3D.new()
	add_child(body)
	body.add_child(EraThings.make("biplane", 1600.0))
	_screw = EraThings.make("screw", 90.0)
	_screw.position = Vector3(0, 0, 3.46)
	body.add_child(_screw)
	_disc = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 3.3
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(0.16, 0.15, 0.14, 0.16)
	m.albedo_texture = VFX.soft_dot()
	q.material = m
	_disc.mesh = q
	_disc.position = Vector3(0, 0, 3.52)
	_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(_disc)
	_engine = AudioStreamPlayer3D.new()
	_engine.stream = Sfx.stream(&"engine_pull_loop")
	_engine.bus = &"SFX"
	_engine.unit_size = 70.0
	_engine.max_distance = 1500.0
	_engine.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	_engine.volume_db = 5.0
	body.add_child(_engine)
	body.visible = false


## A step asks for it, or no longer does.
func hunt(how: Variant) -> void:
	hunting = how is Dictionary
	if not hunting:
		down = 0
		return
	every = float(how.get("every", 20.0))
	down = int(how.get("down", 0))
	struck = 0
	if not _on:
		_left = float(how.get("first", 6.0))


## The state it belongs to is over.
func still() -> void:
	every = 0.0
	hunting = false
	down = 0
	_on = false
	body.visible = false
	_engine.stop()
	for b: Array in _bombs:
		(b[0] as Node3D).queue_free()
	_bombs.clear()


func flying() -> bool:
	return _on and _falling < 0.0


func _process(delta: float) -> void:
	_bombs_fall(delta)
	if scene == null or scene.building:
		return
	if _falling >= 0.0:
		_go_down(delta)
		return
	if not _on:
		if every <= 0.0:
			return
		_left -= delta
		if _left <= 0.0:
			come()
		return
	var was := _s
	_s += speed * delta
	if was < LOCKS and _s >= LOCKS:
		_settle()
	_place(delta)
	_fire(was)
	for d: float in DROPS:
		if was < d and _s >= d:
			_let_go(d)
	if _s > FAR:
		_on = false
		body.visible = false
		_engine.stop()
		_left = every * _rng.randf_range(0.8, 1.2)


## Comes in now.
func come() -> void:
	_on = true
	passes += 1
	_s = -FAR
	_shots = 0
	_way = Vector2.from_angle(_rng.randf_range(-0.16, 0.16)) * (1.0 if passes % 2 else -1.0)
	_settle()
	body.global_position = where(_s)
	body.visible = true
	_engine.play(_rng.randf() * 0.5)
	if hunting and not _told:
		_told = true
		scene.hud.toast(warning, 4.5)


## Chooses the place, and works out a way over the land to it and on.
func _settle() -> void:
	var p := scene.player.global_position
	var me := Vector2(p.x, p.z)
	if hunting:
		_at = me + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.0, 3.6)
	elif _s < LOCKS - 1.0:
		_at = me
		for i in 14:
			var q := Vector2(_rng.randf_range(field.position.x, field.end.x), _rng.randf_range(field.position.y, field.end.y))
			if q.distance_to(me) > 46.0 and not _somebody(q):
				_at = q
				break
	_off = _rng.randf_range(-1.1, 1.1)
	var land := scene.place.land
	var base := land.height(_at.x, _at.y)
	var ys := PackedFloat32Array()
	var n := int(FAR * 2.0 / 40.0) + 1
	for i in n:
		var s := i * 40.0 - FAR
		var q := _at + _way * s
		ys.append(maxf(base + lerpf(LOW, HIGH, smoothstep(60.0, 620.0, absf(s))), land.height(q.x, q.y) + BANK))
	for turn in 3:                          # it does not jump over a rock
		var smooth := ys.duplicate()
		for i in range(1, n - 1):
			smooth[i] = maxf(ys[i], (ys[i - 1] + ys[i] + ys[i + 1]) / 3.0)
		ys = smooth
	_line = ys if _line.is_empty() or _s < LOCKS - 1.0 else _joined(ys)


## A new line taken up from the height it has now.
func _joined(ys: PackedFloat32Array) -> PackedFloat32Array:
	var here := body.global_position.y
	for i in ys.size():
		var s := i * 40.0 - FAR
		if s <= _s + 160.0:
			var q := _at + _way * s
			ys[i] = maxf(lerpf(here, ys[i], clampf((s - _s) / 160.0, 0.0, 1.0)), scene.place.land.height(q.x, q.y) + BANK * 0.7)
	return ys


func _somebody(q: Vector2) -> bool:
	for p: Node3D in scene.stage.people.values() + scene.stage.folk:
		if Vector2(p.global_position.x, p.global_position.z).distance_to(q) < 24.0:
			return true
	return false


func where(s: float) -> Vector3:
	var k := clampf((s + FAR) / 40.0, 0.0, _line.size() - 1.001)
	var i := int(k)
	var y := lerpf(_line[i], _line[i + 1], smoothstep(0.0, 1.0, k - i))
	var p := _at + _way * s
	return Vector3(p.x, y, p.y)


func _place(delta: float) -> void:
	var to := where(_s)
	var was := body.global_position
	# a new place to one side: it slides over to it, and leans
	var p := to if _s < -FAR + 5.0 else Vector3(move_toward(was.x + _way.x * speed * delta, to.x, 9.0 * delta), to.y, move_toward(was.z + _way.y * speed * delta, to.z, 9.0 * delta))
	var ahead := where(_s + 14.0) - where(_s)
	var lean := clampf((Vector2(to.x - p.x, to.z - p.z).dot(_way.orthogonal())) * 0.05, -0.5, 0.5) + 0.04 * sin(_s * 0.02)
	body.global_position = p
	body.basis = Basis.looking_at(-ahead.normalized(), Vector3.UP) * Basis(Vector3.BACK, lean)
	_turn(delta)
	var from := scene.rig.camera.global_position - p
	_engine.pitch_scale = clampf(0.62 * (1.0 + 0.14 * from.normalized().dot(ahead.normalized())), 0.4, 0.9)


func _turn(delta: float) -> void:
	_screw.rotation.z += delta * 41.0


# --- what it does ---------------------------------------------------------------------

## Its guns look along the ground: strikes that run toward the place and past it.
func _fire(was: float) -> void:
	if _s < GUNS.x or was > GUNS.y:
		return
	var due := int(clampf((_s - GUNS.x) / (GUNS.y - GUNS.x), 0.0, 1.0) * 24.0)
	while _shots < due:
		_shots += 1
		var k := _shots / 24.0
		var side := _way.orthogonal() * (_off + _rng.randf_range(-0.7, 0.7))
		var q := _at + _way * lerpf(-46.0, 40.0, k) + side
		var p := Vector3(q.x, scene.place.floor_at(q.x, q.y), q.y)
		if scene.rig.camera.global_position.distance_to(p) < 120.0:
			VFX.dust(self, p + Vector3.UP * 0.15, 0.5, Color(0.58, 0.51, 0.42))
			if _shots % 2 == 0:
				Sfx.play_at(&"impact_soil", p, -3.0, _rng.randf_range(0.85, 1.1))
		if _shots % 2 == 1:
			Sfx.play_at(&"shot_automatic_far", body.global_position, 2.0, _rng.randf_range(1.05, 1.15))
		if hunting:
			_struck_by_gun(p)


func _struck_by_gun(p: Vector3) -> void:
	var me := scene.player
	if not me.is_alive() or Vector2(me.global_position.x - p.x, me.global_position.z - p.z).length() > 1.15:
		return
	if _open(body.global_position, me.global_position + Vector3.UP * (0.4 if me.prone else 0.9)):
		_hurt(STRAFE, p)


func _let_go(s: float) -> void:
	var b := EraThings.make("bomb", 400.0)
	add_child(b)
	b.global_position = body.global_position - Vector3.UP * 0.7
	var side := _way.orthogonal() * _rng.randf_range(-2.6, 2.6)
	var q := _at + _way * (s + speed * FALLS + 1.5) + side
	_bombs.append([b, b.global_position, Vector3(q.x, scene.place.floor_at(q.x, q.y), q.y), 0.0, hunting])
	Sfx.play_at(&"whistle", b.global_position, -2.0, 0.55)


func _bombs_fall(delta: float) -> void:
	for b: Array in _bombs.duplicate():
		b[3] = float(b[3]) + delta
		var k: float = float(b[3]) / FALLS
		var node: Node3D = b[0]
		if k >= 1.0:
			_bombs.erase(b)
			node.queue_free()
			_burst(b[2], b[4])
			continue
		var from: Vector3 = b[1]
		var to: Vector3 = b[2]
		var p := from.lerp(to, k)
		p.y = lerpf(from.y, to.y, k * k * 0.72 + k * 0.28)
		var way := p - node.global_position
		if way.length() > 0.001:
			node.basis = Basis.looking_at(-way.normalized(), Vector3.UP if absf(way.normalized().y) < 0.98 else Vector3.RIGHT)
		node.global_position = p


func _burst(at: Vector3, harms: bool) -> void:
	Blast.show(self, at)
	if not harms:
		return
	var me := scene.player
	var much := hurt_at(at.distance_to(me.global_position), _open(at + Vector3.UP * 1.0, me.global_position + Vector3.UP * 0.8), me.prone or me.crouching)
	if much > 1.0 and me.is_alive():
		_hurt(much, at)
	if scene.story.fight:
		for f: EraFighter in scene.story.fight.foes.duplicate():
			var d := f.global_position.distance_to(at)
			if d < REACH * 0.7 and f.is_alive():
				var hit := Hit.make(hurt_at(d, true, false), Hit.Kind.HEAVY, null, (f.global_position - at).normalized() * 3.0, 1.0)
				hit.point = f.global_position + Vector3.UP
				f.take_hit(hit)


## What a bomb does to somebody so far off; stone between takes most of it.
static func hurt_at(far: float, in_the_open: bool, low: bool) -> float:
	return HURT * (1.0 - smoothstep(NEAR, REACH, far)) * (1.0 if in_the_open else 0.22) * (0.6 if low else 1.0)


func _hurt(much: float, from: Vector3) -> void:
	var me := scene.player
	var hit := Hit.make(much * Difficulty.value("damage"), Hit.Kind.LIGHT, null, (me.global_position - from).normalized() * 2.0, 0.3)
	hit.point = me.global_position + Vector3.UP
	hit.ranged = true
	me.take_hit(hit)


func _open(a: Vector3, b: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a, b, 1)
	q.exclude = [scene.player.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


# --- being fired at ------------------------------------------------------------------------

## Somebody fired: did it go where the aeroplane will be by then?
func heard_shot(who: Node3D, muzzle: Vector3, _reach: float) -> void:
	if down <= 0 or not flying() or not who is Player:
		return
	var gun := (who as Player).firearm
	var way := gun.aim_direction(muzzle)
	if tells(muzzle, way, Bullets.speed_of(gun.gun.id), body.global_position, _velocity()):
		take_round()


func shot_passed(_who: Node3D, _from: Vector3, _to: Vector3) -> void:
	pass


func _velocity() -> Vector3:
	return (where(_s + 5.0) - where(_s)).normalized() * speed


## Whether a round fired along `way` meets something there that flies so.
static func tells(muzzle: Vector3, way: Vector3, fast: float, at: Vector3, v: Vector3) -> bool:
	var t := muzzle.distance_to(at) / fast
	var then := at + v * t
	var along := (then - muzzle).dot(way)
	return along > 0.0 and (muzzle + way * along).distance_to(then) < WIDE


func take_round() -> void:
	struck += 1
	Sfx.play_at(&"impact_metal", body.global_position, 6.0, 0.8)
	VFX.dust(self, body.global_position, 0.8, Color(0.2, 0.19, 0.18))
	if struck >= down:
		_falling = 0.0
		_fall_from = body.global_position
		every = 0.0
		scene.hud.toast("It is hit. It is going down behind the ridge", 4.0)
		downed.emit()
	elif struck == ceili(down * 0.5):
		scene.hud.toast("You have hit it. Aim ahead of it", 3.0)


## It smokes, leans over and is gone behind the land; nobody sees it strike.
func _go_down(delta: float) -> void:
	_falling += delta
	var on := Vector3(_way.x, 0.0, _way.y)
	var p := body.global_position + (on * speed + Vector3.UP * (7.0 - 5.5 * _falling)) * delta
	var floor_ := scene.place.land.height(p.x, p.z) + 11.0
	p.y = maxf(p.y, floor_)
	body.global_position = p
	body.basis = Basis.looking_at(-(on + Vector3.UP * clampf(0.12 - 0.05 * _falling, -0.22, 0.12)).normalized(), Vector3.UP) * Basis(Vector3.BACK, 0.25 * sin(_falling * 1.3))
	_turn(delta * 0.5)
	_engine.pitch_scale = maxf(0.34, 0.6 - 0.03 * _falling + 0.06 * signf(sin(_falling * 9.0)))
	_smoke_t -= delta
	if _smoke_t <= 0.0:
		_smoke_t = 0.12
		VFX.dust(self, p + on * 2.4, 2.4, Color(0.15, 0.14, 0.14))
	if _falling > 14.0:
		_falling = -1.0
		_on = false
		body.visible = false
		_engine.stop()
