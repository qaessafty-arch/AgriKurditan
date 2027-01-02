class_name RojanGuide
extends Node
## Whoever comes to a place for the first time is asked whether they want to
## know it (PlaceOffer). If so a drone shows it from the air while it is told
## what the place is, what is special there and what can be done
## (PlaceGuide, RojanFilm). The map's card asks the same of any place that
## was visited. With others nobody can be held still for a film: there the
## words come as notices.

const LOOK := 0.5
const STAY := 16.0             ## seconds the card waits for an answer

signal told(id: String)

var rojan: Rojan
var card: PlaceOffer
var here := ""                 ## the place we are in
var asked := ""                ## the place the card asks about; "" when it is down
var _t := 0.0
var _left := 0.0
var _answered := {}            ## not asked again on this visit to it


func setup(p_rojan: Rojan) -> RojanGuide:
	rojan = p_rojan
	name = "Guide"
	card = PlaceOffer.new().setup(self)
	rojan.minimap.get_parent().add_child(card)
	return self


## Whether the enemy holds it now.
func held(id: String) -> bool:
	return RojanTerrain.PLACES.has(id) and rojan.atlas.side_now(id) == "militia"


func _physics_process(delta: float) -> void:
	if asked != "":
		_left -= delta
		if _left <= 0.0 or here != asked or _elsewhere() or _busy():
			put_away()
	_t -= delta
	if _t > 0.0 or rojan.player == null:
		return
	_t = LOOK
	var g := rojan.player.global_position
	var now := PlaceGuide.at(Vector2(g.x, g.z))
	if now != here:
		here = now
		if asked != "":
			put_away()
		_answered.clear()
	if here != "" and asked == "" and not _answered.has(here) and not rojan.atlas.seen.is_told(here) and not _elsewhere() and _on_foot() and not _busy() and rojan.hud.middle_free() and not hunted():
		asked = here
		_left = STAY
		_answered[here] = true
		card.ask(PlaceGuide.name_of(here), PlaceGuide.to_do(here, held(here), rojan.saga != null))


## No moment to ask: a film, a talk, a wound, the story's own business.
func _elsewhere() -> bool:
	return rojan.is_down() or (rojan.mission and rojan.mission.talking) or (rojan.film and rojan.film.playing) or (rojan.saga and rojan.saga.busy) or not rojan.player.input_enabled


## The eye along the gun, or a fight going on: nothing may stand in the way.
func _busy() -> bool:
	return rojan.player.firearm.scoped or rojan.hud.director.fighting()


func _on_foot() -> bool:
	var p := rojan.player
	return p.vehicle == null and not p.saddle.on and not p.seat.on


## A soldier near by is after the player: nobody watches a film then.
func hunted() -> bool:
	var g := rojan.player.global_position
	return rojan.forces.soldiers.any(func(s: Variant) -> bool:      # a typed one stops at the first who was cleared away
		return is_instance_valid(s) and s.side == "militia" and s.state in [RojanSoldier.State.ALERT, RojanSoldier.State.FIGHT, RojanSoldier.State.SEARCH] and s.global_position.distance_to(g) < RojanAtlas.DANGER)


func put_away() -> void:
	if _busy():
		_answered.erase(asked)     # it was cut short, not answered
	asked = ""
	card.put_away()


## Why the place cannot be shown now, or "".
func refusal(id: String) -> String:
	if id not in PlaceGuide.all():
		return "Nothing is known of it"
	if id != "land" and not Demo.has_place(id):
		return Demo.FULL
	if not rojan.atlas.seen.has_been(id) and id not in ["land", here]:
		return "You have not been there yet"
	if _elsewhere():
		return "Not now"
	if not _on_foot():
		return "Stand on your own feet first"
	return "Not while you are being hunted" if hunted() else ""


## The answer yes: the drone goes up.
func show_place(id: String) -> bool:
	if refusal(id) != "":
		rojan.hud.toast(refusal(id), 2.4)
		return false
	put_away()
	rojan.atlas.seen.tell(id)
	if rojan.film == null or Net.active():
		var called := PlaceGuide.name_of(id)
		for line: String in [PlaceGuide.about(id), PlaceGuide.special(id).get_slice("\n", 0), PlaceGuide.to_do(id, held(id))]:
			Events.mission_notice.emit(called, line)
		told.emit(id)
		return true
	var hurt := func(_h: Hit) -> void: rojan.film.skip()
	rojan.player.combat.hurt.connect(hurt)
	await rojan.film.play(PlaceGuide.shots(id, rojan.terrain, held(id), rojan.saga != null))
	if not is_inside_tree():
		return true
	rojan.player.combat.hurt.disconnect(hurt)
	told.emit(id)
	if rojan.saver:
		rojan.saver.save()
	return true


func _unhandled_input(event: InputEvent) -> void:
	if asked != "" and event.is_action_pressed(InputActions.TOUR) and not event.is_echo():
		get_viewport().set_input_as_handled()
		show_place(asked)
