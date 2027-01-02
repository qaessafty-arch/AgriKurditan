class_name RojanOwner
extends RefCounted
## What the owner's panel can do on the Rojan map (concept v4, section 18):
## for testing and filming in one's own game, alone. Every use is written to
## a log on this device.
##
## What it is not: the concept's panel is given out by a server that knows the
## owner, after a stone in a cave is found. There is no such server and no
## cave: it is there in a debug build, in the owner's test packages, and on a
## device where the owner's code was typed (OwnerCode); never in co-op.

const LOG := "user://owner_log.txt"
const LOG_MOST := 200000      ## bytes; then it starts again
const AROUND := 80.0          ## "collect all" and the lists reach this far
const FAR := 400.0
const SUMMON := {
	"stag": "Stag", "doe": "Doe", "hare": "Hare", "wolf": "Wolf",
	"billy": "Wild goat", "nanny": "Wild goat nanny", "ram": "Mountain sheep", "boar": "Wild boar", "fox": "Fox", "bear": "Bear",
	"militia": "Militia rifleman", "marksman": "Militia marksman", "friend": "Peshmerga rifleman",
	"wolf*3": "Three wolves", "doe*4": "Four does", "militia*6": "Six militia", "friend*6": "Six Peshmerga",
}
const CALL := {"squad": "Your people", "ride": "The horse", "eagle": "The giant eagle", "car": "The car", "pickup": "The pickup", "wagon": "The family 4x4", "truck": "The truck", "speedboat": "The motor boat", "horse_grey": "The grey horse", "horse_black": "The black horse", "horse_chestnut": "The chestnut horse"}
const WEATHER := {"": "As it comes", "clear": "Clear", "cloudy": "Cloudy", "rain": "Rain", "storm": "Storm", "snow": "Snow"}
const HOURS := {"Dawn": 5.5, "Morning": 8.0, "Noon": 12.0, "Evening": 18.5, "Night": 23.0}

var rojan: Rojan
var _made := 0


func _init(p_rojan: Rojan) -> void:
	rojan = p_rojan


static func allowed() -> bool:
	return not Net.active() and (PauseMenu.perf_allowed() or OwnerCode.on())


## Runs one button. What it did, in words; "" when it may not or could not.
func use(what: String, with: Variant = null) -> String:
	if not allowed():
		return ""
	var said := ""
	match what:
		"summon": said = _summon(str(with))
		"call": said = _call(str(with))
		"bring": said = _bring(with as Node3D)
		"go": said = _go(with if with is Vector2 else Vector2.INF)
		"remove": said = _remove(with as Node3D)
		"collect": said = _collect()
		"heal": said = _heal()
		"ammo": said = _ammo()
		"give", "take": said = RojanOwnerGifts.use(rojan, what, str(with))
		"kill": said = _kill(str(with))
		"reveal": said = _reveal()
		"god":
			PlayerStats.unhurt = not PlayerStats.unhurt
			said = "Nothing hurts you now" if PlayerStats.unhurt else "You can be hurt again"
		"weather":
			if WEATHER.has(with):
				rojan.weather_override = str(with)
				said = "Weather: %s" % str(WEATHER[with]).to_lower()
		"time":
			if HOURS.has(with):
				Campaign.world.hour = float(HOURS[with])
				said = str(with)
	if said != "":
		_log(what, said)
	return said


func _log(what: String, said: String) -> void:
	var fresh := not FileAccess.file_exists(LOG)
	var f := FileAccess.open(LOG, FileAccess.WRITE if fresh else FileAccess.READ_WRITE)
	if f == null:
		return
	if f.get_length() > LOG_MOST:
		f.resize(0)
	f.seek_end()
	f.store_line("%s  day %d %05.2f  %s: %s" % [Time.get_datetime_string_from_system(true), int(Campaign.world.day), float(Campaign.world.hour), what, said])


func _ahead(d: float) -> Vector3:
	var p := rojan.player.global_position + rojan.player.facing * d
	return rojan.terrain.ground(Vector2(p.x, p.z))


## Those made here are neither counted nor saved with the map's own.
func _summon(id: String) -> String:
	if not SUMMON.has(id):
		return ""
	var kind := id.get_slice("*", 0)
	for i in maxi(1, id.get_slice("*", 1).to_int() if "*" in id else 1):
		_make(kind, i)
	return "%s summoned" % SUMMON[id]


func _make(id: String, i: int) -> void:
	_made += 1
	var aside := rojan.player.facing.cross(Vector3.UP) * (((i + 1) / 2) * (1 if i % 2 else -1) * 3.0)
	var a_at := _ahead(12.0) + aside
	var at := rojan.terrain.ground(Vector2(a_at.x, a_at.z))
	if RojanAnimal.SPECIES.has(id):
		var a := RojanAnimal.new()
		a.setup(id, at, _made, "")
		rojan.wildlife.add_child(a)
		a.taken.connect(rojan.wildlife._on_taken)
		a.did.connect(WildVoice.say)
		rojan.wildlife.animals.append(a)
	else:
		var s := RojanSoldier.new()
		var foe := id != "friend"
		s.setup("militia" if foe else "peshmerga", "sniper" if id == "marksman" else "rifleman", "regular", _by(_ahead(45.0 if foe else 6.0) + aside), -rojan.player.facing, 5000 + _made)
		s.place = "owner"
		s.add_to_group(&"owner_made")
		rojan.add_child(s)


func _by(v: Vector3) -> Vector3:
	return rojan.terrain.ground(Vector2(v.x, v.z))


