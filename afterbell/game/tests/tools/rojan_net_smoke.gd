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
	d.name = "RojanNetSmokeDriver"
	get_tree().root.add_child.call_deferred(d)


class Driver extends Node:
	var role := "host"
	var _fails := 0

	func _ready() -> void:
		get_tree().create_timer(600.0).timeout.connect(func() -> void:
			_check(false, "timed out")
			_finish())
		Campaign.save_path = "user://rojan_net_smoke_%s.json" % role
		Net.profile.name = "Smoke " + role.capitalize()   # not stored
		Net.profile.side = "peshmerga" if role == "host" else "militia"
		if role == "host":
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
		if rj.net.remotes.is_empty():
			return
		var rp: RemotePlayer = rj.net.remotes.values()[0]
		_check(await _wait(func() -> bool: return rp.team == &"enemy", 10.0), "the client is on the Varn side (an enemy here)")
		_check(rp.is_in_group(RojanSoldier.FIGHTERS), "soldiers can see the client as a fighter")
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
		# walk over to where we shoot from (a long jump, announced)
		rj.player.teleport_to(stand(rj))
		rj.chunks.build_all_now(rj.player.global_position)
		var shots0 := rj.net.shots_drawn
		_check(await _wait(func() -> bool: return rj.net.shots_drawn > shots0, 60.0), "a soldier's round fired on the host is drawn here")
		await get_tree().create_timer(2.0).timeout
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
