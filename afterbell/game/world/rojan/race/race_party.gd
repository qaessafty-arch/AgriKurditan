class_name RaceParty
extends Node
## The horse race with friends (F74). Whoever speaks to the starter first
## calls the others, who have a little while to come and join; the free places
## at the line go to the hamlet's riders. The host runs it: it moves those
## riders, judges everybody's gates from where it sees them, gives the places,
## and tells the others how things stand. Peshmerga friends only.

const CALL := 15.0              ## seconds the others have to join
const WAIT := 10.0              ## and to be in the saddle at the line
const COUNT := 4.0
const HZ := 10.0
const REACH := 6.0              ## metres from the starter to ask
const OFF := 2.5                ## seconds out of the saddle before it counts
const SEATS := [1, 2, 0, 3]     ## places at the line, in the order people join
const STATES := ["", "call", "lining", "ready", "on"]
enum Word { CALLED, OUT, OFF_COURSE, OVER, HOME, RECORD }

var net: RojanNet
var race: RojanRace
var slots := {}                ## who rides (peer id) -> their place at the line
var clock := 0.0               ## of the call, then of the line
var _said := 0.0
var _after := 0.0
var _lost := {}                ## friend -> seconds out of the saddle
var _taking := false


func setup(p_net: RojanNet) -> RaceParty:
	net = p_net
	race = p_net.rojan.get(&"race")
	name = "RaceParty"
	return self


func _ready() -> void:
	race.party = self


func mirror() -> bool:
	return Net.is_client()


## This player speaks to the starter and will ride.
func join() -> void:
	if race.fit_horse() == null:
		return
	if mirror():
		Net.request_race()
	else:
		enter(Net.my_id())


# --- the host's part -------------------------------------------------------------------

## A friend asks to ride. Believed only for a living Peshmerga at the starter.
func apply(peer: int) -> bool:
	var r: RemotePlayer = net.remotes.get(peer)
	var at: Variant = Net.peers.get(peer, {}).get("pos")
	if r == null or not r.is_alive() or r.team != &"player" or not at is Vector3 or (at as Vector3).distance_to(race.starter.global_position) > REACH:
		return false
	return enter(peer)


func enter(who: int) -> bool:
	if not race.state in ["", "call"] or slots.has(who) and race.state == "call" or (race.state == "call" and slots.size() >= SEATS.size()):
		return false
	if race.state == "":
		slots.clear()
		clock = CALL
		race.state = "call"
	slots[who] = SEATS[slots.size()]
	for id: int in net.remotes:
		if id != who and Net.side_of(id) == "peshmerga":
			Net.send_race_word(id, Word.CALLED, who)
	if who != Net.my_id():
		_called(who)
	if slots.size() > net.remotes.values().filter(func(r: RemotePlayer) -> bool: return r.team == &"player").size():
		clock = minf(clock, 2.0)      # everybody is in
	return true


func _physics_process(delta: float) -> void:
	if not Net.active() or mirror():
		return
	for id: int in slots.keys():
		if id != Net.my_id() and not net.remotes.has(id):
			_leave(id)
	match race.state:
		"call":
			clock -= delta
			if slots.is_empty():
				race.state = ""
			elif clock <= 0.0:
				_line_up()
		"lining":
			clock -= delta
			_wait_for_all()
	_after = 1.5 if race.state != "" else _after - delta
	_said -= delta
	if _said <= 0.0 and _after > 0.0 and not Net.peers.is_empty():
		_said = 1.0 / HZ
		var p := pack(race, slots, clock)
		Net.send_race(p[0], p[1])


func _line_up() -> void:
	race.state = "lining"
	clock = WAIT
	race.reset()
	race.fill_line(slots.values())
	for id: int in slots:
		if id != Net.my_id():
			race.others[id] = {"next": 1, "laps": 0, "was": Vector2.INF, "done_at": 0.0}
	if slots.has(Net.my_id()):
		_taking = true
		var on := await race.take_place(slots[Net.my_id()])
		_taking = false
		if not on:
			slots.erase(Net.my_id())


## Off once every friend is seen on a horse at their place; who is not there
## in time stays behind.
func _wait_for_all() -> void:
	if _taking:
		return
	var late := race.others.keys().filter(func(id: int) -> bool: return not at_line(id))
	if not late.is_empty() and clock > 0.0:
		return
	for id: int in late:
		_out(id, Word.OUT)
	if race.others.is_empty() and not race.ours:
		race.off()
		return
	race.set_off(COUNT)


func _seen(id: int) -> Vector2:
	var at: Variant = Net.peers.get(id, {}).get("pos")
	return Vector2(at.x, at.z) if at is Vector3 else Vector2.INF


func _rides(id: int) -> bool:
	var r: RemotePlayer = net.remotes.get(id)
	return r != null and r.is_alive() and r.ride.kind.begins_with("horse")


func at_line(id: int) -> bool:
	return _rides(id) and _seen(id).distance_to(race.spot(slots[id])) < 7.0


