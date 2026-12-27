class_name NetWorld
extends Node
## The co-op layer of one loaded region (M3). Region adds it once the player
## exists, only while a session is active.
##
## Host: runs the real enemies, sends snapshots of them, applies the blows
## clients ask for (Net checks rate and size first), damages remote players
## through their owners and pays kill rewards to everyone who helped.
## Client: spawns no enemies of its own; it draws puppets of the host's and
## forwards its blows. Both: send their own player state and draw the others.

const SEND_HZ := 15.0
const SNAP_HZ := 10.0
const CLOCK_EVERY := 2.0
const ELEMENTS_EVERY := 0.5
const REWARD_RANGE := 45.0

var region: Node
var region_id := ""
var remotes := {}            # peer id -> RemotePlayer
var panel: PartyPanel
var markers: TeammateMarkers   # edge arrows for friends off screen
var _enemies := {}           # net id -> Enemy (host: real; client: puppet)
var _hitters := {}           # host: net id -> {peer id: true}
var _next_enemy := 1
var _send_t := 0.0
var _snap_t := 0.0
var _clock_t := 0.0
var _elements_t := 0.0
var _boss_id := 0
## Creatures (Creature): host: net id -> the real one; client: its puppet.
static var creature_hit_hook: Callable
var _creatures := {}
var _creature_hitters := {}   # host: net id -> {peer: true}
var _next_creature := 1


func setup(p_region: Node) -> NetWorld:
	region = p_region
	region_id = str(region.get(&"region_id"))
	name = "NetWorld"
	return self


func _ready() -> void:
	Net.world = self
	if Net.is_host():
		Net.region_id = region_id
		Projectile.on_enemy_fire = _on_enemy_fire
	else:
		Enemy.net_hit_hook = _forward_hit
		creature_hit_hook = _forward_creature_hit
		# the host's props replace ours: PropSync asks until they come
	var player: Player = region.get(&"player")
	if player and player.animator:
		player.animator.action_played.connect(_on_own_action)
	if player:
		player.warped.connect(func(_to: Vector3) -> void: Net.warps += 1)
	Net.session_ended.connect(_on_session_ended)
	var hud: HUD = region.get(&"hud")
	if hud:
		markers = TeammateMarkers.new()
		markers.world = self
		hud.get_child(0).add_child(markers)
		panel = HudParts.make("party") as PartyPanel
		var parent := hud.objective_label.get_parent()
		parent.add_child(panel)
		parent.move_child(panel, hud.objective_label.get_index() + 1)
		hud.director.adopt("party", panel)
		panel.changed.connect(hud.director.tell.bind("party"))


func _exit_tree() -> void:
	if Net.world == self:
		Net.world = null
	Enemy.net_hit_hook = Callable()
	creature_hit_hook = Callable()
	Projectile.on_enemy_fire = Callable()


func _process(_delta: float) -> void:
	# under the quest card, wherever the HUD layout put it this frame
	var hud: HUD = region.get(&"hud")
	if panel and hud:
		var o := hud.objective_label
		panel.position = o.position + Vector2(0, (o.size.y + 10.0) if o.visible and o.text != "" else 0.0)
		panel.position.y = maxf(panel.position.y, CompassStrip.under()) if hud.armed else panel.position.y
		if hud.weapon_card.visible and hud.weapon_card.get_rect().intersects(panel.get_rect()):
			panel.position.y = hud.weapon_card.get_rect().end.y + 8.0


