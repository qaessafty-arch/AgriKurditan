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
## A wounded animal that ran this far before it fell was followed.
const FOLLOWED := 35.0
## In-game hours an animal the player shot may lie before it is a waste.
const LEFT_HOURS := 12.0

var rojan: Rojan
var rep := Reputation.new()
var roster := Roster.new()
var squad: RojanSquad         ## those who walk along
var base: RojanBase           ## the player's camp, once the road is open
var debrief: RojanDebrief
var _fell_in_fight := false
var _frightened := {}         ## place id -> the day its people last had cause to complain
var _lying := {}              ## animals the player shot and has not taken -> the hour they fell
var _look_t := 0.0
var _fed := 0                 ## the day the lodge last thanked the player


func setup(p_rojan: Rojan) -> RojanCommander:
	rojan = p_rojan
	name = "Commander"
	return self


func _ready() -> void:
	rojan.mission.finished.connect(_mission_done)
	rojan.forces.place_cleared.connect(_led)
	rep.changed.connect(func() -> void: roster.trim(rep.of("leadership")))
	rojan.mission.lost.connect(func(place: String) -> void: deed("lost", _name(place)))
	rojan.hosts.shared.connect(func(place: String) -> void: deed("shared", _name(place)))
	rojan.wildlife.handed_in.connect(func(_n: int) -> void:
		if _fed != _day():
			_fed = _day()
			deed("lodge"))
	for a in rojan.wildlife.animals:
		a.died.connect(_fell)
		a.taken.connect(func(an: RojanAnimal, _by: Node3D) -> void: _found(an))
	squad = RojanSquad.new().setup(rojan, roster)
	add_child(squad)
	var list := (HudParts.make("squad") as SquadList).setup(squad)
	rojan.minimap.get_parent().add_child(list)
	rojan.hud.director.adopt("squad", list)
	squad.changed.connect(rojan.hud.director.tell.bind("squad"))
	base = RojanBase.new().setup(rojan, roster)
	add_child(base)
	base.changed.connect(rojan._update_objective)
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


# --- the hunt (Hunting's rules) ----------------------------------------------

## An animal is down: what the player should not have shot costs them.
func _fell(a: RojanAnimal) -> void:
	if a.killer != rojan.player:
		return
	var season := str(rojan.land_now.get("name", "spring"))
	var bad := "young" if a.young else Hunting.wrong(a.species, season, a.attacked)
	if bad != "":
		deed(bad)
		rojan.hud.toast("A young one. It should have been left" if a.young else Hunting.why_not(a.species, season), 3.0)
	rojan.wildlife.journal.shot(a.blood_marks <= 1)
	if a.def.game and not a.young and not a.is_predator():
		_lying[a] = RojanTracks.now_hours()


## Taken: a wounded one that ran off and was followed is worth a word.
func _found(a: RojanAnimal) -> void:
	if _lying.has(a) and a.hurt_at != Vector3.INF and a.hurt_at.distance_to(a.global_position) > FOLLOWED:
		deed("found")
	_lying.erase(a)


func _process(delta: float) -> void:
	_look_t -= delta
	if _look_t > 0.0:
		return
	_look_t = 2.0
	var now := RojanTracks.now_hours()
	for a: Variant in _lying.keys():
		if not is_instance_valid(a) or now - float(_lying[a]) > LEFT_HOURS:
			_lying.erase(a)
			if is_instance_valid(a):
				deed("left")
				rojan.hud.toast("An animal you shot was left to lie", 3.0)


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
	return {"rep": rep.to_dict(), "roster": roster.to_dict()}


## Checks a saved commander (untrusted); null when any part is wrong.
static func parse(v: Variant) -> Variant:
	if typeof(v) != TYPE_DICTIONARY:
		return null
	var r: Variant = Reputation.parse((v as Dictionary).get("rep", {}))
	# saves from before the camp have no roster
	var people: Variant = Roster.parse((v as Dictionary).get("roster", {}))
	return null if r == null or people == null else {"rep": r, "roster": people}


func from_dict(clean: Dictionary) -> void:
	rep.from_dict(clean.rep)
	roster.from_dict(clean.roster)


# --- the people who follow (Roster) --------------------------------------------

## One of them fell: carried back to the camp, and the others feel it.
func hurt(id: String) -> void:
	_fell_in_fight = true
	roster.fell(id, RojanTracks.now_hours())
	deed("fallen", str(RecruitsRojan.PEOPLE[id].name))
	keep()


## A place was taken with the squad there.
func _led(_place: String) -> void:
	if roster.along.is_empty() or squad.near() == 0:
		_fell_in_fight = false
		return
	roster.all_feel(1, 8)
	if not _fell_in_fight:
		deed("led")
	_fell_in_fight = false


## Saves now, when the game is saved at all.
func keep() -> void:
	if rojan.saver:
		rojan.saver.save()
