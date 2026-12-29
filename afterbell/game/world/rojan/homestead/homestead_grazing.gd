class_name HomesteadGrazing
extends Node3D
## Taking the player's sheep and goats out to graze (F112): they come out of
## the fold's gate after whoever leads them, spread over the grass and feed,
## come when they are called, and go in again. A herd that has eaten its fill
## needs no fodder that day and gives twice as much; three such days, and a
## young one is born. Who leads them sees them walk, on their own machine;
## that they have eaten is a deed on the land (HomesteadActs "graze").

const FULL := 110.0             ## seconds on good grass
const LEAD := 3.4               ## how fast they come after someone, m/s
const WALK := 0.6
const SPREAD := 7.5             ## metres they feed apart
const FAR := 170.0              ## left this far behind, they go home by themselves
const FROM_FOLD := 22.0         ## the grass at the fold's own door is eaten
const GATE := 5.0
const BELL := 0.45              ## share of them that wear one

var land: Homestead
var herd: HomesteadHerd
var out := false
var led := true                 ## they come after the player; else they feed where they are
var fed := 0.0                  ## 0..1
var at := Vector2.ZERO          ## the middle of the herd
var call: Interactable
var _home := {}                 ## the fold they go in by
var _going_in := false
var _t := 0.0
var _told := false
var _bell := 0.0
var _bleat := 4.0
var _rng := RandomNumberGenerator.new()


func setup(p_land: Homestead, p_herd: HomesteadHerd) -> HomesteadGrazing:
	land = p_land
	herd = p_herd
	name = "Grazing"
	_rng.seed = 112
	return self


func _ready() -> void:
	call = Interactable.create("Let them graze", 6.0, 2.4)
	call.name = "Call"
	call.interact_priority = -2
	call.enabled = false
	call.interacted.connect(func(_p: Node) -> void: turn_out() if led else gather())
	add_child(call)


## A point in front of the gate of `fold` (`by` metres out of it, or in).
static func gate(fold: Dictionary, by: float) -> Vector2:
	var h: float = (HomesteadRules.BUILDS.fold.size as Vector2).y * 0.5
	return HomesteadHerd._flat(fold, Vector2(0.0, h + by))


## Out of the gate, after the player. Why not, or "".
func lead_out(fold: Dictionary) -> String:
	if herd.beasts.is_empty():
		return "The fold is empty. Barter for sheep and goats on your land's page"
	out = true
	led = true
	_going_in = false
	_told = false
	fed = 0.0
	_home = fold
	at = gate(fold, 1.0)
	for a in herd.beasts:
		var b: HerdBody = a.body
		a.w = Vector2(b.position.x, b.position.z)
		a.way = [gate(a.fold, -1.2), gate(a.fold, 1.6)]
		a.slot = Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf_range(0.05, 1.0)) * SPREAD
		a.aim = a.w
		a.wait = _rng.randf_range(0.0, 1.5)
		a.v = 0.0
		if not a.has("bell"):
			a.bell = _rng.randf() < BELL
			if a.bell:
				_hang_bell(b)
	Sfx.play_at(&"whistle", land.rojan.player.global_position, -10.0)
	return ""


## They stop following and feed here.
func turn_out() -> void:
	led = false
	for a in herd.beasts:
		a.wait = _rng.randf_range(0.0, 2.0)


func gather() -> void:
	led = true
	Sfx.play_at(&"whistle", land.rojan.player.global_position, -8.0)


## Whether `p` is by the gate they went out by, so that they may go in.
func by_gate(p: Vector2) -> bool:
	return out and not _going_in and p.distance_to(gate(_home, 0.0)) < GATE + 2.0


func go_in() -> void:
	_going_in = true
	led = false
	for a in herd.beasts:
		a.way = [gate(a.fold, 1.8), gate(a.fold, -1.4), HomesteadHerd._flat(a.fold, a.at)]


## Back in the fold at once: they went by themselves, or the land was left.
func home() -> void:
	out = false
	_going_in = false
	call.enabled = false
	for a in herd.beasts:
		(a.body as Node3D).position = herd._world(a.fold, a.at)
		a.to = a.at
		a.t = _rng.randf_range(2.0, 8.0)


## How good the grass is at `p`, 0..1.
func grass(p: Vector2) -> float:
	var t := land.rojan.terrain
	if t.road_distance(p) < 5.0 or t.river_distance(p) < 3.0 or p.distance_to(_home.at) < FROM_FOLD or Season.name_of(int(Campaign.world.day)) == "winter":
		return 0.0
	if t.normal(p.x, p.y).y < 0.86:
		return 0.0
	return t.turf_share(p)