func _physics_process(delta: float) -> void:
	if not Net.active():
		return
	var player: Player = region.get(&"player")
	_send_t -= delta
	if player and _send_t <= 0.0:
		_send_t = 1.0 / SEND_HZ
		var hv := Vector3(player.velocity.x, 0, player.velocity.z)
		Net.send_state(player.global_position, atan2(player.facing.x, player.facing.z), hv.length(),
			player.is_on_floor() or player.mount_rider.riding() or player.saddle.on, player.velocity.y, player.stats.health / player.stats.max_health, region_id)
		_send_mount(player)
	if not Net.is_host():
		return
	_snap_t -= delta
	if _snap_t <= 0.0:
		_snap_t = 1.0 / SNAP_HZ
		Net.send_enemies(snapshot())
		Net.send_creatures(creature_snapshot())
	_elements_t -= delta
	if _elements_t <= 0.0:
		_elements_t = ELEMENTS_EVERY
		_send_elements()
	_clock_t -= delta
	if _clock_t <= 0.0:
		_clock_t = CLOCK_EVERY
		var hud: HUD = region.get(&"hud")
		Net._clock.rpc(float(Campaign.world.hour), int(Campaign.world.day), str(region.get(&"weather_override")),
			hud.objective_label.text if hud else "")


## Host: the fire grid to whoever arrived, then what changed to everyone.
func _send_elements() -> void:
	var el := Elements.current
	if el == null or not is_instance_valid(el) or not el.ready_done or Net.peers.is_empty():
		return
	for id: int in Net.elements_wanted.keys():
		if Net.peers.has(id):
			Net.send_elements(id, region_id, el.net_full())
	Net.elements_wanted.clear()
	var pk := el.net_delta()
	if not pk.is_empty():
		Net.send_elements(0, region_id, pk)


## Host: a client's blade, lightning or fire beast lights the ground; only
## within reach of where that player is.
func apply_remote_ignite(peer: int, p: Vector2, power: float, max_range: float) -> void:
	var r: RemotePlayer = remotes.get(peer)
	var el := Elements.current
	if r == null or el == null or not is_instance_valid(el) or not el.ready_done:
		return
	if el.to_land(r.global_position).distance_to(p) > max_range:
		return
	el.ignite(p, power)


# --------------------------------------------------------------------------
# host: enemies

## Every live (or freshly dead) enemy of this region, as plain arrays.
func snapshot() -> Array:
	var out := []
	for n in get_tree().get_nodes_in_group(&"enemy"):
		var e := n as Enemy
		if e == null or e.puppet or not region.is_ancestor_of(e):
			continue
		var id := _id_of(e)
		var boss := e as Boss
		out.append([id, e.archetype, e.global_position, atan2(e.facing.x, e.facing.z),
			e.health / maxf(1.0, e.max_health), not e.is_alive(), e.color.to_html(false),
			_scale_of(e), boss.boss_name if boss else "", boss.title if boss else ""])
	return out


func _scale_of(e: Enemy) -> float:
	if e.model:
		return e.model.scale.x
	return float(e._def.get("scale", 1.0))


func _id_of(e: Enemy) -> int:
	if e.net_id == 0:
		e.net_id = _next_enemy
		_next_enemy += 1
		_enemies[e.net_id] = e
		e.died.connect(_on_enemy_died_host)
		if e.animator:
			var id := e.net_id
			e.animator.action_played.connect(func(a: StringName, s: float) -> void:
				if Net.is_host():
					Net.send_enemy_action(id, a, s))
	return e.net_id


func apply_remote_hit(peer: int, enemy_id: int, amount: float, kind: int, point: Vector3, max_range: float) -> void:
	var e := _enemy(enemy_id)
	var r: RemotePlayer = remotes.get(peer)
	if e == null or not is_instance_valid(e) or not e.is_alive() or r == null:
		return
	if r.global_position.distance_to(e.global_position) > max_range:
		return   # out of reach: a stale or forged blow
	var away := e.global_position - r.global_position
	away.y = 0
	var hit := Hit.make(amount, kind as Hit.Kind, r,
		away.normalized() * (6.0 if kind == Hit.Kind.HEAVY else 2.5))
	hit.point = point
	if not _hitters.has(enemy_id):
		_hitters[enemy_id] = {}
	_hitters[enemy_id][peer] = true
	e.take_hit(hit)


