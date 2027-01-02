class_name EraStage
extends Node3D
## Who and what stands in a history chapter now: the people of its state, the
## folk about them, the flock, the horse, the fires, the sounds, and the
## things a step asks for. Told what by EraStory; asks nothing itself.

signal talked(who: String)

const SOUNDS := {"birds": -17.0, "insects": -24.0, "wind": -17.0, "rain": -13.0, "stream": -16.0}
const FLOCK := 7
## What a soldier of each look has with him, and who are soldiers.
const ARMS := {
	"dimdim_guard": ["spear", "slung_matchlock", "slung_bow", "slung_shield"],
	"safavid": ["spear", "slung_matchlock", "slung_bow", "slung_shield"],
	"soran_guard": ["slung_flintlock", "spear", "slung_flintlock", "slung_shield"],
	"peshmerga66": ["slung_rifle", "slung_rifle", "slung_rifle", "slung_rifle"],
	"iraq66": ["slung_rifle", "slung_rifle", "slung_rifle", "slung_rifle"],
	"peshmerga91": ["slung_automatic", "slung_automatic", "slung_rifle", "slung_automatic"],
	"heval14": ["slung_automatic", "slung_automatic", "slung_automatic", "slung_automatic"],
	"peshmerga14": ["slung_automatic", "slung_automatic", "slung_automatic", "slung_automatic"],
	"iraq91": ["slung_automatic", "slung_automatic", "slung_automatic", "slung_automatic"],
	"barzani32": ["slung_rifle", "slung_rifle", "slung_rifle", "slung_rifle"],
	"iraq32": ["slung_rifle", "slung_rifle", "slung_rifle", "slung_rifle"],
	"turk32": ["slung_rifle", "slung_rifle", "slung_rifle", "slung_rifle"],
	"rider25": ["slung_rifle", "slung_rifle", "slung_rifle", "slung_rifle"],
	"band30": ["slung_rifle", "slung_rifle", "slung_rifle", "slung_rifle"],
	"soldier25": ["slung_rifle", "slung_rifle", "slung_rifle", "slung_rifle"],
	"frank87": ["spear", "spear", "spear", "spear"],
	"horse87": ["spear", "slung_bow", "spear", "slung_shield"],
	"nizam": ["slung_musket", "slung_musket", "slung_musket", "slung_musket"],
}

var place: EraPlace
var chapter: HistoryChapter
var people := {}                 ## who -> EraPerson
var folk: Array[EraPerson] = []
var things: Array[Node3D] = []
var use := {}                    ## id -> Interactable, what can be used now
var props: Array[Node3D] = []    ## what the step's marks look like
var herd: Array[HerdBody] = []
var beasts: Array[EraBeast] = []
var horse: RojanHorse
var smoke: EraSmoke
var shells := EraShells.new()
var state := {}
var _sounds := {}
var _herd_t := 0.0
var _heard: Array = []           ## [sound, Vector3, seconds between, dB, pitch, seconds left]


func setup(p_place: EraPlace, p_chapter: HistoryChapter) -> EraStage:
	place = p_place
	chapter = p_chapter
	name = "Stage"
	return self


func _ready() -> void:
	shells.ground = place.floor_at
	shells.guns = place.guns
	add_child(shells)
	for id: String in SOUNDS:
		var p := AudioStreamPlayer.new()
		p.stream = Sfx.stream(StringName("amb_" + id))
		p.bus = &"SFX"
		p.volume_db = float(SOUNDS[id])
		add_child(p)
		_sounds[id] = p


