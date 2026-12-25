class_name RojanChat
extends Node3D
## A word with anyone in a village (HostsRojan.VILLAGER): whoever stands
## nearest can be spoken to, and answers by the work in hand. Among friends
## they also say where the nearest militia is, and once in a while put
## something in your bag: grenades, and bread that mends a little. One
## talking point follows the player about, so a village of any size costs
## the same.
##
## Each player's own, like the friendships: nothing is sent in co-op, where
## the host counts health and so the bread is left out.

const REACH := 2.3
const EVERY := 0.2
const GIFT_EVERY := 300.0      ## seconds between two gifts
const BREAD := 30.0

var hosts: RojanHosts
var point: Interactable
var who: Node3D                ## whom it is with now
var place := ""
var gifts := 0
var _folk: RojanFolk
var _t := 0.0
var _gift_t := 0.0
var _said := {}                ## role -> how often asked, so the words change


func setup(h: RojanHosts) -> RojanChat:
	hosts = h
	name = "Chat"
	return self


func _ready() -> void:
	point = Interactable.create("Talk", 1.3)
	point.enabled = false
	add_child(point)
	point.interacted.connect(func(_p: Player) -> void: talk())


func _physics_process(delta: float) -> void:
	_gift_t = maxf(0.0, _gift_t - delta)
	_t -= delta
	if _t > 0.0 or (hosts.rojan.mission and hosts.rojan.mission.talking):
		return
	_t = EVERY
	find()


## Puts the talking point by the nearest villager within reach.
func find() -> void:
	who = null
	var p := hosts.rojan.player
	var near := REACH
	for f: Node in get_tree().get_nodes_in_group(&"rojan_ears"):
		var folk := f as RojanFolk
		if folk == null or not folk.visible or folk.frightened() \
				or Vector2(folk.position.x - p.global_position.x, folk.position.z - p.global_position.z).length() > RojanFolk.NEAR:
			continue
		for v in folk.people:
			var d := v.global_position.distance_to(p.global_position)
			if d < near and v.visible and not v.has_meta("back"):
				near = d
				who = v
				_folk = folk
	point.enabled = who != null and p.vehicle == null and not p.saddle.on
	if who:
		place = String(_folk.name).trim_prefix("Folk_")
		point.global_position = who.global_position


func role() -> String:
	if who == null:
		return ""
	return (who.get_meta("round") as RojanRound).role if who.has_meta("round") else "walk"


func talk() -> void:
	var m := hosts.rojan.mission
	if who == null or m == null or m.talking or hosts.rojan.is_down():
		return
	var with := who
	var r := role()
	var friend := hosts.with(place) == RojanHosts.FRIEND
	var n: int = _said.get(r, 0)
	_said[r] = n + 1
	var lines := HostsRojan.villager(r, n)
	if friend:
		var near := _nearest_militia()
		if near != "":
			lines.append(["Villager", HostsRojan.SEEN % near])
		if _gift_t <= 0.0 and _give():
			lines.append(["Villager", HostsRojan.GIFT])
	var yaw := with.rotation.y
	var to := hosts.rojan.player.global_position - with.global_position
	with.rotation.y = atan2(to.x, to.z) if r in ["walk", "", "buyer", "seller"] else yaw
	if with.has_meta("rest"):
		with.set_meta("rest", 3600.0)        # they stop for it
	await m.say(lines)
	if is_instance_valid(with):
		if with.has_meta("rest"):
			with.set_meta("rest", 1.0)
		with.rotation.y = yaw


## Where the nearest standing militia are from here, in plain words.
func _nearest_militia() -> String:
	var forces: RojanForces = hosts.rojan.forces
	if forces == null:
		return ""
	var at := hosts.rojan.player.global_position
	var best := Vector3.INF
	for s in forces.soldiers:
		if is_instance_valid(s) and s.side == "militia" and s.is_alive() and s.global_position.distance_to(at) < best.distance_to(at):
			best = s.global_position
	return "" if best == Vector3.INF else direction(best - at)


static func direction(d: Vector3) -> String:
	var a := rad_to_deg(atan2(d.x, -d.z))
	var names := ["north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west"]
	return names[posmod(roundi(a / 45.0), 8)]


## True when they had something to give that was wanted.
func _give() -> bool:
	var g: RojanGrenades = hosts.rojan.grenades
	var p := hosts.rojan.player
	var given := false
	if g and g.left < RojanGrenades.CARRIED:
		g.left = RojanGrenades.CARRIED
		g.changed.emit(g.left)
		given = true
	if not Net.active() and p.stats.health < p.stats.max_health:
		p.stats.health = minf(p.stats.max_health, p.stats.health + BREAD)
		given = true
	if given:
		gifts += 1
		_gift_t = GIFT_EVERY
	return given
