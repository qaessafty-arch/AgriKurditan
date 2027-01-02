class_name RojanBase
extends Node
## The player's own camp (concept v4, section 10, the first tier): once the
## road is open the militia's outpost above it is theirs. A tent to rest in, a
## fire to cook on, and a diwan, the guest place, where volunteers wait to be
## asked. Alone only; nothing here is saved, since it follows from the mission
## and the roster, which are.

signal opened
## Who waits, who is hurt or what stands there is different now.
signal changed

const PLACE := "militia_outpost"
const NEAR := 70.0             ## at the camp: who comes along can be changed
const MEAL_MORALE := 14
const NIGHT_MORALE := 6
const DIWAN := Vector2(7.6, 6.0)

var rojan: Rojan
var roster: Roster
var open := false
var diwan := Vector2.INF
var bed := Vector2.INF
var fire: Interactable
var rest: Interactable
var guests := {}               ## id -> RojanPerson: volunteers, and your own who stay here
var _cooked := -1


func setup(p_rojan: Rojan, p_roster: Roster) -> RojanBase:
	rojan = p_rojan
	roster = p_roster
	name = "Base"
	return self


func _ready() -> void:
	rojan.mission.changed.connect(_check)
	roster.changed.connect(_people)
	rojan.commander.rep.changed.connect(_people)
	_check()


static func centre() -> Vector2:
	return RojanTerrain.PLACES[PLACE].at


func at_camp() -> bool:
	var p := rojan.player.global_position
	return open and Vector2(p.x, p.z).distance_to(centre()) < NEAR


func _check() -> void:
	if not open and rojan.mission.quests.is_done(QuestsRojan.ROAD):
		_open()


func _open() -> void:
	open = true
	RojanMinimap.ours = {PLACE: "Your camp"}
	_build()
	_people()
	opened.emit()


## What the camp has to say on the objective card: somebody waits there.
func word() -> String:
	var n := roster.waiting(rojan.commander.rep.values).size() if open else 0
	return "" if n == 0 else ("Someone waits at your camp" if n == 1 else "%d people wait at your camp" % n)


func _exit_tree() -> void:
	RojanMinimap.ours = {}


# --- what stands there ----------------------------------------------------------

func _build() -> void:
	var s := rojan.settlements
	var c := centre()
	var camp := RojanCamp.new(s, PLACE)
	camp.side = "peshmerga"
	# the guest place first: it needs the most room
	diwan = _room(camp, 4.6, 0.6)
	var face := RojanSettlements._face(diwan, c)
	camp.shade(diwan, face, DIWAN)
	s.clear.append([diwan, 5.0])
	bed = _room(camp, 3.2, 2.4)
	camp.tent(bed, RojanSettlements._face(bed, c))
	var second := _room(camp, 3.2, 4.0)
	camp.tent(second, RojanSettlements._face(second, c))
	camp.finish()
	_furnish(diwan, face)
	fire = _use("Cook for everyone", c, 2.4)
	fire.interacted.connect(func(_p: Node) -> void: cook())
	var door := bed + (c - bed).normalized() * (RojanCamp.TENT.z * 0.5 + 0.9)
	rest = _use("Rest until morning", door, 1.7)
	rest.interacted.connect(func(_p: Node) -> void: sleep())


## A free spot for something `r` wide, looked for the same way each time.
func _room(camp: RojanCamp, r: float, from: float) -> Vector2:
	var c := centre()
	for wide: float in [r, r * 0.8, r * 0.6]:
		for ring: float in [11.0, 14.0, 8.5, 17.0, 20.0]:
			for i in 24:
				var p := c + Vector2.from_angle(from + i * TAU / 24.0) * ring
				if camp.fits(p, wide):
					return p
	return c + Vector2.from_angle(from) * 12.0


## A rug under the cloth, cushions along three sides, tea in the middle.
func _furnish(at: Vector2, face: float) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Diwan"
	mi.mesh = furnishing(DIWAN, "west_terrace")     # the nearest village's
	mi.position = rojan.terrain.ground(at)
	mi.rotation.y = face
	mi.visibility_range_end = 220.0
	rojan.settlements.add_child(mi)


