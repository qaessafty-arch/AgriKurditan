extends Node
## Two-process co-op on the Rojan map (docs/ROJAN.md, Stage 4), over real
## ENet on localhost. Run by tools/rojan_net_smoke.sh: one process with
## --role=host (Peshmerga), one with --role=client (Varn Militia). Each
## prints RNET_OK / RNET_FAIL lines and exits.

const PORT := 24798


func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var d := Driver.new()
	d.role = str(args.get("role", "host"))
	d.friends = args.has("friends")
	d.name = "RojanNetSmokeDriver"
	get_tree().root.add_child.call_deferred(d)


class Driver extends Node:
	var role := "host"
	var friends := false          ## both Peshmerga: the missions together
	var _fails := 0

	## What each made in the fitting room.
	var LOOKS := {"host": PersonLook.new().take_face(false, 4).code(), "client": PersonLook.new().take_face(true, 2).code()}

	func _ready() -> void:
		get_tree().create_timer(1100.0).timeout.connect(func() -> void:
			_check(false, "timed out")
			_finish())
		Campaign.coop_path = "user://rojan_net_smoke_clock_%s.json" % role
		Net.profile.name = "Smoke " + role.capitalize()   # not stored
		Net.profile.side = "peshmerga" if role == "host" or friends else "militia"
		Net.profile.person = LOOKS[role]
		if friends:
			if role == "host":
				await _friend_host()
			else:
				await _friend_client()
		elif role == "host":
			await _host()
		else:
			await _client()
		_finish()

	func _check(ok: bool, what: String) -> void:
		print(("RNET_OK  " if ok else "RNET_FAIL") + " [%s] %s" % [role, what])
		if not ok:
			_fails += 1

	func _finish() -> void:
		print("RNET_DONE [%s] fails=%d" % [role, _fails])
		get_tree().quit(1 if _fails > 0 else 0)

	## Waits for `cond` for up to `seconds` of game time (see net_smoke.gd).
	func _wait(cond: Callable, seconds: float) -> bool:
		var ticks := int(seconds * Engine.physics_ticks_per_second)
		var start := Engine.get_physics_frames()
		var wall_until := Time.get_ticks_msec() + int(seconds * 4000.0)
		while Engine.get_physics_frames() - start < ticks and Time.get_ticks_msec() < wall_until:
			if cond.call():
				return true
			await get_tree().process_frame
		return cond.call()

	## A marker file the other process waits for (both run on one machine).
	func _mark(path: String) -> void:
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string("{}")
		f.close()

	func _rojan() -> Rojan:
		return get_tree().current_scene as Rojan

	## The first Peshmerga soldier at the base (the client's target).
	func _target_index(rj: Rojan) -> int:
		for i in rj.forces.soldiers.size():
			var s := rj.forces.soldiers[i]
			if s.side == "peshmerga" and s.place == "peshmerga_base":
				return i
		return -1

	## Where the client stands to shoot: on the slope 300 m west of the
	## base, beyond its soldiers' sight but inside the rifle's reach (about
	## 385 m with the climb), with a clear line down over the ground. The
	## host refuses rounds through hills (TD2); the old spot 380 m east had
	## a hill 21 m above the line.
	static func stand(rj: Rojan) -> Vector3:
		var c: Vector2 = RojanTerrain.PLACES.peshmerga_base.at + Vector2(-300.0, 0.0)
		return rj.terrain.ground(c) + Vector3.UP * 0.3

	func _host() -> void:
		_check(Net.host(PORT) == OK, "server opened on %d" % PORT)
		Net.region_id = Net.ROJAN
		SceneLoader.go(Rojan.SCENE_PATH)
		_check(await _wait(func() -> bool: return _rojan() != null and _rojan().net != null, 60.0), "Rojan loaded with its NetWorld")
		var rj := _rojan()
		if rj == null:
			return
		_check(rj.my_side == "peshmerga" and rj.player.team == &"player", "the host is Peshmerga")
		_check(await _wait(func() -> bool: return Net.peers.size() == 1, 90.0), "a client joined")
		_check(await _wait(func() -> bool: return rj.net.remotes.size() == 1, 120.0), "the client's character appears")
		_check(not rj.net.remotes.is_empty() and rj.net.remotes.values()[0].model.person.code() == LOOKS.client, "with the face they chose")
		if rj.net.remotes.is_empty():
			return
		var rp: RemotePlayer = rj.net.remotes.values()[0]
		_check(await _wait(func() -> bool: return rp.team == &"enemy", 10.0), "the client is on the Varn side (an enemy here)")
		_check(rp.is_in_group(RojanSoldier.FIGHTERS), "soldiers can see the client as a fighter")
		# the client rides each of its own; we see them on it
		for k: String in ["horse", "eagle", "offroader"]:
			_check(await _wait(func() -> bool: return rp.ride.kind == k, 40.0), "the client is seen on its %s" % k)
			if k == "eagle":
				_check(await _wait(func() -> bool: return rp.ride.kind == "eagle" and rp.ride.node.global_position.y > rj.terrain.height(rp.global_position.x, rp.global_position.z) + 3.0, 20.0), "and in the air")
		_check(await _wait(func() -> bool: return rp.ride.kind == "", 20.0), "and on foot again")
		var i := _target_index(rj)
		_check(i >= 0, "a Peshmerga soldier at the base")
		if i < 0:
			return
		var s := rj.forces.soldiers[i]
		_check(not s.puppet, "the host runs its soldiers")
		# make a soldier fire once, for the client to draw
		await _wait(func() -> bool: return rp.global_position.distance_to(stand(rj)) < 30.0, 60.0)
		# Tracers go unreliable (Net._soldier_shot), and the client is still
		# building chunks after its long jump when it arrives, so one round
		# can be lost there (docs/BUGS.md B12): fire a short, spaced series.
		for k in 3:
			s._fire(rp.global_position + Vector3.UP * 30.0)
			await get_tree().create_timer(1.5).timeout
		# the client lies down and throws two grenades, one of them from
		# a hand 800 m off: that one is not believed
		_check(await _wait(func() -> bool: return rp.prone, 40.0), "the client is seen lying down")
		_check(await _wait(func() -> bool: return not get_tree().get_nodes_in_group(Grenade.GROUP).is_empty(), 40.0), "its grenade is in the air here")
		_check(await _wait(func() -> bool: return FileAccess.file_exists("user://rojan_net_smoke_nade.json"), 40.0), "both were sent")
		await get_tree().create_timer(2.0).timeout
		_check(rj.net.grenades_taken == 1, "one from out of its reach is refused (%d taken)" % rj.net.grenades_taken)
		DirAccess.remove_absolute("user://rojan_net_smoke_nade.json")
		var h0 := s.health
		_check(await _wait(func() -> bool: return s.health < h0, 90.0), "the client's round lands on the host's soldier (%.0f -> %.0f)" % [h0, s.health])
		var mh := rj.player.stats.max_health
		_check(await _wait(func() -> bool: return rj.player.stats.health < mh, 60.0), "the client's round lands on the host (PvP)")
		# once the client says its rounds are sent, the health it left
		await _wait(func() -> bool: return FileAccess.file_exists("user://rojan_net_smoke_pvp.json"), 60.0)
		await get_tree().create_timer(2.0).timeout
		var hp := rj.player.stats.health
		DirAccess.remove_absolute("user://rojan_net_smoke_pvp.json")
		# the client then sends a round from out of reach: refused
		await _wait(func() -> bool: return FileAccess.file_exists("user://rojan_net_smoke_far.json"), 60.0)
		await get_tree().create_timer(3.0).timeout
		_check(is_equal_approx(rj.player.stats.health, hp), "a round from beyond the rifle's reach is refused (%.0f / %.0f)" % [rj.player.stats.health, hp])
		DirAccess.remove_absolute("user://rojan_net_smoke_far.json")
		_check(await _wait(func() -> bool: return Net.peers.is_empty(), 90.0), "the client left")
		Net.leave("")

	func _client() -> void:
		DirAccess.remove_absolute("user://rojan_net_smoke_far.json")
		DirAccess.remove_absolute("user://rojan_net_smoke_pvp.json")
		DirAccess.remove_absolute("user://rojan_net_smoke_nade.json")
		await get_tree().create_timer(6.0).timeout   # let the host open its port and load
		_check(Net.join("127.0.0.1:%d" % PORT) == OK, "client socket opened")
		_check(await _wait(func() -> bool: return _rojan() != null and _rojan().net != null, 90.0), "the host's welcome took us onto the Rojan map")
		var rj := _rojan()
		if rj == null:
			return
		_check(rj.my_side == "militia" and rj.player.team == &"enemy", "we are Varn Militia")
		_check(rj.home() == "militia_stronghold", "we start at the Varn Stronghold")
		var all_puppets := true
		for s in rj.forces.soldiers:
			all_puppets = all_puppets and s.puppet
		_check(all_puppets, "every soldier here is a puppet of the host's")
		_check(await _wait(func() -> bool: return rj.net.remotes.size() == 1, 40.0), "the host's character appears")
		_check(rj.net.remotes.has(1) and rj.net.remotes[1].model.person.code() == LOOKS.host, "with the face they chose")
		var host: RemotePlayer = rj.net.remotes.get(1)
		_check(host != null and host.team == &"player", "the host is Peshmerga (an enemy to us)")
		var i := _target_index(rj)
		if i < 0 or host == null:
			_check(false, "a target to shoot")
			return
		var s := rj.forces.soldiers[i]
		_check(await _wait(func() -> bool: return s._net_to != Vector3.INF, 30.0), "the host's soldier snapshots arrive")
		var snipers_up := false
		for o in rj.forces.soldiers:
			if o.place == "militia_stronghold" and o.role == "sniper" and o._net_to != Vector3.INF \
					and o._net_to.y > rj.terrain.height(o._net_to.x, o._net_to.z) + 5.0:
				snipers_up = true
		_check(snipers_up, "the stronghold's snipers stand on the towers here too")
		var pl := rj.player
		_check(rj.rides.eagle.wild and not rj.rides.eagle.can_mount(pl), "the eagle is wild at first")
		rj.rides.wild.befriend()
		for m: RideMount in [rj.rides.horse, rj.rides.eagle]:
			pl.teleport_to(m.beside(1) + Vector3.UP * 0.1)
			await get_tree().create_timer(0.5).timeout
			_check(pl.saddle.get_on(m), "we get on our %s" % m.kind)
			await get_tree().create_timer(2.5).timeout
			if m == rj.rides.eagle:
				_check(rj.rides.eagle.take_off(), "and take off")
				await get_tree().create_timer(4.0).timeout
				rj.rides.eagle.land()
				await _wait(func() -> bool: return m.phase == "ground", 20.0)
			_check(pl.saddle.get_off(), "and get down")
			await get_tree().create_timer(1.6).timeout
		pl.teleport_to(rj.car.global_transform * Vector3(-1.6, 0.2, -0.1))
		await get_tree().create_timer(0.5).timeout
		_check(pl.enter_vehicle(rj.car), "we take our off-roader")
		await get_tree().create_timer(2.5).timeout
		_check(pl.exit_vehicle(), "and get out")
		# walk over to where we shoot from (a long jump, announced)
		rj.player.teleport_to(stand(rj))
		rj.chunks.build_all_now(rj.player.global_position)
		var shots0 := rj.net.shots_drawn
		_check(await _wait(func() -> bool: return rj.net.shots_drawn > shots0, 60.0), "a soldier's round fired on the host is drawn here")
		await get_tree().create_timer(2.0).timeout
		# lie down, throw a grenade away from everybody, and claim another
		# from far off
		_check(rj.player.low.lie(), "we lie down")
		await get_tree().create_timer(2.0).timeout
		var hand := rj.player.global_position + Vector3.UP
		var away := (rj.player.global_position - s.global_position).normalized() * 8.0 + Vector3.UP * 5.0
		Net.request_grenade(hand, away)
		await get_tree().create_timer(2.0).timeout
		Net.request_grenade(hand + Vector3(800.0, 0.0, 0.0), away)
		await get_tree().create_timer(0.5).timeout
		_mark("user://rojan_net_smoke_nade.json")
		await get_tree().create_timer(4.0).timeout
		rj.player.set_crouch(false)
		# shoot the soldier's puppet: the hit goes to the host
		var h0 := s.health
		for k in 3:
			var hit := Hit.make(30.0, Hit.Kind.LIGHT, rj.player)
			hit.point = s.aim_point()
			s.take_hit(hit)
			await get_tree().create_timer(1.4).timeout
		_check(await _wait(func() -> bool: return s.health < h0, 30.0), "the host's snapshots show our damage on its soldier")
		# shoot the host's character (PvP)
		for k in 2:
			var hit := Hit.make(20.0, Hit.Kind.LIGHT, rj.player)
			hit.point = host.global_position + Vector3.UP
			host.take_hit(hit)
			await get_tree().create_timer(1.4).timeout
		await get_tree().create_timer(3.0).timeout
		_mark("user://rojan_net_smoke_pvp.json")
		await get_tree().create_timer(6.0).timeout
		# a round claimed at a point 800 m east of the host, 1.2 km from us: refused
		Net.request_gun_shot(-1, "rifle", 20.0, host.global_position + Vector3(800.0, 0.0, 0.0))
		_mark("user://rojan_net_smoke_far.json")
		await get_tree().create_timer(6.0).timeout
		Campaign.world.hour = 21.5
		Net.leave("")
		_check(is_equal_approx(Campaign.world.hour, float(Campaign.default_world().hour)), "leaving puts one's own clock back")
		_check(is_equal_approx(float(SafeFile.read_json(Campaign.coop_path, Campaign.parse_clock, "clock").get("hour", 0.0)), 21.5), "and keeps the shared one for next time")

	# --- the missions, two Peshmerga together ------------------------------

	func _near(rj: Rojan, id: String) -> Vector3:
		var at := rj.mission.where(id)
		return rj.terrain.ground(at + Vector2(1.2, 0.0)) + Vector3.UP * 0.2

	func _friend_host() -> void:
		RojanMission.coop_path = "user://rojan_net_smoke_missions.json"
		SafeFile.remove(RojanMission.coop_path)
		HomesteadNet.coop_path = "user://rojan_net_smoke_land.json"
		SafeFile.remove(HomesteadNet.coop_path)
		_check(Net.host(PORT) == OK, "server opened")
		Net.region_id = Net.ROJAN
		SceneLoader.go(Rojan.SCENE_PATH)
		_check(await _wait(func() -> bool: return _rojan() != null and _rojan().net != null, 60.0), "Rojan loaded")
		var rj := _rojan()
		if rj == null:
			return
		var m := rj.mission
		_check(m.playing() and not m.mirror(), "the host keeps the missions")
		_check(await _wait(func() -> bool: return rj.net.remotes.size() == 1, 120.0), "the friend appears")
		_check(not rj.net.remotes.is_empty() and rj.net.remotes.values()[0].model.person.code() == LOOKS.client, "with the face they chose")
		if rj.net.remotes.is_empty():
			return
		var rp: RemotePlayer = rj.net.remotes.values()[0]
		# we take the wheel; the client asks for a seat, once from too far off
		rj.player.teleport_to(rj.car.global_transform * Vector3(-1.6, 0.2, -0.1))
		await get_tree().create_timer(0.5).timeout
		_check(rj.player.enter_vehicle(rj.car), "the host takes its off-roader")
		_check(await _wait(func() -> bool: return rj.net.seats.seated(rp.peer_id), 40.0), "the client is given a seat in it")
		await get_tree().create_timer(1.0).timeout
		rj.player.move_override = Vector2(0, -1)
		await get_tree().create_timer(2.0).timeout
		rj.player.move_override = Vector2.INF
		var place := rj.net.seats.place_of(rp.peer_id)
		_check(rp.global_position.distance_to(place) < 0.5 and (Net.peers[rp.peer_id].pos as Vector3).distance_to(place) < 3.0, "and is carried along in it")
		_check(await _wait(func() -> bool: return not rj.net.seats.seated(rp.peer_id), 30.0), "and gets out again")
		_check(rj.player.exit_vehicle(true), "the host gets out")
		_check(await _wait(func() -> bool: return m.quests.is_active(QuestsRojan.ROAD), 150.0), "the friend took the mission on, standing by the elder")
		_check(await _wait(func() -> bool: return m.attacking(), 60.0), "the friend spoke with the commander")
		for s in rj.forces.soldiers.duplicate():
			if is_instance_valid(s) and s.place == "militia_outpost":
				s.take_hit(Hit.make(999.0, Hit.Kind.LIGHT, rj.player, Vector3.FORWARD))
		_check(await _wait(func() -> bool: return str(m.step().get("target")) == "elder", 20.0), "the outpost falls on the host")
		_check(await _wait(func() -> bool: return m.quests.is_done(QuestsRojan.ROAD), 90.0), "the friend told the elder: done")
		_check(is_equal_approx(rj.player.combat.armor, RojanMission.VEST_ARMOR), "the host wears the vest too")
		await _together_host(rj, rp)
		# the line to the friend is cut once; they are back by themselves (TD15)
		await _wait(func() -> bool: return FileAccess.file_exists("user://rojan_net_smoke_drop.json"), 60.0)
		DirAccess.remove_absolute("user://rojan_net_smoke_drop.json")
		var gone := rp.peer_id
		(multiplayer.multiplayer_peer as ENetMultiplayerPeer).disconnect_peer(gone)
		_check(await _wait(func() -> bool: return not Net.peers.has(gone), 20.0), "the friend's line drops")
		_check(await _wait(func() -> bool: return Net.peers.size() == 1 and rj.net.remotes.size() == 1 and not rj.net.remotes.has(gone), 90.0), "and they are back, once")
		await _wait(func() -> bool: return Net.peers.is_empty(), 60.0)
		_check(int((SafeFile.read_json(RojanMission.coop_path, RojanMission.parse_coop, "smoke") as Dictionary).size()) == 1, "the co-op progress is kept")
		SafeFile.remove(RojanMission.coop_path)
		Net.leave("")
		var land := SafeFile.read_json(HomesteadNet.coop_path, HomesteadNet.parse, "smoke")
		_check(not land.is_empty() and land.land.claimed and float(land.race.best) > 0.0, "the shared land and the best time are kept")
		SafeFile.remove(HomesteadNet.coop_path)

	# --- marks, the land and the race (F74) -----------------------------------

	func _together_host(rj: Rojan, rp: RemotePlayer) -> void:
		rj.minimap.own = Vector2(-500, 300)
		_check(await _wait(func() -> bool: return not rj.minimap.theirs.is_empty(), 60.0), "the friend's mark is on our map")
		_check(rj.minimap.theirs.size() == 1 and (rj.minimap.theirs[0][1] as Vector2).distance_to(Vector2(400, -600)) < 0.1, "where they set it")
		_check(await _wait(func() -> bool: return rj.land.claimed, 60.0), "the friend took the land for both")
		_check(await _wait(func() -> bool: return rj.land.things.size() == 1 and int(rj.land.things[0].done) == 1, 60.0), "and dug a field on it")
		_check(rj.net.homestead.refused >= 1, "what they asked from too far off was refused")
		var race := rj.race
		_check(await _wait(func() -> bool: return race.state == "call", 60.0), "the friend calls a race")
		race.party.join()
		_check(await _wait(func() -> bool: return race.state == "ready", 60.0), "both are at the line")
		_check(race.ours and race.others.has(rp.peer_id) and race.rivals.size() == 2, "with two of the hamlet's riders")
		_check(await _wait(func() -> bool: return race.state == "on", 30.0), "off")
		race.leave("the host stays behind")
		_check(race.state == "on", "it goes on for the friend")
		var wheat := int(rj.land.goods.wheat)
		_check(await _wait(func() -> bool: return race.best > 0.0, 240.0), "the friend comes home by the host's own count (%s)" % race.ended)
		_check(int(rj.land.goods.wheat) >= wheat, "prizes go to the shared store")
		await get_tree().create_timer(6.0).timeout       # it is written within five

	func _together_client(rj: Rojan) -> void:
		var pl := rj.player
		var land := rj.land
		_check(await _wait(func() -> bool: return rj.net.homestead.heard, 30.0), "the host told us of its land")
		rj.minimap.own = Vector2(400, -600)
		_check(await _wait(func() -> bool: return not rj.minimap.theirs.is_empty(), 30.0), "the host's mark is on our map")
		Net.request_land(1, "claim", [])       # from the hamlet, out of reach
		await get_tree().create_timer(2.0).timeout
		_check(not land.claimed, "asked from far off, nothing is taken")
		pl.teleport_to(rj.terrain.ground(HomesteadRules.AT + Homestead.POST + Vector2(1.5, 0)) + Vector3.UP * 0.2)
		await get_tree().create_timer(2.0).timeout
		_check(land.act("claim"), "at the post we take it")
		var at := Vector2.INF
		for i in 200:
			var p := HomesteadRules.AT + Vector2.from_angle(i * 2.4) * sqrt(i) * 1.5
			if HomesteadRules.refusal("field", p, 0.0, land.things, land.height) == "":
				at = p
				break
		pl.teleport_to(rj.terrain.ground(at) + Vector3.UP * 0.2)
		await get_tree().create_timer(2.0).timeout
		_check(land.act("place", ["field", at.x, at.y, 0.0, land.fresh_id()]), "a field is marked out")
		await get_tree().create_timer(1.0).timeout
		_check(land.act("build", [int(land.things[0].seed)]), "and dug")
		await get_tree().create_timer(3.0).timeout
		_check(land.claimed and land.things.size() == 1 and int(land.things[0].done) == 1, "and the host's word agrees")
		# the race
		var race := rj.race
		pl.teleport_to(race.starter.global_position + Vector3(1.2, 0.2, 1.2))
		await get_tree().create_timer(2.0).timeout
		race.party.join()
		_check(await _wait(func() -> bool: return race.ours, 60.0), "we are in the saddle at the line")
		_check(await _wait(func() -> bool: return race.state == "on", 40.0), "the host lets us go")
		_check(race.rivals.size() == 2 and race.rivals[0].puppet, "the hamlet's riders are the host's")
		var home := [0]
		race.finished.connect(func(p: int, _s: float) -> void: home[0] = p)
		var was0 := race.rivals[0].global_position if not race.rivals.is_empty() else Vector3.ZERO
		# round the course at a gallop, from gate to gate
		var m := pl.saddle.mount
		for i in range(1, race.gates.size() + 1):
			var g := race.gates[i % race.gates.size()]
			for to: Vector2 in [(g.at as Vector2) - (g.way as Vector2) * 3.0, (g.at as Vector2) + (g.way as Vector2) * 3.0]:
				while m and Vector2(m.global_position.x, m.global_position.z).distance_to(to) > 0.6 and home[0] == 0 and race.ours:
					var p := Vector2(m.global_position.x, m.global_position.z).move_toward(to, 15.0 / Engine.physics_ticks_per_second)
					m.global_position = rj.terrain.ground(p)
					await get_tree().physics_frame
		_check(await _wait(func() -> bool: return home[0] > 0, 20.0), "home, place %d (gate %d, %s)" % [home[0], race.next, race.ended])
		_check(race.rivals.is_empty() or race.rivals[0].global_position.distance_to(was0) > 50.0, "the others rode too")
		pl.saddle.get_off()
		await get_tree().create_timer(3.0).timeout

	func _friend_client() -> void:
		DirAccess.remove_absolute("user://rojan_net_smoke_drop.json")
		await get_tree().create_timer(6.0).timeout
		_check(Net.join("127.0.0.1:%d" % PORT) == OK, "client socket opened")
		_check(await _wait(func() -> bool: return _rojan() != null and _rojan().net != null, 90.0), "on the Rojan map")
		var rj := _rojan()
		if rj == null:
			return
		var m := rj.mission
		_check(m.mirror() and m.playing(), "this side follows the host's missions")
		_check(await _wait(func() -> bool: return rj.net.remotes.size() == 1, 60.0), "the host's character appears")
		_check(rj.net.remotes.has(1) and rj.net.remotes[1].model.person.code() == LOOKS.host, "with the face they chose")
		var host: RemotePlayer = rj.net.remotes.get(1)
		var pl := rj.player
		# ride along with the host
		_check(await _wait(func() -> bool: return host.ride.kind == "offroader", 30.0), "the host drives")
		if not host.ride.on():
			return
		var theirs := rj.net.seats.vehicle_of(1)
		pl.teleport_to(rj.terrain.ground(Vector2(theirs.global_position.x + 60.0, theirs.global_position.z)) + Vector3.UP * 0.3)
		await get_tree().create_timer(1.0).timeout
		Net.request_seat(1)
		await get_tree().create_timer(1.5).timeout
		_check(not pl.seat.on, "asked from 60 m off, no seat is given")
		pl.teleport_to(theirs.global_transform * Vector3(1.7, 0.1, -0.1))
		await get_tree().create_timer(1.0).timeout
		Net.request_seat(1)
		_check(await _wait(func() -> bool: return pl.seat.carried, 20.0), "beside it, we are given one")
		var was := pl.global_position
		await get_tree().create_timer(4.5).timeout
		_check(pl.global_position.distance_to(was) > 1.5, "the host's driving carries us (%.1f m)" % pl.global_position.distance_to(was))
		pl.seat.leave()
		await get_tree().create_timer(1.5).timeout
		_check(not pl.seat.on, "and we get out")
		await get_tree().create_timer(3.0).timeout
		# asked for from the base, a kilometre off: refused
		m.ask("start", QuestsRojan.ROAD)
		await get_tree().create_timer(4.0).timeout
		_check(not m.quests.is_started(QuestsRojan.ROAD), "asking from far away starts nothing")
		rj.player.teleport_to(_near(rj, "elder"))
		await get_tree().create_timer(2.0).timeout
		m.ask("start", QuestsRojan.ROAD)
		_check(await _wait(func() -> bool: return m.quests.is_active(QuestsRojan.ROAD), 30.0), "the host's word comes back: taken on")
		rj.player.teleport_to(_near(rj, "commander"))
		await get_tree().create_timer(2.0).timeout
		m.ask("talk", "commander")
		_check(await _wait(func() -> bool: return str(m.step().get("target")) == "elder", 60.0), "and the outpost has fallen")
		_check(rj.hud.objective_label.text.contains("Tell the elder"), "our card says what is next")
		rj.player.teleport_to(_near(rj, "elder"))
		await get_tree().create_timer(2.0).timeout
		m.ask("talk", "elder")
		_check(await _wait(func() -> bool: return m.quests.is_done(QuestsRojan.ROAD), 30.0), "done here too")
		_check(is_equal_approx(rj.player.combat.armor, RojanMission.VEST_ARMOR), "and the vest is worn")
		await _together_client(rj)
		# the line drops: we come back by ourselves (TD15)
		var was_id := multiplayer.get_unique_id()
		_mark("user://rojan_net_smoke_drop.json")
		_check(await _wait(func() -> bool: return Net._reconnecting, 40.0), "the line to the host is lost")
		_check(await _wait(func() -> bool: return not Net._reconnecting and Net.is_client() and multiplayer.get_unique_id() != was_id, 60.0), "and found again without a hand laid on it")
		_check(await _wait(func() -> bool: return _rojan() != null and _rojan().net != null and _rojan().net.remotes.has(1), 90.0), "the host's character is there again")
		if _rojan() and _rojan().land:
			_check(await _wait(func() -> bool: return _rojan().land.party.heard and _rojan().land.claimed, 30.0), "and so is the land")
			_check(_rojan().mission.quests.is_done(QuestsRojan.ROAD), "and what was done stays done")
		await get_tree().create_timer(4.0).timeout
		Net.leave("")
