class_name RojanNet
extends NetWorld
## Co-op on the Rojan map (docs/ROJAN.md, Stage 4). NetWorld
## already carries the players (state, puppets, the party panel, damage
## from the host); this adds Rojan's own share:
##
## - Soldiers run on the host only. Each client builds the same soldiers
##   (placement is seeded) and turns them into puppets moved by the host's
##   snapshots, 10 a second; their shots are drawn from the host's word.
## - Sides: each player takes Peshmerga or the Varn Militia (chosen in the
##   co-op menu). Soldiers fight the players of the other side, and
##   players of different sides can shoot each other. Same side: no
##   friendly fire.
## - Every round a client lands is checked by the host for that gun:
##   its range from the shooter, its rate of fire and its damage ceiling
##   (Net._request_gun_shot), then applied on the host, which owns the
##   soldiers and passes a player's damage to that player.
## - Missions are the host's (RojanMission). A client asks for a step it
##   has taken; the host checks its side and that it stands there. The host
##   sends where the missions stand at each step and every few seconds, for
##   whoever has just arrived.
## - The horse, the giant eagle and the off-roader at the base are each
##   player's own too; the others see one while it is ridden (RemoteRide).
## - A friend's vehicle takes passengers; the host gives the seats (RojanSeats).
## - Each player's mark on the map is shown to their own side (RojanMarks).
## - The land above Pasture Hamlet is the host's, and friends work on it
##   (HomesteadNet); the horse race is ridden together (RaceParty). Both the
##   Peshmerga's, like the missions.
## - Wild animals are each player's own: they
##   are not sent over the network.

const SOLDIER_HZ := 10.0
const MISSION_EVERY := 3.0

var rojan: Node
var _soldier_t := 0.0
var _mission_t := 0.0
const SENT := 560.0            ## a soldier this near a player is sent every time
const SHARES := 10             ## of the others, one in so many
var _turn := 0
var shots_drawn := 0          ## client: soldiers' rounds drawn from the host's word (tests)
var grenades_drawn := 0
var grenades_taken := 0        # friends' grenades the host let through (tests)
var _low_t := 0.0
var _low_said := 0
var seats: RojanSeats
var marks: RojanMarks
var homestead: HomesteadNet
var race: RaceParty


func setup(p_rojan: Node) -> NetWorld:
	rojan = p_rojan
	region = p_rojan
	region_id = Net.ROJAN
	name = "NetWorld"
	return self


func _ready() -> void:
	super._ready()
	seats = RojanSeats.new().setup(self)
	add_child(seats)
	marks = RojanMarks.new().setup(self)
	add_child(marks)
	if rojan.get(&"land"):
		homestead = HomesteadNet.new().setup(self)
		add_child(homestead)
	if rojan.get(&"race"):
		race = RaceParty.new().setup(self)
		add_child(race)
	var mine: RojanGrenades = rojan.get(&"grenades")
	if mine:
		mine.thrown.connect(func(from: Vector3, vel: Vector3) -> void:
			if not Net.active():
				return
			if Net.is_host():
				Net.send_grenade(-1, from, vel)
			else:
				Net.request_grenade(from, vel))
	var forces: RojanForces = rojan.get(&"forces")
	if Net.is_host():
		Net.region_id = Net.ROJAN
		for i in forces.soldiers.size():
			var s := forces.soldiers[i]
			s.fired.connect(func(_s: RojanSoldier, from: Vector3, to: Vector3) -> void:
				if Net.active() and not Net.peers.is_empty():
					Net.send_soldier_shot(i, from, to))
			s.threw.connect(func(_s: RojanSoldier, from: Vector3, vel: Vector3) -> void:
				if Net.active():
					Net.send_grenade(i, from, vel))
		var mission: RojanMission = rojan.get(&"mission")
		mission.changed.connect(func() -> void: _mission_t = 0.0)
		# the friends follow the host onto the map
		Net.go_region(Net.ROJAN)
	else:
		for s in forces.soldiers:
			s.puppet = true
		RojanSoldier.net_hit_hook = _forward_soldier_hit
		RemotePlayer.net_hit_hook = _forward_player_hit


