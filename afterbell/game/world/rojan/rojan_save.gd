class_name RojanSave
extends Node
## Rojan's own save (owner's answer V2): one file. Written whole and safely (SafeFile: the last
## good save is kept as a backup), and read as untrusted: every field is
## checked, and a file that fails is refused, not half used.
##
## The node saves while a lone player is on the map: at each step of the
## mission, when a place is cleared, when game is handed in, on pausing,
## on leaving, when the phone puts the game away, and once a minute. Never
## while the player is down. In co-op nothing is saved.

const VERSION := 1
const PATH := "user://rojan_save.json"
const EVERY := 60.0
const MAX_COUNT := 999
const SPECIES := RojanWildlife.PLURAL

static var path := PATH
## Set by the title screen: this visit is saved, and starts from the save.
## Off for tests, screenshots and co-op, which must not touch a real save.
static var on := false
static var resume := false

var rojan: Rojan
var hold := false            ## nothing is written while set (RojanPerfTest)
var saves := 0               ## written this visit (tests)
var _t := EVERY
var _clock_before := []


func setup(p_rojan: Rojan) -> RojanSave:
	rojan = p_rojan
	name = "Save"
	# the clock goes back to where it was on leaving, for the next visit;
	# a co-op world keeps its own (Campaign.leave_coop)
	if not Net.active():
		_clock_before = [Campaign.world.hour, Campaign.world.day]
	return self


func _exit_tree() -> void:
	if _clock_before:
		Campaign.world.hour = _clock_before[0]
		Campaign.world.day = _clock_before[1]


func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		save()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED]:
		save()


## Writes the map as it stands. False when it is no moment to save.
func save() -> bool:
	_t = EVERY
	if hold or rojan == null or rojan.player == null or rojan.is_down() or not rojan.player.is_alive():
		return false
	if not SafeFile.write_json(path, capture(rojan), "Rojan save"):
		return false
	saves += 1
	return true


# --- the file ---------------------------------------------------------------

static func exists() -> bool:
	return SafeFile.exists(path)


## The save, or its backup; {} when neither can be used. A file that was
## refused is put aside, so the next save does not bury it.
static func read() -> Dictionary:
	var d := SafeFile.read_json(path, parse, "Rojan save")
	if d.is_empty() and FileAccess.file_exists(path):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(path + ".refused"))
	return d


static func remove() -> void:
	SafeFile.remove(path)


# --- the map as data --------------------------------------------------------

static func capture(rj: Rojan) -> Dictionary:
	var p := rj.player
	var c := rj.car.global_transform
	var at := p.global_position
	if p.seat.on:
		at = p.seat.out
	if p.saddle.on:
		at = p.saddle.mount.beside(p.saddle.side)
	if p.vehicle:
		at = p.vehicle.exit_point()
		if at == Vector3.INF:
			at = p.global_position + Vector3.UP * 2.0
	return {"version": VERSION, "hour": float(Campaign.world.hour), "day": int(Campaign.world.day),
		"at": [at.x, at.y, at.z], "yaw": wrapf(rj.rig.yaw, -PI, PI),
		"health": p.stats.health / p.stats.max_health, "ammo": p.firearm.gun.ammo,
		"gun": p.firearm.gun.id, "rounds": p.firearm.rounds(),
		"car": [c.origin.x, maxf(c.origin.y, rj.terrain.height(c.origin.x, c.origin.z)), c.origin.z, c.basis.get_euler().y],
		"rides": rj.rides.to_dict() if rj.rides else {},
		"eagle": rj.rides.wild.trust.to_dict() if rj.rides else {},
		"fallen": rj.forces.fallen(),
		"hunt": {"carried": rj.wildlife.carried.duplicate(), "delivered": rj.wildlife.delivered.duplicate(),
			"taken": rj.wildlife.taken.duplicate(), "journal": rj.wildlife.journal.to_dict()},
		"mission": rj.mission.to_dict() if rj.mission else {},
		"friends": rj.hosts.to_dict() if rj.hosts else {},
		"commander": rj.commander.to_dict() if rj.commander else {},
		"land": rj.land.to_dict() if rj.land else {},
		"race": rj.race.to_dict() if rj.race else {},
		"purse": rj.market.purse.to_dict() if rj.market else {},
		"pack": rj.pack.pack.to_dict() if rj.pack and rj.pack.stores else {},
		"atlas": rj.atlas.seen.to_dict() if rj.atlas else {},
		"mark": [] if rj.minimap.own == Vector2.INF else [rj.minimap.own.x, rj.minimap.own.y]}


