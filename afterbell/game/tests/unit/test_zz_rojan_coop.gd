extends TestCase
## Rojan, Stage 4 (docs/ROJAN.md): co-op on the map. The host checks every
## round a client lands against that gun's range, rate and damage; sides
## decide who may shoot whom (no friendly fire); a client's soldiers are
## puppets moved by the host's snapshots; soldiers fight the players of
## the other side. The two-process proof is tools/rojan_net_smoke.sh.

var rj: Rojan
var _peers := {}


func before_each() -> void:
	Campaign.new_campaign()
	_peers = Net.peers.duplicate(true)


func after_each() -> void:
	Net.peers = _peers
	RojanSoldier.net_hit_hook = Callable()
	RemotePlayer.net_hit_hook = Callable()
	if is_instance_valid(rj):
		rj.queue_free()
	rj = null
	get_tree().paused = false
	await frames(2)


func _load() -> void:
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(30)


func test_each_gun_has_its_own_limits() -> void:
	assert_eq(Net.gun_cap("rifle"), 62.0 * 2.5 * 1.5, "a rifle round: full damage, head shot, half again")
	assert_eq(Net.gun_cap("sidearm"), 24.0 * 1.5, "a sidearm round has no head-shot factor")
	assert_eq(Net.gun_cap("cannon"), 0.0, "an unknown gun does nothing")
	assert_eq(Net.gun_rate("rifle"), 2, "a bolt-action rifle: one round a second and one to spare")
	assert_eq(Net.gun_rate("sidearm"), 5, "the sidearm fires faster")
	var a := Vector3.ZERO
	assert_true(Net.gun_reaches("rifle", a, Vector3(450.0, 0, 0)), "the rifle reaches 450 m")
	assert_true(not Net.gun_reaches("rifle", a, Vector3(470.0, 0, 0)), "but not 470 m")
	assert_true(Net.gun_reaches("sidearm", a, Vector3(48.0, 0, 0)), "the sidearm reaches 45 m (and a little)")
	assert_true(not Net.gun_reaches("sidearm", a, Vector3(120.0, 0, 0)), "a sidearm round from 120 m is refused")
	assert_true(not Net.gun_reaches("rifle", Vector3.INF, Vector3.ZERO), "a shooter nowhere is refused")


func test_sides_are_cleaned() -> void:
	assert_eq(Net.clean_side("militia"), "militia", "militia")
	assert_eq(Net.clean_side("peshmerga"), "peshmerga", "peshmerga")
	assert_eq(Net.clean_side("pirates"), "peshmerga", "anything else is Peshmerga")
	assert_eq(Net.clean_side(null), "peshmerga", "nothing is Peshmerga")
	var d := Net._sanitize({"name": "A", "side": "militia"})
	assert_eq(d.side, "militia", "a joining player's side is kept")
	assert_eq(Net._sanitize({"side": 7}).side, "peshmerga", "a bad side is replaced")


func test_soldiers_fight_the_other_side_of_players() -> void:
	await _load()
	assert_true(rj.player.is_in_group(RojanSoldier.FIGHTERS), "the player is a fighter on the map")
	assert_eq(rj.player.team, &"player", "alone, the player is Peshmerga")
	var mil: RojanSoldier = null
	var pesh: RojanSoldier = null
	for s in rj.forces.soldiers:
		if s.side == "militia" and mil == null:
			mil = s
		if s.side == "peshmerga" and pesh == null:
			pesh = s
	assert_true(mil._foes().has(rj.player), "a militia soldier fights a Peshmerga player")
	assert_true(not pesh._foes().has(rj.player), "a Peshmerga soldier does not")
	rj.player.team = &"enemy"   # as a Varn player
	assert_true(not mil._foes().has(rj.player), "a militia soldier spares a Varn player")
	assert_true(pesh._foes().has(rj.player), "a Peshmerga soldier fights a Varn player")
	rj.player.team = &"player"


func test_a_puppet_follows_the_host_and_forwards_hits() -> void:
	await _load()
	var s := rj.forces.soldiers[0]
	s.puppet = true
	var to := s.global_position + Vector3(4.0, 0.0, 0.0)
	s.net_apply(to, 1.0, 0.5, 1)
	await physics_frames(30)
	assert_true(s.global_position.distance_to(to) < 0.3, "it moves to where the host says")
	assert_near(s.health, s.max_health * 0.5, 0.5, "with the host's health")
	assert_true(s.crouching, "and crouches when the host's does")
	var h0 := s.health
	assert_true(not s.take_hit(Hit.make(30.0, Hit.Kind.LIGHT, rj.player)), "with no link to a host, a hit on a puppet is refused")
	assert_eq(s.health, h0, "and does nothing")
	var got := []
	RojanSoldier.net_hit_hook = func(who: RojanSoldier, hit: Hit) -> bool:
		got.append([who, hit.amount])
		return true
	assert_true(s.take_hit(Hit.make(30.0, Hit.Kind.LIGHT, rj.player)), "with the link, the hit goes to the host")
	assert_eq(got.size(), 1, "once")
	assert_eq(s.health, h0, "and only the host's word changes its health")
	s.net_apply(to, 1.0, 0.0, 2)
	assert_true(not s.is_alive(), "it falls when the host's soldier does")


