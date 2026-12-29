class_name Homestead
extends Node3D
## The player's own land above Pasture Hamlet (F71): empty ground until they
## take it, then whatever they build on it, turn by turn, from wood and stone
## they cut, break or barter for. Fields, a fold and a well make it a farm.
## Kept in the save. In co-op it is the host's, and friends work on it too
## (HomesteadNet).
##
## Here is what is so: what stands where, what is in store, how the days pass
## over it. What may be done to it is HomesteadActs, what the player does at
## each thing HomesteadChores, where a new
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
var grazed := 0                 ## the day the animals last ate their fill outside
var days := 0                   ## how many such days since a young one was born
var clock := -1.0               ## hours since the first day, up to which the fields have grown
var acts: HomesteadActs
var party: HomesteadNet         ## co-op only
var chores: HomesteadChores
var planner: HomesteadPlanner
var herd: HomesteadHerd
var nodes: Array[Node3D] = []   ## what stands there, one for each of `things`
var _t := 0.0
var _told := false
var _laid: MeshInstance3D       ## the finished walls, fences and paths drawn as one
var _due := false               ## something was put up or taken away since they were drawn


func setup(p_rojan: Rojan) -> Homestead:
	rojan = p_rojan
	name = "Homestead"
	acts = HomesteadActs.new(self)
	return self


func _ready() -> void:
	chores = HomesteadChores.new().setup(self)
	add_child(chores)
	planner = HomesteadPlanner.new().setup(self)
	add_child(planner)
	herd = HomesteadHerd.new().setup(self)
	add_child(herd)
	add_child(herd.grazing)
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


func road(x: float, z: float) -> float:
	return rojan.terrain.road_distance(Vector2(x, z))


func claim() -> void:
	if claimed:
		return
	claimed = true
	clock = now()


## Does `deed` and tells the player how it went. A friend's machine shows it
## at once and asks the host, whose word then stands. True when it was done.
func act(deed: String, given := []) -> bool:
	var d := acts.carry_out(deed, given)
	if d.say != "":
		rojan.hud.toast(d.say, 3.0)
	if d.sound != &"":
		Sfx.play_ui(d.sound, -6.0)
	if d.ok and mirror():
		party.ask(deed, given)
	return d.ok


## A friend's copy of the host's land.
func mirror() -> bool:
	return party != null and Net.is_client()


## Saves, and tells whoever shows the land.
func keep() -> void:
	changed.emit()
	if rojan.saver:
		rojan.saver.save()


# --- what stands on it ---------------------------------------------------------------

## Where in `things` the one with this number is (its seed), or -1.
func index_of(id: int) -> int:
	for i in things.size():
		if int(things[i].seed) == id:
			return i
	return -1


## Marks out `kind` at `at`; the reason it cannot be, or "".
func place(kind: String, at: Vector2, turn: float) -> String:
	var no := HomesteadRules.refusal(kind, at, turn, things, height, road)
	if no == "":
		put_down(kind, at, turn, fresh_id())
		keep()
	return no


func fresh_id() -> int:
	var id := randi() & 0xffffff
	while index_of(id) >= 0:
		id = randi() & 0xffffff
	return id


func put_down(kind: String, at: Vector2, turn: float, id: int) -> void:
	var t := {"kind": kind, "at": at, "turn": turn, "done": 0, "seed": id}
	if kind == "field":
		t.merge({"crop": "", "grown": 0.0, "wet": 0.0})
	_add(t)


func _add(t: Dictionary) -> void:
	things.append(t)
	nodes.append(null)
	_clear_for(t)
	_grow_round(t.at, _room(t.kind))
	show_thing(things.size() - 1)


## Takes thing `i` down: half of what went into it comes back. The reason it
## cannot be, or "".
func take_down(i: int) -> String:
	var no := acts.refusal("down", [int(things[i].seed)])
	if no == "":
		take_away(i)
		keep()
	return no


func take_away(i: int) -> void:
	HomesteadRules.gain(goods, HomesteadRules.back(things[i].kind, things[i].done))
	_drop(i)


func _drop(i: int) -> void:
	var t := things[i]
	things.remove_at(i)
	if nodes[i]:
		nodes[i].queue_free()
	nodes.remove_at(i)
	_let_grow(t)
	_settle()
	chores.refresh()
	herd.refresh()


func _let_grow(t: Dictionary) -> void:
	for k: Array in rojan.settlements.clear.duplicate():
		if k.size() > 4 and is_same(k[4], t):
			rojan.settlements.clear.erase(k)
	_grow_round(t.at, _room(t.kind))


