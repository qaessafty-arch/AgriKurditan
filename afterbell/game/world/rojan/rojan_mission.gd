class_name RojanMission
extends Node
## Rojan's missions as played: the people who give them, what they say,
## where the map marker points, failing and trying again. The progress is a
## QuestLog of Rojan's own, never the story's (Campaign.quests).
##
## In co-op the host keeps the missions, for the Peshmerga players: a client
## shows the same people and words, asks the host for each step (`act`,
## checked by RojanNet) and takes the host's word for where things stand.
## There a fall is no failure: the others are still fighting.

signal changed
## A mission is behind them (this player's, or in co-op the host's).
signal finished(id: String)
## An attack failed at `place` (alone only).
signal lost(place: String)

## id -> where they stand (metres from the place's centre), facing (the
## point they look at, also from the centre), outfit and look.
const PEOPLE := {
	"elder": {"place": "old_village", "off": Vector2(3.5, 4.5), "to": Vector2(-3.0, 9.0), "outfit": "villager", "look": "0"},
	"commander": {"place": "valley_checkpoint", "off": Vector2(-4.0, 10.0), "to": Vector2(-14.0, 9.0), "outfit": "peshmerga", "look": "1"},
	"nurse": {"place": "old_village", "off": Vector2(-5.0, 1.0), "to": Vector2(4.0, 1.0), "outfit": "villager", "look": "1"},
	"carer": {"place": "north_hamlet", "off": Vector2(-3.0, 9.0), "to": Vector2(-3.0, 20.0), "outfit": "villager", "look": "3"},
	"teacher": {"place": "militia_stronghold", "off": Vector2(1.5, 5.0), "to": Vector2(0.0, 0.0), "outfit": "villager", "look": "2",
		"home": {"place": "old_village", "off": Vector2(6.5, 8.5), "to": Vector2(0.0, 9.0)}},
	"driver": {"place": "militia_stronghold", "off": Vector2(3.4, 5.8), "to": Vector2(2.0, 0.0), "outfit": "villager", "look": "0",
		"home": {"place": "old_village", "off": Vector2(7.5, 10.5), "to": Vector2(0.0, 9.0)}},
}
## id -> a thing to pick up, seen while its mission asks for it.
const THINGS := {"medicine": {"quest": QuestsRojan.MEDICINE, "at": Vector2(540.0, -650.0), "prompt": "Take the medicine", "car": true},
	"echo_blankets": QuestsEcho.THINGS.echo_blankets, "echo_battery": QuestsEcho.THINGS.echo_battery, "echo_letters": QuestsEcho.THINGS.echo_letters}
## id -> a spot to stand on, and how near is near enough.
const SPOTS := {"lookout": {"at": Vector2(1045.0, -637.0), "near": 14.0}}
## The steps where a fall is the attempt failing: how near to `place`, where
## it is tried again, and who the player goes back to otherwise.
const TRIES := {
	QuestsRojan.ROAD: {"step": 1, "place": "militia_outpost", "range": 420.0, "rally": Vector2(420.0, -60.0), "back": "commander"},
	QuestsRojan.MEDICINE: {"step": 0, "place": "sniper_ridge", "range": 420.0, "rally": Vector2(660.0, -604.0), "back": "nurse"},
	QuestsRojan.FORT: {"step": 1, "place": "militia_stronghold", "range": 480.0, "rally": Vector2(1050.0, -585.0), "back": "commander"},
}
## Where the car waits for the attack, from the checkpoint's centre.
const CAR_AT := Vector2(-16.0, -10.0)
## The reward: rounds and blows take this share less.
const VEST_ARMOR := 0.2
## The nurse's kit: health comes back after this share of the wait, and this
## many times as fast (RojanRecover; alone only).
const KIT_WAIT := 0.55
const KIT_RATE := 1.7
## The commander's sling: shots stray this share as far.
const SLING_STEADY := 0.7
const TITLES := {
	QuestsRojan.ROAD: "The Road to the Village: done. The vest softens every hit.",
	QuestsRojan.MEDICINE: "The Medicine Box: done. Wounds close sooner now.",
	QuestsRojan.FORT: "The People in the Fort: done. The sling steadies every gun.",
}
## How near a player must stand to talk or to take (the host's check).
const REACH := 8.0