## Puts the chapter's state `id` on: everybody of the last one is gone.
func put(id: String) -> void:
	state = chapter.states[id]
	place.put(state)
	for p: EraPerson in people.values() + folk:      # (a copy: a digger takes himself off `folk`)
		p.queue_free()
	for t: Node3D in things:
		t.queue_free()
	for h: Node3D in herd + beasts:
		h.queue_free()
	people.clear()
	folk.clear()
	things.clear()
	herd.clear()
	beasts.clear()
	for who: String in state.get("people", {}):
		_person(who, state.people[who])
	for f: Array in state.get("folk", []):
		_folk(f)
	var more: Array = state.get("crowd_folk", [])
	for i in int(Settings.phone_value(ceili(more.size() * 0.5), more.size())):      # a phone draws half of them
		_folk(more[i])
	if state.get("army", false):
		_camp_folk()
	for t: Array in state.get("things", []):
		_thing(t[0], place.spot(t[1]), deg_to_rad(t[2]), t[3], 160.0)
	for f: Variant in state.get("fires", []):
		things.append(RojanFire.light_at(self, place.spot(f), 1.0))
	if state.has("flock"):
		_flock(place.spot(state.flock))
	for b: Array in state.get("beasts", []):
		_beast(b)
	_heard.clear()
	for h: Array in state.get("heard", []):
		_heard.append([h[0], place.spot(h[1]), h[2], h[3], h[4], 2.0])
	if state.has("hearth"):                     # a fire in an oven, heard and not seen
		var f := AudioStreamPlayer3D.new()
		f.stream = Sfx.stream(&"amb_fire")
		f.bus = &"SFX"
		f.volume_db = -4.0
		f.max_distance = 14.0
		f.autoplay = true
		f.position = place.spot(state.hearth) + Vector3.UP * 0.5
		add_child(f)
		things.append(f)
	_set_horse(state.get("horse", null))
	_set_smoke(str(state.get("smoke", "")))
	shells.every = float(state.get("shells", 0.0))
	shells.hunting = false
	for s: String in _sounds:
		var on: bool = (state.get("sound", []) as Array).has(s)
		var p: AudioStreamPlayer = _sounds[s]
		if on != p.playing:
			p.playing = on


## On what is really underfoot there: a kerb, a wall's uneven walk.
func settled(p: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.4, p + Vector3.DOWN * 1.4, 1)
	for i in 3:
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			break
		if not (hit.collider as Node).get_parent() is RojanPerson:     # someone of the last state, on their way out
			return hit.position
		q.exclude = q.exclude + [hit.rid]
	return p


func _person(who: String, how: Array) -> void:
	var c: Dictionary = chapter.characters[who]
	var p := EraPerson.new()
	p.dress(who, settled(place.spot(how[0])), deg_to_rad(how[1]), c.looks)
	add_child(p)
	_behind_houses(p)
	if how.size() > 2 and how[2] != "Idle":
		p.animator.set_idle(StringName(how[2]))
	if how.size() > 3:
		p.hold(how[3])
	p.talked.connect(func(id: String) -> void: talked.emit(id))
	p.silent = true
	people[who] = p


## In a town's lanes ("lanes" of a state) a phone does not draw somebody who is
## several streets away: there are houses between, and he costs what a house does.
func _behind_houses(p: EraPerson) -> void:
	if state.get("lanes", false):
		p.seen = Settings.phone_value(44.0, p.seen)


## [outfit, look, where, yaw, what they do, the other end of a walk]. A walk
## round a corner names each corner, the far end last.
func _folk(f: Array) -> void:
	var p := EraPerson.new()
	var at := settled(place.spot(f[2]))
	p.dress("folk", at, deg_to_rad(f[3]), [f[0], str(f[1]), ""])
	p.silent = true
	add_child(p)
	folk.append(p)
	_behind_houses(p)
	if f[0] == "lords":
		p.seen = 340.0
	var doing := str(f[4]) if f.size() > 4 else ""
	if doing == "carry":
		p.hold("bundle")
	elif ARMS.has(f[0]) and f[0] != "safavid":
		p.hold(ARMS[f[0]][int(f[1])])
	if f.size() > 5:
		p.floor_at = place.floor_at
		var way: Array[Vector3] = [at]
		for k in range(5, f.size()):
			way.append(place.spot(f[k]))
		p.walk_along(way, settled)
	elif doing.begins_with("Sitting") or doing.begins_with("Fixing"):
		p.animator.set_idle(StringName(doing))
	elif doing == "" and folk.size() % 3 == 0:
		p.animator.set_idle(&"Idle_Talking")


## The besiegers, seen from the walls and never spoken with.
func _camp_folk() -> void:
	if not (place.has_spot("camp") and place.has_spot("battery")):
		return
	var spots := [["battery", 1.0, -6.0, -90], ["battery", 1.4, 1.6, -80], ["battery", 0.6, 8.0, -100], ["battery", 6.0, 0.6, 90], ["camp", 4, 6, 0], ["camp", 6, 8, 200], ["camp", -14, 9, 90], ["pavilion", 1.5, 1.0, 180]]
	for i in int(Settings.phone_value(5, spots.size())):
		var s: Array = spots[i]
		var p := EraPerson.new()
		p.dress("soldier", place.spot([s[0], s[1], s[2]]), deg_to_rad(s[3]), [chapter.army, str(i % 4), ""])
		p.silent = true
		p.seen = 340.0
		add_child(p)
		p.hold(ARMS[chapter.army][i % 4])
		folk.append(p)


