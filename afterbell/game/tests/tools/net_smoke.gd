extends Node
## Two-process co-op smoke test over real ENet on localhost (M3).
## Run by tools/net_smoke.sh: one process with --role=host, one with
## --role=client. Each prints NET_OK / NET_FAIL lines and exits.

const PORT := 24799


func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var d := Driver.new()
	d.role = str(args.get("role", "host"))
	d.shot = str(args.get("shot", ""))
	d.name = "NetSmokeDriver"
	get_tree().root.add_child.call_deferred(d)


class Driver extends Node:
	var role := "host"
	var shot := ""          # client: save a rendered frame of the session here
	var _fails := 0

	func _ready() -> void:
		get_tree().create_timer(150.0).timeout.connect(func() -> void:
			_check(false, "timed out")
			_finish())
		Campaign.save_path = "user://net_smoke_%s.json" % role
		Net.profile.name = "Smoke " + role.capitalize()   # not stored: leaves the real profile alone
		if role == "host":
			await _host()
		else:
			await _client()
		_finish()

	func _check(ok: bool, what: String) -> void:
		print(("NET_OK  " if ok else "NET_FAIL") + " [%s] %s" % [role, what])
		if not ok:
			_fails += 1

	func _finish() -> void:
		print("NET_DONE [%s] fails=%d" % [role, _fails])
		get_tree().quit(1 if _fails > 0 else 0)

	func _wait(cond: Callable, seconds: float) -> bool:
		var until := Time.get_ticks_msec() + int(seconds * 1000.0)
		while Time.get_ticks_msec() < until:
			if cond.call():
				return true
			await get_tree().process_frame
		return false

	func _region() -> Region:
		return get_tree().current_scene as Region

	func _host() -> void:
		_check(Net.host(PORT) == OK, "server opened on %d" % PORT)
		Net.region_id = "ash"
		Region.region_override = "ash"
		SceneLoader.go(Region.SCENE_PATH)
		_check(await _wait(func() -> bool: return _region() != null and _region().net != null, 40.0), "region ash loaded with a NetWorld")
		var r := _region()
		_check(await _wait(func() -> bool: return Net.peers.size() == 1, 60.0), "a client joined")
		_check(await _wait(func() -> bool: return r.net.remotes.size() == 1, 20.0), "the client's character appears")
		if r.net.remotes.is_empty():
			return
		var rp: RemotePlayer = r.net.remotes.values()[0]
		var p0 := rp.global_position
		_check(await _wait(func() -> bool: return rp.global_position.distance_to(p0) > 1.0, 20.0), "the client's character moves")
		# a target for the client, beside where it stands
		var e: Enemy = r._spawn_enemy("grunt", rp.global_position + Vector3(2.0, 0.5, 0.0))
		e.died.connect(r._on_enemy_died)
		e.aggro_range = 0.0
		var h0 := e.health
		print("NET_INFO [host] enemy health %.0f" % h0)
		_check(await _wait(func() -> bool: return not is_instance_valid(e) or e.health < h0, 90.0), "the client's blow lands on the host's enemy")
		_check(await _wait(func() -> bool: return not is_instance_valid(e) or not e.is_alive(), 30.0), "the client kills it")
		# give the reward a moment to arrive before the client checks
		await _wait(func() -> bool: return Net.peers.is_empty(), 20.0)

	func _client() -> void:
		await get_tree().create_timer(4.0).timeout   # let the host open its port
		var xp0 := -1
		_check(Net.join("127.0.0.1:%d" % PORT) == OK, "client socket opened")
		_check(await _wait(func() -> bool: return _region() != null and _region().net != null, 60.0), "the host's welcome took us into its region")
		var r := _region()
		if r == null:
			return
		_check(r.region_id == "ash", "same region as the host (%s)" % r.region_id)
		xp0 = Campaign.xp
		_check(await _wait(func() -> bool: return r.net.remotes.size() == 1, 20.0), "the host's character appears")
		# walk a little so the host sees us move
		r.player.global_position += Vector3(3.0, 0.0, 0.0)
		var box := []   # lambdas capture by value: hand the find back in an array
		var found := await _wait(func() -> bool:
			for en: Enemy in r.net._enemies.values():
				if is_instance_valid(en) and en.puppet and en.archetype == "grunt" and en.global_position.distance_to(r.player.global_position) < 6.0:
					box.append(en)
					return true
			return false, 30.0)
		_check(found, "a puppet of the host's enemy appears beside us")
		if not found:
			return
		var puppet: Enemy = box[0]
		if shot != "":
			r.rig.yaw = atan2(-1.0, 0.6)
			for i in 45:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(shot)
			print("NET_INFO [client] saved ", shot)
		var own := 0
		for en: Enemy in r.net._enemies.values():
			own += 1 if is_instance_valid(en) and not en.puppet else 0
		_check(own == 0, "the client runs no enemies of its own")
		var hf0 := puppet.health
		var tries := 0
		while is_instance_valid(puppet) and puppet.is_alive() and tries < 40:
			puppet.take_hit(Hit.make(30.0, Hit.Kind.LIGHT, r.player))
			tries += 1
			await get_tree().create_timer(0.25).timeout
		_check(tries > 0 and (not is_instance_valid(puppet) or puppet.health < hf0 or not puppet.is_alive()), "the host's snapshots show our damage")
		_check(await _wait(func() -> bool: return Campaign.xp > xp0, 10.0), "the kill reward reached us (+%d XP)" % (Campaign.xp - xp0))
		_check(Campaign.save_path == Net.COOP_SAVE, "co-op uses its own save")
		Net.leave("")
		_check(Campaign.save_path == "user://net_smoke_client.json", "leaving restores the story save path")
