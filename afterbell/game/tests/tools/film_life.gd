extends "res://tests/tools/film_shots.gd"
## More film of real play (see film_shots.gd): a fight with the militia, the
## market, building a house, a field from seed to harvest.
## shots: battle, battle2, stall, market, build, farm

const LIFE := {"battle": ["3", "clear", "-930,850", "16.2"], "battle2": ["3", "clear", "-930,850", "16.2"], "stall": ["4", "clear", "385,762", "10"], "market": ["4", "clear", "385,762", "10"],
	"build": ["4", "clear", "-950,750", "9.5"], "farm": ["4", "clear", "-950,750", "10.5"]}


func _where(shot: String) -> Array:
	return LIFE[shot]


func _more(shot: String) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	match shot:
		"battle", "battle2": await _battle(shot == "battle2")
		"stall": await _stall()
		"market": await _market()
		"build": await _build()
		"farm": await _farm()


func _man(side: String, at: Vector3, look: Vector3, n: int) -> RojanSoldier:
	var s := RojanSoldier.new().setup(side, "rifleman", "regular", rj.terrain.ground(Vector2(at.x, at.z)), look - at, 700 + n * 37)
	rj.add_child(s)
	return s


## Three Peshmerga and the player against six of the militia.
func _battle(from_side: bool) -> void:
	var yaw := _clear_way()
	var f := Vector3(-sin(yaw), 0, -cos(yaw))
	var side := f.cross(Vector3.UP)
	var p := rj.player
	var c := p.global_position
	rj.rig.yaw = yaw
	p.facing = f
	p.firearm.take_out("automatic")
	var foes: Array[RojanSoldier] = []
	for i in 6:
		var s := _man("militia", c + f * (12.0 + (i % 3) * 3.0) + side * (i - 2.0) * 1.15, c, i)
		s.health = 80.0
		foes.append(s)
	var mates: Array[RojanSoldier] = []
	for i in 3:
		var a := _man("peshmerga", c + f * [1.5, 3.0, 0.5][i] + side * [-4.2, 3.6, 6.4][i], c + f * 20.0, 10 + i)
		a.health = 5000.0
		mates.append(a)
	var n := _n(6.0)
	var threw := false
	var men: Array = foes + mates
	var said := 0
	var flew := false
	for i in 70 + n:
		p.stats.health = p.stats.max_health
		var foe: RojanSoldier = null
		for s in foes:
			if is_instance_valid(s) and s.is_alive() and (foe == null or s.global_position.distance_to(c) < foe.global_position.distance_to(c)):
				foe = s
		if foe:
			var eye := get_viewport().get_camera_3d().global_position
			var to := foe.global_position + Vector3.UP * 1.15 - eye
			var want := atan2(-to.x, -to.z)
			rj.rig.yaw = lerp_angle(rj.rig.yaw, want, 0.12)
			rj.rig.pitch = lerpf(rj.rig.pitch, rad_to_deg(atan2(to.y, Vector2(to.x, to.z).length())) + 6.0, 0.2)   # +6: the tall screen looks down that much
			p.firearm._shown = 2.0
			if i > 40 and absf(angle_difference(rj.rig.yaw, want)) < 0.05 and i % 60 < 26 and p.firearm.can_shoot():
				var before := p.firearm.shots
				p.firearm.shoot()
				if p.firearm.shots > before and i >= 70:
					print("FILM shot at %.2f s" % ((i - 70) / 60.0))
		if not threw and i == 48:
			threw = true
			rj.grenades.throw_one()
		await get_tree().process_frame
		var fired := 0
		for m: RojanSoldier in men:
			fired += m.shots_fired if is_instance_valid(m) else 0
		var flying := not rj.find_children("*", "Grenade", true, false).is_empty()
		if i >= 70 and fired > said:
			print("FILM foe at %.2f s" % ((i - 70) / 60.0))
		if i >= 70 and flew and not flying:
			print("FILM blast at %.2f s" % ((i - 70) / 60.0))
		said = fired
		flew = flying
		if i < 70:
			continue
		var t := (i - 70) / float(n)
		var e := smoothstep(0.0, 1.0, t)
		if from_side:
			await _keep(c + f * lerpf(4.6, 3.4, e) - side * lerpf(1.6, 2.8, e) + Vector3.UP * 1.25, c + f * lerpf(0.4, 1.6, e) + side * 1.0 + Vector3.UP * 1.25)
		else:
			await _keep(c - f * lerpf(2.7, 2.2, e) + side * lerpf(0.72, 0.6, e) + Vector3.UP * 1.85, c + f * 9.0 + side * 0.3 + Vector3.UP * 1.3)
	print("FILM left %d of 6" % foes.filter(func(s: RojanSoldier) -> bool: return is_instance_valid(s) and s.is_alive()).size())