## Where a co-op host's progress is kept: apart from the lone player's save,
## and only what is done, so a mission half way starts again.
static var coop_path := "user://rojan_coop_missions.json"

var rojan: Rojan
var quests := QuestLog.new()
var people := {}             ## id -> RojanPerson
var tries := 0               ## failed attacks this session
var talking := false
var things := {}             ## id -> Node3D
var _look_t := 0.0


func setup(p_rojan: Rojan) -> RojanMission:
	rojan = p_rojan
	name = "Mission"
	return self


func _ready() -> void:
	for id: String in PEOPLE:
		var d: Dictionary = PEOPLE[id]
		var p := RojanPerson.new().setup(id, rojan.terrain.ground(person_at(id)), _yaw_of(d), d.outfit, d.look)
		rojan.add_child.call_deferred(p)
		p.talked.connect(talk)
		people[id] = p
	for id: String in THINGS:
		_put_thing(id)
	rojan.forces.place_cleared.connect(func(place: String) -> void: act("clear", place))
	# a new loadout works out the armour afresh: put the vest back on top
	Campaign.loadout_changed.connect(_wear)
	changed.connect(_show)
	if Net.is_host() and playing():
		quests.from_dict(SafeFile.read_json(coop_path, parse_coop, "Rojan co-op missions"))
		if done():
			quests.clear()   # all of them behind them: a new round
		changed.connect(func() -> void:
			if quests.states.values().any(func(s: Dictionary) -> bool: return s.done):
				SafeFile.write_json(coop_path, to_dict(), "Rojan co-op missions"))
		_wear.call_deferred()
	_show()


func _exit_tree() -> void:
	if Campaign.loadout_changed.is_connected(_wear):
		Campaign.loadout_changed.disconnect(_wear)


func _process(delta: float) -> void:
	_look_t -= delta
	if _look_t > 0.0 or rojan.player == null:
		return
	_look_t = 0.5
	_send_home()
	if not mirror():
		var s := step()
		if s.get("type", "") == "reach":
			var there := MissionBook.spot(s.target)
			if _someone_near(there.at, there.near):
				act("reach", s.target)


## The car that was stopped, and what is to be fetched from beside it.
func _put_thing(id: String) -> void:
	if id in QuestsEcho.THINGS and not Net.active():
		return
	var at: Vector2 = THINGS[id].at
	var node := Node3D.new()
	node.name = id.capitalize()
	node.position = rojan.terrain.ground(at)
	var box := MeshInstance3D.new()
	box.mesh = load("res://assets/rojan/props/wooden_crate_01/wooden_crate_01_game.res")
	var a := box.mesh.get_aabb()
	box.position.y = -a.position.y
	node.add_child(box)
	var take := Interactable.create(THINGS[id].prompt, 1.5)
	take.name = "Take"
	take.interacted.connect(func(_p: Node) -> void: ask("take", id))
	node.add_child(take)
	rojan.add_child.call_deferred(node)
	things[id] = node
	if not THINGS[id].has("car"):
		return
	var stopped := Car.make("runabout", "8b8672")
	stopped.name = "StoppedCar"
	stopped.wreck = true
	stopped.freeze = true
	var by := at + Vector2(3.4, 1.0)
	stopped.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(35.0)), rojan.terrain.ground(by) + Vector3.UP * 0.42)
	rojan.add_child.call_deferred(stopped)


## Shows what the mission asks for now.
func _show() -> void:
	for id: String in things:
		var on := bool(step().get("target", "") == id) and playing()
		(things[id] as Node3D).visible = on
		(things[id].get_node("Take") as Interactable).enabled = on
	for id: String in people:
		(people[id] as RojanPerson).silent = not playing()


## The teacher and the driver are home once they are free, moved when
## nobody can see it: not near either place.
func _send_home() -> void:
	for id: String in PEOPLE:
		if not PEOPLE[id].has("home"):
			continue
		var p: RojanPerson = people[id]
		var d: Dictionary = PEOPLE[id].home if freed() else PEOPLE[id]
		var at := _at(d)
		if Vector2(p.position.x, p.position.z).distance_to(at) < 1.0 or p.near_view() or _someone_near(at, 120.0):
			continue
		p.stand(rojan.terrain.ground(at), _yaw_of(d))


