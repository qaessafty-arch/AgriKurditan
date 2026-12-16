class_name PropSync
extends Node
## Who owns the loose props of a region, and how hands use them.
##
## Offline and on the co-op host this node is the authority: every prop is
## a real rigid body, numbered (net_id) as it is placed, and every use of
## one (grab, drop, throw, push, hit, open) is applied here. The host sends
## clients the full roster once their region is ready (and again after a
## reconnect), then snapshots at SNAP_HZ of only the props that moved, plus
## a full keyframe every KEYFRAME seconds so a lost packet heals. Breaks and
## openings go out as reliable events.
##
## On a client the props are puppets built from the host's roster; it
## places none of its own. Everything its player does to one is a request
## the host checks first: the prop exists, the player stands close enough,
## not too many requests a second, nobody else holds it, a cache is still
## shut. Loot from a cache is rolled by the host and handed to the one
## player who opened it, once; the opened cache is kept in the host's save.
##
## Every roster, snapshot and event names its land. The host answers a
## roster request only for the land it has finished placing; a client keeps
## asking (ROSTER_RETRY) until it holds the roster of its own land, ignores
## traffic about any other land, and asks again when a snapshot names a prop
## it does not have. This is what keeps a crate in the same place on every
## phone when the session moves between lands (the host's old land lives on
## through the fade, and a fast client could otherwise be handed its props).

const SNAP_HZ := 10.0
const KEYFRAME := 2.0
const USE_RANGE := 3.2          # m from the player to the prop's foot
const PUSH_RANGE := 2.8
const REQUESTS_PER_SECOND := 24
const PUSH_SEND := 0.1          # a client batches its pushes this often (s)
## Carry: in front of the chest. Drag: wherever it was grabbed, kept there.
const CARRY_OFFSET := Vector3(0.0, 1.05, 0.55)
const DRAG_REACH := 1.6
const ROSTER_RETRY := 1.0       # s between a client's roster requests

static var current: PropSync

var region: Node
var props := {}            # net id -> PhysicsProp
var _next := 1
var _snap_t := 0.0
var _key_t := 0.0
var _sent := {}            # net id -> [pos, quat, holder] last sent
var _push_acc := {}        # client: net id -> [dir sum, delta sum, strength]
var _push_t := 0.0
var _rate := {}            # host: peer -> Array of msec
var land := ""             # the region these props belong to
## Host: every prop of the land is placed (a roster now is complete).
var placed := false
## Client: we hold the host's roster for our land.
var has_roster := false
var _ask_t := 0.0
var roster_requests := 0
## Counters for tests and the profiler overlay.
var sent_snapshots := 0
var sent_entries := 0
var applied_requests := 0
var forwarded_pushes := 0
var rejected_requests := 0


func setup(p_region: Node) -> PropSync:
	region = p_region
	land = str(region.get(&"region_id")) if region else ""
	name = "PropSync"
	return self


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


func authority() -> bool:
	return not Net.is_client()


## Region, on the authority: a new prop takes the next number. `key` names
## it for the save ("ash/cache/0").
func register(p: PhysicsProp, p_key: String) -> void:
	p.net_id = _next
	p.key = p_key
	_next += 1
	props[p.net_id] = p
	p.broken.connect(_on_broken)
	if p.kind == "cache" and Campaign.is_destroyed(p_key):
		p.open_now()


func prop(id: int) -> PhysicsProp:
	var p: PhysicsProp = props.get(id)
	return p if is_instance_valid(p) else null


# --------------------------------------------------------------------------
# the local player's hands

func local_player() -> Node3D:
	return region.get(&"player") if region else null


## What the local player holds, or null.
func local_held() -> PhysicsProp:
	var me := Net.my_id()
	for p: PhysicsProp in props.values():
		if is_instance_valid(p) and p.holder == me:
			return p
	return null


## The handle of `p` was used by the local player.
func use(p: PhysicsProp) -> void:
	var held := local_held()
	if held:
		release_local(false)
		return
	if authority():
		_use(Net.my_id(), p)
	else:
		Net.request_prop(p.net_id, &"use", Vector3.ZERO, 0.0)


## Let go of what we hold; `throw` hurls a carried prop where we face.
func release_local(throw: bool) -> void:
	var held := local_held()
	if held == null:
		return
	if authority():
		_release_by(Net.my_id(), held, throw)
	else:
		# shown at once; the host has the last word
		Net.request_prop(held.net_id, &"throw" if throw else &"drop", Vector3.ZERO, 0.0)