## Up to a stall of the town's market hall.
func _stall() -> void:
	var at := RojanTown.front(rj.settlements, 0)
	var g := rj.terrain.ground(at)
	var c := rj.terrain.ground(RojanTerrain.PLACES.market_town.at)
	var turn := float(rj.settlements.get_meta("town_turn", 0.0))
	var along := Basis(Vector3.UP, turn).x
	var across := Basis(Vector3.UP, turn).z            # stall 0 stands on the -across side
	var p := rj.player
	p.teleport_to(g + along * 5.5 + across * 0.9 + Vector3.UP * 0.2)
	await _run(30)
	p.firearm._shown = 0.0
	var n := _n(3.0)
	for i in n:
		var to := (g - p.global_position) * Vector3(1, 0, 1)
		rj.rig.yaw = atan2(-to.x, -to.z)
		p.move_override = Vector2(0, -0.42) if to.length() > 1.0 else Vector2.ZERO
		await get_tree().process_frame
		var t := smoothstep(0.0, 1.0, i / float(n))
		await _keep(g + across * lerpf(4.2, 3.4, t) + along * lerpf(-1.8, 0.6, t) + Vector3.UP * 1.7, g + along * lerpf(1.6, 0.2, t) - across * 0.6 + Vector3.UP * 1.1)
	print("FILM hall %s stall %s" % [c, g])


## The market's own page, in Kurdish: a meal, bandages and a gun are bought.
func _market() -> void:
	Settings.set_value("ui/language", "ckb", false)
	Lang.use("ckb")
	rj.player.teleport_to(rj.terrain.ground(RojanTown.front(rj.settlements, 0)) + Vector3.UP * 0.2)
	rj.market.purse.dinars = 0
	rj.market.earn(1200)
	await _run(20)
	rj.market.open()
	page = rj.find_children("*", "MarketPanel", true, false)[0]
	var at := cam.global_position if frame > 0 else rj.player.global_position + Vector3(2.5, 1.7, 2.5)
	var n := _n(3.0)
	for i in n:
		await get_tree().process_frame
		var rows: Array[Node] = (page as MarketPanel)._buy.find_children("*", "UIButton", true, false)
		if i in [int(n * 0.3), int(n * 0.55), int(n * 0.8)]:
			var what: Array = [["meal", ""], ["pack", ""], ["gun", "automatic"]][int(i / (n * 0.27)) - 1]
			var cost := Purse.words(rj.market.price(what[0], what[1]))
			var b: BaseButton = rows[rows.find_custom(func(r: Node) -> bool: return (r as Button).text == cost)]
			b.grab_focus()
			b.pressed.emit()
			print("FILM bought at %.2f s, left %d" % [i / 60.0, rj.market.purse.dinars])
		await _keep(at, rj.player.global_position + Vector3.UP * 1.2)
	(page as MarketPanel).close()