## Thing `i` as it is, taken to another spot (F104).
func shift(i: int, at: Vector2, turn: float) -> void:
	var t := things[i]
	_let_grow(t)
	t.at = at
	t.turn = turn
	_clear_for(t)
	_grow_round(at, _room(t.kind))
	raise(i)
	if t.kind == "fold":
		herd.refresh()


## The lamps that burn here and the laid pieces, put together at the end of
## the frame however many things changed in it.
func _settle() -> void:
	if not _due:
		_due = true
		_gather_up.call_deferred()


func _gather_up() -> void:
	_due = false
	var flames := []
	for n in nodes:
		if n and n.has_meta("flame"):
			flames.append(n.transform * (n.get_meta("flame") as Vector3))
	var lamps := rojan.get_node_or_null("Lamps") as RojanLamps
	if lamps:
		lamps.mine(flames)
	if is_instance_valid(_laid):
		_laid.queue_free()
	_laid = HomesteadYard.together(nodes)
	if _laid:
		add_child(_laid)


## Thing `i` has had another turn of work: nobody stays walled in, and it is
## drawn as it is now.
func raise(i: int) -> void:
	chores.stand_clear(things[i])
	show_thing(i)
	var size: Vector2 = HomesteadRules.BUILDS[things[i].kind].size
	if nodes[i].global_position.distance_to(rojan.player.global_position) < 60.0:
		VFX.dust(self, nodes[i].global_position, clampf(size.length() * 0.4, 0.7, 3.0), Color(0.6, 0.53, 0.42))


func whole(t: Dictionary) -> bool:
	return int(t.done) >= int(HomesteadRules.BUILDS[t.kind].work)


## How many finished ones of `kind` stand.
func count(kind: String) -> int:
	return things.filter(func(t: Dictionary) -> bool: return t.kind == kind and whole(t)).size()


## The finished houses that stand here (RojanIndoors).
func homes() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for i in things.size():
		if things[i].kind in HomesteadRules.HOUSES and whole(things[i]) and nodes[i]:
			out.append(nodes[i])
	return out


## Draws thing `i` as it is now.
func show_thing(i: int) -> void:
	if nodes[i]:
		nodes[i].queue_free()
	var n := HomesteadThings.make(things[i], height)
	n.name = "%s_%d" % [n.name, i]
	n.set_meta("thing", str(things[i].kind))
	nodes[i] = n
	add_child(n)
	if n is HomesteadField:
		show_crop(i)
	elif things[i].kind == "gate":
		HomesteadYard.swing(n, chores.open.has(int(things[i].seed)), true)
	_settle()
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
		if mirror() and not party.heard:
			return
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
	return {"claimed": claimed, "goods": goods.duplicate(), "things": things.map(HomesteadRules.written), "stock": stock.duplicate(), "tended": tended, "clock": clock, "grazed": grazed, "days": days}


## A friend's machine: the land as the host has it. Only what differs is
## built again.
func follow(d: Dictionary) -> void:
	claimed = d.claimed
	goods = (d.goods as Dictionary).duplicate()
	tended = d.tended
	grazed = d.get("grazed", 0)
	days = d.get("days", 0)
	clock = d.clock
	var moved: bool = stock != d.stock
	stock = (d.stock as Dictionary).duplicate()
	var kept := {}
	for t: Dictionary in d.things:
		kept[int(t.seed)] = t
	for i in range(things.size() - 1, -1, -1):
		var t: Dictionary = kept.get(int(things[i].seed), {})
		if t.is_empty() or t.kind != things[i].kind or not (t.at as Vector2).is_equal_approx(things[i].at) or not is_equal_approx(t.turn, things[i].turn):
			_drop(i)
	for t: Dictionary in d.things:
		var i := index_of(t.seed)
		if i < 0:
			_add(t)
			continue
		var was := int(things[i].done)
		things[i].merge(t, true)
		if was != int(t.done):
			raise(i)
		elif nodes[i] is HomesteadField:
			show_crop(i)
	if moved:
		herd.refresh()
	chores.known()
	changed.emit()


## From a parsed save (HomesteadRules.parse).
func from_dict(d: Dictionary) -> void:
	claimed = d.claimed
	goods = (d.goods as Dictionary).duplicate()
	stock = (d.stock as Dictionary).duplicate()
	tended = d.tended
	grazed = d.get("grazed", 0)
	days = d.get("days", 0)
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