## Client: our player leaned on a puppet. Pushes are batched and sent at
## 10 Hz; the host checks we are next to it.
func forward_push(p: PhysicsProp, dir: Vector3, delta: float, strength: float) -> void:
	var a: Array = _push_acc.get(p.net_id, [Vector3.ZERO, 0.0, 1.0])
	a[0] = (a[0] as Vector3) + dir * delta
	a[1] = float(a[1]) + delta
	a[2] = strength
	_push_acc[p.net_id] = a


## Client: our blow landed on a puppet.
func forward_hit(p: PhysicsProp, hit: Hit) -> void:
	var kb: Vector3 = hit.knockback
	if hit.source is Node3D and is_instance_valid(hit.source) and Vector2(kb.x, kb.z).length() < 0.01:
		kb = (p.global_position - (hit.source as Node3D).global_position).normalized()
	Net.request_prop(p.net_id, &"hit", kb, hit.amount)


## Where a peer's hands are: their position, turned to their facing.
func holder_transform(peer: int) -> Transform3D:
	if peer == Net.my_id():
		var pl := local_player()
		if pl:
			var f: Vector3 = pl.get(&"facing")
			return Transform3D(Basis(Vector3.UP, atan2(f.x, f.z)), pl.global_position)
	var w: NetWorld = region.get(&"net") if region else null
	if w:
		var r: RemotePlayer = w.remotes.get(peer)
		if r and is_instance_valid(r):
			return Transform3D(Basis(Vector3.UP, r._yaw), r.global_position)
	return Transform3D(Basis(), Vector3.INF)


func has_holder(peer: int) -> bool:
	return holder_transform(peer).origin != Vector3.INF


# --------------------------------------------------------------------------
# authority: applying uses

func _use(peer: int, p: PhysicsProp) -> bool:
	if p == null or not p.is_alive():
		return false
	var xf := holder_transform(peer)
	if xf.origin == Vector3.INF or xf.origin.distance_to(p.global_position) > USE_RANGE + maxf(p.half.x, p.half.z):
		return false
	match p.action_name():
		"open":
			_open(peer, p)
		"carry", "drag":
			if p.holder != 0 or _holding(peer):
				return false
			var off := CARRY_OFFSET
			if p.hold_kind() == "drag":
				var local := xf.affine_inverse() * p.global_position
				local.y = 0.0
				off = local.normalized() * clampf(local.length(), p.half.x + 0.55, DRAG_REACH) if local.length() > 0.05 else Vector3(0, 0, p.half.z + 0.6)
			p.take(peer, off)
			_set_hold_mode(peer, p.hold_kind())
			Sfx.play_at(&"pickup", p.global_position, -8.0, 0.8 if p.hold_kind() == "drag" else 1.0)
		_:
			return false
	_send_now(p)
	return true


func _holding(peer: int) -> bool:
	for p: PhysicsProp in props.values():
		if is_instance_valid(p) and p.holder == peer:
			return true
	return false


func _release_by(peer: int, p: PhysicsProp, throw: bool) -> bool:
	if p == null or p.holder != peer:
		return false
	var v := Vector3.ZERO
	var by: Node3D = null
	if throw and p.hold_kind() == "carry":
		var xf := holder_transform(peer)
		v = xf.basis.z * PhysicsProp.THROW_SPEED   # Basis(UP, yaw) turns +z to the facing + Vector3.UP * PhysicsProp.THROW_LIFT
		by = _holder_node(peer)
		Sfx.play_at(&"whoosh_0", p.global_position, -6.0)
	release(p, v, by)
	return true


## Let go of `p` with velocity `v`.
func release(p: PhysicsProp, v: Vector3, by: Node3D = null) -> void:
	var peer := p.holder
	if peer == 0:
		return
	if p.hold_kind() == "carry" and v == Vector3.ZERO:
		# set down in front, on whatever is below
		var xf := holder_transform(peer)
		if xf.origin != Vector3.INF:
			p.global_position = xf.origin + xf.basis.z * (p.half.z + 0.55) + Vector3.UP * 0.25
	p.drop(v, by)
	_set_hold_mode(peer, "")
	_send_now(p)


func release_peer(peer: int) -> void:
	for p: PhysicsProp in props.values():
		if is_instance_valid(p) and p.holder == peer:
			release(p, Vector3.ZERO)


func _holder_node(peer: int) -> Node3D:
	if peer == Net.my_id():
		return local_player()
	var w: NetWorld = region.get(&"net") if region else null
	return w.remotes.get(peer) if w else null


## The authority's own player. A client reads its hands from the host's
## snapshots instead (_watch_own_hold), so the two can never disagree.
func _set_hold_mode(peer: int, mode: String) -> void:
	if peer == Net.my_id():
		var pl := local_player()
		if pl:
			pl.set(&"hold_mode", mode)


