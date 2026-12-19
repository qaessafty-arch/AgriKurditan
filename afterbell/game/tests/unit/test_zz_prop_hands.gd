extends TestCase
## Hands on props and who owns them (PropSync): a box is carried and thrown
## and the throw lands a blow; a crate is grabbed and dragged both ways; a
## cache opens once and gives loot once, and stays open in the save; the
## authority turns down requests from too far away, too often, or for a
## prop someone else holds; a client builds puppets from the host's roster,
## follows snapshots and breaks them on the host's word; and a friend's
## replicated character bends the grass.

var _root: Node3D
var _region: FakeRegion
var _sync: PropSync


class FakeRegion:
	extends Node3D
	var player: Player
	var props: Array = []
	var net: NetWorld
	var hud: HUD


class Dummy:
	extends Node3D
	## A target on the enemy team that counts the blows it takes.
	var team: StringName = &"enemy"
	var hits := 0
	var last := 0.0
	func _ready() -> void:
		add_to_group(PlayerCombat.COMBATANT_GROUP)
	func is_alive() -> bool:
		return true
	func combat_candidate() -> Dictionary:
		return {"pos": global_position + Vector3.UP * 0.9, "radius": 0.5}
	func take_hit(hit: Hit) -> bool:
		hits += 1
		last = hit.amount
		return true


func before_each() -> void:
	Campaign.new_campaign()
	Reactions.reset()
	_root = Node3D.new()
	add_child(_root)
	_region = FakeRegion.new()
	_root.add_child(_region)
	_sync = PropSync.new().setup(_region)
	_region.add_child(_sync)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(80, 1, 80)
	cs.shape = bs
	body.add_child(cs)
	body.position = Vector3(0, -0.5, 0)
	_region.add_child(body)


func after_each() -> void:
	if is_instance_valid(_root):
		_root.queue_free()
	Reactions.reset()
	Campaign.new_campaign()
	await frames(2)


func _prop(kind: String, at: Vector3, key := "") -> PhysicsProp:
	var p := PhysicsProp.make(kind)
	_region.add_child(p)
	p.global_position = at
	_region.props.append(p)
	_sync.register(p, key if key != "" else "test/prop/%d" % _region.props.size())
	return p


func _player(at: Vector3) -> Player:
	var p := Player.new()
	p.add_to_group("player")
	_region.add_child(p)
	p.global_position = at
	_region.player = p
	return p


func _remote(id: int, at: Vector3) -> RemotePlayer:
	if _region.net == null:
		_region.net = NetWorld.new()
	var r := RemotePlayer.new().setup(id, "Friend", 0)
	_region.add_child(r)
	r.set_state(at, 0.0, 0.0, true, 0.0, 1.0, "test")
	_region.net.remotes[id] = r
	return r


func test_carry_and_throw_a_box() -> void:
	var p := _player(Vector3(0, 0.05, 0))
	var b := _prop("box", Vector3(0, 0, 1.2))
	await physics_frames(10)
	assert_eq(b.action_name(), "carry", "a box is picked up")
	_sync.use(b)
	assert_eq(b.holder, Net.my_id(), "held by us")
	assert_eq(p.hold_mode, "carry", "the player's hands are full")
	assert_eq(_sync.local_held(), b, "and it knows what we hold")
	p.move_override = Vector2(1, 0)
	await physics_frames(60)
	p.move_override = Vector2.INF
	await physics_frames(5)
	var want := p.global_position + p.facing * PropSync.CARRY_OFFSET.z
	assert_true(Vector2(b.global_position.x - want.x, b.global_position.z - want.z).length() < 0.15,
		"it rides in front of the player (%s vs %s)" % [b.global_position, want])
	assert_true(b.global_position.y > p.global_position.y + 0.8, "at chest height")
	var dummy := Dummy.new()
	_region.add_child(dummy)
	dummy.global_position = p.global_position + p.facing * 3.0
	_sync.release_local(true)
	assert_eq(b.holder, 0, "thrown: let go")
	assert_eq(p.hold_mode, "", "hands free again")
	await physics_frames(2)
	assert_true(b.linear_velocity.dot(p.facing) > 5.0, "it flies where the player faces (%.1f)" % b.linear_velocity.dot(p.facing))
	await physics_frames(40)
	assert_eq(dummy.hits, 1, "the throw lands one blow on what it meets")
	assert_near(dummy.last, PhysicsProp.THROW_DAMAGE, 0.01, "of the throw's damage")