static func _at(d: Dictionary) -> Vector2:
	return (RojanTerrain.PLACES[d.place].at as Vector2) + (d.off as Vector2)


static func _yaw_of(d: Dictionary) -> float:
	var to: Vector2 = d.to - d.off
	return atan2(to.x, to.y)


## Where `id` stands at the start of the map's story.
static func person_at(id: String) -> Vector2:
	return _at(PEOPLE[id])


## Where `id` stands now.
func where(id: String) -> Vector2:
	var p: RojanPerson = people[id]
	return Vector2(p.position.x, p.position.z)


## Whether this player, or in co-op any on the Peshmerga side, is near.
func _someone_near(at: Vector2, near: float) -> bool:
	var who: Array = [rojan.player]
	if rojan.net:
		who.append_array(rojan.net.remotes.values().filter(func(r: RemotePlayer) -> bool: return r.team == &"player" and r.is_alive()))
	return who.any(func(n: Node3D) -> bool: return Vector2(n.global_position.x, n.global_position.z).distance_to(at) <= near)


# --- where the missions stand -------------------------------------------

## In co-op, a client: the host's progress is shown here, not our own.
func mirror() -> bool:
	return Net.is_client()


## The missions are the Peshmerga's, and in co-op the host's.
func playing() -> bool:
	return not SagaSave.on and rojan.my_side == "peshmerga" and (not Net.active() or Net.side_of(1) == "peshmerga")


## The mission under way or next to be asked for; "" when all are done.
func current() -> String:
	for id in MissionBook.order():
		if not quests.is_done(id):
			return id
	return ""


## The step the current mission is at; {} before it is taken on.
func step() -> Dictionary:
	return quests.current_step(current()) if current() != "" else {}


func done() -> bool:
	return current() == ""


## The teacher and the driver have been let out.
func freed() -> bool:
	return quests.is_done(QuestsRojan.FORT) or \
		(quests.is_active(QuestsRojan.FORT) and int(quests.states[QuestsRojan.FORT].step) == 3)


func attacking() -> bool:
	return str(step().get("type", "")) == "clear"


## Where to go next on the map; INF when there is nothing to do.
func target() -> Vector2:
	if done() or not playing():
		return Vector2.INF
	var s := step()
	if s.is_empty():
		return where(QuestDB.quest(current()).giver)
	match str(s.type):
		"clear": return RojanTerrain.PLACES[s.target].at
		"take": return THINGS[s.target].at
		"reach": return MissionBook.spot(s.target).at
	return where(s.target)


## The HUD's line, without the distance; "" when there is no mission.
func objective() -> String:
	if done() or not playing():
		return ""
	var q := current()
	if not quests.is_started(q):
		var giver: Dictionary = PEOPLE[QuestDB.quest(q).giver]
		return "Speak with the %s %s %s" % [QuestDB.quest(q).giver, "in" if giver.place == "old_village" else "at",
			str(RojanTerrain.PLACES[giver.place].name).replace("The Old", "the Old").replace("Valley", "the Valley")]
	var t := quests.objective_text(q)
	if attacking():
		t += ": %d left" % rojan.forces.alive("militia", step().target)
	return t


# --- talking --------------------------------------------------------------

## The player used the action button on `id`.
func talk(id: String) -> void:
	if talking or not people.has(id) or rojan.is_down() or not playing():
		return
	var q := current()
	(people[id] as RojanPerson).attend(rojan.player)
	if q != "" and not quests.is_started(q) and QuestDB.quest(q).giver == id:
		if (await say(told_lines() + QuestsRojan.lines(q, "offer") if q == QuestsRojan.FORT else MissionBook.lines(q, "offer"))).has("yes"):
			ask("start", q)
	else:
		var s := step()
		var lines := lines_for(id)
		var asked: bool = s.get("type", "") == "talk" and s.target == id
		if asked and q == QuestsRojan.ROAD and id == "commander":
			if s == QuestDB.quest(q).steps[0] and rojan.forces.alive("militia", "militia_outpost") == 0:
				lines = QuestsRojan.lines(q, "brief_done")   # it fell before anyone asked for it
		if asked and q == QuestsRojan.ROAD and id == "elder" and not Net.active():
			lines = lines.slice(0, 1) + RojanChapter.PRISONERS + lines.slice(1)
		var picked := await say(lines)
		for c in RojanChapter.CHOICES:
			if picked.has(c) and quests.is_active(q):
				quests.choose(q, c)   # kept with the mission; it ends just below
		if asked:
			ask("talk", id)
	if is_instance_valid(people[id]):
		(people[id] as RojanPerson).attend(null)


