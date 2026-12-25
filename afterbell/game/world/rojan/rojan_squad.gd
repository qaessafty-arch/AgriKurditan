class_name RojanSquad
extends Node
## The recruits who walk with the player (Roster.along): puts them on the
## map, keeps each one's place near the player, and passes on the one order a
## camp's squad knows: come along, or hold here. Alone only.

signal changed

## Where each walks: metres behind and beside the player.
const SPOTS := [Vector2(-2.2, 3.0), Vector2(2.4, 3.6), Vector2(-1.0, 6.0), Vector2(3.6, 6.8)]
const SETTLE := 3.2           ## the player has gone this far: new places
const LOST := 90.0            ## further than this, and unseen, they catch up at once
const BACK := 24.0            ## this far behind the player

var rojan: Rojan
var roster: Roster
var people := {}              ## id -> RojanFollower
var holding := false
var _anchor := Vector3.INF
var _way := Vector3.FORWARD
var _t := 0.0


func setup(p_rojan: Rojan, p_roster: Roster) -> RojanSquad:
	rojan = p_rojan
	roster = p_roster
	name = "Squad"
	return self


func _ready() -> void:
	roster.changed.connect(muster)
	roster.left.connect(func(_id: String, why: String) -> void: rojan.hud.toast(why, 3.5))


## Those who should be here are, and nobody else.
func muster() -> void:
	for id: String in people.keys():
		if not roster.along.has(id):
			var f: RojanFollower = people[id]
			people.erase(id)
			if is_instance_valid(f) and f.is_alive():
				f.queue_free()
	for id in roster.along:
		if not people.has(id):
			_bring(id)
	changed.emit()


func _bring(id: String) -> void:
	var at := _spot(people.size())
	var f := RojanFollower.new().enlist(id, rojan.player, rojan.terrain.ground(Vector2(at.x, at.z)), roster.level(id))
	f.holding = holding
	people[id] = f
	rojan.add_child(f)
	f.died.connect(func(_s: RojanSoldier) -> void:
		people.erase(id)
		get_tree().create_timer(6.0, false).timeout.connect(f.queue_free)
		rojan.hud.toast("%s is hurt and is carried back to the camp" % RecruitsRojan.PEOPLE[id].name, 4.0)
		rojan.commander.hurt(id))


func _spot(i: int) -> Vector3:
	var s: Vector2 = SPOTS[i % SPOTS.size()]
	var right := _way.cross(Vector3.UP).normalized()
	return rojan.player.global_position - _way * s.y + right * s.x


## How many are within call of the player.
func near() -> int:
	return people.values().filter(func(f: RojanFollower) -> bool: return is_instance_valid(f) and f.is_alive() and f.global_position.distance_to(rojan.player.global_position) < LOST).size()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(InputActions.ORDER) and not event.is_echo() and not people.is_empty() and rojan.player.input_enabled:
		order()
		get_viewport().set_input_as_handled()


## Come along, or hold here.
func order() -> void:
	if people.is_empty():
		return
	holding = not holding
	for id: String in people:
		var f: RojanFollower = people[id]
		f.holding = holding
		if holding:
			f.post = f.global_position
			f.post_dir = f.facing
	_anchor = Vector3.INF
	rojan.hud.toast("Your people hold here" if holding else "Your people come along", 2.0)
	changed.emit()


## What each does now, for the list on the screen.
func word(id: String) -> String:
	var f: RojanFollower = people.get(id)
	if f == null or not is_instance_valid(f):
		return ""
	if f.state in [RojanSoldier.State.FIGHT, RojanSoldier.State.RETREAT]:
		return "Fighting"
	if f.state in [RojanSoldier.State.ALERT, RojanSoldier.State.SEARCH]:
		return "Searching"
	return "Holding" if holding else "With you"


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0 or rojan.player == null or people.is_empty():
		return
	_t = 0.2
	if holding:
		return
	var p := rojan.player.global_position
	if rojan.player.vehicle or rojan.player.saddle.on:
		return     # they come up when the player gets down
	if _anchor == Vector3.INF or p.distance_to(_anchor) > SETTLE:
		var gone := p - _anchor if _anchor != Vector3.INF else rojan.player.facing
		gone.y = 0.0
		_way = gone.normalized() if gone.length() > 0.1 else _way
		_anchor = p
		var i := 0
		for id: String in people:
			var f: RojanFollower = people[id]
			var at := _spot(i)
			f.post = rojan.terrain.ground(Vector2(at.x, at.z))
			f.post_dir = _way
			i += 1
	var k := 0
	for id: String in people:
		var f: RojanFollower = people[id]
		if f.global_position.distance_to(p) > LOST and not _seen(f):
			var at := p - _way * BACK + _way.cross(Vector3.UP) * (k * 1.6 - 2.4)
			f.global_position = rojan.terrain.ground(Vector2(at.x, at.z))
		k += 1


func _seen(f: Node3D) -> bool:
	var cam := get_viewport().get_camera_3d()
	return cam != null and cam.is_position_in_frustum(f.global_position + Vector3.UP) and cam.global_position.distance_to(f.global_position) < 160.0