func test_drag_a_crate_both_ways() -> void:
	var p := _player(Vector3(0, 0.05, 0))
	var c := _prop("crate", Vector3(0, 0, 1.3))
	await physics_frames(10)
	p.facing = Vector3(0, 0, 1)
	_sync.use(c)
	assert_eq(c.holder, Net.my_id(), "grabbed")
	assert_eq(p.hold_mode, "drag", "dragging")
	var z0 := c.global_position.z
	p.move_override = Vector2(0, -1)   # walk back (-z is "up" on the stick)
	await physics_frames(90)
	p.move_override = Vector2.INF
	var pulled := c.global_position.z - z0
	assert_true(pulled < -0.8 or pulled > 0.8, "walking moves it with us (%.2f)" % pulled)
	assert_near(p.facing.z, 1.0, 0.05, "the player keeps facing the crate while dragging")
	var gap := Vector2(c.global_position.x - p.global_position.x, c.global_position.z - p.global_position.z).length()
	assert_between(gap, 0.6, PropSync.DRAG_REACH + 0.6, "at arm's length (%.2f)" % gap)
	var z1 := c.global_position.z
	p.move_override = Vector2(0, 1) if pulled < 0.0 else Vector2(0, -1)
	await physics_frames(90)
	p.move_override = Vector2.INF
	assert_true(absf(c.global_position.z - z1) > 0.5, "and the other way too (%.2f)" % (c.global_position.z - z1))
	_sync.release_local(false)
	assert_eq(c.holder, 0, "let go")
	assert_eq(p.hold_mode, "", "hands free")


func test_cache_opens_once_and_gives_loot_once() -> void:
	_player(Vector3(0, 0.05, 0))
	var k := _prop("cache", Vector3(0, 0, 1.4), "test/cache/0")
	await physics_frames(5)
	assert_eq(k.action_name(), "open", "a shut cache opens")
	assert_false(k.is_in_group(PlayerCombat.COMBATANT_GROUP), "and is not something to smash")
	var found := [0]
	var count := func(_i: Dictionary) -> void: found[0] += 1
	Campaign.item_found.connect(count)
	_sync.use(k)
	assert_true(k.is_open, "it opens")
	assert_eq(found[0], 1, "one item found")
	assert_true(Campaign.is_destroyed("test/cache/0"), "the save remembers it is open")
	_sync.use(k)
	_sync._use(Net.my_id(), k)
	assert_eq(found[0], 1, "using it again gives nothing more")
	var again := _prop("cache", Vector3(4, 0, 1.4), "test/cache/0")
	assert_true(again.is_open, "the same cache placed again (next visit) is already open")
	_sync.use(again)
	assert_eq(found[0], 1, "and empty")
	Campaign.item_found.disconnect(count)