## The man who was let go sent word of the fort (RojanChapter): said when the
## commander asks for it, and his marksmen are marked on the maps until it falls.
func told() -> bool:
	return not Net.active() and quests.outcome(QuestsRojan.ROAD) == RojanChapter.SPARE and not freed()


func told_lines() -> Array:
	return QuestsRojan.lines(QuestsRojan.FORT, "told") if told() else []


## Where he said the marksmen stand; nothing before the fort is asked for.
func told_posts() -> Array[Vector2]:
	var out: Array[Vector2] = []
	if told() and quests.is_active(QuestsRojan.FORT) and int(quests.states[QuestsRojan.FORT].step) < 2:
		for s in rojan.forces.soldiers:
			if is_instance_valid(s) and s.place == "militia_stronghold" and s.role == "sniper" and s.is_alive():
				out.append(Vector2(s.global_position.x, s.global_position.z))
	return out


## What `id` has to say now: their part in the mission under way, else what
## they said when their last one was done, else their idle word.
func lines_for(id: String) -> Array:
	var q := current()
	if quests.is_active(q):
		var says: Array = ((QuestsEcho.SAYS if QuestsEcho.QUESTS.has(q) else QuestsRojan.SAYS)[q] as Dictionary).get(id, [])
		if not says.is_empty():
			return MissionBook.lines(q, says[int(quests.states[q].step)])
	for i in range(QuestsRojan.ORDER.size() - 1, -1, -1):
		var o := QuestsRojan.ORDER[i]
		var after := QuestsRojan.lines(o, "done_%s_%s" % [id, quests.outcome(o)])
		if quests.is_done(o) and not after.is_empty():
			return after
		if quests.is_done(o) and not QuestsRojan.lines(o, "done_" + id).is_empty():
			return QuestsRojan.lines(o, "done_" + id)
	for o in QuestsRojan.ORDER:
		if not QuestsRojan.lines(o, "idle_" + id).is_empty():
			return QuestsRojan.lines(o, "idle_" + id)
	return []


## A step this player has taken: done here, or in co-op asked of the host.
func ask(kind: String, what: String) -> void:
	if mirror():
		Net.request_mission(kind, what)
	else:
		act(kind, what)


## Takes the missions on by one step, if this is what they wait for. The
## one place where progress is made. True when it was.
func act(kind: String, what: String) -> bool:
	if mirror() or not playing():
		return false
	if kind == "start":
		if what != current() or not quests.start(what):
			return false
		_advanced("New mission: %s" % QuestDB.quest(what).title)
	else:
		var q := current()
		if q == "" or quests.notify(kind, what).is_empty():
			return false
		if quests.is_done(q):
			finished.emit(q)   # before the save that `changed` makes
		_advanced(MissionBook.title_done(q) if quests.is_done(q) else QuestsEcho.DID[what] if QuestsEcho.DID.has(what) else {"clear": "%s is clear" % RojanTerrain.PLACES.get(what, {}).get("name", ""),
			"take": "You have the medicine. Take it to the North Hamlet",
			"reach": "That is the fort. Marksmen stand on its towers"}.get(kind, ""))
		if quests.is_active(QuestsRojan.ROAD) and attacking():
			_bring_car()
	# a place may have fallen before anyone asked for it
	if attacking() and rojan.forces.alive("militia", step().target) == 0:
		act("clear", step().target)
	return true