## Host: a client's shot (Phase 4). Range and a clear line from where the
## host believes the shooter is; then applied like a blow.
func apply_remote_shot(peer: int, enemy_id: int, amount: float, point: Vector3) -> bool:
	var e := _enemy(enemy_id)
	var r: RemotePlayer = remotes.get(peer)
	if e == null or not is_instance_valid(e) or not e.is_alive() or r == null:
		return false
	var from := r.global_position + Vector3.UP * PlayerFirearm.MUZZLE_HEIGHT
	var to := e.global_position + Vector3.UP * 1.1
	if from.distance_to(to) > Firearm.MAX_RANGE + 2.0:
		return false
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	if not e.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
		return false   # a wall in the way: not a shot the host believes
	apply_remote_hit(peer, enemy_id, amount, Hit.Kind.LIGHT, point, Firearm.MAX_RANGE + 2.0)
	return true


func _on_enemy_died_host(e: Enemy) -> void:
	var helped: Dictionary = _hitters.get(e.net_id, {})
	_hitters.erase(e.net_id)
	var target := str(e.get_meta(&"miniboss", e.archetype))
	var area := str(e.get_meta(&"area", ""))
	for id: int in remotes:
		var r: RemotePlayer = remotes[id]
		if helped.has(id) or r.global_position.distance_to(e.global_position) <= REWARD_RANGE:
			Net.send_kill_reward(id, target, e.xp, area)


func _on_enemy_fire(from: Vector3, vel: Vector3, color: Color) -> void:
	Net.send_bolt(from, vel, color)


# --------------------------------------------------------------------------
# client: puppets

func on_enemies(snap: Array) -> void:
	if Net.is_host():
		return
	var seen := {}
	var boss_shown := 0
	for s: Array in snap:
		if s.size() < 10:
			continue
		var id := int(s[0])
		seen[id] = true
		var e := _enemy(id)
		if e == null:
			if bool(s[5]):
				continue   # it died before we ever saw it
			e = Boss.new() if str(s[8]) != "" else Enemy.new()
			e.setup(str(s[1]), 1.0, Color.html(str(s[6])))
			e.puppet = true
			e.net_id = id
			e.position = s[2]   # the region sits at the origin
			region.add_child(e)
			if e.model:
				e.model.scale = Vector3.ONE * clampf(float(s[7]), 0.2, 8.0)
			if e is Boss:
				(e as Boss).boss_name = str(s[8])
				(e as Boss).title = str(s[9])
			_enemies[id] = e
		e.net_update(s[2], float(s[3]), float(s[4]), bool(s[5]))
		if str(s[8]) != "" and not bool(s[5]):
			boss_shown = id
			Events.boss_changed.emit(str(s[8]), str(s[9]), float(s[4]), true)
	if _boss_id != 0 and boss_shown == 0:
		Events.boss_changed.emit("", "", 0.0, false)
	_boss_id = boss_shown
	for id: int in _enemies.keys():
		if not seen.has(id):
			var e := _enemy(id)
			if e:
				e.queue_free()
			_enemies.erase(id)


## The enemy under this id, or null when there is none or it was freed (a
## freed one in a typed variable raises an error).
func _enemy(id: int) -> Enemy:
	var v: Variant = _enemies.get(id)
	return v as Enemy if is_instance_valid(v) else null


func _forward_hit(e: Enemy, hit: Hit) -> void:
	if e.net_id == 0 or not e.is_alive():
		return
	if hit.ranged:
		Net.request_shot(e.net_id, hit.amount, hit.point)
	else:
		Net.request_hit(e.net_id, hit.amount, hit.kind, hit.point)
	Events.damage_number.emit(e.global_position + Vector3.UP * 1.8, hit.amount, hit.kind == Hit.Kind.HEAVY, Color(1, 0.9, 0.6))


func on_enemy_action(id: int, anim: StringName, speed: float) -> void:
	var e := _enemy(id)
	if e and e.puppet and e.animator:
		e.animator.play_action(anim, speed)