func _thing(kind: String, at: Vector3, yaw: float, size := 1.0, seen := 90.0) -> MeshInstance3D:
	var t := EraThings.make(kind, seen)
	t.position = at
	t.rotation.y = yaw
	t.scale = Vector3.ONE * size
	add_child(t)
	things.append(t)
	return t


func _flock(at: Vector3) -> void:
	for i in int(Settings.phone_value(FLOCK - 2, FLOCK)):
		var b := HerdBody.new().setup("goat" if i % 4 == 3 else "sheep", 40 + i)
		var p := Vector2(at.x, at.z) + Vector2.from_angle(i * 2.4) * (1.2 + sqrt(float(i)) * 1.5)
		b.position = Vector3(p.x, place.floor_at(p.x, p.y), p.y)
		b.rotation.y = i * 1.7
		b.mood = [HerdBody.Mood.GRAZE, HerdBody.Mood.GRAZE, HerdBody.Mood.LOOK, HerdBody.Mood.STAND][i % 4]
		add_child(b)
		herd.append(b)


## [kind, where, yaw, laden or not]
func _beast(b: Array) -> void:
	if b[0] == "hen" and Settings.as_phone and beasts.filter(func(o: EraBeast) -> bool: return o.kind == "hen").size() >= 3:
		return
	var at := settled(place.spot(b[1]))
	var one := EraBeast.new().setup(b[0], at, deg_to_rad(b[2]), beasts.size(), b.size() > 3 and b[3], place.floor_at)
	add_child(one)
	beasts.append(one)


func _set_horse(at: Variant) -> void:
	if at == null:
		if horse and not horse.is_queued_for_deletion() and horse.get("rider") == null:
			horse.queue_free()
			horse = null
		return
	if horse == null:
		horse = RojanHorse.new()
		horse.name = "Horse"
		add_child(horse)
		EraBeast.harness(horse)
	horse.global_position = place.spot(at) + Vector3.UP * 0.1


func _set_smoke(where: String) -> void:
	if where == "":
		if smoke:
			smoke.set_on(false)
		return
	if smoke == null:
		var r := place.smoke_room(where)
		smoke = EraSmoke.new().setup(r[0], r[1], r[2])
		add_child(smoke)
	smoke.set_on(true)


func _process(delta: float) -> void:
	for h: Array in _heard:
		h[5] -= delta
		if h[5] <= 0.0:
			h[5] = float(h[2]) * randf_range(0.75, 1.3)
			Sfx.play_at(h[0], h[1], h[3], float(h[4]) * randf_range(0.94, 1.06))
	for b in herd:
		b.step(delta, 0.0, 0.0, place.floor_at)
	if not herd.is_empty():
		_herd_t -= delta
		if _herd_t <= 0.0:
			_herd_t = randf_range(6.0, 14.0)
			Sfx.play_at(&"bleat_1", herd[randi() % herd.size()].global_position, -4.0, randf_range(0.9, 1.1))


## Only these may be spoken with now.
func listening(who: Array) -> void:
	for id: String in people:
		(people[id] as EraPerson).silent = not who.has(id)


## Something to use at `at`; `kind` is what it looks like, "" for nothing new.
func offer(id: String, at: Vector3, prompt: String, kind := "") -> Interactable:
	at = settled(at)
	var it := Interactable.create(prompt, 1.7, 2.4)
	it.position = at
	it.interact_priority = 2
	add_child(it)
	use[id] = it
	if kind != "":
		var t := EraThings.make(kind, 90.0)
		t.position = at
		add_child(t)
		props.append(t)
	return it


func withdraw(id := "") -> void:
	for key: String in use.keys():
		if id == "" or key == id:
			(use[key] as Interactable).queue_free()
			use.erase(key)
	if id == "":
		for t in props:
			t.queue_free()
		props.clear()


## One mark is done with; what it looks like stays.
func withdraw_one(id: String) -> void:
	if use.has(id):
		(use[id] as Interactable).queue_free()
		use.erase(id)


