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
		get_tree().create_timer(600.0).timeout.connect(func() -> void:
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
		print("NET_GUARD [%s] %s" % [role, Net.move_guard.counts])
		print("NET_DONE [%s] fails=%d" % [role, _fails])
		get_tree().quit(1 if _fails > 0 else 0)

	## Waits for `cond`, for up to `seconds` of game time (physics ticks).
	## Two headless games share this machine's CPU, so the simulation can run
	## slower than the wall clock; a wall-clock limit then failed checks
	## that only needed more frames. A wall-clock backstop of four times the
	## limit still ends a run that is truly stuck.
	func _wait(cond: Callable, seconds: float) -> bool:
		var ticks := int(seconds * Engine.physics_ticks_per_second)
		var start := Engine.get_physics_frames()
		var wall_until := Time.get_ticks_msec() + int(seconds * 4000.0)
		while Engine.get_physics_frames() - start < ticks and Time.get_ticks_msec() < wall_until:
			if cond.call():
				return true
			await get_tree().process_frame
		return cond.call()

	func _region() -> Region:
		return get_tree().current_scene as Region

	func _host() -> void:
		for f in ["user://net_smoke_fire.json", "user://net_smoke_fire_client.json", "user://net_smoke_props_done.json",
				"user://net_smoke_props2.json", "user://net_smoke_mount.json"]:
			DirAccess.remove_absolute(f)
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
		await _host_creatures(r)
		await _host_fire(r)
		await _host_props(r)

	## Wildlife: the host runs it and keeps writing where it is; the client
	## hunts a wolf through its puppet.
	func _host_creatures(r: Region) -> void:
		_check(await _wait(func() -> bool: return r.creatures.size() > 0, 10.0), "the host's wildlife is placed (%d)" % r.creatures.size())
		var cid: int = Net.peers.keys()[0] if not Net.peers.is_empty() else 0
		var killed := [false]
		for c: Creature in r.creatures:
			c.died.connect(func(dc: Creature) -> void:
				if r.net._creature_hitters.get(dc.net_id, {}).has(cid) or dc.health <= 0.0:
					killed[0] = true)
		var until := Time.get_ticks_msec() + 60000
		var t := 0.0
		while Time.get_ticks_msec() < until and not killed[0]:
			t += get_process_delta_time()
			if t > 0.2:
				t = 0.0
				var d := {}
				for c: Creature in r.creatures:
					if is_instance_valid(c) and c.net_id != 0:
						d[str(c.net_id)] = [c.global_position.x, c.global_position.y, c.global_position.z, c.species]
				var f := FileAccess.open("user://net_smoke_creatures.json", FileAccess.WRITE)
				if f:
					f.store_string(JSON.stringify(d))
			await get_tree().process_frame
		_check(killed[0], "the client's blows killed a wolf on the host")

	## Shared props: the host keeps writing where its props are (for the
	## client to compare) and watches what the client does to them.
	func _host_props(r: Region) -> void:
		var ps := r.prop_sync
		_check(ps != null and ps.props.size() > 0, "the host owns %d props" % (ps.props.size() if ps else 0))
		var start := {}
		for id: int in ps.props:
			start[id] = (ps.props[id] as PhysicsProp).global_position
		var items0: int = Campaign.inventory.items.size()
		var cid: int = Net.peers.keys()[0] if not Net.peers.is_empty() else 0
		var seen := {"held": false, "pushed": false, "thrown": false, "opened": false}
		var released := {}   # box id -> where the client let it go
		var until := Time.get_ticks_msec() + 120000
		var t := 0.0
		while Time.get_ticks_msec() < until and not Net.peers.is_empty() \
				and not FileAccess.file_exists("user://net_smoke_props_done.json"):
			t += get_process_delta_time()
			if t > 0.25:
				t = 0.0
				_write_positions(ps)
			for id: int in ps.props:
				var p: PhysicsProp = ps.props[id]
				if not is_instance_valid(p):
					continue
				if p.holder == cid and cid != 0:
					seen.held = true
				var moved := p.global_position.distance_to(start.get(id, p.global_position))
				if p.kind == "crate" and p.holder == 0 and moved > 0.5:
					seen.pushed = true
				if p.kind == "box":
					if p.holder == cid and cid != 0:
						released[id] = p.global_position
					elif released.has(id) and p.global_position.distance_to(released[id]) > 2.0:
						seen.thrown = true   # flew on from where it left the client's hands
				if p.kind == "cache" and p.is_open:
					seen.opened = true
			await get_tree().process_frame
		_check(seen.pushed, "the client's push moved a crate on the host")
		_check(seen.held, "the client picked up a box on the host")
		_check(seen.thrown, "the client's throw carried the box on the host")
		_check(seen.opened, "the client opened the cache on the host")
		_check(Campaign.inventory.items.size() == items0, "the cache's loot went to the client, not the host")
		print("NET_INFO [host] props %s" % ps.stats())
		ps = await _host_new_land(r)
		if ps == null:
			return
		var held := 0
		for p: PhysicsProp in ps.props.values():
			if is_instance_valid(p) and p.holder != 0:
				held += 1
		_check(held == 0, "the client left holding a box: the host let it go")
		print("NET_INFO [host] props %s" % ps.stats())

	## The host leads the session over a border, the way a walk across one
	## does: the old land lives on through the fade while the client loads
	## the new one (the race that once left each phone its own crates). The
	## host then keeps writing where the new land's props are.
	func _host_new_land(r: Region) -> PropSync:
		var to: String = Continent.neighbours("ash")[0]
		Region.region_override = to
		Net.go_region(to, Vector3.INF)
		await get_tree().create_timer(1.5).timeout   # the fade: old land still answering
		SceneLoader.go(Region.SCENE_PATH)
		_check(await _wait(func() -> bool: return _region() != null and _region() != r and _region().region_id == to \
				and _region().prop_sync != null and _region().prop_sync.placed, 60.0), "the host walked on into %s" % to)
		var nr := _region()
		if nr == null or nr.prop_sync == null:
			return null
		var ps := nr.prop_sync
		_check(ps.land == to and ps.props.size() > 0, "the new land's props are placed (%d)" % ps.props.size())
		var t := 0.0
		var until := Time.get_ticks_msec() + 120000
		var seen_up := 0.0       # how high we saw the client's pegasus carry them
		var seen_rider := false
		var seen_wild := false   # their mount must never show up as our wildlife
		while Time.get_ticks_msec() < until and not Net.peers.is_empty():
			t += get_process_delta_time()
			if t > 0.25:
				t = 0.0
				_write_positions(ps, "user://net_smoke_props2.json")
				for rp: RemotePlayer in nr.net.remotes.values():
					if rp.mount and is_instance_valid(rp.mount):
						var m := rp.mount
						var g := nr.builder.height_at(m.global_position.x, m.global_position.z)
						if rp.ride_phase == "air":
							seen_up = maxf(seen_up, m.global_position.y - g)
							seen_rider = seen_rider or (rp.global_position.distance_to(m.global_position) < 3.0)
				for e: Array in nr.net.creature_snapshot():
					seen_wild = seen_wild or str(e[1]) == "pegasus" and nr.companions.is_empty()
			await get_tree().process_frame
		_check(seen_up > 6.0, "we saw the client fly its pegasus (%.1f m up)" % seen_up)
		_check(seen_rider, "with the client in the saddle")
		_check(not seen_wild, "their pegasus never became our wildlife")
		return ps

	## Fire: the host lights grass, the client sees it burn and char; the
	## client asks for a fire of its own (lit by the host, so it comes
	## back), and one far out of its reach (refused); the host puts it all out.
	func _host_fire(r: Region) -> void:
		var el := r.elements
		_check(await _wait(func() -> bool: return el != null and el.ready_done, 15.0), "the host's elements are ready")
		if el == null or r.net.remotes.is_empty():
			return
		r.weather_override = "clear"
		Weather.set_wetness(0.0)
		var rp: RemotePlayer = r.net.remotes.values()[0]
		var a := _dry(el, el.to_land(rp.global_position), 18.0, 40.0, Vector2.INF)
		_check(a != Vector2.INF and el.ignite(a, 3.0), "the host lights grass at %s" % a)
		_write_json("user://net_smoke_fire.json", {"a": [a.x, a.y]})
		var asked := {}
		_check(await _wait(func() -> bool:
			var d: Variant = _read_json("user://net_smoke_fire_client.json")
			if d is Dictionary and d.has("b"):
				asked.merge(d)
				return true
			return false, 60.0), "the client asked for fires")
		if asked.is_empty():
			return
		var b := Vector2(asked.b[0], asked.b[1])
		var far := Vector2(asked.f[0], asked.f[1])
		_check(await _wait(func() -> bool: return _burns_near(el, b, 3.0), 8.0), "the client's fire request lit the host's grass")
		await get_tree().create_timer(1.0).timeout
		_check(el.fire[el.index(far)] == 0.0, "a request far from the client is refused")
		_check(el.cells_burnt > 0 or await _wait(func() -> bool: return el.cells_burnt > 0, 30.0), "the host's fire burns out cells (%d)" % el.cells_burnt)
		_check(await _wait(func() -> bool:
			var d: Variant = _read_json("user://net_smoke_fire_client.json")
			return d is Dictionary and d.has("charred"), 40.0), "the client saw the ground char")
		for i: int in el.burning.keys():
			if not el.hearths.has(i):
				el._put_out(i, true)
		_write_json("user://net_smoke_fire.json", {"a": [a.x, a.y], "out": true})
		print("NET_INFO [host] fire: %d cells burnt" % el.cells_burnt)

	func _client_fire(r: Region) -> void:
		var el := r.elements
		_check(await _wait(func() -> bool: return el != null and el.ready_done, 15.0), "the client's elements are ready")
		if el == null:
			return
		var a := [Vector2.INF]
		_check(await _wait(func() -> bool:
			var d: Variant = _read_json("user://net_smoke_fire.json")
			if d is Dictionary:
				a[0] = Vector2(d.a[0], d.a[1])
			return a[0] != Vector2.INF and _burns_near(el, a[0], 4.0), 20.0), "the host's fire burns here too")
		var me := el.to_land(r.player.global_position)
		var b := _dry(el, me, 4.0, 24.0, a[0])
		if b == Vector2.INF:
			# we stand by the host's fire, where nothing near is ours to light:
			# walk off towards dry grass further away first
			var spot := _dry(el, me, 24.0, 90.0, a[0])
			if spot != Vector2.INF:
				var step := spot + (me - spot).normalized() * 10.0
				var w: Vector3 = r.builder.root.global_transform * Vector3(step.x, 0.0, step.y) if r.builder.root else Vector3(step.x, 0.0, step.y)
				w.y = r.builder.height_at(w.x, w.z) + 0.5
				await _teleport(r.player, w)   # announced, as fast travel is (MoveGuard)
				r.player.reset_physics_interpolation()
				await get_tree().create_timer(1.0).timeout   # the host learns where we are
				me = el.to_land(r.player.global_position)
				b = _dry(el, me, 4.0, 24.0, a[0])
		var far := _dry(el, me, 50.0, 110.0, a[0])
		_check(b != Vector2.INF and far != Vector2.INF, "found grass near and far (%s, %s from %s)" % [b, far, me])
		if b == Vector2.INF or far == Vector2.INF:
			return
		_check(not Elements.ignite_at(Vector3(b.x, el.builder.height_at(b.x, b.y), b.y), 3.0) and el.fire[el.index(b)] == 0.0,
			"a client does not light the ground itself")
		Net.request_ignite(far, 3.0)
		_write_json("user://net_smoke_fire_client.json", {"b": [b.x, b.y], "f": [far.x, far.y]})
		_check(await _wait(func() -> bool: return _burns_near(el, b, 3.0), 8.0), "our fire, lit by the host, burns here")
		_check(await _wait(func() -> bool: return el.cells_burnt > 0, 40.0), "ground burnt out on the host chars here (%d)" % el.cells_burnt)
		_write_json("user://net_smoke_fire_client.json", {"b": [b.x, b.y], "f": [far.x, far.y], "charred": true})
		_check(await _wait(func() -> bool:
			var d: Variant = _read_json("user://net_smoke_fire.json")
			if not (d is Dictionary and d.has("out")):
				return false
			for i: int in el.burning:
				if not el.hearths.has(i):
					return false
			return true, 30.0), "the host put it out: out here too")
		r.player.stats.health = r.player.stats.max_health
		el.player_burn = 0.0

	func _dry(el: Elements, near: Vector2, lo: float, hi: float, away: Vector2) -> Vector2:
		var best := Vector2.INF
		for i in el.kind.size():
			if el.kind[i] != Elements.LAND or el.fuel[i] < 0.8 or el.damp[i] > 0.0 or el.scorch[i] > 0.5 or el.fire[i] > 0.0:
				continue
			var c := el.center(i)
			var dd := c.distance_to(near)
			if dd < lo or dd > hi or (away != Vector2.INF and c.distance_to(away) < 30.0):
				continue
			if best == Vector2.INF or dd < best.distance_to(near):
				best = c
		return best

	func _burns_near(el: Elements, p: Vector2, r: float) -> bool:
		for i: int in el.burning:
			if not el.hearths.has(i) and el.center(i).distance_to(p) <= r:
				return true
		return false

	## The other process's file, or null while it is not written yet (without
	## the "Parse JSON failed" line JSON.parse_string logs for an empty file).
	func _read_json(path: String) -> Variant:
		if not FileAccess.file_exists(path):
			return null
		var j := JSON.new()
		return j.data if j.parse(FileAccess.get_file_as_string(path)) == OK else null

	## Writes the whole file at once (a temporary file, then a rename), so the
	## other process never reads it half written ("Parse JSON failed").
	func _write_json(path: String, d: Variant) -> void:
		var tmp := path + ".tmp"
		var f := FileAccess.open(tmp, FileAccess.WRITE)
		if f == null:
			return
		f.store_string(JSON.stringify(d))
		f.close()
		DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path))

	func _client_props(r: Region) -> void:
		var ps := r.prop_sync
		_check(await _wait(func() -> bool: return ps.props.size() > 0, 10.0), "the host's props arrived (%d)" % ps.props.size())
		var own := 0
		for p: PhysicsProp in ps.props.values():
			own += 0 if p.puppet else 1
		_check(own == 0, "every prop here is a puppet of the host's")
		# same place on both machines: compare with what the host wrote
		var same := [0, 0]
		await _wait(func() -> bool:
			var d: Variant = _read_json("user://net_smoke_props.json")
			if not (d is Dictionary):
				return false
			same[0] = 0
			same[1] = 0
			for k: String in d:
				var e: Array = d[k]
				var p := ps.prop(int(k))
				if p == null or not bool(e[3]):
					continue
				same[1] += 1
				if p.global_position.distance_to(Vector3(e[0], e[1], e[2])) < 0.05:
					same[0] += 1
			return same[1] > 0 and same[0] == same[1], 10.0)
		_check(same[1] > 0 and same[0] == same[1], "both machines see the props in the same place (%d/%d within 5 cm)" % [same[0], same[1]])
		var pl := r.player
		# push: walk into a crate
		var crate := _nearest(ps, "crate", pl.global_position)
		if crate:
			var c0 := crate.global_position
			var dir := Vector3(1, 0, 0)
			await _teleport(pl, c0 - dir * 1.4 + Vector3.UP * 0.3)   # announced, as fast travel is (MoveGuard)
			pl.facing = dir
			await get_tree().create_timer(0.4).timeout
			# steer at the crate every frame (the stick is camera-relative and
			# the camera swings round behind a moving player)
			var ok := await _wait(func() -> bool:
				var to := crate.global_position - pl.global_position
				pl.move_override = _stick(pl, to)
				return crate.global_position.distance_to(c0) > 0.6, 8.0)
			pl.move_override = Vector2.INF
			print("NET_INFO [client] push: crate at %s y %.2f, player %s, %s" % [c0, crate.global_position.y, pl.global_position, ps.stats()])
			_check(ok, "walking into a crate pushes it, through the host (%.2f m)" % crate.global_position.distance_to(c0))
		else:
			_check(false, "found a crate to push")
		# carry and throw a box
		# the box with the clearest way ahead (+z): the crate pushed a moment
		# ago, the other props and their places change from run to run, and
		# one lying low in front stops a throw short. That would test the
		# scenery, not the net, so pick a box with room to fly
		var box := _throwable_box(ps, pl.global_position)
		if box:
			await _teleport(pl, box.global_position + Vector3(0, 0.3, -1.0))   # announced, as fast travel is (MoveGuard)
			pl.facing = Vector3(0, 0, 1)
			await get_tree().create_timer(0.5).timeout
			ps.use(box)
			_check(await _wait(func() -> bool: return box.holder == Net.my_id() and pl.hold_mode == "carry", 5.0), "the host lets us pick up a box")
			await get_tree().create_timer(0.4).timeout
			var b0 := box.global_position
			ps.release_local(true)
			# 2 m tells a throw from a drop (under 1 m); scenery near the box
			# can stop a throw short of 3 m
			_check(await _wait(func() -> bool: return box.holder == 0 and box.global_position.distance_to(b0) > 2.0, 6.0),
				"our throw flies on the host and comes back to us (%.1f m)" % box.global_position.distance_to(b0))
			_check(pl.hold_mode == "", "hands free after the throw")
		else:
			_check(false, "found a box to carry")
		# the cache: loot once
		var cache := _nearest(ps, "cache", pl.global_position)
		if cache:
			var got := [0]
			Campaign.item_found.connect(func(_i: Dictionary) -> void: got[0] += 1)
			await _teleport(pl, cache.global_position + cache.global_basis.z * 1.3 + Vector3.UP * 0.3)   # announced, as fast travel is (MoveGuard)
			await get_tree().create_timer(0.5).timeout
			ps.use(cache)
			var looted := await _wait(func() -> bool: return got[0] >= 1 and cache.is_open, 10.0)
			_check(looted, "opening the cache gives us loot (%d)" % got[0])
			ps.use(cache)
			Net.request_prop(cache.net_id, &"use", Vector3.ZERO, 0.0)   # a second ask, straight to the host
			await get_tree().create_timer(1.0).timeout
			_check(got[0] == 1, "only once (%d items)" % got[0])
		else:
			_check(false, "found the cache")
		# the host walks on into the next land; we follow
		_write_json("user://net_smoke_props_done.json", {"done": true})
		var to: String = Continent.neighbours("ash")[0]
		_check(await _wait(func() -> bool: return _region() != null and _region() != r and _region().region_id == to \
				and _region().prop_sync != null, 60.0), "we followed the host into %s" % to)
		r = _region()
		if r == null or r.prop_sync == null:
			return
		ps = r.prop_sync
		pl = r.player
		_check(await _wait(func() -> bool: return ps.has_roster, 20.0), "the host's roster for %s arrived (%d asks)" % [to, ps.roster_requests])
		var own2 := 0
		for p: PhysicsProp in ps.props.values():
			own2 += 0 if (is_instance_valid(p) and p.puppet) else 1
		_check(own2 == 0 and ps.props.size() > 0, "every prop in the new land is a puppet of the host's (%d)" % ps.props.size())
		var same2: Array = await _same_props(ps, "user://net_smoke_props2.json")
		_check(same2[1] > 0 and same2[0] == same2[1], "both machines see the new land's props in the same place (%d/%d)" % [same2[0], same2[1]])
		var crate2 := _nearest(ps, "crate", pl.global_position)
		if crate2:
			var c2 := crate2.global_position
			await _teleport(pl, c2 + Vector3(-1.4, 0.3, 0))   # announced, as fast travel is (MoveGuard)
			pl.facing = Vector3(1, 0, 0)
			await get_tree().create_timer(0.5).timeout
			var pushed := await _wait(func() -> bool:
				ps.forward_push(crate2, Vector3(1, 0, 0), 0.05, 1.0)
				return crate2.global_position.distance_to(c2) > 0.4, 10.0)
			_check(pushed, "a crate pushed in the new land moves through the host (%.2f m)" % crate2.global_position.distance_to(c2))
			await get_tree().create_timer(2.5).timeout   # let it settle on both
			var same3: Array = await _same_props(ps, "user://net_smoke_props2.json")
			_check(same3[1] > 0 and same3[0] == same3[1], "after the push both machines agree where it rests (%d/%d)" % [same3[0], same3[1]])
		else:
			_check(false, "found a crate in the new land")
		await _client_mount(r)
		box = _nearest(ps, "box", pl.global_position)
		# leave holding a box: the host must let it go
		if box and is_instance_valid(box):
			await _teleport(pl, box.global_position + Vector3(0, 0.3, -1.0))   # announced, as fast travel is (MoveGuard)
			await get_tree().create_timer(0.6).timeout
			ps.use(box)
			_check(await _wait(func() -> bool: return box.holder == Net.my_id(), 5.0), "holding a box as we leave")

	## Our bonded pegasus: up into the sky for the host to see, then down
	## again and off it.
	func _client_mount(r: Region) -> void:
		Campaign.world.flags[Creature.mount_flag("pegasus")] = true
		var c := r.summon_companion("pegasus")
		var pl := r.player
		_check(await _wait(func() -> bool: return c.ground_phase == "ground", 10.0), "our pegasus stands by us")
		await _teleport(pl, c.global_position + c.facing.cross(Vector3.UP) * 2.0 + Vector3.UP * 0.3)   # announced, as fast travel is (MoveGuard)
		await _wait(func() -> bool: return pl.is_on_floor(), 3.0)
		var mr := pl.mount_rider
		_check(mr.mount_on(c), "we climb on")
		var home := c.global_position   # dry ground: we come back here to land
		mr.jump()
		mr.climb_held = true
		_check(await _wait(func() -> bool: return mr.phase == "air" and mr.max_height > 8.0, 15.0), "and fly (%.1f m up)" % mr.max_height)
		_write_json("user://net_smoke_mount.json", {"flying": true})
		await get_tree().create_timer(3.0).timeout   # the host looks up
		mr.climb_held = false
		# fly back over the take-off spot first: a dive wherever the climb
		# ended can come down over the sea, where a flyer will not land
		await _wait(func() -> bool:
			var to := home - c.global_position
			if Vector2(to.x, to.z).length() < 12.0 or mr.phase == "ground":
				return true
			to.y = 0.0
			# a stick pulled straight back only slows a flyer: bank round first
			if to.normalized().dot(c.facing) < -0.3:
				to = c.facing.cross(Vector3.UP)
			pl.move_override = _stick(pl, to)
			return false
		, 40.0)
		pl.move_override = _stick(pl, -c.facing)   # brake into a glide
		mr.dive_held = true
		_check(await _wait(func() -> bool: return mr.phase == "ground", 30.0), "we land again")
		mr.dive_held = false
		pl.move_override = Vector2.INF
		await get_tree().create_timer(0.5).timeout
		var was := "phase %s, riding %s, %.1f m over the ground at %s" % [mr.phase, mr.riding(),
				c.global_position.y - c._ground(c.global_position.x, c.global_position.z), c.global_position]
		_check(mr.dismount(), "and get off (%s)" % was)
		await get_tree().create_timer(1.0).timeout

	## The stick that moves the player along a world direction: the stick
	## is read relative to the camera.
	## An announced long jump, as fast travel makes one. The host allows a
	## few in a row and earns one back every MoveGuard.WARP_EVERY seconds; a
	## jump past that is refused and the host keeps us where we were, so a
	## use right after it fails for distance. Keep the host's count here and
	## wait for a jump to be earned back rather than overspend. Every jump
	## the host is told of counts (Net.warps: ours and a respawn's), and a
	## hop shorter than MoveGuard.SLACK is not announced at all.
	var _warps := MoveGuard.WARP_BURST
	var _warp_at := 0.0
	var _warps_seen := 0

	func _earn(now: float) -> void:
		_warps = minf(MoveGuard.WARP_BURST, _warps + (now - _warp_at) / MoveGuard.WARP_EVERY)
		_warp_at = now
		_warps -= float(Net.warps - _warps_seen)   # jumps announced since we last looked
		_warps_seen = Net.warps

	func _teleport(pl: Player, at: Vector3) -> void:
		_earn(Time.get_ticks_msec() / 1000.0)
		if pl.global_position.distance_to(at) > MoveGuard.SLACK and _warps < 1.0:
			var wait := (1.0 - _warps) * MoveGuard.WARP_EVERY + 0.3
			print("NET_INFO [client] waiting %.1f s for the host to allow another long jump" % wait)
			await get_tree().create_timer(wait).timeout
			_earn(Time.get_ticks_msec() / 1000.0)
		pl.teleport_to(at)

	## How far a box-sized body travels from `box` towards +z at knee and
	## chest height before it touches anything but the box (up to THROW_LOOK).
	const THROW_LOOK := 5.0

	func _room_ahead(box: PhysicsProp) -> float:
		var space := box.get_world_3d().direct_space_state
		var shape := BoxShape3D.new()
		shape.size = Vector3(0.5, 0.4, 0.5)
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = shape
		q.exclude = [box.get_rid()]
		var floor_y := box.global_position.y - box.half.y
		var free := THROW_LOOK
		for up: float in [0.6, 1.2]:
			q.transform = Transform3D(Basis(), Vector3(box.global_position.x, floor_y + up, box.global_position.z))
			q.motion = Vector3(0, 0, THROW_LOOK)
			free = minf(free, float(space.cast_motion(q)[0]) * THROW_LOOK)
		return free

	## The box with the most room ahead to be thrown in (3 m is plenty for
	## the 2 m the check asks), the nearest of those; else the roomiest.
	func _throwable_box(ps: PropSync, at: Vector3) -> PhysicsProp:
		var best: PhysicsProp = null
		var best_key := -INF
		for id: int in ps.props:
			var p: PhysicsProp = ps.props[id]
			if not is_instance_valid(p) or p.kind != "box" or p.holder != 0:
				continue
			var room := _room_ahead(p)
			var key := (1000.0 if room >= 3.0 else room * 10.0) - p.global_position.distance_to(at)
			if key > best_key:
				best_key = key
				best = p
		if best:
			print("NET_INFO [client] box %d to throw: %.1f m clear ahead" % [best.net_id, _room_ahead(best)])
		return best

	func _stick(pl: Player, world_dir: Vector3) -> Vector2:
		var d := Vector3(world_dir.x, 0.0, world_dir.z).normalized().rotated(Vector3.UP, -pl.camera_yaw)
		return Vector2(d.x, d.z)

	func _nearest(ps: PropSync, kind: String, at: Vector3) -> PhysicsProp:
		var best: PhysicsProp = null
		for p: PhysicsProp in ps.props.values():
			if is_instance_valid(p) and p.kind == kind and p.is_alive() and (best == null or p.global_position.distance_to(at) < best.global_position.distance_to(at)):
				best = p
		return best

	func _write_positions(ps: PropSync, path := "user://net_smoke_props.json") -> void:
		var d := {}
		for id: int in ps.props:
			var p: PhysicsProp = ps.props[id]
			if is_instance_valid(p):
				var q := p.global_position
				d[str(id)] = [q.x, q.y, q.z, p.sleeping and p.holder == 0]
		_write_json(path, d)

	## Both machines' props, compared: the ones at rest within 5 cm.
	func _same_props(ps: PropSync, path: String) -> Array:
		var same := [0, 0]
		await _wait(func() -> bool:
			var d: Variant = _read_json(path)
			if not (d is Dictionary):
				return false
			same[0] = 0
			same[1] = 0
			for k: String in d:
				var e: Array = d[k]
				if not bool(e[3]):
					continue
				var p := ps.prop(int(k))
				same[1] += 1
				if p and p.global_position.distance_to(Vector3(e[0], e[1], e[2])) < 0.05:
					same[0] += 1
			return same[1] > 0 and same[0] == same[1] and (d as Dictionary).size() == ps.props.size(), 15.0)
		return same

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
		await _client_creatures(r)
		await _client_fire(r)
		await _client_props(r)
		_check(Campaign.save_path == Net.COOP_SAVE, "co-op uses its own save")
		Net.leave("")
		_check(Campaign.save_path == "user://net_smoke_client.json", "leaving restores the story save path")

	func _client_creatures(r: Region) -> void:
		_check(r.creatures.is_empty(), "the client places no wildlife of its own")
		var cs: Dictionary = r.net._creatures
		_check(await _wait(func() -> bool: return cs.size() >= 3, 15.0), "the host's wildlife arrived as puppets (%d)" % cs.size())
		var own := 0
		for c: Creature in cs.values():
			own += 0 if (is_instance_valid(c) and c.puppet) else 1
		_check(own == 0, "every creature here is a puppet")
		# where they are, compared with what the host wrote (they move, and
		# the puppets ease toward each snapshot: within 1.5 m counts)
		var same := [0, 0]
		await _wait(func() -> bool:
			var d: Variant = _read_json("user://net_smoke_creatures.json")
			if not (d is Dictionary):
				return false
			same[0] = 0
			same[1] = 0
			for k: String in d:
				var c: Creature = cs.get(int(k))
				if c == null or not is_instance_valid(c):
					continue
				same[1] += 1
				var e: Array = d[k]
				if c.global_position.distance_to(Vector3(e[0], e[1], e[2])) < 1.5 and c.species == str(e[3]):
					same[0] += 1
			return same[1] >= 3 and same[0] == same[1], 10.0)
		_check(same[1] >= 3 and same[0] == same[1], "both machines see the wildlife in the same place (%d/%d within 1.5 m)" % [same[0], same[1]])
		# hunt a wolf: stand beside its puppet and strike it
		var wolf: Creature = null
		for c: Creature in cs.values():
			if is_instance_valid(c) and c.medium == "land" and c.is_alive():
				wolf = c
				break
		if wolf == null:
			_check(false, "found a wolf")
			return
		var xp0 := Campaign.xp
		var tries := 0
		while is_instance_valid(wolf) and wolf.is_alive() and tries < 60:
			await _teleport(r.player, wolf.global_position + Vector3(1.5, 0.4, 0))   # announced, as fast travel is (MoveGuard)
			await get_tree().create_timer(0.15).timeout
			wolf.take_hit(Hit.make(30.0, Hit.Kind.LIGHT, r.player))
			tries += 1
			await get_tree().create_timer(0.2).timeout
		_check(not is_instance_valid(wolf) or not wolf.is_alive(), "the wolf's puppet dies by the host's word (%d blows)" % tries)
		_check(await _wait(func() -> bool: return Campaign.xp > xp0, 10.0), "the wolf's reward reached us (+%d XP)" % (Campaign.xp - xp0))
