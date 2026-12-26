class_name Homestead
extends Node3D
## The player's own land above Pasture Hamlet (F71): empty ground until they
## take it, then whatever they build on it, turn by turn, from wood and stone
## they cut, break or barter for. Fields, a fold and a well make it a farm.
## Alone only, like the camp (RojanBase); kept in the save.
##
## Here is what is so: what stands where, what is in store, how the days pass
## over it. What the player does at each thing is HomesteadChores, where a new
## one goes HomesteadPlanner, the page HomesteadPanel, the rules
## HomesteadRules, the looks HomesteadThings.

signal changed

const HERE := 6.0               ## m past its edge that still counts as being on it
const TOLD := 130.0             ## this near the free land, the player hears of it
const POST := Vector2(18.0, 20.0)   ## where its post stands, from the middle: on the hamlet's side

var rojan: Rojan
var claimed := false
var goods := HomesteadRules.first_goods()
var things: Array[Dictionary] = []   ## {kind, at, turn, done, seed} and for a field crop, grown, wet
var stock := {"sheep": 0, "goat": 0}
var tended := 0                 ## the day the animals were last seen to
var clock := -1.0               ## hours since the first day, up to which the fields have grown
var chores: HomesteadChores
var planner: HomesteadPlanner
var herd: HomesteadHerd
var nodes: Array[Node3D] = []   ## what stands there, one for each of `things`
var _t := 0.0
var _told := false


func setup(p_rojan: Rojan) -> Homestead:
	rojan = p_rojan
	name = "Homestead"
	return self


func _ready() -> void:
	chores = HomesteadChores.new().setup(self)
	add_child(chores)
	planner = HomesteadPlanner.new().setup(self)
	add_child(planner)
	herd = HomesteadHerd.new().setup(self)
	add_child(herd)
	_post()
	RojanMinimap.land_at = HomesteadRules.AT


func _exit_tree() -> void:
	RojanMinimap.land_at = Vector2.INF


## A cairn with a tall pole in it, a strip of plain cloth at the top.
func _post() -> void:
	var at := HomesteadRules.AT + POST
	var w := RojanWares.new(71)
	for i in 26:
		var r := sqrt(w.rng.randf()) * 0.62
		var a := w.rng.randf() * TAU
		var s := w.rng.randf_range(0.18, 0.34)
		w.wood.box("stone", Vector3(cos(a) * r, (0.62 - r) * 0.75 + s * 0.25, sin(a) * r), Vector3(s, s * 0.6, s * w.rng.randf_range(0.7, 1.2)), w.rng.randf() * TAU)
	w.wood.box("wood", Vector3(0, 1.35, 0), Vector3(0.09, 3.1, 0.09), 0.2)
	w.awning(Vector3(0.04, 2.8, 0), Vector3(1.05, 2.62, 0.12), Vector3(1.0, 2.24, 0.16), Vector3(0.04, 2.36, 0), Color("9c8f72"))
	var mi := w.node("Post")
	mi.position = rojan.terrain.ground(at)
	mi.visibility_range_end = 260.0
	add_child(mi)


## Whether the player stands on the land.
func here() -> bool:
	var p := rojan.player.global_position
	return Vector2(p.x, p.z).distance_to(HomesteadRules.AT) < HomesteadRules.RADIUS + HERE


## No moment for work: words, a fall, a saddle, or the militia close by.
func busy() -> bool:
	return rojan.is_down() or rojan.player.dead or (rojan.mission != null and rojan.mission.talking) or chores.working \
			or rojan.player.hold_mode != "" or rojan.player.vehicle != null


func height(x: float, z: float) -> float:
	return rojan.terrain.height(x, z)


func claim() -> void:
	if claimed:
		return
	claimed = true
	clock = now()
	keep()
	rojan.hud.toast("This ground is yours now. Plan what to build on it", 4.0)


## Saves, and tells whoever shows the land.
func keep() -> void:
	changed.emit()
	if rojan.saver:
		rojan.saver.save()


# --- what stands on it ---------------------------------------------------------------

## Marks out `kind` at `at`; the reason it cannot be, or "".
func place(kind: String, at: Vector2, turn: float) -> String:
	var no := HomesteadRules.refusal(kind, at, turn, things, height)
	if no != "":
		return no
	var t := {"kind": kind, "at": at, "turn": turn, "done": 0, "seed": randi() & 0xffffff}
	if kind == "field":
		t.merge({"crop": "", "grown": 0.0, "wet": 0.0})
	things.append(t)
	nodes.append(null)
	_clear_for(t)
	_grow_round(at, _room(kind))
	show_thing(things.size() - 1)
	keep()
	return ""


