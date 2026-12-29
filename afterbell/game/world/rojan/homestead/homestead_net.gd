class_name HomesteadNet
extends Node
## The land with friends (F74). It is the host's; Peshmerga friends work on
## it with their own hands. The host puts each deed a friend asks for through
## the same rules as its own (HomesteadActs), and first through these: a
## living friend, on foot, standing by the thing, no faster than the work
## takes. Then it sends the land as it is to everybody. Only the host takes
## buildings down or moves them. Kept in its own file, begun from the host's own land.

const EVERY := 6.0              ## seconds between words when nothing changes, for whoever just came
const SOON := 0.25              ## and after a change
const QUICKEST := HomesteadChores.WORK * 0.8
const ARM := 5.5                ## metres past a thing's edge that still reach it
const PATIENCE := 3.0           ## a friend waits this long for the host to hear a deed

static var coop_path := "user://rojan_coop_land.json"

var net: RojanNet
var land: Homestead
var heard := false              ## a friend's machine: the host has told of its land
var refused := 0                ## deeds of friends the host did not believe (tests)
var _t := 0.0
var _keep_t := 0.0
var _asked := 0                 ## a friend: how many deeds were asked for
var _asked_at := -100.0
var _answered := {}             ## the host: peer -> the last of theirs it heard
var _worked := {}               ## peer -> when they last worked
var _fished := {}               ## peer -> when they last landed a fish
var _taken := {}                ## where wood or stone was taken -> the day


func setup(p_net: RojanNet) -> HomesteadNet:
	net = p_net
	land = p_net.rojan.get(&"land")
	name = "HomesteadNet"
	return self


func _ready() -> void:
	land.party = self
	if not Net.is_host():
		land.chores.known()
		return
	var kept := SafeFile.read_json(coop_path, parse, "Rojan co-op land")
	if kept.is_empty() and RojanSave.exists():
		# the first time together: the host's own land, as it stands alone
		var own := RojanSave.read()
		if not own.is_empty():
			kept = {"land": own.land, "race": {"best": 0.0, "won": 0}}
			kept.land.clock = -1.0
			kept.land.tended = 0
			kept.land.grazed = 0
	if not kept.is_empty():
		land.from_dict(kept.land)
		(net.rojan.get(&"race") as RojanRace).from_dict(kept.race)
	land.changed.connect(func() -> void:
		_t = minf(_t, SOON)
		_keep_t = maxf(_keep_t, 0.01))


## The file, checked; {} when it is no good.
static func parse(v: Variant) -> Dictionary:
	if typeof(v) != TYPE_DICTIONARY or typeof(v.get("land")) != TYPE_DICTIONARY or typeof(v.get("race")) != TYPE_DICTIONARY:
		return {}
	var l: Variant = HomesteadRules.parse(v.land)
	var r: Variant = RaceRules.parse(v.race)
	return {} if l == null or r == null else {"land": l, "race": r}


func write() -> void:
	_keep_t = 0.0
	SafeFile.write_json(coop_path, {"land": land.to_dict(), "race": (net.rojan.get(&"race") as RojanRace).to_dict()}, "Rojan co-op land")


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED] and _keep_t > 0.0:
		write()


func _exit_tree() -> void:
	if _keep_t > 0.0 and is_instance_valid(land):
		write()


func _physics_process(delta: float) -> void:
	if not Net.active() or not Net.is_host():
		return
	if _keep_t > 0.0:
		_keep_t += delta
		if _keep_t > 5.0:
			write()
	_t -= delta
	if _t <= 0.0:
		_t = EVERY
		var d := land.to_dict()
		for id: int in net.remotes:
			if Net.side_of(id) == "peshmerga":
				Net.send_land(id, int(_answered.get(id, 0)), d)


# --- the friend's part ----------------------------------------------------------------------

func ask(deed: String, given: Array) -> void:
	_asked += 1
	_asked_at = _now()
	Net.request_land(_asked, deed, given)


## The host's land. A word sent before it heard our last deed is let go:
## it would undo what we just did until the next one came.
func on_land(answered: int, raw: Dictionary) -> void:
	if Net.is_host() or (answered < _asked and _now() - _asked_at < PATIENCE):
		return
	var d: Variant = HomesteadRules.parse(raw)
	if d == null:
		return
	heard = true
	land.follow(d)


# --- the host's part ------------------------------------------------------------------------

## A friend asks to do something to the land. True when it was done.
func apply(peer: int, number: int, deed: String, given: Array) -> bool:
	_answered[peer] = number
	_t = minf(_t, SOON)          # done or not, they hear how it is
	var clean: Variant = HomesteadActs.clean(deed, given)
	if clean == null or not _may(peer, deed, clean) or not land.acts.carry_out(deed, clean).ok:
		refused += 1
		return false
	if deed in HomesteadActs.WORKED:
		_worked[peer] = _now()
	if deed == "fish":
		_fished[peer] = _now()
	if deed == "gather":
		_taken[_spot(clean)] = int(Campaign.world.day)
	return true


func _may(peer: int, deed: String, given: Array) -> bool:
	var r: RemotePlayer = net.remotes.get(peer)
	if r == null or not r.is_alive() or r.team != &"player" or r.ride.kind != "" or deed in ["down", "move"]:
		return false
	if deed in HomesteadActs.WORKED and _now() - float(_worked.get(peer, -100.0)) < QUICKEST:
		return false
	var at: Variant = Net.peers.get(peer, {}).get("pos")
	if not at is Vector3:
		return false
	var p := Vector2(at.x, at.z)
	match deed:
		"fish":
			return RojanShore.jetties().any(func(j: Dictionary) -> bool: return p.distance_to(RojanShore.stool(j)) < ARM) \
					and _now() - float(_fished.get(peer, -100.0)) > FishingRules.WAIT.x * FishingRules.EARLY * FishingRules.RAIN
		"claim":
			return p.distance_to(HomesteadRules.AT + Homestead.POST) < ARM
		"place":
			return p.distance_to(Vector2(given[1], given[2])) < 18.0
		"build", "sow", "reap", "water":
			var i := land.index_of(given[0])
			return i >= 0 and _by(p, land.things[i])
		"tend", "graze":
			return land.things.any(func(t: Dictionary) -> bool: return t.kind == "fold" and _by(p, t))
		"cook":
			return land.things.any(func(t: Dictionary) -> bool: return (t.kind in HomesteadRules.HOUSES or t.kind == "fire") and _by(p, t))
		"gather":
			# trees stand a little otherwise on a machine with other graphics
			# settings, so not which tree but whether they are there, and each
			# spot once a day
			if _taken.size() > HomesteadChores.SOURCES * 4:
				_taken.clear()
			return p.distance_to(Vector2(given[1], given[2])) < ARM and int(_taken.get(_spot(given), -1)) != int(Campaign.world.day)
	return p.distance_to(HomesteadRules.AT) < HomesteadRules.RADIUS + Homestead.HERE + ARM


static func _by(p: Vector2, t: Dictionary) -> bool:
	return p.distance_to(t.at) < (HomesteadRules.BUILDS[t.kind].size as Vector2).length() * 0.5 + ARM


static func _spot(given: Array) -> Vector2i:
	return Vector2i(roundi(float(given[1])), roundi(float(given[2])))


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
