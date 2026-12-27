class_name RojanRace
extends Node3D
## The horse race round Pasture Hamlet (F72): a course of gates that always
## stands there, somebody at the first of them to ride against, three rivals
## on horses like the player's own, a time to beat and goods for the first
## three home. With friends it is ridden together (RaceParty).

signal finished(place: int, seconds: float)

const FLAGS := [Color("8a3b2c"), Color("c9b88c"), Color("4a5a3a"), Color("3a4a63")]
const NAMES := ["Azad", "Dilan", "Rêber"]     ## who rides against you
const NERVES := [0.85, 0.55, 0.25]
const HORSE_NEAR := 45.0

var rojan: Rojan
var gates: Array[Dictionary] = []
var rivals: Array[RaceHorse] = []
var state := ""                 ## "", "call" (co-op), "lining", "ready", "on"
var ours := false               ## this player rides in it
var others := {}                ## friends in it: peer -> {next, laps, was, done_at}
var home_at := 0.0              ## when this player came home
var party: RaceParty            ## co-op only
var best := 0.0
var won := 0
var next := 1
var laps := 0
var seconds := 0.0
var starter: RojanPerson
var card: RaceCard
var _was := Vector2.ZERO
var _count := 0.0
var _home_first := 0.0
var ended := ""                 ## why the last one was called off
var _names := {}


func setup(p_rojan: Rojan) -> RojanRace:
	rojan = p_rojan
	name = "Race"
	return self


func _ready() -> void:
	gates = RaceRules.course(rojan.terrain)
	for i in gates.size():
		add_child(_gate(i))
	var g := gates[0]
	var side := (g.way as Vector2).orthogonal()
	var at: Vector2 = (g.at as Vector2) + side * (RaceRules.WIDE * 0.5 + 2.2) - (g.way as Vector2) * 1.5
	starter = RojanPerson.new().setup("race_starter", rojan.terrain.ground(at), atan2(-side.x, -side.y), RojanRegions.dress("pasture_hamlet"), "1")
	starter.talked.connect(func(_id: String) -> void: talk())
	add_child(starter)
	card = RaceCard.new().setup(self)
	rojan.minimap.get_parent().add_child(card)


## Two poles with strips of cloth, a rope between them hung with more.
func _gate(i: int) -> MeshInstance3D:
	var g := gates[i]
	var side := (g.way as Vector2).orthogonal() * RaceRules.WIDE * 0.5
	var mid: Vector2 = g.at
	var y := rojan.terrain.height(mid.x, mid.y)
	var w := RojanWares.new(900 + i)
	var tops: Array[Vector3] = []
	for s: float in [-1.0, 1.0]:
		var p := mid + side * s
		var foot := Vector3(side.x * s, rojan.terrain.height(p.x, p.y) - y, side.y * s)
		w.wood.box("wood", foot + Vector3.UP * 1.9, Vector3(0.11, 4.3, 0.11), w.rng.randf())
		for k in 7:       # stones that hold it
			var a := TAU * k / 7.0
			var r := w.rng.randf_range(0.2, 0.32)
			w.wood.box("stone", foot + Vector3(cos(a) * 0.24, 0.06, sin(a) * 0.24), Vector3(r, r * 0.7, r), a)
		var way := Vector3(g.way.x, 0.0, g.way.y)
		var top := foot + Vector3.UP * 3.9
		w.awning(top, top + way * 1.3 + Vector3.DOWN * 0.18, top + way * 1.25 + Vector3.DOWN * 0.72, top + Vector3.DOWN * 0.5, FLAGS[i % 4])
		tops.append(top)
	var was := tops[0]
	for k in range(1, 13):
		var u := k / 12.0
		var p := tops[0].lerp(tops[1], u) + Vector3.DOWN * 0.7 * sin(u * PI)
		w._bar(was, p, 0.009, HomesteadThings.ROPE)
		if k < 12:
			var x := (tops[1] - tops[0]).normalized() * 0.16
			var low := p + Vector3.DOWN * w.rng.randf_range(0.34, 0.5)
			w._tri(p - x, p + x, low, FLAGS[k % 4])
			w._tri(p + x, p - x, low, FLAGS[k % 4])
		was = p
	var mi := w.node("Gate%d" % i)
	mi.position = Vector3(mid.x, y, mid.y)
	mi.visibility_range_end = 320.0
	return mi


