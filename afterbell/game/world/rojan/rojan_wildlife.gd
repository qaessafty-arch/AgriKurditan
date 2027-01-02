class_name RojanWildlife
extends Node3D
## Rojan's animals and its hunting (docs/ROJAN.md, Stage 3): deer herds
## (a stag and three does), hares on the open ground, two wolf packs and
## eagles circling overhead, wild goats and mountain sheep on the heights,
## wild boar, foxes and bears (WildKinds.MORE), kept away from the soldiers' places; and the
## Hunting Lodge, where a hunter hands in what they have taken.
##
## It also keeps what every animal's senses need: the hour, the weather, the
## noise the player makes (WildAir), and who is near whom (a grid). Animals further than ACTIVE metres from
## the focus sleep (no thinking, hidden), like the soldiers.
##
## Placement is seeded, so the same map has the same herds.

signal tally_changed
signal handed_in(heads: int)

const HERDS := 7               ## a stag and three does each
const HARES := 20
const PACKS := 2               ## of three wolves
const EAGLES := 3
const BEYOND := [4, 10, 3]      ## herds, hares and packs more, in the land beyond (F113)
const ACTIVE := 480.0
const CHECK_EVERY := 0.5
const AWAY := 230.0            ## from every soldiers' place
const NEAR_LODGE := 650.0      ## the first herds and hares graze within this of the lodge
const LODGE := "hunting_lodge"
## The lodge's props: model, offset from the centre (x, z), turn in degrees.
const LODGE_PROPS := [
	["wooden_picnic_table", Vector2(0, 0), 15.0],
	["wooden_lantern_01", Vector2(0.4, -0.3), 0.0, 0.75],
	["wooden_barrels_01", Vector2(-7.5, 3.0), 70.0],
	["wooden_crate_02", Vector2(4.5, 3.5), -20.0],
	["wooden_crate_02", Vector2(5.2, 4.9), 40.0],
	["wooden_axe", Vector2(-3.0, -4.0), 0.0],
]
const PLURAL := {"stag": "stags", "doe": "does", "hare": "hares", "wolf": "wolves", "billy": "wild goats", "nanny": "wild goat nannies", "ram": "mountain sheep", "boar": "wild boars"}
const CELL := 40.0
const KILL_EVERY := 240.0      ## seconds between two kills by wolves and foxes near the player
const LEFT_LYING := 300.0      ## and how long what they left is there to be found
const EAGLE_COLORS := {"Wings": Color(0.27, 0.16, 0.1), "Head": Color(0.94, 0.93, 0.9),
	"Beak": Color(0.96, 0.72, 0.18), "Claws": Color(0.93, 0.7, 0.2)}

## The eagle model (also loaded in the background, S7).
const EAGLE := "res://assets/creatures/Eagle.fbx"
## What can be shared at a hamlet's fire, biggest first. Deer only: whether
## hare may be offered everywhere is a question for the culture review.
const SHARED_FIRST := ["stag", "doe"]

var terrain: RojanTerrain
var focus: Node3D
var animals: Array[RojanAnimal] = []
var eagles: Array[Node3D] = []
var carried := {}               ## species -> count on the hunter now
var worth := 0                   ## what the game last handed in was worth (RojanMarket pays it)
var delivered := {}             ## species -> count handed in at the lodge
var taken: Array[int] = []       ## animals taken, by the order they were built (the save)
var lodge: Interactable
var lodge_props: Node3D
var journal := HuntJournal.new()
var _grid := {}
var _was_at := Vector3.INF
var _kill_t := 60.0
var _eaten := {}                 ## what was hunted down -> seconds it has lain
var _check := 0.0
var _eagle_t := 0.0


func build(t: RojanTerrain) -> void:
	terrain = t
	RojanAnimal.terrain = t
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("rojan_wildlife")
	var lodge_at: Vector2 = RojanTerrain.PLACES[LODGE].at
	for i in HERDS:
		await LoadPacer.breathe()
		var c := _open_spot(rng, lodge_at if i < 3 else Vector2.INF)
		var id := "herd_%d" % i
		_add("stag", c, rng, id)
		for k in 3:
			_add("doe", c + Vector2(rng.randf_range(-9, 9), rng.randf_range(-9, 9)), rng, id)
	for i in HARES:
		_add("hare", _open_spot(rng, lodge_at if i < 8 else Vector2.INF), rng, "")
	for i in PACKS:
		var c := _open_spot(rng, Vector2.INF)
		for k in 3:
			_add("wolf", c + Vector2(rng.randf_range(-5, 5), rng.randf_range(-5, 5)), rng, "pack_%d" % i)
	for i in int(BEYOND[0]):
		await LoadPacer.breathe()
		var c := _open_spot(rng, Vector2.INF, true)
		_add("stag", c, rng, "herd_%d" % (HERDS + i))
		for k in 3:
			_add("doe", c + Vector2(rng.randf_range(-9, 9), rng.randf_range(-9, 9)), rng, "herd_%d" % (HERDS + i))
	for i in int(BEYOND[1]):
		_add("hare", _open_spot(rng, Vector2.INF, true), rng, "")
	for i in int(BEYOND[2]):
		var c := _open_spot(rng, Vector2.INF, true)
		for k in 3:
			_add("wolf", c + Vector2(rng.randf_range(-5, 5), rng.randf_range(-5, 5)), rng, "pack_%d" % (PACKS + i))
	await _add_more()
	for i in EAGLES:
		_add_eagle(_open_spot(rng, Vector2.INF), rng)
	await LoadPacer.breathe()
	_build_lodge()