## What we ride goes out as ours, like our own position; nothing when on foot.
func _send_mount(player: Player) -> void:
	var m := player.saddle.mount if player.saddle.on else null
	if m:
		_mount_quiet_t = 0.0
		Net.send_mount(m.kind, m.phase, m.global_position, m.yaw, m.pitch, m.roll)
	elif player.vehicle is Offroader:
		_mount_quiet_t = 0.0
		var e := player.vehicle.global_basis.orthonormalized().get_euler()
		Net.send_mount(player.vehicle.kind, "drive", player.vehicle.global_position, e.y, e.x, e.z)
	else:
		super._send_mount(player)


## Crouched or flat: said when it changes, and now and then for whoever
## joined since.
func _tell_low(delta: float) -> void:
	var player: Player = rojan.get(&"player")
	if player == null or not Net.active():
		return
	_low_t -= delta
	var now := player.low.level()
	if now != _low_said or (_low_t <= 0.0 and now > 0):
		_low_said = now
		_low_t = 4.0
		Net.send_action(StringName(RemotePlayer.LOW_WORD + str(now)), 1.0)


func _exit_tree() -> void:
	super._exit_tree()
	RojanSoldier.net_hit_hook = Callable()
	RemotePlayer.net_hit_hook = Callable()


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_tell_low(delta)
	if not Net.active() or not Net.is_host():
		return
	_soldier_t -= delta
	if _soldier_t <= 0.0:
		_soldier_t = 1.0 / SOLDIER_HZ
		if not Net.peers.is_empty():
			Net.send_soldiers(soldier_snapshot())
	_mission_t -= delta
	if _mission_t <= 0.0:
		_mission_t = MISSION_EVERY
		var mission: RojanMission = rojan.get(&"mission")
		if mission and mission.playing() and not Net.peers.is_empty():
			Net.send_mission(mission.to_dict())


## Host: a soldier's number, in the order they were built, and six more of
## how it is (one already gone counts as dead where it fell). Those near any
## player go every time; of the rest a few each time, in turn: the country
## holds too many for one packet (F113).
func soldier_snapshot(all := false) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var forces: RojanForces = rojan.get(&"forces")
	var eyes: Array[Vector3] = [(rojan.get(&"player") as Player).global_position]
	for id: int in Net.peers:
		if Net.peers[id].get("pos") is Vector3:
			eyes.append(Net.peers[id].pos)
	_turn = (_turn + 1) % SHARES
	for i in forces.soldiers.size():
		var s := forces.soldiers[i]
		if not all and i % SHARES != _turn:
			if not is_instance_valid(s) or eyes.all(func(e: Vector3) -> bool: return e.distance_squared_to(s.global_position) > SENT * SENT):
				continue
		out.append(i)
		if is_instance_valid(s):
			out.append_array(s.net_state())
		else:
			out.append_array(PackedFloat32Array([NAN, NAN, NAN, 0.0, 0.0, 2.0]))
	return out


## Client: the host's soldiers, in the same order as ours.
func on_soldiers(snap: PackedFloat32Array) -> void:
	if Net.is_host():
		return
	var forces: RojanForces = rojan.get(&"forces")
	for r in snap.size() / 7:
		var i := int(snap[r * 7])
		if i < 0 or i >= forces.soldiers.size() or not is_instance_valid(forces.soldiers[i]):
			continue
		var s := forces.soldiers[i]
		var k := r * 7 + 1
		var pos := Vector3(snap[k], snap[k + 1], snap[k + 2])
		var flags := int(snap[k + 5])
		if not pos.is_finite():
			if (flags & 2) != 0 and s.is_alive():
				s.net_apply(s.global_position, s.rotation.y, 0.0, flags)
			continue
		s.net_apply(pos, snap[k + 3], snap[k + 4], flags)