## Puts a parsed save on a freshly built map. The player's place is set by
## the scene, which builds the land round it first.
static func apply(rj: Rojan, d: Dictionary) -> void:
	rj.forces.lay_down(d.fallen)
	rj.wildlife.restore(d.hunt.carried, d.hunt.delivered, d.hunt.taken)
	rj.wildlife.journal.from_dict(d.hunt.journal)
	var p := rj.player
	rj.minimap.own = Vector2(d.mark[0], d.mark[1]) if d.mark.size() == 2 else Vector2.INF
	p.stats.health = maxf(1.0, float(d.health) * p.stats.max_health)
	if rj.market:
		rj.market.purse.from_dict(d.purse)
		p.firearm.carried = rj.market.purse.guns
	if rj.pack and rj.pack.stores:
		rj.pack.pack.from_dict(d.pack)
		rj.pack.changed.emit()
	p.firearm.set_rounds(d.rounds)
	p.firearm.swap_to(d.gun if p.firearm.has(d.gun) else "rifle")
	p.firearm.gun.ammo = mini(int(d.ammo), p.firearm.gun.magazine())
	rj.rig.yaw = d.yaw
	p.facing = Vector3(-sin(d.yaw), 0.0, -cos(d.yaw))
	var c: Array = d.car
	var y := maxf(c[1], rj.terrain.height(c[0], c[2]) + 0.3)
	rj.car.global_transform = Transform3D(Basis(Vector3.UP, c[3]), Vector3(c[0], y, c[2]))
	if rj.rides:
		rj.rides.wild.trust.from_dict(d.eagle)
		rj.rides.wild.settle()
		rj.rides.from_dict(d.rides)
	if rj.mission:
		rj.mission.from_dict(d.mission)
	if rj.hosts:
		rj.hosts.from_dict(d.friends)
	if rj.commander:
		rj.commander.from_dict(d.commander)
	if rj.atlas:
		rj.atlas.take_up(d.atlas, d.friends)
	if rj.race:
		rj.race.from_dict(d.race)
	if rj.land:
		rj.land.from_dict(d.land)


## Where a parsed save stands the player: never under the ground.
static func standing(d: Dictionary, t: RojanTerrain) -> Vector3:
	var a: Array = d.at
	var y := t.height(a[0], a[2])
	if RojanLake.off(Vector2(a[0], a[2])) < 0.0:
		y = maxf(y, t.lake2_level - 1.2)      # swimming, or on a jetty: never on the bed
	return Vector3(a[0], maxf(a[1], y) + 0.1, a[2])