func _plot(kind: String, at: Vector2, turn := 0.0) -> int:
	for i in 120:
		if rj.land.place(kind, HomesteadRules.AT + at + Vector2.from_angle(i * 2.4) * sqrt(i) * 0.8, turn) == "":
			return rj.land.things.size() - 1
	return -1


func _done(i: int) -> void:
	rj.land.things[i].done = int(HomesteadRules.BUILDS[rj.land.things[i].kind].work)
	rj.land.show_thing(i)


## A stone house goes up by hand, a turn of work at a time (the waits between cut).
func _build() -> void:
	rj.land.claim()
	rj.land.goods.wood = 200
	rj.land.goods.stone = 200
	var h := _plot("house", Vector2(0, 0))
	var t: Dictionary = rj.land.things[h]
	var out3 := Basis(Vector3.UP, float(t.turn)).z
	var side := Basis(Vector3.UP, float(t.turn)).x
	var c := rj.terrain.ground(t.at)
	await rj.chunks.build_all_now(c)
	rj.player.teleport_to(rj.terrain.ground(Vector2(c.x, c.z) + Vector2(out3.x, out3.z) * 4.2 + Vector2(side.x, side.z) * 1.0) + Vector3.UP * 0.1)
	await _run(20)
	rj.player.facing = -out3
	rj.land.chores.work("wooden_hammer_01", "", 60.0)
	await _run(40)
	var work := int(HomesteadRules.BUILDS.house.work)
	var n := _n(4.6)
	for i in n:
		var k := i / float(n)
		var want := clampi(int(k * (work + 1.0)), 0, work)
		if int(t.done) != want:
			t.done = want
			rj.land.show_thing(h)
			print("FILM stage %d at %.2f s" % [want, i / 60.0])
		await get_tree().process_frame
		var a := lerpf(-0.75, 0.45, smoothstep(0.0, 1.0, k))
		var d := (out3 * cos(a) + side * sin(a)) * lerpf(9.5, 11.5, k)
		await _keep(c + d + Vector3.UP * lerpf(2.0, 3.0, k), c + out3 * lerpf(3.4, 1.6, k) + side * 0.6 + Vector3.UP * 1.35)


## A field of the player's own: sown, watered, grown, ripe. The days go by in a breath.
func _farm() -> void:
	rj.land.claim()
	var w := _plot("well", Vector2(-9, -9))
	var h := _plot("house", Vector2(8, -13))
	var fo := _plot("fold", Vector2(16, 2))
	var f := _plot("field", Vector2(0, 0))
	for i: int in [w, h, fo, f]:
		if i >= 0:
			_done(i)
	rj.land.stock = {"sheep": 3, "goat": 2}
	rj.land.herd.refresh()
	var t: Dictionary = rj.land.things[f]
	var out3 := Basis(Vector3.UP, float(t.turn)).z
	var side := Basis(Vector3.UP, float(t.turn)).x
	var c := rj.terrain.ground(t.at)
	await rj.chunks.build_all_now(c)
	rj.player.teleport_to(rj.terrain.ground(Vector2(c.x, c.z) + Vector2(out3.x, out3.z) * 3.9 - Vector2(side.x, side.z) * 1.5) + Vector3.UP * 0.1)
	await _run(20)
	rj.player.facing = -out3
	rj.land.chores.work("watering_can_metal_01", "", 60.0)
	await _run(40)
	t.crop = "wheat"
	t.wet = 24.0
	var n := _n(4.6)
	for i in n:
		var k := i / float(n)
		t.grown = float(HomesteadRules.CROPS.wheat.hours) * smoothstep(0.1, 0.8, k)
		rj.land.show_crop(f)
		await get_tree().process_frame
		var e := smoothstep(0.0, 1.0, k)
		await _keep(c + out3 * lerpf(8.6, 7.2, e) + side * lerpf(-3.6, 0.2, e) + Vector3.UP * lerpf(1.9, 2.6, e), c + side * lerpf(-1.1, -0.9, e) + Vector3.UP * 0.7)