func test_the_host_checks_sides_and_reach() -> void:
	await _load()
	var rn := RojanNet.new()
	rn.rojan = rj
	rn.region = rj
	var pesh: RojanSoldier = null
	var mil: RojanSoldier = null
	for s in rj.forces.soldiers:
		if s.side == "peshmerga" and s.place == "peshmerga_base" and pesh == null:
			pesh = s
		if s.side == "militia" and mil == null:
			mil = s
	# a Varn player 30 m from a Peshmerga soldier
	var shooter := RemotePlayer.new().setup(5, "Varn", 0)
	rj.add_child(shooter)
	shooter.global_position = pesh.global_position + Vector3(30.0, 0.0, 0.0)
	shooter.health = 1.0
	rn.remotes[5] = shooter
	Net.peers[5] = Net._sanitize({"name": "Varn", "side": "militia"})
	Net.peers[6] = Net._sanitize({"name": "Varn Two", "side": "militia"})
	var ip := rj.forces.soldiers.find(pesh)
	var im := rj.forces.soldiers.find(mil)
	var h0 := pesh.health
	assert_true(rn.apply_gun_shot(5, ip, "rifle", 30.0, pesh.aim_point()), "a Varn round on a Peshmerga soldier lands")
	assert_near(pesh.health, h0 - 30.0, 0.01, "for its damage")
	var m0 := mil.health
	assert_true(not rn.apply_gun_shot(5, im, "rifle", 30.0, mil.aim_point()), "a Varn round on a Varn soldier is refused")
	assert_eq(mil.health, m0, "no friendly fire")
	assert_true(not rn.apply_gun_shot(5, -6, "rifle", 30.0, Vector3.ZERO), "nor on a Varn player")
	assert_true(not rn.apply_gun_shot(5, -5, "rifle", 30.0, Vector3.ZERO), "nor on themself")
	# the sidearm from 30 m: inside its reach; from 200 m: not
	var h1 := pesh.health
	assert_true(rn.apply_gun_shot(5, ip, "sidearm", 10.0, pesh.aim_point()), "a sidearm round from 30 m lands")
	shooter.global_position = pesh.global_position + Vector3(200.0, 0.0, 0.0)
	assert_true(not rn.apply_gun_shot(5, ip, "sidearm", 10.0, pesh.aim_point()), "a sidearm round from 200 m is refused")
	assert_near(pesh.health, h1 - 10.0, 0.01, "only the first counted")
	shooter.health = 0.0
	shooter.global_position = pesh.global_position + Vector3(30.0, 0.0, 0.0)
	assert_true(not rn.apply_gun_shot(5, ip, "rifle", 30.0, pesh.aim_point()), "a downed player's round is refused")
	rn.free()


## B15: carried back to the base is a long jump. It must be announced
## (warped), or a co-op host's MoveGuard cuts it and refuses the player's
## shots and uses for seconds afterwards.
func test_being_carried_back_to_base_is_an_announced_jump() -> void:
	await _load()
	var p := rj.player
	var to := [Vector3.INF]
	p.warped.connect(func(at: Vector3) -> void: to[0] = at)
	p.global_position += Vector3(60.0, 0.0, 0.0)
	rj._on_player_downed()
	var end := Time.get_ticks_msec() + 8000
	while Time.get_ticks_msec() < end and not p.input_enabled:
		await get_tree().physics_frame
	assert_true(p.input_enabled, "back on their feet")
	assert_true(to[0] != Vector3.INF and to[0].distance_to(p.last_safe_position) < 0.01, "the jump to the base was announced (%s)" % to[0])


