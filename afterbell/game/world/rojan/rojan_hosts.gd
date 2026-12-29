class_name RojanHosts
extends Node
## A host in each of the hamlets and villages (HostsRojan), and how the player
## stands with each community: a stranger, met, or a friend once game from
## a hunt has been shared there. A friend can rest until morning, which
## heals, and is warned and helped by everyone there (RojanChat). Nothing is asked for it: a guest does not pay.
##
## In co-op each Peshmerga player makes their own friends: nothing here is
## sent or trusted over the network. A bed is offered only to a lone player,
## since the hour and everyone's health are the host's.

signal changed
## Game was shared at `place`'s fire.
signal shared(place: String)

enum { STRANGER, MET, FRIEND }

const AT := Vector2(2.6, 1.6)          ## from the hamlet's centre, clear of well and fire
const MORNING := 7.0

var rojan: Rojan
var people := {}             ## place id -> RojanPerson
var tea: RojanTea
var chat: RojanChat
var standing := {}           ## place id -> MET or FRIEND


func setup(p_rojan: Rojan) -> RojanHosts:
	rojan = p_rojan
	name = "Hosts"
	return self


func _ready() -> void:
	var i := 0
	for id: String in RojanSettlements.HAMLET_IDS:
		var at := (RojanTerrain.PLACES[id].at as Vector2) + AT
		# men and women in turn: looks 0 and 1 of each community's clothes
		var p := RojanPerson.new().setup("host_" + id, rojan.terrain.ground(at), PI * 0.25, RojanRegions.dress(id), str(i % 2))
		rojan.add_child.call_deferred(p)
		p.talked.connect(func(_who: String) -> void: talk(id))
		people[id] = p
		i += 1
	var stall := rojan.settlements.find_child("MarketTalk", true, false) as Interactable
	tea = RojanTea.new().setup(self)
	add_child(tea)
	chat = RojanChat.new().setup(self)
	add_child(chat)
	if stall:
		stall.interacted.connect(func(_p: Node) -> void: _market(stall))
	for town: Interactable in rojan.settlements.find_children("TownTalk*", "", true, false):
		town.interacted.connect(func(_p: Node) -> void: _town(town))


func with(id: String) -> int:
	return int(standing.get(id, STRANGER))


func count(at_least: int) -> int:
	return standing.values().filter(func(s: int) -> bool: return s >= at_least).size()


## The HUD's line once the mission is behind you; "" when all are met.
func objective() -> String:
	var n := count(MET)
	var all := RojanSettlements.HAMLET_IDS.size()
	return "" if n >= all else "Meet the communities of Rojan: %d of %d" % [n, all]


## The nearest host not yet met; INF when there is none.
func target(from: Vector2) -> Vector2:
	var best := Vector2.INF
	for id: String in RojanSettlements.HAMLET_IDS:
		var at := (RojanTerrain.PLACES[id].at as Vector2) + AT
		if with(id) == STRANGER and (best == Vector2.INF or at.distance_to(from) < best.distance_to(from)):
			best = at
	return best


func talk(id: String) -> void:
	var m := rojan.mission
	if m == null or m.talking or rojan.is_down():
		return
	var host: RojanPerson = people[id]
	host.attend(rojan.player)
	if with(id) == FRIEND and Net.active():
		await m.say(HostsRojan.passing())
	elif with(id) == FRIEND:
		if (await m.say(HostsRojan.friend(id))).has("rest"):
			_rest()
	else:
		var lines: Array = HostsRojan.welcome(id) if with(id) == STRANGER else []
		var game := rojan.wildlife.next_share()
		lines += HostsRojan.offer(id, RojanAnimal.SPECIES[game].name.to_lower()) if game != "" else HostsRojan.passing()
		var folk := rojan.settlements.get_node_or_null("Folk_" + id) as RojanFolk
		if folk:
			folk.serve()     # tea for the guest
		var picked := await m.say(lines)
		standing[id] = maxi(with(id), MET)
		if picked.has("share") and rojan.wildlife.share(game):
			standing[id] = FRIEND
			rojan.hud.toast("You have friends at %s" % RojanTerrain.PLACES[id].name, 3.0)
			shared.emit(id)
		changed.emit()
	if is_instance_valid(host):
		host.attend(null)


## No longer a stranger at `id`.
func met(id: String) -> void:
	standing[id] = maxi(with(id), MET)
	changed.emit()


## A word with a seller at the market; nobody is there after dark.
func _market(stall: Interactable) -> void:
	var m := rojan.mission
	if m == null or m.talking or rojan.is_down() or not (stall.get_parent() as Node3D).visible:
		return
	await m.say(HostsRojan.market())


## The sellers of the town come from everywhere, and tell of what lies there:
## the two nearest places the player has not found are on their map after it.
func _town(stall: Interactable) -> void:
	var m := rojan.mission
	if m == null or m.talking or rojan.is_down() or not (stall.get_parent() as Node3D).visible:
		return
	if not (await m.say(HostsRojan.town())).has("ask"):
		return
	var at := Vector2(rojan.player.global_position.x, rojan.player.global_position.z)
	var told := untold(rojan.atlas, at)
	if told.is_empty():
		await m.say(HostsRojan.town_nothing())
		return
	for id: String in told:
		rojan.atlas.seen.hear(id)
	rojan.hud.toast("Marked on your map: %s" % ", ".join(told.map(func(id: String) -> String: return Lang.words(rojan.atlas.marks.all[id].name))), 4.0)


## The two nearest villages and places not found yet; never a militia post,
## which only the mission's people tell of.
static func untold(atlas: RojanAtlas, at: Vector2) -> Array:
	var left := atlas.marks.all.values().filter(func(x: Dictionary) -> bool:
		return bool(x.secret) and MapMarks.layer_of(x) in ["places", "nature"] and str(x.side) != "militia" and str(x.name) != "" and not atlas.seen.has_found(x.id))
	left.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return at.distance_to(a.at) < at.distance_to(b.at))
	return left.slice(0, 2).map(func(x: Dictionary) -> String: return x.id)


## Sleeps until morning: whole again, and the night is gone.
func _rest() -> void:
	var w := Campaign.world
	if float(w.hour) >= MORNING:
		w.day += 1
	w.hour = MORNING
	rojan.player.stats.health = rojan.player.stats.max_health
	rojan.hud.toast("Morning. You feel whole again", 3.0)
	changed.emit()


func to_dict() -> Dictionary:
	return standing.duplicate()


## Checks a saved standing (untrusted); null when any entry is wrong.
static func parse(v: Variant) -> Variant:
	if typeof(v) != TYPE_DICTIONARY:
		return null
	var out := {}
	for k: Variant in v:
		if not k in RojanSettlements.HAMLET_IDS or not typeof(v[k]) in [TYPE_INT, TYPE_FLOAT] or not float(v[k]) in [float(MET), float(FRIEND)]:
			return null
		out[k] = int(v[k])
	return out


func from_dict(clean: Dictionary) -> void:
	standing = clean.duplicate()
	changed.emit()