# --- before ------------------------------------------------------------------------------

func talk() -> void:
	var m := rojan.mission
	if m == null or m.talking or rojan.is_down() or rojan.player.hold_mode != "":
		return
	if state != "" and not (state == "call" and not party.slots.has(Net.my_id())):
		return
	starter.attend(rojan.player)
	var record := "Nobody has your name here yet." if best <= 0.0 else "Your best is %s." % RaceRules.clock(best)
	var waiting := "Three are waiting for a fourth. Will you ride?" if state == "" else "They are getting ready. Will you ride with them?"
	var picked := await m.say([["Race starter", "Through every gate, once round the hamlet, home between these two poles. %s" % record],
		{"speaker": "Race starter", "text": waiting, "choices": [{"id": "ride", "text": "I will ride"}, {"id": "no", "text": "Not now"}]}])
	if is_instance_valid(starter):
		starter.attend(null)
	if picked.has("ride"):
		if party:
			party.join()
		else:
			ready_up()


## Everyone to the line, the player on the nearest horse of theirs, or on
## one that is brought up.
func ready_up() -> bool:
	if state != "" or fit_horse() == null:
		return false
	state = "lining"
	reset()
	fill_line([1])
	if not await take_place(1):
		off()
		return false
	set_off(3.0 + PlayerSaddle.UP_TIME)
	return true


## The player's horse, or null (and they are told) when it cannot race.
func fit_horse() -> RojanHorse:
	var horse := _horse()
	if horse == null:
		rojan.hud.toast("Your horse is not fit to race. Let it rest first", 3.0)
	return horse


## A new race: nobody has gone anywhere.
func reset() -> void:
	ended = ""
	next = 1
	laps = 0
	seconds = 0.0
	home_at = 0.0
	ours = false
	others.clear()
	_home_first = 0.0
	_clear_rivals()


## Where place `slot` at the line is.
func spot(slot: int) -> Vector2:
	var way: Vector2 = gates[0].way
	return (gates[0].at as Vector2) + way.orthogonal() * (slot - 1.5) * 2.1 - way * 7.0


func _line_yaw() -> float:
	return atan2(gates[0].way.x, gates[0].way.y)


## The hamlet's riders on the places nobody took. `puppets`: on a friend's
## machine, moved by the host's word.
func fill_line(taken: Array, puppets := false) -> void:
	_clear_rivals()
	for i in RaceRules.RIVALS + 1:
		if taken.has(i):
			continue
		var r := RaceHorse.new()
		var n := rivals.size()
		r.coat = ["Grey", "Chestnut", "Black"][n]
		r.kind = "rival"
		r.puppet = puppets
		r.name = "Rival%d" % n
		add_child(r)
		r.give_rider(["villager_west", "villager_west", "villager"][n], n + 2)
		_stand(r, spot(i), _line_yaw())
		r.gates = gates
		r.nerve = NERVES[n]
		r.line = (i - 1.5) * 1.7
		_names[r] = NAMES[n]
		rivals.append(r)


## This player to place `slot`, in the saddle.
func take_place(slot: int) -> bool:
	var horse := _horse()
	if horse == null:
		return false
	var p := rojan.player
	p.teleport_to(rojan.terrain.ground(spot(slot)))     # off whatever they ride
	_stand(horse, spot(slot), _line_yaw())
	p.teleport_to(horse.beside(1))
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not p.saddle.get_on(horse):
		return false
	rojan.rig.yaw = _line_yaw() + PI
	ours = true
	return true


func set_off(count: float) -> void:
	state = "ready"
	_count = count


