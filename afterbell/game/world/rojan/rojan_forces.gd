class_name RojanForces
extends Node3D
## Puts Rojan's soldiers in place (docs/ROJAN.md, Stage 2): the Varn
## Militia's squads at their outpost, stronghold, ridge and pass, and the
## Peshmerga at their base, checkpoint and village. Each squad's level
## rises the deeper it sits in militia ground. Soldiers further than
## ACTIVE metres from the focus sleep (no thinking, hidden), so the map's
## fifty-odd soldiers cost only the ones near the player.
##
## Placement is seeded by the place, so the same map has the same posts.

signal place_cleared(place: String)
signal soldier_fell(soldier: RojanSoldier)

## place -> squads: [side, role, level, count, patrol (bool)]
const SQUADS := {
	"peshmerga_base": [["peshmerga", "rifleman", "regular", 4, false], ["peshmerga", "rifleman", "regular", 2, true]],
	"valley_checkpoint": [["peshmerga", "rifleman", "regular", 3, false]],
	"old_village": [["peshmerga", "rifleman", "recruit", 3, false]],
	"militia_outpost": [["militia", "rifleman", "regular", 4, false], ["militia", "rifleman", "regular", 2, true]],
	"sniper_ridge": [["militia", "sniper", "veteran", 2, false], ["militia", "rifleman", "veteran", 1, false]],
	"militia_stronghold": [["militia", "rifleman", "veteran", 6, false], ["militia", "rifleman", "veteran", 3, true],
		["militia", "sniper", "elite", 2, false]],
	"high_pass": [["militia", "rifleman", "elite", 4, false], ["militia", "sniper", "elite", 1, false]],
	# beyond the old mountains (F113)
	"southern_camp": [["militia", "rifleman", "regular", 4, false], ["militia", "rifleman", "regular", 3, true]],
	"gorge_camp": [["militia", "rifleman", "regular", 4, false], ["militia", "rifleman", "veteran", 2, true]],
	"cliff_post": [["militia", "rifleman", "regular", 3, false], ["militia", "sniper", "veteran", 1, false]],
	"snow_camp": [["militia", "rifleman", "veteran", 5, false], ["militia", "sniper", "elite", 1, false]],
	"high_shelf": [["militia", "rifleman", "elite", 3, false], ["militia", "rifleman", "elite", 2, true]],
	# patrols on the roads and in the woods, all over the country (BEATS)
	"beat_east_bank": [["militia", "rifleman", "recruit", 3, true]],
	"beat_ridge_road": [["militia", "rifleman", "regular", 3, true]],
	"beat_north_wood": [["militia", "rifleman", "recruit", 3, true]],
	"beat_lodge_wood": [["militia", "rifleman", "regular", 3, true]],
	"beat_south_road": [["militia", "rifleman", "recruit", 3, true]],
	"beat_far_hills": [["militia", "rifleman", "regular", 4, true]],
	"beat_valley_head": [["militia", "rifleman", "regular", 3, true]],
	"beat_cliff_road": [["militia", "rifleman", "veteran", 3, true]],
}
## Where the patrols walk: no camp, no levelled ground, only a round of open
## country, well away from every village.
const BEATS := {
	"beat_east_bank": {"at": Vector2(600, 100), "radius": 60.0, "name": "East Bank Patrol"},
	"beat_ridge_road": {"at": Vector2(1120, -720), "radius": 70.0, "name": "Ridge Patrol"},
	"beat_north_wood": {"at": Vector2(-260, -900), "radius": 90.0, "name": "North Wood Patrol"},
	"beat_lodge_wood": {"at": Vector2(1250, 1400), "radius": 70.0, "name": "Lodge Wood Patrol"},
	"beat_south_road": {"at": Vector2(690, 1504), "radius": 80.0, "name": "South Road Patrol"},
	"beat_far_hills": {"at": Vector2(-560, 2120), "radius": 90.0, "name": "Far Hills Patrol"},
	"beat_valley_head": {"at": Vector2(-1800, -380), "radius": 60.0, "name": "Valley Patrol"},
	"beat_cliff_road": {"at": Vector2(1550, -30), "radius": 60.0, "name": "Cliff Road Patrol"},
}
## Places whose riflemen stand inside walls: the share of the radius they
## keep within (the Varn Stronghold's fort, RojanSettlements.FORT_HALF).
const INSIDE := {"militia_stronghold": 0.34}
const ACTIVE := 480.0
const CHECK_EVERY := 0.5
## Militia posts face where trouble comes from: the Peshmerga base.
const FRONT := Vector2(-1300.0, 900.0)

var terrain: RojanTerrain
var focus: Node3D
var soldiers: Array[RojanSoldier] = []
var _check := 0.0
var _cleared := {}
var _bags: Array[Node3D] = []
var _posts: Array[Dictionary] = []   ## how each of `soldiers` was made, to make it again


func build(t: RojanTerrain) -> void:
	terrain = t
	RojanSoldier.terrain = t
	for id: String in SQUADS:
		_place_squads(id)
		await LoadPacer.breathe()


## A post's middle, reach and name, whether it is a place or a patrol's round.
static func place_of(id: String) -> Dictionary:
	return BEATS[id] if BEATS.has(id) else RojanTerrain.PLACES[id]


