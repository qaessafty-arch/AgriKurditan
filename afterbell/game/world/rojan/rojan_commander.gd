class_name RojanCommander
extends Node
## The player as Rojan's commander: turns what happens on the map into deeds
## of their Reputation, and shows a debrief when a mission is done, with every
## change and its reason. Alone only: in co-op nothing here is sent, trusted
## or saved, since the host keeps the missions.

## A shot this near a hamlet's houses counts against you, once a day a place,
## unless militia stand as near.
const HOMES := 15.0
const FOES_NEAR := 180.0

var rojan: Rojan
var rep := Reputation.new()
var debrief: RojanDebrief
var _frightened := {}         ## place id -> the day its people last had cause to complain
var _fed := 0                 ## the day the lodge last thanked the player


func setup(p_rojan: Rojan) -> RojanCommander:
	rojan = p_rojan
	name = "Commander"
	return self


func _ready() -> void:
	rojan.mission.finished.connect(_mission_done)
	rojan.mission.lost.connect(func(place: String) -> void: deed("lost", _name(place)))
	rojan.hosts.shared.connect(func(place: String) -> void: deed("shared", _name(place)))
	rojan.wildlife.handed_in.connect(func(_n: int) -> void:
		if _fed != _day():
			_fed = _day()
			deed("lodge"))
	rojan.player.firearm.fired.connect(func(_t: Node3D, _d: float) -> void: _shot())


static func _name(place: String) -> String:
	return str(RojanTerrain.PLACES[place].name).replace("The ", "the ") if RojanTerrain.PLACES.has(place) else place


func _day() -> int:
	return int(Campaign.world.day)


## Records a deed; the debrief and the profile say what it did.
func deed(id: String, what := "") -> Array[Dictionary]:
	return rep.deed(id, _day(), what)


func _mission_done(id: String) -> void:
	match id:
		QuestsRojan.ROAD: deed("road")
		QuestsRojan.MEDICINE: deed("medicine")
		QuestsRojan.FORT: deed("fort")
	deed("word", str(QuestDB.quest(id).giver))
	var outcome := rojan.mission.quests.outcome(id)
	if id == QuestsRojan.ROAD and outcome in RojanChapter.CHOICES:
		deed(outcome)
	_end_of(id, outcome)


## The chapter's closing film where there is one, then the debrief.
func _end_of(id: String, outcome: String) -> void:
	await get_tree().process_frame
	if id == QuestsRojan.ROAD and RojanFilm.on and is_inside_tree():
		await rojan.film.play(RojanChapter.closing(outcome))
	if is_inside_tree():
		show_debrief(str(QuestDB.quest(id).title))


## Every change since the last debrief, and why.
func show_debrief(title: String) -> void:
	if debrief != null or rep.unshown().is_empty() or not is_inside_tree():
		return
	debrief = RojanDebrief.new().setup(title, rep)
	rojan.hud.release_all()
	rojan.free_mouse(true)
	rojan.add_child(debrief)
	debrief.closed.connect(func() -> void:
		debrief = null
		rep.shown()
		if rojan.pause_menu == null and not rojan.mission.talking:
			rojan.free_mouse(false)
		if rojan.saver:
			rojan.saver.save())


## A shot among people's homes, with nobody there to shoot at.
func _shot() -> void:
	var p := Vector2(rojan.player.global_position.x, rojan.player.global_position.z)
	for id: String in RojanSettlements.HAMLET_IDS:
		var pl: Dictionary = RojanTerrain.PLACES[id]
		if p.distance_to(pl.at) > float(pl.radius) + HOMES or int(_frightened.get(id, -1)) == _day():
			continue
		for s in rojan.forces.soldiers:
			if is_instance_valid(s) and s.side == "militia" and s.is_alive() and s.global_position.distance_to(rojan.player.global_position) < FOES_NEAR:
				return
		_frightened[id] = _day()
		deed("homes", _name(id))
		rojan.hud.toast("The people here did not like that shot", 2.6)


func to_dict() -> Dictionary:
	return {"rep": rep.to_dict()}


## Checks a saved commander (untrusted); null when any part is wrong.
static func parse(v: Variant) -> Variant:
	if typeof(v) != TYPE_DICTIONARY:
		return null
	var r: Variant = Reputation.parse((v as Dictionary).get("rep", {}))
	return null if r == null else {"rep": r}


func from_dict(clean: Dictionary) -> void:
	rep.from_dict(clean.rep)