func on_soldier_shot(index: int, from: Vector3, to: Vector3) -> void:
	if Net.is_host():
		return
	var forces: RojanForces = rojan.get(&"forces")
	if index >= 0 and index < forces.soldiers.size() and is_instance_valid(forces.soldiers[index]) \
			and from.is_finite() and to.is_finite() and from.distance_to(to) < 600.0:
		forces.soldiers[index].net_fire(from, to)
		shots_drawn += 1


## Client: somebody threw a grenade. Drawn here; the host decides what it
## does.
func on_grenade(who: int, from: Vector3, vel: Vector3) -> void:
	if Net.is_host():
		return
	var forces: RojanForces = rojan.get(&"forces")
	if who >= 0 and who < forces.soldiers.size() and is_instance_valid(forces.soldiers[who]):
		forces.soldiers[who].net_toss()
	Grenade.launch(rojan, from, vel)
	grenades_drawn += 1


## Host: a friend's grenade, already checked by Net for its place, its speed
## and how many they carry. It flies here, and here it hurts.
func apply_grenade(peer: int, from: Vector3, vel: Vector3) -> bool:
	var r: RemotePlayer = remotes.get(peer)
	if r == null or not r.is_alive() or r.ride.kind != "":
		return false
	r.team = RojanSoldier.TEAMS[Net.side_of(peer)]
	Grenade.launch(rojan, from, vel, r, RojanGrenades.foes_of.bind(r))
	grenades_taken += 1
	Net.send_grenade(-peer, from, vel, peer)
	return true


func seat_of(peer: int) -> Vector3:
	return seats.place_of(peer)


func apply_seat(peer: int, driver: int) -> void:
	seats.ask(peer, driver)


func on_seats(packed: PackedInt32Array) -> void:
	seats.on_seats(packed)


func apply_mark(peer: int, at: Vector2, on: bool) -> void:
	marks.put(peer, at if on else Vector2.INF)


func on_marks(who: PackedInt32Array, at: PackedVector2Array) -> void:
	marks.on_marks(who, at)


func apply_land(peer: int, number: int, deed: String, given: Array) -> void:
	if homestead:
		homestead.apply(peer, number, deed, given)


func on_land(answered: int, d: Dictionary) -> void:
	if homestead:
		homestead.on_land(answered, d)


func apply_race(peer: int) -> void:
	if race:
		race.apply(peer)


func on_race(who: PackedInt32Array, nums: PackedFloat32Array) -> void:
	if race:
		race.on_race(who, nums)


func on_race_word(word: int, place: int, seconds: float) -> void:
	if race:
		race.on_word(word, place, seconds)


# --- players and their sides --------------------------------------------

func on_state(id: int, pos: Vector3, yaw: float, speed: float, grounded: bool, vy: float, health: float, p_region: String) -> void:
	var fresh := not remotes.has(id)
	super.on_state(id, pos, yaw, speed, grounded, vy, health, p_region)
	_remember(id)
	var r: RemotePlayer = remotes.get(id)
	if r == null:
		return
	var side := Net.side_of(id)
	var team: StringName = RojanSoldier.TEAMS[side]
	if fresh or r.team != team:
		r.team = team
		r.add_to_group(RojanSoldier.FIGHTERS)
		r.add_to_group(PlayerCombat.COMBATANT_GROUP)   # a client's rifle can pick them too
		if r.label:
			r.label.modulate = Color(0.75, 0.92, 1.0) if team == my_team() else Color(1.0, 0.62, 0.52)


## This machine's player's team on the map.
func my_team() -> StringName:
	return RojanSoldier.TEAMS[Net.side_of(Net.my_id())]