func on_bolt(from: Vector3, vel: Vector3, color: Color) -> void:
	if Net.is_host():
		return
	var p := Projectile.fire(region, from, vel, &"enemy", 0.0, color)
	p.cosmetic = true


# --------------------------------------------------------------------------
# creatures: the host runs them, clients draw puppets

func creature_snapshot() -> Array:
	var out := []
	for n in get_tree().get_nodes_in_group(Creature.GROUP):
		var c := n as Creature
		if c == null or c.puppet or not region.is_ancestor_of(c):
			continue
		if c.bonded and c.get_parent() == region:
			continue   # our own mount: it goes out as ours (send_mount), not as wildlife
		if c.net_id == 0:
			c.net_id = _next_creature
			_next_creature += 1
			_creatures[c.net_id] = c
			c.died.connect(_on_creature_died_host)
		out.append(c.net_state())
	return out


func on_creatures(snap: Array) -> void:
	if Net.is_host():
		return
	var seen := {}
	for e: Array in snap:
		if e.size() < 9 or not Creature.SPECIES.has(str(e[1])):
			continue
		var id := int(e[0])
		seen[id] = true
		var c: Creature = _creatures.get(id)
		if c == null or not is_instance_valid(c):
			if bool(e[8]):
				continue   # do not raise the dead
			c = Creature.make(str(e[1]))
			c.puppet = true
			c.net_id = id
			region.add_child(c)
			c.global_position = e[2]
			_creatures[id] = c
		c.net_update(e[2], float(e[3]), float(e[4]), float(e[5]), str(e[6]), float(e[7]), bool(e[8]))
	for id: int in _creatures.keys():
		if not seen.has(id):
			var c: Creature = _creatures[id]
			if is_instance_valid(c):
				c.queue_free()
			_creatures.erase(id)


func _forward_creature_hit(c: Creature, hit: Hit) -> void:
	if c.net_id != 0:
		Net.request_creature_hit(c.net_id, hit.amount, hit.kind, hit.point)


func apply_creature_hit(peer: int, id: int, amount: float, kind: int, point: Vector3, max_range: float) -> void:
	var c: Creature = _creatures.get(id)
	var r: RemotePlayer = remotes.get(peer)
	if c == null or not is_instance_valid(c) or not c.is_alive() or r == null:
		return
	if r.global_position.distance_to(c.global_position) > max_range:
		return
	var hit := Hit.make(amount, kind as Hit.Kind, r, (c.global_position - r.global_position).normalized() * 3.0)
	hit.point = point
	var hs: Dictionary = _creature_hitters.get(id, {})
	hs[peer] = true
	_creature_hitters[id] = hs
	c.take_hit(hit)


func _on_creature_died_host(c: Creature) -> void:
	var hs: Dictionary = _creature_hitters.get(c.net_id, {})
	for peer: int in hs:
		var r: RemotePlayer = remotes.get(peer)
		if r and r.global_position.distance_to(c.global_position) < REWARD_RANGE:
			Net.send_kill_reward(peer, c.species, c.xp, "")
	_creature_hitters.erase(c.net_id)


# --------------------------------------------------------------------------
# players

func on_state(id: int, pos: Vector3, yaw: float, speed: float, grounded: bool, vy: float, health: float, p_region: String) -> void:
	if p_region != region_id:
		remove_remote(id)
		return
	var r: RemotePlayer = remotes.get(id)
	if r == null:
		var p: Dictionary = Net.peers.get(id, {})
		r = RemotePlayer.new().setup(id, str(p.get("name", "Friend")), int(p.get("outfit", 0)),
			Net.side_of(id) if region_id == Net.ROJAN else "", str(p.get("person", "")))
		region.add_child(r)
		remotes[id] = r
	r.set_state(pos, yaw, speed, grounded, vy, health, p_region)


