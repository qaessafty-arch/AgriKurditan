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
		get_tree().create_timer(600.0).timeout.connect(func() -> void:
			_check(false, "timed out")
			_finish())
		Campaign.save_path = "user://rojan_net_smoke_%s.json" % role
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
		_check(await _wait(func() -> bool: return rj.net.remotes.size() == 1, 40.0), "the client's character appears")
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
		_check(Campaign.save_path == Net.COOP_SAVE, "co-op uses its own save")
		Net.leave("")
		_check(Campaign.save_path == "user://rojan_net_smoke_client.json", "leaving restores the story save path")

	# --- the missions, two Peshmerga together ------------------------------

	func _near(rj: Rojan, id: String) -> Vector3:
		var at := rj.mission.where(id)
		return rj.terrain.ground(at + Vector2(1.2, 0.0)) + Vector3.UP * 0.2

	func _friend_host() -> void:
		RojanMission.coop_path = "user://rojan_net_smoke_missions.json"
		SafeFile.remove(RojanMission.coop_path)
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
		_check(is_equal_approx(rj.player.combat.armor, Campaign.stat("armor") + RojanMission.VEST_ARMOR), "the host wears the vest too")
		await _wait(func() -> bool: return Net.peers.is_empty(), 60.0)
		_check(int((SafeFile.read_json(RojanMission.coop_path, RojanMission.parse_coop, "smoke") as Dictionary).size()) == 1, "the co-op progress is kept")
		SafeFile.remove(RojanMission.coop_path)
		Net.leave("")

	func _friend_client() -> void:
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
		_check(is_equal_approx(rj.player.combat.armor, Campaign.stat("armor") + RojanMission.VEST_ARMOR), "and the vest is worn")
		Net.leave("")