## TD2: the host refuses a round through a wall: no clear line from where
## it last saw the shooter to the target.
func test_the_host_refuses_rounds_through_walls() -> void:
	await _load()
	var rn := RojanNet.new()
	rn.rojan = rj
	rn.region = rj
	var pesh: RojanSoldier = null
	for s in rj.forces.soldiers:
		if s.side == "peshmerga" and s.place == "peshmerga_base":
			pesh = s
			break
	var shooter := RemotePlayer.new().setup(5, "Varn", 0)
	rj.add_child(shooter)
	var at := pesh.global_position + Vector3(12.0, 0.0, 0.0)
	at.y = rj.terrain.height(at.x, at.z)
	shooter.global_position = at
	shooter.health = 1.0
	rn.remotes[5] = shooter
	Net.peers[5] = Net._sanitize({"name": "Varn", "side": "militia"})
	var ip := rj.forces.soldiers.find(pesh)
	await physics_frames(2)
	assert_true(rn.line_of_fire(shooter, pesh.global_position, pesh), "open ground: a clear line")
	# a wall 4 m high and 8 m wide between them
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.4, 4.0, 8.0)
	cs.shape = box
	wall.add_child(cs)
	rj.add_child(wall)
	wall.global_position = (pesh.global_position + at) * 0.5 + Vector3.UP * 1.5
	await physics_frames(2)
	var h0 := pesh.health
	assert_true(not rn.line_of_fire(shooter, pesh.global_position, pesh), "the wall blocks the line")
	assert_true(not rn.apply_gun_shot(5, ip, "rifle", 30.0, pesh.aim_point()), "a round through the wall is refused")
	assert_eq(pesh.health, h0, "and does nothing")
	# a low wall (0.8 m): a round over it still lands
	box.size = Vector3(0.4, 0.8, 8.0)
	wall.global_position = (pesh.global_position + at) * 0.5 + Vector3.UP * 0.4
	await physics_frames(2)
	assert_true(rn.apply_gun_shot(5, ip, "rifle", 30.0, pesh.aim_point()), "a round over a low wall lands")
	wall.queue_free()
	rn.free()


## A client's word on the missions counts only for a living Peshmerga player
## who stands by the person or the thing, and only for the step asked for.
func test_the_host_checks_who_moves_a_mission_on() -> void:
	await _load()
	var m := rj.mission
	var net := RojanNet.new()
	net.rojan = rj
	var r := RemotePlayer.new().setup(7, "A", 0)
	rj.add_child(r)
	r.global_position = rj.terrain.ground(Vector2(-1300, 900))
	r.team = &"player"
	r.health = 1.0
	net.remotes[7] = r
	var road := QuestsRojan.ROAD
	assert_false(net.apply_mission(7, "start", road), "from a kilometre away: no")
	assert_false(net.apply_mission(8, "start", road), "a peer nobody knows: no")
	r.global_position = rj.terrain.ground(m.where("elder") + Vector2(2, 0))
	for bad: Array in [["start", QuestsRojan.FORT], ["start", "q_nothing"], ["clear", "militia_outpost"], ["reach", "lookout"], ["talk", "elder"],
			["talk", ""], ["take", "medicine"], ["take", "../save"], ["done", road], ["", ""]]:
		assert_false(net.apply_mission(7, bad[0], bad[1]), "%s: no" % [bad])
	assert_false(m.quests.is_started(road), "nothing has started")
	r.team = &"enemy"
	assert_false(net.apply_mission(7, "start", road), "a Varn player: no")
	r.team = &"player"
	r.health = 0.0
	assert_false(net.apply_mission(7, "start", road), "from the ground: no")
	r.health = 1.0
	assert_true(net.apply_mission(7, "start", road), "standing by the elder: yes")
	assert_false(net.apply_mission(7, "start", road), "but not twice")
	assert_false(net.apply_mission(7, "talk", "commander"), "the commander is far away")
	net.free()


func test_the_co_op_progress_file_is_checked() -> void:
	var done := {"step": 3, "count": 0, "done": true}
	var keep := RojanMission.parse_coop({QuestsRojan.ROAD: done, QuestsRojan.MEDICINE: {"step": 1, "count": 0, "done": false}})
	assert_eq(keep.keys(), [QuestsRojan.ROAD], "what is done is kept, what is half way starts again")
	for bad: Variant in [null, 7, "x", [], {"q_other": done}, {QuestsRojan.ROAD: "done"}, {QuestsRojan.FORT: done}, {QuestsRojan.ROAD: {"step": 99, "count": -4, "done": "yes"}}]:
		assert_true(RojanMission.parse_coop(bad).is_empty(), "%s: refused" % [bad])


## A client's own steps change nothing here; the host's word does, once it
## has been checked.
func test_a_client_follows_the_hosts_missions() -> void:
	await _load()
	var m := rj.mission
	var net := RojanNet.new()
	net.rojan = rj
	Net.mode = Net.Mode.CLIENT
	assert_false(m.act("start", QuestsRojan.ROAD), "a client cannot move a mission on")
	for bad: Dictionary in [{"q_other": {"step": 0, "count": 0, "done": false}}, {QuestsRojan.ROAD: 5}, {QuestsRojan.ROAD: {"step": "x"}}]:
		net.on_mission(bad)
		assert_false(m.quests.is_started(QuestsRojan.ROAD), "a bad word from the host is dropped")
	net.on_mission({QuestsRojan.ROAD: {"step": 1, "count": 0, "done": false}})
	assert_true(m.attacking(), "the host's word is taken")
	assert_false(m.attack_lost(), "and a fall is no failure while others fight")
	Net.mode = Net.Mode.OFFLINE
	net.free()