var _mount_quiet_t := 0.0


## Our companion mount (bonded, ours alone) to the others, every send while
## we have one, and now and then an empty one so theirs disappears.
func _send_mount(player: Player) -> void:
	var c := own_mount()
	if c == null:
		_mount_quiet_t -= 1.0 / SEND_HZ
		if _mount_quiet_t <= 0.0:
			_mount_quiet_t = 1.0
			Net.send_mount("", "", Vector3.ZERO, 0.0, 0.0, 0.0, "")
		return
	_mount_quiet_t = 0.0
	var ride_phase := player.mount_rider.phase if player.mount_rider.mount == c else ""
	Net.send_mount(c.species, ride_phase, c.global_position, c._yaw, c._pitch, c._roll, c.anim_key)


func own_mount() -> Creature:
	var list: Variant = region.get(&"companions")
	if list is Array:
		# the one we sit on, when we have more than one companion out
		var p: Player = region.get(&"player")
		if p and p.mount_rider and list.has(p.mount_rider.mount):
			return p.mount_rider.mount
		for c: Variant in list:
			if c is Creature and is_instance_valid(c):
				return c
	return null


func on_mount(id: int, species: String, ride_phase: String, pos: Vector3, yaw: float, pitch: float, roll: float, key: String) -> void:
	var r: RemotePlayer = remotes.get(id)
	if r:
		r.set_mount(species, ride_phase, pos, yaw, pitch, roll, key)


func on_action(id: int, anim: StringName, speed: float) -> void:
	var r: RemotePlayer = remotes.get(id)
	if r:
		r.play(anim, speed)


func _on_own_action(anim: StringName, speed: float) -> void:
	if Net.active():
		Net.send_action(anim, speed)


func remove_remote(id: int) -> void:
	if PropSync.current and PropSync.current.authority():
		PropSync.current.release_peer(id)   # what they held drops where it is
	var r: RemotePlayer = remotes.get(id)
	if r:
		r.queue_free()
		remotes.erase(id)


## Host → this client: an enemy struck us.
func on_damage(amount: float, kind: int, knock: Vector3, point: Vector3) -> void:
	var player: Player = region.get(&"player")
	if player == null:
		return
	var hit := Hit.make(clampf(amount, 0.0, 500.0), kind as Hit.Kind, null, knock)
	hit.point = point
	player.take_hit(hit)


## Host → this client: the host's record of our health is lower than we
## said (TD1: a heal faster than the game allows, or a hit we never took).
## Ours follows it, and at none we are down as if struck.
func on_health_fix(frac: float) -> void:
	var player: Player = region.get(&"player")
	if player == null or player.stats.is_down():
		return
	var want := frac * player.stats.max_health
	if want >= player.stats.health:
		return
	player.stats.health = want
	player.stats._emit()
	if player.stats.is_down():
		player.combat.set_lock(null)
		player.combat.downed.emit()


## Host → this client: our share of a kill.
func on_kill_reward(target: String, xp: int, area: String) -> void:
	Campaign.kills += 1
	Campaign.record_kill(target)
	Campaign.add_xp(xp)
	toast("+%d XP" % xp)
	region.call(&"_notify", "kill", target, {"night": region.call(&"is_night"), "area": area})


func on_clock(hour: float, day: int, weather: String, objective := "") -> void:
	if Net.is_host():
		return
	if panel:
		panel.set_party_goal(objective)
	Campaign.world.hour = hour
	Campaign.world.day = day
	region.set(&"weather_override", weather)
	region.call(&"_apply_time", false)


## The session closed under us (host left, kicked, gave up reconnecting):
## back to the title, where the story save is restored.
func _on_session_ended(reason: String) -> void:
	toast(reason if reason != "" else "The session ended")
	SceneLoader.go(TitleScreen.SCENE_PATH)


func toast(text: String) -> void:
	var hud: HUD = region.get(&"hud")
	if hud:
		hud.toast(text)