## Plays `lines` with the player held still; the choices picked.
func say(lines: Array) -> Array[String]:
	if lines.is_empty():
		return []
	talking = true
	rojan.player.input_enabled = false
	rojan.hud.release_all()
	rojan.free_mouse(true)
	rojan.hud.set_cinematic(true)   # only the words while people talk
	rojan.hud.dialogue.play(lines)
	await rojan.hud.dialogue.finished
	rojan.hud.set_cinematic(false)
	talking = false
	rojan.free_mouse(false)
	rojan.player.input_enabled = not rojan.is_down()
	return rojan.hud.dialogue.picked.duplicate()


func _advanced(message: String) -> void:
	_wear()
	if message != "":
		Events.mission_notice.emit("Mission", message)
	changed.emit()


## The car waits at the checkpoint, unless someone is in it or it is near.
func _bring_car() -> void:
	var car := rojan.car
	var c: Vector2 = RojanTerrain.PLACES.valley_checkpoint.at
	if car == null or Net.active() or car.driver != null or Vector2(car.global_position.x, car.global_position.z).distance_to(c) < 60.0:
		return
	car.linear_velocity = Vector3.ZERO
	car.angular_velocity = Vector3.ZERO
	car.global_transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), rojan.terrain.ground(c + CAR_AT) + Vector3.UP * 0.6)


# --- failing and trying again ----------------------------------------------

## Whether a fall here and now is the attempt failing. Not in co-op: the
## others fight on, and the clients' soldiers could not be stood up again.
func attack_lost() -> bool:
	var q := current()
	if Net.active() or not quests.is_active(q) or int(quests.states[q].step) != int(TRIES[q].step):
		return false
	var p := Vector2(rojan.player.global_position.x, rojan.player.global_position.z)
	return p.distance_to(RojanTerrain.PLACES[TRIES[q].place].at) <= float(TRIES[q].range)


## The attempt failed: the place is held again, and the player picks where
## to get up.
func wake_at() -> Vector2:
	var q := current()
	var t: Dictionary = TRIES[q]
	tries += 1
	rojan.forces.restore(t.place)
	lost.emit(t.place)
	changed.emit()
	var picked := await say(QuestsRojan.lines(q, "failed"))
	if picked.has("again"):
		return t.rally
	var d: Dictionary = PEOPLE[t.back]
	return person_at(t.back) + (d.to - d.off as Vector2).normalized() * 3.0


# --- reward and save --------------------------------------------------------

func _wear() -> void:
	rojan.player.combat.armor = Campaign.stat("armor") + (VEST_ARMOR if quests.is_done(QuestsRojan.ROAD) else 0.0)
	rojan.player.firearm.steady = SLING_STEADY if quests.is_done(QuestsRojan.FORT) else 1.0
	if rojan.recover:
		var kit := quests.is_done(QuestsRojan.MEDICINE)
		rojan.recover.after = RojanRecover.AFTER * (KIT_WAIT if kit else 1.0)
		rojan.recover.rate = RojanRecover.RATE * (KIT_RATE if kit else 1.0)


func to_dict() -> Dictionary:
	return quests.to_dict()


## Takes saved progress (already checked by RojanSave.parse).
func from_dict(d: Dictionary) -> bool:
	if not quests.from_dict(d):
		return false
	_wear()
	changed.emit()
	return true


## Client: the host's word on where the missions stand.
func on_host(d: Dictionary) -> void:
	if not mirror() or d == quests.states:
		return
	var was := current()
	if not from_dict(d) or not playing():
		return
	if was != "" and quests.is_done(was):
		Events.mission_notice.emit("Mission", MissionBook.title_done(was))
	elif objective() != "":
		Events.mission_notice.emit("Mission", objective())


## Checks the co-op file (untrusted): the missions that are done, in
## order; {} when anything is wrong.
static func parse_coop(v: Variant) -> Dictionary:
	if typeof(v) != TYPE_DICTIONARY or not (v as Dictionary).keys().all(MissionBook.known):
		return {}
	var log := QuestLog.new()
	if not log.from_dict(v):
		return {}
	var out := {}
	for id: String in QuestsRojan.ORDER + QuestsEcho.ORDER:
		if not log.is_done(id):
			break
		out[id] = log.states[id]
	return out