func _horse() -> RojanHorse:
	var here := rojan.player.global_position
	var near: RojanHorse = rojan.rides.horse
	for h: RojanHorse in rojan.rides.kept:
		if h.global_position.distance_to(here) < minf(HORSE_NEAR, near.global_position.distance_to(here)):
			near = h
	if not near.is_alive() or near.down_t > 0.0:
		return null
	near.stamina = near.max_stamina
	return near


func _stand(h: RojanHorse, p: Vector2, yaw: float) -> void:
	h.coming = false
	h.speed = 0.0
	h.global_position = rojan.terrain.ground(p)
	h.yaw = yaw
	h.reset_physics_interpolation()


# --- on the way -----------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if state in ["", "call"]:
		if not rivals.is_empty() and rivals[0].global_position.distance_to(rojan.player.global_position) > 170.0:
			_clear_rivals()
		return
	var saddle := rojan.player.saddle
	var here := _was
	if saddle.on:
		here = Vector2(saddle.mount.global_position.x, saddle.mount.global_position.z)
	if party and party.mirror():
		if ours and state != "on" and saddle.on:
			saddle.mount.speed = 0.0
		if state == "on":
			seconds += delta          # between two words of the host
		_was = here
		return
	if state == "lining":
		return       # everyone is being led up; nobody has left yet
	if ours and (not saddle.on or rojan.is_down()):
		leave("You left the race")
		if state == "":
			return
	if state == "ready":
		var last := ceili(_count)
		_count -= delta
		_tick(last)
		if _count > 0.0:
			if ours:
				saddle.mount.speed = 0.0     # nobody leaves the line early
			_was = here
			return
		_start()
		for r in rivals:
			r.racing = true
	seconds += delta
	_rivals()
	if party:
		party.judge(delta)
		if state == "":
			return
	if ours:
		if RaceRules.passed(gates[next], _was, here):
			Sfx.play_ui(&"pickup", -10.0)
			next = (next + 1) % gates.size()
			if next == 1:
				laps += 1
				if laps >= RaceRules.LAPS:
					_finish()
					return
		_was = here
		if off_course(here, next) > RaceRules.OUT:
			leave("Too far off the course")
	if state != "" and _home_first > 0.0 and seconds - _home_first > RaceRules.GRACE:
		if party:
			party.call_in()
		if ours:
			leave("The race is over. They went home without you")


func _tick(last: int) -> void:
	if ours and _count < 3.0 and ceili(_count) != last and _count > 0.0:
		Sfx.play_ui(&"ui_click", -8.0)


func _start() -> void:
	state = "on"
	Sfx.play_at(&"whistle", starter.global_position + Vector3.UP * 1.6, 0.0)


## A friend's machine: how it stands, in the host's words (RaceParty.unpack).
func told(d: Dictionary) -> void:
	others.clear()
	for id: int in d.people:
		var o: Dictionary = d.people[id]
		if id != Net.my_id():
			var r: RemotePlayer = party.net.remotes.get(id)
			o.was = Vector2(r.global_position.x, r.global_position.z) if r else (gates[o.next].at as Vector2)
			others[id] = o
		elif ours:
			if o.next != next and state == "on":
				Sfx.play_ui(&"pickup", -10.0)
			next = o.next
			laps = o.laps
	if state == "ready":
		var last := ceili(_count)
		_count = d.clock
		_tick(last)
	elif state == "on":
		if seconds <= 0.0 and float(d.clock) < 2.0:
			_start()
		seconds = d.clock
	for i in mini(rivals.size(), (d.rivals as Array).size()):
		var n: PackedFloat32Array = d.rivals[i]
		rivals[i].net_update(Vector3(n[0], n[1], n[2]), n[3], clampf(n[4], -1.2, 1.2), clampf(n[5], -1.0, 1.0), "leap" if n[7] > 0.5 else "ground", clampf(n[6], -3.0, 25.0))
		rivals[i].next = int(n[8])
		rivals[i].laps = int(n[9])
		rivals[i].done_at = n[10]