## Each friend's way round, from where the host sees them.
func judge(delta: float) -> void:
	for id: int in race.others.keys():
		var o: Dictionary = race.others[id]
		if float(o.done_at) > 0.0:
			continue
		_lost[id] = 0.0 if _rides(id) else float(_lost.get(id, 0.0)) + delta
		if float(_lost[id]) > OFF:
			_out(id, Word.OUT)
			continue
		var here := _seen(id)
		if here == Vector2.INF:
			continue
		var was: Vector2 = o.was if o.was != Vector2.INF else here
		o.was = here
		if RaceRules.passed(race.gates[o.next], was, here):
			o.next = (int(o.next) + 1) % race.gates.size()
			if o.next == 1:
				o.laps = int(o.laps) + 1
				if o.laps >= RaceRules.LAPS:
					o.done_at = race.seconds
					var came := race.came_home()
					var record := race.written(came, race.seconds)
					Net.send_race_word(id, Word.RECORD if record else Word.HOME, came, race.seconds)
					continue
		if race.off_course(here, o.next) > RaceRules.OUT:
			_out(id, Word.OFF_COURSE)
	if race.state == "on" and not race.ours and not riding():
		race.off()


func call_in() -> void:
	for id: int in race.others.keys():
		if float(race.others[id].done_at) <= 0.0:
			_out(id, Word.OVER)


func riding() -> bool:
	return race.others.values().any(func(o: Dictionary) -> bool: return float(o.done_at) <= 0.0)


func _out(id: int, why: Word) -> void:
	if net.remotes.has(id):
		Net.send_race_word(id, why)
	_leave(id)


func _leave(id: int) -> void:
	slots.erase(id)
	_lost.erase(id)
	race.others.erase(id)
	if race.state == "on" and not race.ours and not riding():
		race.off()


# --- the word ----------------------------------------------------------------------------

const PER_RIDER := 11

## How the race stands: [who, nums]. who: the state, how many ride, then for
## each their id, place at the line, next gate and laps. nums: the clock, each
## one's time home, then PER_RIDER for each of the hamlet's riders.
static func pack(r: RojanRace, p_slots: Dictionary, p_clock: float) -> Array:
	var who := PackedInt32Array([STATES.find(r.state), p_slots.size()])
	var nums := PackedFloat32Array([r._count if r.state == "ready" else (r.seconds if r.state == "on" else p_clock)])
	for id: int in p_slots:
		var o: Dictionary = r.others.get(id, {"next": r.next, "laps": r.laps, "done_at": r.home_at})
		who.append_array(PackedInt32Array([id, p_slots[id], o.next, o.laps]))
		nums.append(o.done_at)
	for h in r.rivals:
		var at := h.global_position
		nums.append_array(PackedFloat32Array([at.x, at.y, at.z, h.yaw, h.pitch, h.roll, h.speed, 1.0 if h.phase == "leap" else 0.0, h.next, h.laps, h.done_at]))
	return [who, nums]


## The same read back, or {} when it makes no sense.
static func unpack(who: PackedInt32Array, nums: PackedFloat32Array) -> Dictionary:
	if who.size() < 2 or who[0] < 0 or who[0] >= STATES.size() or who[1] < 0 or who[1] > SEATS.size() or who.size() != 2 + who[1] * 4:
		return {}
	var left := nums.size() - 1 - who[1]
	if left < 0 or left % PER_RIDER != 0 or left / PER_RIDER > SEATS.size():
		return {}
	for n in nums:
		if not is_finite(n):
			return {}
	var out := {"state": STATES[who[0]], "clock": nums[0], "people": {}, "rivals": []}
	for i in who[1]:
		var k := 2 + i * 4
		if who[k + 1] < 0 or who[k + 1] >= SEATS.size() or who[k + 2] < 0 or who[k + 2] >= RaceRules.GATES or who[k + 3] < 0 or who[k + 3] > RaceRules.LAPS:
			return {}
		out.people[who[k]] = {"slot": who[k + 1], "next": who[k + 2], "laps": who[k + 3], "done_at": nums[1 + i]}
	for i in left / PER_RIDER:
		var k := 1 + who[1] + i * PER_RIDER
		if nums[k + 8] < 0.0 or nums[k + 8] >= RaceRules.GATES or not RojanMarks.on_map(Vector2(nums[k], nums[k + 2])):
			return {}
		out.rivals.append(nums.slice(k, k + PER_RIDER))
	return out


# --- a friend's part ---------------------------------------------------------------------

func on_race(who: PackedInt32Array, nums: PackedFloat32Array) -> void:
	if not mirror():
		return
	var d := unpack(who, nums)
	if d.is_empty():
		return
	var was := race.state
	slots = {}
	for id: int in d.people:
		slots[id] = d.people[id].slot
	race.state = d.state
	clock = d.clock
	if race.state == "lining" and was != "lining":
		race.reset()
		race.fill_line(slots.values(), true)
		if slots.has(Net.my_id()):
			race.take_place(slots[Net.my_id()])
	elif race.rivals.size() != (d.rivals as Array).size() and race.state in ["ready", "on"]:
		race.fill_line(slots.values(), true)     # we came upon it half way
	race.told(d)
	if race.state == "" and race.ours:
		race.off()


func on_word(word: int, place: int, seconds: float) -> void:
	if not mirror() or not is_finite(seconds):
		return
	match word:
		Word.CALLED: _called(place)
		Word.OUT: race.leave("You left the race")
		Word.OFF_COURSE: race.leave("Too far off the course")
		Word.OVER: race.leave("The race is over. They went home without you")
		Word.HOME, Word.RECORD: race.home(clampi(place, 1, SEATS.size()), clampf(seconds, 0.0, 3600.0), word == Word.RECORD)


func _called(who: int) -> void:
	race.rojan.hud.toast("%s will ride the horse race. Speak to the race starter to join" % str(Net.peers.get(who, {}).get("name", "")), 5.0)