func _place_squads(id: String) -> void:
	var place := place_of(id)
	var c: Vector2 = place.at
	var r: float = place.radius
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	var n := 0
	for sq: Array in SQUADS[id]:
		var side: String = sq[0]
		var role: String = sq[1]
		var level: String = sq[2]
		var count: int = sq[3]
		var walks: bool = sq[4]
		var toward := (FRONT - c).normalized() if side == "militia" else (Vector2(720, -280) - c).normalized()
		if toward.length() < 0.5:
			toward = Vector2(0, 1)
		var beat: Array[Vector3] = []
		if BEATS.has(id):
			beat = _route(c, r, rng)
		for k in count:
			n += 1
			# posts spread over the half of the ring that faces the front
			var ang := toward.angle() + rng.randf_range(-1.4, 1.4)
			var dist := r * (0.9 if role == "sniper" else rng.randf_range(0.35, 0.75))
			if INSIDE.has(id) and role != "sniper":
				dist = r * rng.randf_range(0.08, float(INSIDE[id]))
			var p2 := c + Vector2.from_angle(ang) * dist
			if not beat.is_empty():
				var way := Vector2(beat[1].x - beat[0].x, beat[1].z - beat[0].z).normalized()
				p2 = Vector2(beat[0].x, beat[0].z) - way * (k * 2.6) + Vector2(-way.y, way.x) * (0.8 if k % 2 == 0 else -0.8)
			var at := Vector3(p2.x, terrain.height(p2.x, p2.y), p2.y)
			var look := Vector3(toward.x, 0.0, toward.y).rotated(Vector3.UP, rng.randf_range(-0.5, 0.5))
			var post := {"id": "%s:%d" % [id, n], "place": id, "side": side, "role": role, "level": level,
				"at": at, "look": look, "seed": hash(id) + n, "patrol": [] as Array[Vector3]}
			if walks:
				# a patrol goes round together, one behind the other
				post.patrol = beat if not beat.is_empty() else _route(c, r * 0.8, rng)
			elif role == "sniper" or rng.randf() < 0.6:
				_sandbags(at, look, rng.randi())
			post.squad = _squad_size(id)
			_posts.append(post)
			soldiers.append(_man(post))


func _man(post: Dictionary) -> RojanSoldier:
	var s := RojanSoldier.new()
	s.setup(post.side, post.role, post.level, post.at, post.look, post.seed)
	s.place = post.place
	s.squad = post.squad
	s.patrol.assign(post.patrol)
	add_child(s)
	s.died.connect(_on_died)
	return s


static func _squad_size(id: String) -> int:
	var n := 0
	for sq: Array in SQUADS[id]:
		n += int(sq[3])
	return n


## The posts whose soldier is dead, for the save ("place:number").
func fallen() -> Array[String]:
	var out: Array[String] = []
	for i in soldiers.size():
		if not is_instance_valid(soldiers[i]) or not soldiers[i].is_alive():
			out.append(_posts[i].id)
	return out


## Takes up a save on a freshly built map: these posts are empty, quietly
## (nobody died just now, so nothing is announced).
func lay_down(ids: Array) -> void:
	for i in soldiers.size():
		if ids.has(_posts[i].id):
			soldiers[i].state = RojanSoldier.State.DEAD
			soldiers[i].queue_free()
	for id: String in SQUADS:
		if SQUADS[id][0][0] == "militia" and alive("militia", id) == 0:
			_cleared[id] = true


## A fresh squad at `place`, for an attack that failed: the dead are
## replaced and the living are back at their posts, whole and calm. Alone
## only: in co-op the clients' puppets would not follow.
func restore(place: String) -> void:
	for i in soldiers.size():
		if _posts[i].place != place:
			continue
		if is_instance_valid(soldiers[i]):
			soldiers[i].queue_free()
		soldiers[i] = _man(_posts[i])
	_cleared.erase(place)
	_check = 0.0


## A loop of four points round the place.
func _route(c: Vector2, r: float, rng: RandomNumberGenerator) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var start := rng.randf() * TAU
	for i in 4:
		var p := c + Vector2.from_angle(start + i * TAU / 4.0) * r * rng.randf_range(0.7, 1.0)
		out.append(Vector3(p.x, terrain.height(p.x, p.y), p.y))
	return out


func _sandbags(at: Vector3, look: Vector3, seed_value: int) -> void:
	var w := RojanKit.sandbag_wall(2.6, seed_value)
	var front := at + look.normalized() * 1.1
	front.y = terrain.height(front.x, front.z) - 0.05
	w.position = front
	w.rotation.y = atan2(look.x, look.z)
	add_child(w)
	_bags.append(w)


## Takes away cover that stands in a doorway (the houses are built later).
func open_doors(houses: Array[Node3D]) -> void:
	for h in houses:
		if not h.has_meta("door"):
			continue
		var door := h.to_global(h.get_meta("door"))
		for w: Node3D in _bags.duplicate():
			if w.global_position.distance_to(door) < 2.6:
				_bags.erase(w)
				w.queue_free()


func alive(side: String, place := "") -> int:
	var n := 0
	for s in soldiers:
		if is_instance_valid(s) and s.is_alive() and s.side == side and (place == "" or s.place == place):
			n += 1
	return n


func _on_died(s: RojanSoldier) -> void:
	soldier_fell.emit(s)
	if s.side == "militia" and not _cleared.has(s.place) and alive("militia", s.place) == 0:
		_cleared[s.place] = true
		place_cleared.emit(s.place)


func _process(delta: float) -> void:
	_check -= delta
	if _check > 0.0 or focus == null:
		return
	_check = CHECK_EVERY
	var f := focus.global_position
	for s in soldiers:
		if not is_instance_valid(s):
			continue
		var near := Vector2(s.global_position.x - f.x, s.global_position.z - f.z).length() < ACTIVE
		var mode := Node.PROCESS_MODE_INHERIT if near else Node.PROCESS_MODE_DISABLED
		if s.process_mode != mode:
			s.process_mode = mode
			s.visible = near