func _open(peer: int, p: PhysicsProp) -> void:
	if p.is_open:
		return
	p.open_now()
	if p.key != "":
		Campaign.destroy_prop(p.key)   # stays open in this save
	if Net.is_host():
		Net.send_prop_event(land, p.net_id, &"open", Vector3.ZERO)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var item := ItemDB.roll(rng, maxi(1, int(Campaign.chapter)))
	if peer == Net.my_id():
		grant_loot(item)
	else:
		Net.send_prop_loot(peer, item)


## The opener's share: into the bag, with a word on screen.
func grant_loot(item: Dictionary) -> void:
	var got := Campaign.loot(item)
	var hud: HUD = region.get(&"hud") if region else null
	if hud:
		var n := str((got if not got.is_empty() else item).get("name", "something"))
		hud.toast("Found: %s" % n if not got.is_empty() else "Bag full: salvaged %s" % n)


## Host: a client asked to do something with a prop.
func apply_request(peer: int, id: int, action: StringName, v: Vector3, f: float) -> void:
	if not authority():
		return
	var now := Time.get_ticks_msec()
	var times: Array = _rate.get(peer, [])
	while not times.is_empty() and now - int(times[0]) > 1000:
		times.pop_front()
	if times.size() >= REQUESTS_PER_SECOND:
		rejected_requests += 1
		return
	times.append(now)
	_rate[peer] = times
	var p := prop(id)
	var ok := false
	if p != null:
		match action:
			&"use":
				ok = _use(peer, p)
			&"drop":
				ok = _release_by(peer, p, false)
			&"throw":
				ok = _release_by(peer, p, true)
			&"push":
				ok = _remote_push(peer, p, v, f)
			&"hit":
				ok = _remote_hit(peer, p, v, f)
	if ok:
		applied_requests += 1
	else:
		rejected_requests += 1


func _remote_push(peer: int, p: PhysicsProp, v: Vector3, dt: float) -> bool:
	var xf := holder_transform(peer)
	if xf.origin == Vector3.INF or xf.origin.distance_to(p.global_position) > PUSH_RANGE + p.half.x:
		return false
	var d := Vector3(v.x, 0.0, v.z)
	if d.length_squared() < 0.000001:
		return false
	# at most a batch's worth of leaning, at a walking player's strength
	p.push_from(d.normalized(), clampf(dt, 0.0, PUSH_SEND * 2.0), 1.0)
	return true


func _remote_hit(peer: int, p: PhysicsProp, kb: Vector3, amount: float) -> bool:
	var who := _holder_node(peer)
	if who == null or who.global_position.distance_to(p.global_position) > Net.HIT_RANGE:
		return false
	var lvl := int((Net.peers.get(peer, {}) as Dictionary).get("level", 1))
	var hit := Hit.make(clampf(amount, 0.0, Net.hit_cap(lvl, Hit.Kind.HEAVY)), Hit.Kind.LIGHT, who,
		Vector3(kb.x, 0.0, kb.z).limit_length(12.0))
	hit.point = p.global_position
	return p.take_hit(hit)


func _on_broken(p: PhysicsProp) -> void:
	props.erase(p.net_id)
	_sent.erase(p.net_id)
	if p.holder != 0:
		_set_hold_mode(p.holder, "")
	if Net.is_host():
		Net.send_prop_event(land, p.net_id, &"break", Vector3.ZERO)


# --------------------------------------------------------------------------
# sync

func _physics_process(delta: float) -> void:
	if authority():
		_drive_holds(delta)
		if Net.is_host():
			_snapshots(delta)
	else:
		_ask_roster(delta)
		_send_pushes(delta)
		_watch_own_hold()


## Client: until the host's roster for our land is here, ask for it.
func _ask_roster(delta: float) -> void:
	if has_roster or not Net.is_client():
		return
	_ask_t -= delta
	if _ask_t > 0.0:
		return
	_ask_t = ROSTER_RETRY
	roster_requests += 1
	Net.request_props(land)


## Client: forget the roster and ask again (a reconnect, a gap).
func resync() -> void:
	has_roster = false
	_ask_t = 0.0


func _drive_holds(delta: float) -> void:
	for p: PhysicsProp in props.values():
		if not is_instance_valid(p) or p.holder == 0:
			continue
		var xf := holder_transform(p.holder)
		if xf.origin == Vector3.INF:
			release(p, Vector3.ZERO)   # holder gone (left, or another region)
			continue
		if p.holder == Net.my_id():
			var pl := local_player()
			if pl and (bool(pl.get(&"dead")) or (pl.has_method(&"is_dodging") and pl.call(&"is_dodging"))):
				release(p, Vector3.ZERO)
				continue
		if p.hold_kind() == "drag" and xf.origin.distance_to(p.global_position) > DRAG_REACH + 1.6:
			release(p, Vector3.ZERO)   # snagged on something: let go
			continue
		p.follow_holder(xf, delta)