## A grazing spot: away from the soldiers' places and the river, on
## ground gentle enough to stand on; near `near` when given.
func _open_spot(rng: RandomNumberGenerator, near: Vector2, beyond := false) -> Vector2:
	var best := Vector2.ZERO
	for attempt in 200:
		var p: Vector2
		if near != Vector2.INF:
			p = near + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(60.0, NEAR_LODGE)
		elif beyond:
			p = Vector2(rng.randf_range(-2550, 2550), rng.randf_range(-2550, 2550))
			if maxf(absf(p.x), absf(p.y)) < 1750.0:
				continue
		else:
			p = Vector2(rng.randf_range(-1700, 1700), rng.randf_range(-1700, 1700))
		best = p
		if _ok(p):
			return p
	return best


func _ok(p: Vector2) -> bool:
	if p.length() > RojanAnimal.MAP_EDGE - 100.0:
		return false
	for id: String in RojanTerrain.PLACES:
		var away := 40.0 if id == LODGE else AWAY
		if p.distance_to(RojanTerrain.PLACES[id].at) < float(RojanTerrain.PLACES[id].radius) + away:
			return false
	if terrain.river_distance(p) < 25.0:
		return false
	var dx := terrain.height(p.x + 4.0, p.y) - terrain.height(p.x - 4.0, p.y)
	var dz := terrain.height(p.x, p.y + 4.0) - terrain.height(p.x, p.y - 4.0)
	return Vector2(dx, dz).length() < 4.0   # under about 27 degrees


## The rest of what lives here (WildKinds.MORE), with its own dice: the first
## herds stand where they always did, and keep their places in old saves.
func _add_more() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("rojan_wildlife_more")
	for g: Array in WildKinds.MORE:
		for i in int(g[1]):
			await LoadPacer.breathe()
			var id := "%s_%d" % [g[0], i]
			var mother: RojanAnimal = null
			var c := Vector2.ZERO
			if g[0] == "fawns":
				id = "herd_%d" % (i * 2)
				for a in animals:
					if a.herd == id and a.species == "doe":
						mother = a
				c = Vector2(mother.position.x, mother.position.z)
			else:
				c = _spot_for(rng, str(WildKinds.of(g[2][0]).home))
			for sp: String in g[2]:
				mother = _add(sp, c + Vector2(rng.randf_range(-7, 7), rng.randf_range(-7, 7)), rng, id)
			for sp: String in g[3]:
				var y := _add(sp, c + Vector2(rng.randf_range(-3, 3), rng.randf_range(-3, 3)), rng, id, true)
				y.mother = mother


## Of a few open spots the one most like the ground it keeps to.
func _spot_for(rng: RandomNumberGenerator, ground: String) -> Vector2:
	var best := Vector2.ZERO
	var most := -INF
	for i in 14:
		var p := _open_spot(rng, Vector2.INF, i % 3 == 2)
		var fit := terrain.height(p.x, p.y) if ground == "rock" else (RojanForest.grove(p) if ground == "wood" else rng.randf())
		if fit > most:
			most = fit
			best = p
	return best


func _add(sp: String, p: Vector2, rng: RandomNumberGenerator, herd: String, young := false) -> RojanAnimal:
	var a := RojanAnimal.new()
	a.setup(sp, Vector3(p.x, terrain.height(p.x, p.y), p.y), rng.randi(), herd, young)
	a.wildlife = self
	add_child(a)
	a.set_meta(&"index", animals.size())
	a.taken.connect(_on_taken)
	a.did.connect(WildVoice.say)
	animals.append(a)
	return a