## The host's clock: a client takes its hour and day, and the weather follows
## from them on this machine (WorldSky). The host's own clock is its own.
func on_clock(hour: float, day: int, _weather: String, objective := "") -> void:
	if not Net.is_host():
		Campaign.world.hour = hour
		Campaign.world.day = day
		if panel:
			# with the missions shared, our own card says it already
			var mission: RojanMission = rojan.get(&"mission")
			panel.set_party_goal("" if mission and mission.playing() else objective)


# --- missions ---------------------------------------------------------------

## Client: checked as a save would be before it is used (QuestLog.from_dict).
func on_mission(d: Dictionary) -> void:
	var mission: RojanMission = rojan.get(&"mission")
	if mission and not Net.is_host() and d.keys().all(MissionBook.known):
		mission.on_host(d)


## Host: a client says it took a step. Believed only for a living
## Peshmerga player who stands by the person or the thing.
func apply_mission(peer: int, kind: String, what: String) -> bool:
	var mission: RojanMission = rojan.get(&"mission")
	var r: RemotePlayer = remotes.get(peer)
	if mission == null or r == null or not r.is_alive() or r.team != &"player":
		return false
	var at := Vector2.INF
	match kind:
		"start":
			if MissionBook.known(what):
				at = mission.where(QuestDB.quest(what).giver)
		"talk":
			if RojanMission.PEOPLE.has(what):
				at = mission.where(what)
		"take":
			if RojanMission.THINGS.has(what):
				at = RojanMission.THINGS[what].at
	if at == Vector2.INF or Vector2(r.global_position.x, r.global_position.z).distance_to(at) > RojanMission.REACH:
		return false
	return mission.act(kind, what)


# --- shots ----------------------------------------------------------------

## The gun a round came from, which may have been put away since.
func _gun(hit: Hit) -> String:
	if hit.gun != "":
		return hit.gun
	var player: Player = rojan.get(&"player")
	if player and player.firearm and player.firearm.gun:
		return player.firearm.gun.id
	return "rifle"


## Client: one of our rounds hit a soldier's puppet. Shown at once, applied
## by the host.
func _forward_soldier_hit(s: RojanSoldier, hit: Hit) -> bool:
	var forces: RojanForces = rojan.get(&"forces")
	var i := forces.soldiers.find(s)
	if i < 0:
		return false
	Events.damage_number.emit(hit.point, hit.amount, hit.crit, Color(1.0, 0.85, 0.4) if hit.crit else Color.WHITE)
	Net.request_gun_shot(i, _gun(hit), hit.amount, hit.point)
	return true


## Client: one of our rounds hit a player of the other side.
func _forward_player_hit(r: RemotePlayer, hit: Hit) -> bool:
	if r.team == my_team():
		return false
	Events.damage_number.emit(hit.point, hit.amount, hit.crit, Color(1.0, 0.85, 0.4) if hit.crit else Color.WHITE)
	Net.request_gun_shot(-r.peer_id, _gun(hit), hit.amount, hit.point)
	return true