func _physics_process(delta: float) -> void:
	if not out:
		return
	if herd.beasts.is_empty():
		home()
		return
	var p := land.rojan.player
	var who := Vector2(p.global_position.x, p.global_position.z)
	if not herd.visible:
		herd.visible = true
	if who.distance_to(at) > FAR or p.dead or not land.claimed:
		land.rojan.hud.toast("The herd went home by itself", 3.0)
		home()
		return
	var feeding := 0
	var left := 0
	var mid := Vector2.ZERO
	for i in herd.beasts.size():
		var a := herd.beasts[i]
		_walk(a, delta, who, Vector2(p.facing.x, p.facing.z))
		mid += a.w
		if (a.body as HerdBody).mood == HerdBody.Mood.GRAZE:
			feeding += 1
		if not (a.way as Array).is_empty():
			left += 1
	at = mid / herd.beasts.size()
	if _going_in and left == 0:
		var full := fed >= 1.0
		home()
		if full:
			land.act("graze")
		else:
			land.rojan.hud.toast("Back in the fold. They had eaten %d%% of their fill" % roundi(fed * 100.0), 3.0)
		return
	_t -= delta
	if _t <= 0.0:
		_t = 0.5
		var good := grass(at)
		if not led and not _going_in and fed < 1.0:
			fed = minf(1.0, fed + 0.5 / FULL * good * float(feeding) / herd.beasts.size() * 1.5)
			if fed >= 1.0 and not _told:
				_told = true
				land.rojan.hud.toast("They have eaten their fill. Call them, and bring them to the fold's gate", 4.0)
		call.enabled = not _going_in and not by_gate(who)
		call.global_position = Vector3(at.x, land.height(at.x, at.y) + 0.6, at.y)
		call.prompt = "Let them graze" if led else "Call the herd (%d%% fed)" % roundi(fed * 100.0) if good > 0.1 or fed >= 1.0 else "Call the herd (no fresh grass here)"
	_sounds(delta)


## One of them, one step.
func _walk(a: Dictionary, delta: float, who: Vector2, facing: Vector2) -> void:
	var b: HerdBody = a.body
	var pos: Vector2 = a.w
	var to := pos
	var pace := 0.0
	a.wait = float(a.wait) - delta
	var path: Array = a.way
	var off := pos - who
	if not path.is_empty():
		if a.wait <= 0.0:
			to = path[0]
			pace = 1.7
			if pos.distance_to(to) < 0.8:
				path.pop_front()
	elif led:
		# behind whoever leads, in a loose crowd
		to = who - facing.normalized() * 4.6 + (a.slot as Vector2) * 0.45
		var d := pos.distance_to(to)
		pace = clampf((d - 1.2) * 0.8, 0.0, LEAD + clampf((d - 14.0) * 0.2, 0.0, 2.4))
		a.aim = pos
	elif off.length() < 1.7:
		to = pos + off.normalized() * 2.0        # out of the way
		pace = 1.3
	else:
		if a.wait <= 0.0:
			_choose(a, pos)
		to = a.aim
		pace = WALK if pos.distance_to(to) > 0.4 and b.mood != HerdBody.Mood.REST else 0.0
	if pace > 0.75:
		b.mood = HerdBody.Mood.STAND
	elif led or _going_in:
		b.mood = HerdBody.Mood.LOOK
	# apart from each other, and round what is built
	var push := Vector2.ZERO
	for o in herd.beasts:
		var gap: Vector2 = pos - (o.w as Vector2)
		var d := gap.length()
		if d > 0.001 and d < 1.15:
			push += gap / d * (1.15 - d) * 1.6
	if path.is_empty():
		for t in land.things:
			var r: float = (HomesteadRules.BUILDS[t.kind].size as Vector2).length() * 0.5 + 0.4
			var gap: Vector2 = pos - (t.at as Vector2)
			if t.kind not in ["field", "path"] and gap.length() < r:
				push += gap.normalized().rotated(0.5) * (r - gap.length() + 0.3) * 1.5
	var dir := (to - pos).limit_length(1.0) * pace + push * (1.0 if pace > 0.0 or push.length() > 0.35 else 0.0)
	var want := minf(dir.length(), 5.4)
	var way := atan2(dir.x, dir.y) if want > 0.12 else b.rotation.y
	var turn := clampf(wrapf(way - b.rotation.y, -PI, PI) * 4.0, -3.0, 3.0)
	b.rotation.y += turn * delta
	want *= clampf(cos(wrapf(way - b.rotation.y, -PI, PI)) + 0.15, 0.0, 1.0)
	a.v = move_toward(float(a.v), want if want > 0.12 else 0.0, delta * 3.5)
	var next := pos + Vector2(sin(b.rotation.y), cos(b.rotation.y)) * float(a.v) * delta
	if land.rojan.terrain.river_distance(next) > 1.5 or pos == next:
		a.w = next                                # never into the water
	b.position = Vector3(a.w.x, land.height(a.w.x, a.w.y), a.w.y)
	b.step(delta, a.v, turn if a.v > 0.1 else 0.0, land.height)