func test_the_authority_checks_requests() -> void:
	_player(Vector3(20, 0.05, 20))
	var b := _prop("box", Vector3(0, 0, 0))
	var c := _prop("crate", Vector3(5, 0, 0))
	await physics_frames(5)
	var far := _remote(7, Vector3(0, 0, 9))
	_sync.apply_request(7, b.net_id, &"use", Vector3.ZERO, 0.0)
	assert_eq(b.holder, 0, "too far away: refused")
	assert_eq(_sync.rejected_requests, 1, "and counted")
	_sync.apply_request(99, b.net_id, &"use", Vector3.ZERO, 0.0)
	assert_eq(b.holder, 0, "a player who is not here: refused")
	far.set_state(Vector3(0, 0, 1.0), 0.0, 0.0, true, 0.0, 1.0, "test")
	far.global_position = Vector3(0, 0, 1.0)
	_sync.apply_request(7, b.net_id, &"use", Vector3.ZERO, 0.0)
	assert_eq(b.holder, 7, "close enough: the friend picks it up")
	var other := _remote(8, Vector3(0.5, 0, 1.0))
	other.global_position = Vector3(0.5, 0, 1.0)
	_sync.apply_request(8, b.net_id, &"use", Vector3.ZERO, 0.0)
	assert_eq(b.holder, 7, "someone else's box cannot be taken from them")
	await physics_frames(3)
	assert_true(b.global_position.distance_to(Vector3(0, 0, 1.0) + Vector3(0, 1.05, 0.55)) < 0.3,
		"the host carries it at the friend's replicated hands (%s)" % b.global_position)
	_sync.apply_request(7, b.net_id, &"use", Vector3.ZERO, 0.0)   # a second prop while holding
	_sync.apply_request(7, c.net_id, &"use", Vector3.ZERO, 0.0)
	assert_eq(c.holder, 0, "one prop per pair of hands")
	_sync.remove_from_group(&"none")
	_region.net.remotes.erase(7)
	far.queue_free()
	await physics_frames(2)
	assert_eq(b.holder, 0, "the holder left: it drops")
	var before := _sync.rejected_requests
	for i in PropSync.REQUESTS_PER_SECOND + 6:
		_sync.apply_request(8, c.net_id, &"push", Vector3(1, 0, 0), 0.1)
	assert_true(_sync.rejected_requests - before >= 6, "a flood is cut off (%d refused)" % (_sync.rejected_requests - before))
	other.global_position = Vector3(5.6, 0, 0)
	assert_true(_sync.applied_requests >= 1, "pushes from a player beside it count")


func test_client_puppets_follow_the_host() -> void:
	var list := [[3, "crate", Vector3(1, 0, 2), Quaternion(Vector3.UP, 0.5), 0, false],
		[4, "cache", Vector3(4, 0, 2), Quaternion(), 0, true],
		[5, "nonsense", Vector3.ZERO, Quaternion(), 0, false]]
	_sync.on_roster("another_land", list)
	assert_eq(_sync.props.size(), 0, "a roster for another land is ignored")
	assert_false(_sync.has_roster, "and does not count as ours")
	_sync.on_roster(_sync.land, list)
	assert_eq(_sync.props.size(), 2, "the roster's props are built (bad kinds skipped)")
	assert_true(_sync.has_roster, "the roster of our land is held")
	var c := _sync.prop(3)
	assert_true(c.puppet and c.freeze, "as frozen puppets")
	assert_true(c.global_position.distance_to(Vector3(1, 0, 2)) < 0.01, "where the host has them")
	assert_true(_sync.prop(4).is_open, "an opened cache arrives open")
	_sync.on_snapshot("another_land", [[3, Vector3(9, 0, 9), Quaternion(), 0]])
	_sync.on_snapshot(_sync.land, [[3, Vector3(3, 0, 2), Quaternion(), 0]])
	await physics_frames(30)
	assert_true(c.global_position.distance_to(Vector3(3, 0, 2)) < 0.05, "snapshots move them smoothly (%s)" % c.global_position)
	assert_true(c.freeze and c.freeze_mode == RigidBody3D.FREEZE_MODE_KINEMATIC, "a puppet runs no physics of its own")
	c.shove(Vector3(10, 0, 0))
	await physics_frames(5)
	assert_true(c.global_position.distance_to(Vector3(3, 0, 2)) < 0.05, "a client cannot shove the host's prop")
	_sync.on_event("another_land", 3, &"break", Vector3.RIGHT)
	await frames(2)
	assert_true(is_instance_valid(c), "another land's break leaves ours alone")
	_sync.on_event(_sync.land, 3, &"break", Vector3.RIGHT)
	await frames(2)
	assert_false(is_instance_valid(c), "it breaks on the host's word")
	assert_true(_sync.prop(3) == null, "and is forgotten")
	_sync.on_snapshot(_sync.land, [[99, Vector3.ZERO, Quaternion(), 0]])
	assert_false(_sync.has_roster, "a prop we never had: the roster is asked for again")


func test_friends_bend_the_grass() -> void:
	var r := _remote(11, Vector3(6, 0, 6))
	await frames(2)
	assert_true(r.is_in_group(Reactions.GROUP), "a friend's character is a grass source")
	var hit := false
	for s: Array in Reactions.sources():
		if (s[0] as Vector3).distance_to(Vector3(6, 0, 6)) < 0.1:
			hit = true
	assert_true(hit, "bending from their replicated position")