## Host: a client's round, already checked against its gun (Net). Here:
## the shooter's side against the target's, the shooter's distance to
## where the target really is, and a clear line between them (TD2).
func apply_gun_shot(peer: int, target: int, gun: String, amount: float, point: Vector3) -> bool:
	var shooter: RemotePlayer = remotes.get(peer)
	if shooter == null or not shooter.is_alive():
		return false
	var team: StringName = RojanSoldier.TEAMS[Net.side_of(peer)]
	var dir := (point - shooter.global_position)
	dir.y = 0.0
	var hit := Hit.make(amount, Hit.Kind.LIGHT, shooter, dir.normalized() * float(Firearm.KINDS[gun].knockback), float(Firearm.KINDS[gun].stagger))
	hit.point = point
	hit.ranged = true
	if target >= 0:
		var forces: RojanForces = rojan.get(&"forces")
		if target >= forces.soldiers.size() or not is_instance_valid(forces.soldiers[target]):
			return false
		var s := forces.soldiers[target]
		if s.team == team or not s.is_alive() or not Net.gun_reaches(gun, shooter.global_position, s.global_position):
			return false
		if not line_of_fire(shooter, s.global_position, s):
			return false
		return s.take_hit(hit)
	var victim := -target
	if victim == peer:
		return false
	if Net.side_of(victim) == Net.side_of(peer):
		return false   # no friendly fire
	if victim == 1:
		var player: Player = rojan.get(&"player")
		if player == null or not Net.gun_reaches(gun, shooter.global_position, player.global_position):
			return false
		if not line_of_fire(shooter, player.global_position, player):
			return false
		return player.take_hit(hit)
	var r: RemotePlayer = remotes.get(victim)
	if r == null or not r.is_alive() or not Net.gun_reaches(gun, shooter.global_position, r.global_position):
		return false
	if not line_of_fire(shooter, r.global_position, r):
		return false
	Net.send_damage(victim, amount, Hit.Kind.LIGHT, hit.knockback, point)
	return true


const FLIGHT := 1.0            ## seconds a round may have been on its way
var _trail := {}               ## peer -> [[seconds, where the host saw them]]


func _remember(id: int) -> void:
	var r: RemotePlayer = remotes.get(id)
	if r == null or not Net.is_host():
		return
	var now := Time.get_ticks_msec() / 1000.0
	var t: Array = _trail.get_or_add(id, [])
	if t.is_empty() or now - float(t[-1][0]) >= 0.2:
		t.append([now, r.global_position])
	while t.size() > 1 and now - float(t[0][0]) > FLIGHT:
		t.pop_front()


## Where the host saw `shooter` now and in the last second.
func _stood(shooter: Node3D) -> Array[Vector3]:
	var out: Array[Vector3] = [shooter.global_position]
	if shooter is RemotePlayer:
		var now := Time.get_ticks_msec() / 1000.0
		for e: Array in _trail.get((shooter as RemotePlayer).peer_id, []):
			if now - float(e[0]) <= FLIGHT:
				out.append(e[1])
	return out


## Heights a round may leave from (crouched, standing, flat) and reach
## (legs to head) on a body standing at a position.
const FIRE_FROM := [1.0, 1.55, 0.45]
const FIRE_AT := [0.6, 1.1, 1.6, 0.3]


## Host: whether the world (layer 1: ground, walls, rocks) leaves a line
## from the shooter, as the host last saw them, to the target. Any of a
## moment may have left them somewhere else since: a round takes up to a
## second to arrive, so where they stood in that second counts too. Any of a
## few heights will do, so crouching behind a low wall and a shot at the
## legs both count; the line stops just short of the target so the ground
## at its feet does not block it. Lenient where the host has no colliders
## built (far from the host's own player): those shots are not refused.
func line_of_fire(shooter: Node3D, target_at: Vector3, target: Node = null) -> bool:
	var space := shooter.get_world_3d().direct_space_state
	var ex: Array[RID] = []
	for n: Node in [shooter, target]:
		if n is CollisionObject3D:
			ex.append((n as CollisionObject3D).get_rid())
	for from: Vector3 in _stood(shooter):
		if _clear_from(space, from, target_at, ex):
			return true
	return false


func _clear_from(space: PhysicsDirectSpaceState3D, from: Vector3, target_at: Vector3, ex: Array[RID]) -> bool:
	for h0: float in FIRE_FROM:
		var a := from + Vector3.UP * h0
		for h1: float in FIRE_AT:
			var b := target_at + Vector3.UP * h1
			var d := a.distance_to(b)
			if d < 0.5:
				return true
			var q := PhysicsRayQueryParameters3D.create(a, a + (b - a) * ((d - 0.3) / d), 1)
			q.exclude = ex
			if space.intersect_ray(q).is_empty():
				return true
	return false