## An eagle circling high over open ground, for life overhead; it is not
## game (out of reach of a rifle at that height in practice) and has no
## senses.
func _add_eagle(p: Vector2, rng: RandomNumberGenerator) -> void:
	var e := Node3D.new()
	e.name = "Eagle_%d" % eagles.size()
	var m := (RojanPreload.fetch(EAGLE) as PackedScene).instantiate() as Node3D
	m.scale = Vector3.ONE * 0.22
	e.add_child(m)
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		mi.visibility_range_end = 600.0
		for i in mi.mesh.get_surface_count():
			var src := mi.get_active_material(i)
			var mat := (src.duplicate() if src is StandardMaterial3D else StandardMaterial3D.new()) as StandardMaterial3D
			var mn := src.resource_name if src else ""
			if EAGLE_COLORS.has(mn):
				mat.albedo_color = EAGLE_COLORS[mn]
			mat.roughness = 0.85
			mi.set_surface_override_material(i, mat)
	var aps := m.find_children("*", "AnimationPlayer", true, false)
	if not aps.is_empty():
		var ap := aps[0] as AnimationPlayer
		for n: String in ap.get_animation_list():
			if n.ends_with("Flying"):
				ap.get_animation(n).loop_mode = Animation.LOOP_LINEAR
				ap.play(n)
				ap.speed_scale = 0.6
	e.set_meta(&"centre", Vector3(p.x, terrain.height(p.x, p.y) + rng.randf_range(55.0, 80.0), p.y))
	e.set_meta(&"radius", rng.randf_range(40.0, 70.0))
	e.set_meta(&"phase", rng.randf() * TAU)
	add_child(e)
	eagles.append(e)
	_place_eagle(e, 0.0)


func _place_eagle(e: Node3D, t: float) -> void:
	var c: Vector3 = e.get_meta(&"centre")
	var r: float = e.get_meta(&"radius")
	var a: float = float(e.get_meta(&"phase")) + t * 9.0 / r   # about 9 m/s round the ring
	e.position = c + Vector3(cos(a) * r, sin(t * 0.3) * 3.0, sin(a) * r)
	var along := Vector3(-sin(a), 0.0, cos(a))
	e.rotation = Vector3(0.0, atan2(along.x, along.z), -0.25)   # banked into the turn


# --- the hunting lodge --------------------------------------------------

func _build_lodge() -> void:
	var c: Vector3 = terrain.place_point(LODGE)
	lodge_props = Node3D.new()
	lodge_props.name = "Lodge"
	add_child(lodge_props)
	var table_top := 0.0
	for pr: Array in LODGE_PROPS:
		var asset: String = pr[0]
		var off: Vector2 = pr[1]
		var mesh: Mesh = load("res://assets/rojan/structures/%s/%s_game.res" % [asset, asset])
		var mi := MeshInstance3D.new()
		mi.name = asset
		mi.mesh = mesh
		var p := c + Vector3(off.x, 0.0, off.y)
		p.y = terrain.height(p.x, p.z)
		if pr.size() > 3:
			p.y += table_top   # set on the table
		mi.position = p
		mi.rotation.y = deg_to_rad(float(pr[2]))
		mi.visibility_range_end = 450.0
		lodge_props.add_child(mi)
		if asset == "wooden_picnic_table":
			table_top = mesh.get_aabb().end.y
			_solid(mi, mesh)
		elif asset in ["wooden_barrels_01", "wooden_crate_02"]:
			_solid(mi, mesh)
	lodge = Interactable.create("Hand in game", 3.2, 2.0)
	lodge.name = "HandIn"
	lodge.position = c
	lodge.interacted.connect(func(_p: Node) -> void: hand_in())
	add_child(lodge)


## A box collider the size of a prop, so the player cannot walk through it.
func _solid(mi: MeshInstance3D, mesh: Mesh) -> void:
	var box := mesh.get_aabb()
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box.size
	cs.shape = shape
	cs.position = box.get_center()
	body.add_child(cs)
	mi.add_child(body)


func carried_count() -> int:
	var n := 0
	for k: String in carried:
		n += int(carried[k])
	return n


func delivered_count() -> int:
	var n := 0
	for k: String in delivered:
		n += int(delivered[k])
	return n


## Hands everything carried in at the lodge; returns how many.
func hand_in() -> int:
	var n := carried_count()
	worth = 0
	for k: String in carried:
		worth += int(carried[k]) * int(Purse.GAME.get(k, 0))
		delivered[k] = int(delivered.get(k, 0)) + int(carried[k])
	carried.clear()
	tally_changed.emit()
	if n > 0:
		handed_in.emit(n)
	return n


## The game a hunter would share first: the biggest carried, or "".
func next_share() -> String:
	for k: String in SHARED_FIRST:
		if int(carried.get(k, 0)) > 0:
			return k
	return ""


## Gives one head away; false when there is none.
func share(species: String) -> bool:
	if int(carried.get(species, 0)) < 1:
		return false
	carried[species] = int(carried[species]) - 1
	if carried[species] == 0:
		carried.erase(species)
	tally_changed.emit()
	return true


