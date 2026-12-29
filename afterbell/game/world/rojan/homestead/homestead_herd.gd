class_name HomesteadHerd
extends Node3D
## The player's own sheep and goats in their folds: they graze, look up, lie
## down and step aside for people, and never leave the hurdles.

const ACTIVE := 160.0
const WALK := 0.5

var land: Homestead
var grazing: HomesteadGrazing
var beasts: Array[Dictionary] = []   ## {body, fold, to, t, v}, `to` in the fold's own space
var _rng := RandomNumberGenerator.new()


func setup(p_land: Homestead) -> HomesteadHerd:
	land = p_land
	name = "Herd"
	_rng.seed = 71
	grazing = HomesteadGrazing.new().setup(land, self)
	return self


## As many of each as the land has, shared among its folds.
func refresh() -> void:
	if grazing.out:
		grazing.home()
	for b in beasts:
		(b.body as Node).queue_free()
	beasts.clear()
	var folds: Array[Dictionary] = []
	for t in land.things:
		if t.kind == "fold" and land.whole(t):
			folds.append(t)
	if folds.is_empty():
		return
	var n := 0
	for kind: String in land.stock:
		for i in int(land.stock[kind]):
			var body := HerdBody.new().setup(kind, hash([kind, i]))
			add_child(body)
			if Settings.phone_value(true, false):
				body.mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var fold := folds[mini(n / HomesteadRules.FLOCK, folds.size() - 1)]
			var at := _spot()
			beasts.append({"body": body, "fold": fold, "at": at, "to": at, "t": _rng.randf_range(0.0, 8.0), "v": 0.0})
			body.position = _world(fold, at)
			body.rotation.y = _rng.randf() * TAU
			n += 1


func _spot() -> Vector2:
	var h := (HomesteadRules.BUILDS.fold.size as Vector2) * 0.5 - Vector2(1.2, 1.4)
	return Vector2(_rng.randf_range(-h.x, h.x), _rng.randf_range(-h.y + 1.0, h.y))   # clear of the trough


static func _flat(fold: Dictionary, at: Vector2) -> Vector2:
	return (fold.at as Vector2) + at.rotated(-float(fold.turn))


func _world(fold: Dictionary, at: Vector2) -> Vector3:
	var p := _flat(fold, at)
	return Vector3(p.x, land.height(p.x, p.y), p.y)


func _physics_process(delta: float) -> void:
	if beasts.is_empty() or land.rojan.player == null or grazing.out:
		return
	var who := land.rojan.player.global_position
	var near := Vector2(who.x, who.z).distance_to(HomesteadRules.AT) < ACTIVE
	if visible != near:
		visible = near
	if not near:
		return
	for a in beasts:
		_step(a, delta, who)


func _step(a: Dictionary, delta: float, who: Vector3) -> void:
	var b: HerdBody = a.body
	a.t = float(a.t) - delta
	var here := Vector2(b.position.x, b.position.z)
	var off := here - Vector2(who.x, who.z)
	if off.length() < 1.5:
		var h := (HomesteadRules.BUILDS.fold.size as Vector2) * 0.5 - Vector2(1.0, 1.0)
		a.to = ((a.at as Vector2) + off.normalized().rotated(float(a.fold.turn)) * 1.6).clamp(-h, h)
		b.mood = HerdBody.Mood.LOOK
		a.t = _rng.randf_range(2.0, 4.0)
	elif a.t <= 0.0:
		var roll := _rng.randf()
		a.t = _rng.randf_range(6.0, 16.0)
		b.mood = HerdBody.Mood.GRAZE if roll < 0.62 else (HerdBody.Mood.LOOK if roll < 0.8 else HerdBody.Mood.REST)
		if b.mood == HerdBody.Mood.REST:
			a.t = _rng.randf_range(15.0, 35.0)
		elif roll < 0.45:
			var to := _spot()
			if not beasts.any(func(o: Dictionary) -> bool: return o != a and o.fold == a.fold and (o.to as Vector2).distance_to(to) < 1.3):
				a.to = to
				b.mood = HerdBody.Mood.STAND
				a.t = (a.at as Vector2).distance_to(to) / WALK + 1.0
	var left: Vector2 = (a.to as Vector2) - (a.at as Vector2)
	var want := WALK if left.length() > 0.25 and b.mood != HerdBody.Mood.REST else 0.0
	var dir := left.rotated(-float(a.fold.turn))
	var way := atan2(dir.x, dir.y) if want > 0.0 else b.rotation.y
	var turn := clampf(wrapf(way - b.rotation.y, -PI, PI) * 3.0, -2.0, 2.0)
	b.rotation.y += turn * delta
	want *= clampf(cos(wrapf(way - b.rotation.y, -PI, PI)) + 0.1, 0.0, 1.0)
	a.v = move_toward(float(a.v), want, delta * 2.0)
	a.at = (a.at as Vector2).move_toward(a.to, float(a.v) * delta)
	b.position = _world(a.fold, a.at)
	b.step(delta, a.v, turn if want > 0.0 else 0.0, land.height)