func _rivals() -> void:
	var lead := maxf(mine(), 0.0) if ours else 0.0
	for o: Dictionary in others.values():
		lead = maxf(lead, _friend(o))
	for r in rivals:
		lead = maxf(lead, _of(r))
	for r in rivals:
		r.behind = lead - _of(r)
		if r.done_at <= 0.0 and r.laps >= RaceRules.LAPS:
			r.done_at = seconds
			r.racing = false
			if _home_first <= 0.0:
				_home_first = seconds


func _of(r: RaceHorse) -> float:
	if r.done_at > 0.0:
		return RaceRules.LAPS * gates.size() + 100.0 - r.done_at * 0.001
	return RaceRules.along(gates, r.next, r.laps, Vector2(r.global_position.x, r.global_position.z))


func _friend(o: Dictionary) -> float:
	if float(o.done_at) > 0.0:
		return RaceRules.LAPS * gates.size() + 100.0 - float(o.done_at) * 0.001
	return RaceRules.along(gates, o.next, o.laps, o.was if o.was != Vector2.INF else gates[0].at)


func mine() -> float:
	return RaceRules.along(gates, next, laps, _was)


## 1 for the first.
func place() -> int:
	return RaceRules.standing(rivals.map(_of) + others.values().map(_friend), mine())


## How many ride.
func field() -> int:
	return rivals.size() + others.size() + 1


## How far from the straight way between the last gate and `to`.
func off_course(p: Vector2, to: int) -> float:
	return Geometry2D.get_closest_point_to_segment(p, gates[posmod(to - 1, gates.size())].at, gates[to].at).distance_to(p)


## How many are home, whoever has just come among them.
func came_home() -> int:
	return rivals.filter(func(r: RaceHorse) -> bool: return r.done_at > 0.0).size() \
			+ others.values().filter(func(o: Dictionary) -> bool: return float(o.done_at) > 0.0).size() + int(home_at > 0.0)


## Writes a finish down, and its goods into the land's store. True for a new
## best time.
func written(came: int, secs: float) -> bool:
	if _home_first <= 0.0:
		_home_first = secs
	var record := best <= 0.0 or secs < best
	if record:
		best = secs
	if came == 1:
		won += 1
		if rojan.market:
			rojan.market.earn(Purse.EARNED.race, "The race")
	if rojan.land:
		HomesteadRules.gain(rojan.land.goods, RaceRules.prize(came))
		rojan.land.changed.emit()
	return record


func _finish() -> void:
	home_at = seconds
	var came := came_home()
	home(came, seconds, written(came, seconds))
	if rojan.saver:
		rojan.saver.save()


## This player is home.
func home(came: int, secs: float, record: bool) -> void:
	var got := RaceRules.prize(came)
	var text := "%s home in %s" % [["First", "Second", "Third", "Last"][came - 1], RaceRules.clock(secs)]
	if record:
		text += "\nYour best time" if party == null else "\nThe best time yet"
	if not got.is_empty():
		text += "\n+%s" % HomesteadRules.words(got)
	Sfx.play_ui(&"unlock" if came < 4 else &"ui_click", -4.0)
	rojan.hud.toast(text, 6.0)
	_done()
	finished.emit(came, secs)


## Out of it before the end.
func leave(why: String) -> void:
	ended = why
	rojan.hud.toast(why, 3.0)
	if party:
		party.slots.erase(Net.my_id())
	_done()


func _done() -> void:
	ours = false
	rojan.minimap.race = Vector2.INF
	if party == null or (not party.mirror() and not party.riding()):
		off()


func off() -> void:
	state = ""
	ours = false
	rojan.minimap.race = Vector2.INF
	for r in rivals:
		r.racing = false


func _clear_rivals() -> void:
	for r in rivals:
		r.queue_free()
	rivals.clear()
	_names.clear()


func to_dict() -> Dictionary:
	return {"best": best, "won": won}


func from_dict(d: Dictionary) -> void:
	best = d.best
	won = d.won