## Who comes when called. The horse and the car only where there is room for
## them, by the way each already has.
func _call(who: String) -> String:
	match who:
		"squad":
			var n := 0
			for id: String in rojan.commander.squad.people:
				var f: RojanFollower = rojan.commander.squad.people[id]
				f.global_position = _ahead(-3.0 - n * 1.6)
				n += 1
			return "" if n == 0 else "Your people are here"
		"ride":
			return "On its way" if rojan.player.saddle.whistle() else ""
		"car":
			if rojan.player.vehicle == rojan.car:
				return ""
			var at := _ahead(6.0)
			rojan.car.global_transform = Transform3D(Basis(Vector3.UP, atan2(rojan.player.facing.x, rojan.player.facing.z) + PI * 0.5), at + Vector3.UP * 0.6)
			rojan.car.linear_velocity = Vector3.ZERO
			rojan.car.angular_velocity = Vector3.ZERO
			return "The car is here"
	if CALL.has(who) and rojan.rides and rojan.rides.fetch(who, _ahead(7.0), atan2(rojan.player.facing.x, rojan.player.facing.z) + PI * 0.5):
		return "%s is here" % CALL[who]
	return ""


## Living things near, nearest first: what can be brought or removed.
func near() -> Array[Node3D]:
	var out: Array[Node3D] = []
	var p := rojan.player.global_position
	for n: Node in rojan.get_tree().get_nodes_in_group(&"rojan_soldier") + rojan.wildlife.animals:
		if is_instance_valid(n) and n.call(&"is_alive") and (n as Node3D).global_position.distance_to(p) < FAR:
			out.append(n as Node3D)
	out.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_squared_to(p) < b.global_position.distance_squared_to(p))
	return out


static func word(n: Node3D) -> String:
	if n is RojanFollower:
		return str(RecruitsRojan.PEOPLE[(n as RojanFollower).recruit].name)
	if n is RojanSoldier:
		var s := n as RojanSoldier
		return "%s %s" % ["Militia" if s.side == "militia" else "Peshmerga", "marksman" if s.role == "sniper" else "rifleman"]
	return (n as RojanAnimal).display_name() if n is RojanAnimal else ""


func _bring(n: Node3D) -> String:
	if n == null or not is_instance_valid(n) or word(n) == "":
		return ""
	n.global_position = _ahead(8.0)
	return "%s brought" % word(n)


func _remove(n: Node3D) -> String:
	if n == null or not is_instance_valid(n) or word(n) == "" or n is RojanFollower:
		return ""       # your own are asked to stay at the camp, not removed
	var said := "%s removed" % word(n)
	n.call(&"take_hit", Hit.make(100000.0, Hit.Kind.LIGHT, null, Vector3.UP))
	return said


const KILL := {"militia": "The militia near me", "wild": "The animals near me", "army": "Every militia fighter on the map"}


func _kill(who: String) -> String:
	if not KILL.has(who):
		return ""
	var n := 0
	for x: Node3D in near():
		var foe := x is RojanSoldier and (x as RojanSoldier).side == "militia"
		if (who == "militia" and foe) or (who == "wild" and x is RojanAnimal):
			x.call(&"take_hit", Hit.make(100000.0, Hit.Kind.LIGHT, null, Vector3.UP))
			n += 1
	if who == "army":
		for m: RojanSoldier in rojan.forces.soldiers.duplicate():
			if is_instance_valid(m) and m.side == "militia" and m.is_alive():
				m.take_hit(Hit.make(100000.0, Hit.Kind.LIGHT, null, Vector3.UP))
				n += 1
	return "" if n == 0 else "%d down" % n


## Every place on the map, as if it had been walked to.
func _reveal() -> String:
	if rojan.atlas == null:
		return ""
	var n := 0
	for id: String in rojan.atlas.marks.all:
		if not rojan.atlas.seen.has_found(id):
			rojan.atlas.seen.find(id)
			n += 1
	return "The whole map is known"


func _go(at: Vector2) -> String:
	if at == Vector2.INF or not at.is_finite() or at.length() > RojanTerrain.HALF * 0.9 or rojan.is_down():
		return ""
	if rojan.player.vehicle or rojan.player.saddle.on:
		return ""
	var g := rojan.terrain.ground(at)
	rojan.chunks.build_all_now(g)
	rojan.player.teleport_to(g + Vector3.UP * 0.3)
	rojan.rig.snap()
	return "There you are"


func _collect() -> String:
	var n := 0
	for a: RojanAnimal in rojan.wildlife.animals.duplicate():
		if is_instance_valid(a) and not a.is_alive() and a.global_position.distance_to(rojan.player.global_position) < AROUND:
			a.take(rojan.player)
			n += 1
	return "" if n == 0 else "%d taken" % n


func _heal() -> String:
	var s := rojan.player.stats
	if s.is_down():
		return ""
	s.health = s.max_health
	return "Whole again"


func _ammo() -> String:
	var all := {}
	for id: String in GunModels.ORDER:
		all[id] = Firearm.new(id).magazine()
	rojan.player.firearm.set_rounds(all)
	rojan.grenades.left = RojanGrenades.CARRIED
	rojan.grenades.changed.emit(rojan.grenades.left)
	if rojan.pack.stores:
		for id: String in PackItems.ORDER:
			if PackItems.ALL[id].kind == "ammo":
				rojan.pack.pack.add(id, int(PackItems.ALL[id].stack) - rojan.pack.pack.count(id))
		rojan.pack.changed.emit()
	return "Every magazine is full"