## Client: our hands are full exactly while the host's snapshots say we
## hold something.
func _watch_own_hold() -> void:
	var pl := local_player()
	if pl == null:
		return
	var held := local_held()
	var mode := held.hold_kind() if held else ""
	if str(pl.get(&"hold_mode")) != mode:
		pl.set(&"hold_mode", mode)


func _send_pushes(delta: float) -> void:
	_push_t -= delta
	if _push_t > 0.0 or _push_acc.is_empty():
		return
	_push_t = PUSH_SEND
	for id: int in _push_acc:
		var a: Array = _push_acc[id]
		Net.request_prop(id, &"push", a[0], float(a[1]) * float(a[2]))
		forwarded_pushes += 1
	_push_acc.clear()


func _snapshots(delta: float) -> void:
	_snap_t -= delta
	_key_t -= delta
	if _snap_t > 0.0:
		return
	_snap_t = 1.0 / SNAP_HZ
	var full := _key_t <= 0.0
	if full:
		_key_t = KEYFRAME
	var out := []
	for id: int in props:
		var p: PhysicsProp = props[id]
		if not is_instance_valid(p):
			continue
		var q := p.global_basis.get_rotation_quaternion()
		var last: Array = _sent.get(id, [])
		if not full and not last.is_empty() and (last[0] as Vector3).distance_to(p.global_position) < 0.01 \
				and (last[1] as Quaternion).angle_to(q) < 0.01 and int(last[2]) == p.holder:
			continue
		_sent[id] = [p.global_position, q, p.holder]
		out.append([id, p.global_position, q, p.holder])
	if out.is_empty():
		return
	sent_snapshots += 1
	sent_entries += out.size()
	Net.send_props(land, out)


func _send_now(p: PhysicsProp) -> void:
	_sent.erase(p.net_id)   # in the next snapshot whatever happens


## The whole set, for a client arriving or coming back.
func roster() -> Array:
	var out := []
	for id: int in props:
		var p: PhysicsProp = props[id]
		if is_instance_valid(p) and p.is_alive():
			out.append([id, p.kind, p.global_position, p.global_basis.get_rotation_quaternion(), p.holder, p.is_open])
	return out


## Client: the host's roster replaces whatever we had.
func on_roster(p_land: String, list: Array) -> void:
	if p_land != land:
		return   # meant for a land we are not in (yet, or any more)
	for p: PhysicsProp in props.values():
		if is_instance_valid(p):
			p.queue_free()
	props.clear()
	var arr: Array = region.get(&"props") if region else []
	arr.clear()
	for e: Array in list:
		if e.size() < 6 or not PhysicsProp.KINDS.has(str(e[1])):
			continue
		var p := PhysicsProp.make(str(e[1]))
		p.net_id = int(e[0])
		region.add_child(p)
		p.make_puppet()
		p.net_place(Transform3D(Basis(e[3] as Quaternion), e[2] as Vector3), int(e[4]), true)
		if bool(e[5]):
			p.open_now()
		props[p.net_id] = p
		arr.append(p)
	has_roster = true


func on_snapshot(p_land: String, list: Array) -> void:
	if p_land != land or not has_roster:
		return
	for e: Array in list:
		if e.size() < 4:
			continue
		var p := prop(int(e[0]))
		if p == null and not props.has(int(e[0])):
			resync()   # a prop we never had: our roster is stale
			return
		if p:
			var was := p.holder
			p.net_place(Transform3D(Basis(e[2] as Quaternion), e[1] as Vector3), int(e[3]))
			if was == 0 and p.holder != 0:
				p.take(p.holder, CARRY_OFFSET if p.hold_kind() == "carry" else Vector3.ZERO)
			elif was != 0 and p.holder == 0:
				p.drop(Vector3.ZERO)


func on_event(p_land: String, id: int, ev: StringName, v: Vector3) -> void:
	if p_land != land:
		return
	var p := prop(id)
	if p == null:
		return
	match ev:
		&"break":
			props.erase(id)
			p.break_now(v if v != Vector3.ZERO else Vector3.FORWARD)
		&"open":
			p.open_now()


## Totals for the profiler overlay and tests.
func stats() -> Dictionary:
	var moving := 0
	for p: PhysicsProp in props.values():
		if is_instance_valid(p) and not p.sleeping and not p.freeze:
			moving += 1
	return {"props": props.size(), "awake": moving, "snapshots": sent_snapshots, "entries": sent_entries,
		"applied": applied_requests, "rejected": rejected_requests, "pushes_sent": forwarded_pushes,
		"land": land, "roster_requests": roster_requests}