## What one does next while they feed.
func _choose(a: Dictionary, pos: Vector2) -> void:
	var b: HerdBody = a.body
	var roll := _rng.randf()
	a.wait = _rng.randf_range(4.0, 11.0)
	if pos.distance_to(at) > SPREAD * 1.6:
		a.aim = at + (a.slot as Vector2)
		b.mood = HerdBody.Mood.STAND
		a.wait = pos.distance_to(a.aim) / WALK
	elif roll < 0.8 or fed < 1.0 and roll < 0.92:
		b.mood = HerdBody.Mood.GRAZE
		a.aim = pos + Vector2.from_angle(PI * 0.5 - b.rotation.y + _rng.randf_range(-0.9, 0.9)) * _rng.randf_range(0.6, 2.4)
	else:
		b.mood = HerdBody.Mood.REST if fed >= 1.0 and roll > 0.9 else HerdBody.Mood.LOOK


## Bells as they move, and now and then one calls.
func _sounds(delta: float) -> void:
	_bell -= delta
	_bleat -= delta
	if _bell <= 0.0:
		var moving := 0.0
		var one: Dictionary = {}
		for a in herd.beasts:
			if a.bell:
				moving = maxf(moving, float(a.v))
				if one.is_empty() or _rng.randf() < 0.4:
					one = a
		_bell = _rng.randf_range(0.25, 0.6) if moving > 1.0 else _rng.randf_range(0.9, 2.6)
		if not one.is_empty():
			Sfx.play_at([&"goat_bell_1", &"goat_bell_2"][int(one.slot.x * 10.0) & 1], (one.body as Node3D).global_position, -19.0 if moving > 1.0 else -23.0, 0.86 + 0.3 * fposmod(one.slot.y, 1.0))
	if _bleat <= 0.0:
		_bleat = _rng.randf_range(7.0, 18.0) * (0.6 if led else 1.0)
		var a: Dictionary = herd.beasts[_rng.randi() % herd.beasts.size()]
		var goat: bool = (a.body as HerdBody).kind == "goat"
		Sfx.play_at([&"bleat_1", &"bleat_2"][_rng.randi() % 2], (a.body as Node3D).global_position + Vector3.UP * 0.6, -13.0, _rng.randf_range(1.12, 1.25) if goat else _rng.randf_range(0.88, 1.0))


## A copper bell on a leather strap, at the neck.
func _hang_bell(b: HerdBody) -> void:
	var bone := -1
	for n in b.skeleton.get_bone_count():
		if b.skeleton.get_bone_name(n).to_lower().contains("neck"):
			bone = n
	if bone < 0:
		return
	var hold := BoneAttachment3D.new()
	hold.name = "Bell"
	b.skeleton.add_child(hold)
	hold.bone_idx = bone
	var copper := CylinderMesh.new()
	copper.top_radius = 0.030 / b.size
	copper.bottom_radius = 0.046 / b.size
	copper.height = 0.085 / b.size
	copper.radial_segments = 10
	copper.rings = 1
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.46, 0.31, 0.18)
	m.metallic = 0.8
	m.roughness = 0.5
	copper.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = copper
	mi.visibility_range_end = 45.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hold.add_child(mi)
	# under the throat, whichever way the bone's own axes lie
	var rest := b.skeleton.get_bone_global_rest(bone)
	mi.transform = rest.affine_inverse() * Transform3D(Basis.IDENTITY, rest.origin + throat(b))


## From the neck bone to where the bell hangs, in the model's own metres.
static func throat(b: HerdBody) -> Vector3:
	return Vector3(0.0, -0.21, 0.10) if b.kind == "goat" else Vector3(0.0, -0.23, 0.10)