func _on_taken(a: RojanAnimal, _by: Node3D) -> void:
	if a.def.game and not a.young:
		carried[a.species] = int(carried.get(a.species, 0)) + 1
	animals.erase(a)
	if a.has_meta(&"index"):   # not one of the map's own: nothing to remember
		taken.append(int(a.get_meta(&"index")))
	tally_changed.emit()


## Takes up a save on a freshly built map: the animals already taken are
## gone, and the bag and the lodge hold what they held.
func restore(p_carried: Dictionary, p_delivered: Dictionary, gone: Array) -> void:
	carried = p_carried.duplicate()
	delivered = p_delivered.duplicate()
	for a: RojanAnimal in animals.duplicate():
		if gone.has(int(a.get_meta(&"index", -1))):
			animals.erase(a)
			taken.append(int(a.get_meta(&"index")))
			a.queue_free()
	tally_changed.emit()


## How many live; of one species, the grown ones.
func alive(sp := "") -> int:
	var n := 0
	for a in animals:
		if is_instance_valid(a) and a.is_alive() and (sp == "" or (a.species == sp and not a.young)):
			n += 1
	return n


## A line for the HUD: what the hunter carries and has handed in.
func summary() -> String:
	var parts: Array[String] = []
	for sp: String in PLURAL:
		var c := int(carried.get(sp, 0))
		if c > 0:
			parts.append("%d %s" % [c, PLURAL[sp] if c > 1 else str(RojanAnimal.SPECIES[sp].name).to_lower()])
	var carry := ("carrying " + ", ".join(parts)) if not parts.is_empty() else "carrying nothing"
	return "Hunt: %s; %d handed in at the lodge." % [carry, delivered_count()]


func _process(delta: float) -> void:
	_eagle_t += delta
	for e in eagles:
		if e.visible:
			_place_eagle(e, _eagle_t)
	_check -= delta
	if _check > 0.0 or focus == null:
		return
	_check = CHECK_EVERY
	var f := focus.global_position
	_listen(f)
	_grid.clear()
	for a in animals:
		if not is_instance_valid(a):
			continue
		var near := Vector2(a.global_position.x - f.x, a.global_position.z - f.z).length() < ACTIVE
		var mode := Node.PROCESS_MODE_INHERIT if near else Node.PROCESS_MODE_DISABLED
		if a.process_mode != mode:
			a.process_mode = mode
			a.visible = near
		if near and a.is_alive():
			var c := _cell(a.global_position)
			if not _grid.has(c):
				_grid[c] = []
			_grid[c].append(a)
	for e in eagles:
		e.visible = Vector2(e.position.x - f.x, e.position.z - f.z).length() < 900.0


static func _cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.z / CELL))


## The living animals awake within `reach` of `at`.
func near(at: Vector3, reach: float) -> Array[RojanAnimal]:
	var out: Array[RojanAnimal] = []
	var c := _cell(at)
	var n := ceili(reach / CELL)
	for x in range(c.x - n, c.x + n + 1):
		for y in range(c.y - n, c.y + n + 1):
			for a: Variant in _grid.get(Vector2i(x, y), []):
				if is_instance_valid(a) and a.is_alive() and a.global_position.distance_to(at) <= reach:
					out.append(a)
	return out


## How loud the player is just now: steps, hooves, an engine.
func _listen(f: Vector3) -> void:
	_kill_t = maxf(0.0, _kill_t - CHECK_EVERY)
	var speed := 0.0 if _was_at == Vector3.INF else Vector2(f.x - _was_at.x, f.z - _was_at.z).length() / CHECK_EVERY
	_was_at = f
	var p := focus as Player
	if p == null or speed > 60.0:
		WildAir.made = 0.0
	elif p.vehicle:
		WildAir.made = 110.0 + minf(speed, 30.0) * 3.0
	else:
		WildAir.made = WildAir.noise(speed, p.crouching, WildAir.weather, RojanAnimal.wind.length()) * (1.5 if p.saddle.on else (0.8 if WildAir.cloak else 1.0))
	for a: Variant in _eaten.keys():
		if not is_instance_valid(a):
			_eaten.erase(a)
			continue
		_eaten[a] += CHECK_EVERY
		if _eaten[a] > LEFT_LYING and a.global_position.distance_to(f) > 60.0:
			_eaten.erase(a)
			animals.erase(a)
			a.queue_free()


## Wolves and foxes may not empty the land while the player is about.
func may_hunt() -> bool:
	return _kill_t <= 0.0


func killed(prey: RojanAnimal) -> void:
	_kill_t = KILL_EVERY
	_eaten[prey] = 0.0


func _exit_tree() -> void:
	WildAir.made = 0.0
