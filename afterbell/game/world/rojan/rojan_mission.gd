class_name RojanMission
extends Node
## Rojan's missions as played: the people who give them, what they say,
## where the map marker points, failing and trying again. The progress is a
## QuestLog of Rojan's own, never the story's (Campaign.quests).
##
## Single-player only: in co-op the scene does not add this node, so no
## mission state is sent or trusted over the network.

signal changed

## id -> where they stand (metres from the place's centre), facing (the
## point they look at, also from the centre), outfit and look.
const PEOPLE := {
	"elder": {"place": "old_village", "off": Vector2(3.5, 4.5), "to": Vector2(-3.0, 9.0), "outfit": "villager", "look": "0"},
	"commander": {"place": "valley_checkpoint", "off": Vector2(-7.0, 7.0), "to": Vector2(-14.0, 9.0), "outfit": "peshmerga", "look": "1"},
}
## Where a failed attack is tried again: a bend of the road out of sight.
const RALLY := Vector2(420.0, -60.0)
## The attack fails when the player falls this near the place.
const ATTACK_RANGE := 420.0
## Where the car waits for the attack, from the checkpoint's centre.
const CAR_AT := Vector2(-16.0, -10.0)
## The reward: rounds and blows take this share less.
const VEST_ARMOR := 0.2

var rojan: Rojan
var quests := QuestLog.new()
var people := {}             ## id -> RojanPerson
var tries := 0               ## failed attacks this session
var talking := false


func setup(p_rojan: Rojan) -> RojanMission:
	rojan = p_rojan
	name = "Mission"
	return self


func _ready() -> void:
	for id: String in PEOPLE:
		var d: Dictionary = PEOPLE[id]
		var at := person_at(id)
		var to: Vector2 = d.to - d.off
		var p := RojanPerson.new().setup(id, rojan.terrain.ground(at), atan2(to.x, to.y), d.outfit, d.look)
		rojan.add_child.call_deferred(p)
		p.talked.connect(talk)
		people[id] = p
	rojan.forces.place_cleared.connect(_on_cleared)
	# a new loadout works out the armour afresh: put the vest back on top
	Campaign.loadout_changed.connect(_wear)


func _exit_tree() -> void:
	if Campaign.loadout_changed.is_connected(_wear):
		Campaign.loadout_changed.disconnect(_wear)


static func person_at(id: String) -> Vector2:
	var d: Dictionary = PEOPLE[id]
	return (RojanTerrain.PLACES[d.place].at as Vector2) + (d.off as Vector2)


# --- where the mission stands -------------------------------------------

func done() -> bool:
	return quests.is_done(QuestsRojan.ROAD)


func attacking() -> bool:
	return str(quests.current_step(QuestsRojan.ROAD).get("type", "")) == "clear"


## Where to go next on the map; INF when there is nothing to do.
func target() -> Vector2:
	if done():
		return Vector2.INF
	var s := quests.current_step(QuestsRojan.ROAD)
	if s.is_empty():
		return person_at("elder")
	return RojanTerrain.PLACES[s.target].at if s.type == "clear" else person_at(s.target)


## The HUD's line, without the distance; "" when there is no mission.
func objective() -> String:
	if done():
		return ""
	if not quests.is_started(QuestsRojan.ROAD):
		return "Speak with the elder in the Old Village"
	var t := quests.objective_text(QuestsRojan.ROAD)
	if attacking():
		t += ": %d left" % rojan.forces.alive("militia", "militia_outpost")
	return t


# --- talking --------------------------------------------------------------

## The player used the action button on `id`.
func talk(id: String) -> void:
	if talking or not people.has(id) or rojan.is_down():
		return
	var road := QuestsRojan.ROAD
	(people[id] as RojanPerson).attend(rojan.player)
	if id == "elder" and not quests.is_started(road):
		var picked := await say(QuestsRojan.lines(road, "offer"))
		if picked.has("yes") and quests.start(road):
			_advanced("New mission: %s" % QuestDB.quest(road).title)
	else:
		var lines := lines_for(id)
		var events := quests.notify("talk", id)
		# the outpost may have fallen before anyone asked for it
		var early := attacking() and rojan.forces.alive("militia", "militia_outpost") == 0
		if early:
			lines = QuestsRojan.lines(road, "brief_done")
			quests.notify("clear", "militia_outpost")
		elif not events.is_empty() and attacking():
			_bring_car()
		await say(lines)
		if not events.is_empty():
			_advanced("The Road to the Village: done. The vest softens every hit." if done() else "")
	if is_instance_valid(people[id]):
		(people[id] as RojanPerson).attend(null)


## What `id` has to say at this point of the mission.
func lines_for(id: String) -> Array:
	var road := QuestsRojan.ROAD
	var s := quests.current_step(road)
	if done():
		return QuestsRojan.lines(road, "done_" + id)
	if id == "elder":
		if s.type == "talk" and s.target == "elder":
			return QuestsRojan.lines(road, "complete")
		return QuestsRojan.lines(road, "remind_clear" if s.type == "clear" else "remind")
	if s.is_empty():
		return QuestsRojan.lines(road, "idle_commander")
	if s.type == "clear":
		return QuestsRojan.lines(road, "remind_commander")
	return QuestsRojan.lines(road, "brief" if s.target == "commander" else "after_clear")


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


func _on_cleared(place: String) -> void:
	if not quests.notify("clear", place).is_empty():
		_advanced("The outpost is clear. The road is open")


func _advanced(message: String) -> void:
	if done():
		_wear()
	if message != "":
		rojan.hud.toast(message, 4.0)
	changed.emit()


## The car waits at the checkpoint, unless someone is in it or it is near.
func _bring_car() -> void:
	var car := rojan.car
	var c: Vector2 = RojanTerrain.PLACES.valley_checkpoint.at
	if car == null or car.driver != null or Vector2(car.global_position.x, car.global_position.z).distance_to(c) < 60.0:
		return
	car.linear_velocity = Vector3.ZERO
	car.angular_velocity = Vector3.ZERO
	car.global_transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), rojan.terrain.ground(c + CAR_AT) + Vector3.UP * 0.6)


# --- failing and trying again ----------------------------------------------

## Whether a fall here and now is the attack failing.
func attack_lost() -> bool:
	var p := Vector2(rojan.player.global_position.x, rojan.player.global_position.z)
	return attacking() and p.distance_to(RojanTerrain.PLACES.militia_outpost.at) <= ATTACK_RANGE


## The attack failed: the outpost is held again, and the player picks where
## to get up.
func wake_at() -> Vector2:
	tries += 1
	rojan.forces.restore("militia_outpost")
	changed.emit()
	var picked := await say(QuestsRojan.lines(QuestsRojan.ROAD, "failed"))
	return RALLY if picked.has("again") else person_at("commander") + Vector2(-3.0, 2.0)


# --- reward and save --------------------------------------------------------

func _wear() -> void:
	rojan.player.combat.armor = Campaign.stat("armor") + (VEST_ARMOR if done() else 0.0)


func to_dict() -> Dictionary:
	return quests.to_dict()


## Takes saved progress (already checked by RojanSave.parse).
func from_dict(d: Dictionary) -> bool:
	if not quests.from_dict(d):
		return false
	_wear()
	changed.emit()
	return true