## Checks raw JSON. The clean save, or {} when any field is wrong.
static func parse(v: Variant) -> Dictionary:
	if typeof(v) != TYPE_DICTIONARY:
		return {}
	var d: Dictionary = v
	if not _num(d.get("version"), VERSION, VERSION) or not _num(d.get("hour"), 0.0, 24.0) \
			or not _num(d.get("day"), 1, 1000000) or not _num(d.get("yaw"), -4.0, 4.0) \
			or not _num(d.get("health"), 0.0, 1.0) or not _num(d.get("ammo"), 0, 1000):
		return {}
	var edge := RojanTerrain.HALF
	if not _place(d.get("at"), 3, edge) or not _place(d.get("car"), 4, edge):
		return {}
	var fallen: Array[String] = []
	var raw: Variant = d.get("fallen")
	if typeof(raw) != TYPE_ARRAY or (raw as Array).size() > MAX_COUNT:
		return {}
	for id: Variant in raw:
		if typeof(id) != TYPE_STRING or not RojanForces.SQUADS.has((id as String).get_slice(":", 0)):
			return {}
		fallen.append(id)
	var hunt: Variant = d.get("hunt")
	if typeof(hunt) != TYPE_DICTIONARY:
		return {}
	var carried: Variant = _bag(hunt.get("carried"))
	var delivered: Variant = _bag(hunt.get("delivered"))
	var taken: Variant = hunt.get("taken")
	if carried == null or delivered == null or typeof(taken) != TYPE_ARRAY or (taken as Array).size() > MAX_COUNT:
		return {}
	# saves from before the journal have none: it starts empty
	var journal: Variant = HuntJournal.parse(hunt.get("journal", {}))
	if journal == null:
		return {}
	var gone: Array[int] = []
	for i: Variant in taken:
		if not _num(i, 0, MAX_COUNT):
			return {}
		gone.append(int(i))
	var mission: Variant = d.get("mission")
	if typeof(mission) != TYPE_DICTIONARY:
		return {}
	for id: Variant in mission:
		if not QuestsRojan.QUESTS.has(id):
			return {}
	if not QuestLog.new().from_dict(mission):
		return {}
	# saves from before the hosts have no such field
	var friends: Variant = RojanHosts.parse(d.get("friends", {}))
	if friends == null:
		return {}
	# nor saves from before the horse
	var rides: Variant = RojanRides.parse(d.get("rides", {}))
	if rides == null:
		return {}
	# in saves from before the eagle was wild it is still to be won
	var eagle: Variant = EagleTrust.parse(d.get("eagle", {}))
	if eagle == null:
		return {}
	# nor saves from before reputation
	var commander: Variant = RojanCommander.parse(d.get("commander", {}))
	if commander == null:
		return {}
	# nor saves from before the player's own land
	var land: Variant = HomesteadRules.parse(d.get("land", {}))
	if land == null:
		return {}
	var race: Variant = RaceRules.parse(d.get("race", {}))
	if race == null:
		return {}
	# saves from before there was money: every gun is theirs (Purse.parse)
	var purse: Variant = Purse.parse(d.get("purse", {}))
	if purse == null:
		return {}
	# nor saves from before the backpack
	var pack: Variant = Backpack.parse(d.get("pack", {}))
	if pack == null:
		return {}
	# saves from before there was more than the rifle have neither
	var gun: Variant = d.get("gun", "rifle")
	var rounds: Variant = d.get("rounds", {})
	if typeof(gun) != TYPE_STRING or not GunModels.MODELS.has(gun) or typeof(rounds) != TYPE_DICTIONARY:
		return {}
	# the player's mark on the map came later still
	var mark: Variant = d.get("mark", [])
	if typeof(mark) != TYPE_ARRAY or not (mark as Array).size() in [0, 2]:
		return {}
	for m: Variant in mark:
		if not _num(m, -edge, edge):
			return {}
	# and what they have seen of it last of all
	var atlas: Variant = MapExplored.parse(d.get("atlas", {}))
	if atlas == null:
		return {}
	var left := {}
	for id: Variant in rounds:
		if typeof(id) != TYPE_STRING or not GunModels.MODELS.has(id) or not _num(rounds[id], 0, 1000):
			return {}
		left[id] = int(rounds[id])
	return {"version": VERSION, "gun": gun, "rounds": left, "hour": minf(float(d.hour), 23.99), "day": int(d.day), "yaw": float(d.yaw),
		"health": float(d.health), "ammo": int(d.ammo), "at": _floats(d.at), "car": _floats(d.car),
		"fallen": fallen, "hunt": {"carried": carried, "delivered": delivered, "taken": gone, "journal": journal},
		"mission": mission, "friends": friends, "rides": rides, "eagle": eagle, "commander": commander, "land": land, "race": race, "purse": purse, "pack": pack,
		"mark": _floats(mark), "atlas": atlas}


static func _num(v: Variant, lo: float, hi: float) -> bool:
	return typeof(v) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(v)) and float(v) >= lo and float(v) <= hi


## `n` numbers starting x, y, z, on the map and at a height it has.
static func _place(v: Variant, n: int, edge: float) -> bool:
	if typeof(v) != TYPE_ARRAY or (v as Array).size() != n:
		return false
	var a: Array = v
	return _num(a[0], -edge, edge) and _num(a[1], -100.0, 3000.0) and _num(a[2], -edge, edge) \
		and (n < 4 or _num(a[3], -7.0, 7.0))


## Counts of game by species, or null.
static func _bag(v: Variant) -> Variant:
	if typeof(v) != TYPE_DICTIONARY:
		return null
	var out := {}
	for k: Variant in v:
		if not k in SPECIES or not _num(v[k], 0, MAX_COUNT):
			return null
		out[k] = int(v[k])
	return out


static func _floats(a: Array) -> Array[float]:
	var out: Array[float] = []
	for x: Variant in a:
		out.append(float(x))
	return out