## Something of wood or wicker is set on fire: the thing nearest `at` goes
## black and leans, and the fire burns on there.
func set_alight(at: Vector3) -> void:
	things.append(RojanFire.light_at(self, at + Vector3.UP * 0.2, 1.5))
	var near: Node3D = null
	for t: Node3D in things:
		if is_instance_valid(t) and t.name.begins_with("WickerScreen") and t.global_position.distance_to(at) < 4.0 and (near == null or t.global_position.distance_to(at) < near.global_position.distance_to(at)):
			near = t
	if near == null:
		return
	near.name = "Burnt"
	var tw := near.create_tween()
	tw.tween_interval(5.0)
	tw.tween_property(near, "rotation:x", 1.2, 1.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void: Sfx.play_at(&"impact_wood", at, 2.0, 0.6))


## A spike is driven into a gun's touch-hole: three blows, and it is dumb.
func spike(at: Vector3) -> void:
	for i in 3:
		get_tree().create_timer(0.12 + 0.24 * i, false).timeout.connect(func() -> void: Sfx.play_at(&"impact_metal", at + Vector3.UP, 1.0, 1.0 + 0.12 * i))


## A stone goes over the wall above `at` and comes down on the screen that
## stands there; the two who dug behind it run.
func roll_stone(from: Vector3, at: Vector3) -> void:
	var stone := EraThings.make("round_stone", 260.0)
	add_child(stone)
	stone.global_position = from
	Sfx.play_at(&"impact_stone", from, -2.0, 0.6)
	var screen: Node3D = null
	for t: Node3D in things:
		if is_instance_valid(t) and t.name.begins_with("WickerScreen") and (screen == null or t.global_position.distance_to(at) < screen.global_position.distance_to(at)):
			screen = t
	# it falls to the foot of the rock, then bounds down the slope
	var foot := Vector3(lerpf(from.x, at.x, 0.25), 0.0, lerpf(from.z + 3.0, at.z, 0.35))
	foot.y = place.floor_at(foot.x, foot.z) + 0.3
	var tw := stone.create_tween()
	tw.tween_method(_arc.bind(stone, from, foot, 1.2), 0.0, 1.0, 1.0)
	tw.tween_callback(func() -> void: Sfx.play_at(&"impact_stone", foot, 2.0, 0.6))
	tw.tween_method(_arc.bind(stone, foot, at + Vector3.UP * 0.5, 2.6), 0.0, 1.0, 0.95)
	tw.tween_callback(func() -> void:
		Sfx.play_at(&"impact_wood", at, 6.0, 0.7)
		VFX.dust(self, at + Vector3.UP * 0.5, 2.4, Color(0.8, 0.82, 0.85))
		if screen:
			screen.name = "Broken"
			var fall := screen.create_tween()
			fall.tween_property(screen, "rotation:x", 1.35, 0.35))
	var below := at + Vector3(randf_range(-2.0, 2.0), 0.0, 14.0)
	below.y = place.floor_at(below.x, below.z)
	tw.tween_method(_arc.bind(stone, at + Vector3.UP * 0.5, below, 1.0), 0.0, 1.0, 0.8)
	tw.tween_interval(4.0)
	tw.tween_callback(stone.queue_free)


func _arc(k: float, stone: Node3D, a: Vector3, b: Vector3, high: float) -> void:
	if is_instance_valid(stone):
		stone.global_position = a.lerp(b, k) + Vector3.UP * (high * 4.0 * k * (1.0 - k))
		stone.rotation = Vector3(k * 9.0, 0.4, k * 3.0)


## Who works behind the screens.
func diggers(at: Vector3) -> Array[EraPerson]:
	var out: Array[EraPerson] = []
	for i in 2:
		var p := EraPerson.new()
		var q := at + Vector3(-0.8 + i * 1.6, 0.0, 1.7)
		q.y = place.floor_at(q.x, q.z)
		p.dress("digger", q, PI, [chapter.army, str(i + 1), ""])
		p.silent = true
		p.floor_at = place.floor_at
		p.seen = 300.0
		add_child(p)
		p.animator.set_idle(&"Fixing_Kneeling")
		folk.append(p)
		p.tree_exiting.connect(func() -> void: folk.erase(p))      # they run off for good
		out.append(p)
	return out