## Takes thing `i` down: half of what went into it comes back. The reason it
## cannot be, or "".
func take_down(i: int) -> String:
	var t := things[i]
	if t.kind == "fold" and whole(t) and stock.sheep + stock.goat > (count("fold") - 1) * HomesteadRules.FLOCK:
		return "The animals have nowhere else to go"
	HomesteadRules.gain(goods, HomesteadRules.back(t.kind, t.done))
	things.remove_at(i)
	if nodes[i]:
		nodes[i].queue_free()
	nodes.remove_at(i)
	for k: Array in rojan.settlements.clear.duplicate():
		if k.size() > 4 and is_same(k[4], t):
			rojan.settlements.clear.erase(k)
	_grow_round(t.at, _room(t.kind))
	chores.refresh()
	herd.refresh()
	keep()
	return ""


func whole(t: Dictionary) -> bool:
	return int(t.done) >= int(HomesteadRules.BUILDS[t.kind].work)


## How many finished ones of `kind` stand.
func count(kind: String) -> int:
	return things.filter(func(t: Dictionary) -> bool: return t.kind == kind and whole(t)).size()


## Draws thing `i` as it is now.
func show_thing(i: int) -> void:
	if nodes[i]:
		nodes[i].queue_free()
	var n := HomesteadThings.make(things[i], height)
	n.name = "%s_%d" % [n.name, i]
	nodes[i] = n
	add_child(n)
	if n is HomesteadField:
		show_crop(i)
	chores.refresh()
	if things[i].kind == "fold":
		herd.refresh()


func show_crop(i: int) -> void:
	(nodes[i] as HomesteadField).grow(str(things[i].crop), HomesteadRules.ripeness(things[i]))


## No tree, rock or grass where it stands.
func _clear_for(t: Dictionary) -> void:
	var size: Vector2 = HomesteadRules.BUILDS[t.kind].size
	if t.kind == "fold":
		return     # its grass is what they eat
	var wide := maxf(size.x, size.y) * 0.5
	rojan.settlements.clear.append([t.at, wide * 1.45, size * 0.5, t.turn, t])
	if t.kind == "yard_house":
		rojan.settlements.clear.append([(t.at as Vector2) + Vector2(sin(t.turn), cos(t.turn)) * (size.y * 0.5 + 2.3), 4.0, Vector2(size.x * 0.5, 2.3), t.turn, t])


func _room(kind: String) -> float:
	return (HomesteadRules.BUILDS[kind].size as Vector2).length() * 0.5 + 5.0


func _grow_round(at: Vector2, r: float) -> void:
	rojan.scatter.clear_again(at, r)
	rojan.trees.clear_again(at, r)
	rojan.grass.clear_again(at, r)


# --- the days ----------------------------------------------------------------------------

static func now() -> float:
	return float(Campaign.world.day) * 24.0 + float(Campaign.world.hour)


## The fields grow through the hours since they were last looked at.
func pass_time() -> void:
	var to := now()
	if clock < 0.0 or to < clock:
		clock = to
	var step := 0
	while clock < to and step < 400:   # a hundred days are enough for any crop
		step += 1
		var by := minf(to - clock, 6.0)
		var day := int(clock / 24.0)
		var hour := fmod(clock, 24.0)
		var rain := WorldSky.is_rainy(WorldSky.weather_for(day, hour, Rojan.CLOCK_SEED, false))
		for t in things:
			if t.kind == "field" and whole(t):
				HomesteadRules.grow(t, by, Season.name_of(day) == "winter", rain)
		clock += by
	clock = to


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0 or rojan.player == null:
		return
	_t = 1.0
	if not claimed:
		var p := rojan.player.global_position
		if not _told and not rojan.building and Vector2(p.x, p.z).distance_to(HomesteadRules.AT) < TOLD and not busy():
			_told = true
			rojan.hud.toast("Nobody works the ground above Pasture Hamlet. The cairn with the pole marks it", 6.0)
		return
	pass_time()
	for i in things.size():
		if nodes[i] is HomesteadField:
			show_crop(i)
	chores.freshen()


# --- the save ------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"claimed": claimed, "goods": goods.duplicate(), "things": things.map(HomesteadRules.written), "stock": stock.duplicate(), "tended": tended, "clock": clock}


## From a parsed save (HomesteadRules.parse).
func from_dict(d: Dictionary) -> void:
	claimed = d.claimed
	goods = (d.goods as Dictionary).duplicate()
	stock = (d.stock as Dictionary).duplicate()
	tended = d.tended
	clock = d.clock
	for t: Dictionary in d.things:
		things.append(t)
		nodes.append(null)
		_clear_for(t)
	if claimed:
		pass_time()
	for i in things.size():
		show_thing(i)
	if not things.is_empty():
		_grow_round(HomesteadRules.AT, HomesteadRules.RADIUS)
	chores.refresh()
	herd.refresh()
	changed.emit()