## A guest place's rug, cushions and pot under a cloth of `size`, in `region`'s colours.
static func furnishing(size: Vector2, region: String) -> ArrayMesh:
	var b := RojanBuilder.new()
	var cols: Array = RojanRegions.of(region).rug
	b.plane(RojanSurfaces.rug("diwan" if region == "west_terrace" else "diwan_" + region, cols), Vector3(0, 0.05, 0), size - Vector2.ONE * 1.4)
	var x := size.x * 0.5 - 0.95
	var z := size.y * 0.5 - 0.95
	var red := (cols[0] as Color).lightened(0.05)
	for i in int((size.x - 1.6) / 1.5):
		b.soft(Vector3(-x + 0.6 + i * 1.5, 0.15, -z), Vector3(1.4, 0.2, 0.62), red if i % 2 == 0 else (cols[3] as Color))
	for i in int((size.y - 3.0) / 1.5):
		for side: float in [-1.0, 1.0]:
			b.soft(Vector3(side * x, 0.15, -z + 1.4 + i * 1.5), Vector3(0.62, 0.2, 1.4), red if i % 2 == 1 else (cols[3] as Color))
	b.pot(Vector3(0.25, 0.05, 0.1), 0.2, 0.26, Color(0.55, 0.42, 0.24))
	return b.mesh(true)


func _use(prompt: String, at: Vector2, r: float) -> Interactable:
	var i := Interactable.create(prompt, r, 1.6)
	i.position = rojan.terrain.ground(at)
	rojan.add_child.call_deferred(i)
	return i


# --- who is there ----------------------------------------------------------------

## The volunteers who wait, and those of your own who stay behind.
func _people() -> void:
	if not open:
		return
	var here: Array[String] = roster.waiting(rojan.commander.rep.values)
	for id: String in roster.members:
		if not roster.along.has(id):
			here.append(id)
	for id: String in guests.keys():
		if not here.has(id):
			(guests[id] as Node).queue_free()
			guests.erase(id)
	var i := 0
	for id in here:
		if not guests.has(id):
			var a := i * 0.75 - 1.1
			var face := RojanSettlements._face(diwan, centre())
			var out := Vector2(sin(face + a), cos(face + a)) * 3.3
			var p := RojanPerson.new().setup("recruit_" + id, rojan.terrain.ground(diwan + out), face + a, "peshmerga", str(RecruitsRojan.PEOPLE[id].look))
			p.talked.connect(func(_who: String) -> void: talk(id))
			rojan.add_child.call_deferred(p)
			guests[id] = p
		i += 1
	changed.emit()


func talk(id: String) -> void:
	var m := rojan.mission
	if m.talking or rojan.is_down() or not guests.has(id):
		return
	var who: RojanPerson = guests[id]
	who.attend(rojan.player)
	var now := RojanTracks.now_hours()
	if roster.members.has(id):
		await m.say(RecruitsRojan.passing(id, int(roster.members[id].morale), roster.hurt(id, now)))
	elif (await m.say(RecruitsRojan.offer(id))).has("join"):
		var who_name: String = RecruitsRojan.PEOPLE[id].name
		if roster.join(id, rojan.commander.rep.of("leadership")):
			rojan.hud.toast("%s walks with you" % who_name if roster.along.has(id) else "%s stays at your camp: you can lead %d at once" % [who_name, Roster.squad_size(rojan.commander.rep.of("leadership"))], 4.0)
			rojan.commander.deed("joined", who_name)
			rojan.commander.keep()
	if is_instance_valid(who):
		who.attend(null)


# --- what it is for ---------------------------------------------------------------

func _foes_near() -> bool:
	return rojan.forces.soldiers.any(func(s: Variant) -> bool:      # a typed one stops at the first who was cleared away
		return is_instance_valid(s) and s.side == "militia" and s.is_alive() and s.global_position.distance_to(rojan.player.global_position) < 120.0)


## A night at the camp: whole again, and so is everyone whose wounds have had
## their time.
func sleep() -> void:
	if rojan.mission.talking or rojan.is_down():
		return
	if _foes_near():
		rojan.hud.toast("Not with the militia this near", 2.6)
		return
	roster.all_feel(1, NIGHT_MORALE)
	rojan.hosts._rest()
	_people()
	rojan.commander.keep()


## Game from the hunt feeds everybody; without any there is only tea.
func cook() -> void:
	if rojan.mission.talking or rojan.is_down():
		return
	var game := ""
	for sp: String in ["hare", "doe", "stag"]:
		if int(rojan.wildlife.carried.get(sp, 0)) > 0:
			game = sp
			break
	if game == "":
		rojan.hud.toast("Nothing to cook. Bring a hare or a deer from the hunt", 3.0)
		return
	rojan.wildlife.share(game)
	roster.all_feel(2, MEAL_MORALE)
	if _cooked != int(Campaign.world.day) and not roster.members.is_empty():
		_cooked = int(Campaign.world.day)
		rojan.commander.deed("meal")
	rojan.player.stats.health = rojan.player.stats.max_health
	rojan.hud.toast("A hot meal for everyone. Spirits are up", 3.0)
	rojan.commander.keep()
