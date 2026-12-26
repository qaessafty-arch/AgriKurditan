extends Node
## Pictures of sitting, lying, the market, the owner's page and the story
## (tools/look_tour.sh does the fixed views).
##   -- --out=/dir --only=floor,bed,ground,market,owner,code,saga --quality=high

var rj: Rojan
var out := "/tmp"


func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	out = str(args.get("out", "/tmp"))
	Settings.set_value("graphics/quality", str(args.get("quality", "high")), false)
	if args.has("lang"):
		Settings.set_value("ui/language", str(args.lang), false)
	RojanSave.on = false
	RojanFilm.on = false
	Campaign.world.hour = 11.0
	var only: PackedStringArray = str(args.get("only", "floor")).split(",")
	if only[0].begins_with("saga"):
		await _saga(only)
		get_tree().quit()
		return
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await _wait(12)
	for v in only:
		await _view(v)
	get_tree().quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_ENTER_TREE:
		process_mode = Node.PROCESS_MODE_ALWAYS


func _wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _shot(id: String) -> void:
	for i in 10:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, id])
	print("TOUR %s" % id)


func _from(at: Vector3, to: Vector3, fov := 55.0) -> void:
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = fov
	cam.global_position = at
	cam.look_at(to)
	cam.make_current()


func _view(v: String) -> void:
	var p := rj.player
	if p.seat.on:
		p.seat.leave()
		await _wait(70)
	match v:
		"floor", "bed":
			var h: Node3D = rj.settlements.buildings.filter(func(b: Node3D) -> bool: return b.has_meta("rug"))[3]
			p.global_position = h.to_global(h.get_meta("rug")) + Vector3.UP * 0.1
			await _wait(40)
			if v == "floor":
				rj.indoors.sit_down()
			else:
				rj.indoors.lie_down()
			await _wait(100)
			var at := h.to_global(h.get_meta("rug" if v == "floor" else "bed"))
			var door := h.to_global(h.get_meta("door"))
			var to := (door - at) * Vector3(1, 0, 1)
			_from(at + to.normalized() * 1.9 + to.normalized().cross(Vector3.UP) * 0.7 + Vector3.UP * 1.25, at + Vector3.UP * 0.4, 65.0)
		"ground":
			rj.indoors.sit_here()
			await _wait(100)
			var f := p.model.global_basis.z.normalized()
			_from(p.global_position + f * 2.3 + f.cross(Vector3.UP) * 0.9 + Vector3.UP * 1.2, p.global_position + Vector3.UP * 0.5, 45.0)
		"stall":
			var s := RojanTown.front(rj.settlements, 0)
			await rj.build_round(rj.terrain.ground(s))
			p.global_position = rj.terrain.ground(s) + Vector3.UP * 0.1
			await _wait(60)
		"market":
			rj.market.purse.dinars = 640
			rj.wildlife.carried = {"stag": 1, "hare": 2}
			rj.land.claimed = true
			rj.land.goods["wheat"] = 35
			rj.market.open()
		"owner", "code":
			var menu := PauseMenu.new()
			menu.rojan = rj
			rj.add_child(menu)
			await get_tree().process_frame
			if v == "owner":
				var page := RojanOwnerPanel.new().setup(rj)
				menu._open_page(page)
				await get_tree().process_frame
				page._press("give")
			else:
				menu._open_settings()
	await _shot(v)
	for c in rj.find_children("*", "CanvasLayer", true, false):
		if c is MarketPanel or c is PauseMenu:
			c.queue_free()
	get_tree().paused = false


## saga:CHAPTER or saga:CHAPTER:BEAT (the beat's kind: talk, tune, look...),
## each its own scene.
func _saga(only: PackedStringArray) -> void:
	for v in only:
		var id := v.get_slice(":", 1)
		var kind := v.get_slice(":", 2) if v.count(":") > 1 else ""
		var st := SagaRules.fresh()
		for c: Dictionary in SagaRules.chapters():
			if c.id == id:
				break
			st.done.append(c.id)
		st.tale = id
		SagaSave.on = true
		SagaSave.keeps = false
		SagaSave.begin = st
		rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
		add_child(rj)
		while rj.saga == null or rj.saga.state.is_empty():
			await get_tree().process_frame
		await _wait(150)
		if kind != "":
			await _beat(kind)
		await _shot("saga_%s_%s" % [id, kind])
		rj.queue_free()
		await _wait(6)


func _beat(kind: String) -> void:
	var g := rj.saga
	for i in (g.tale().beats as Array).size():
		var b: Dictionary = g.tale().beats[i]
		if b["do"] != kind:
			continue
		g.state.beat = i
		g.stage.people_for(g.state)
		await g.bring(g.target() + Vector2(1.6, 0.6))
		g._enter()
		await _wait(40)
		if kind == "talk":
			var who: Node3D = g.stage.people[b.who]
			var p := rj.player
			p.global_position = rj.terrain.ground(Vector2(who.global_position.x, who.global_position.z) + Vector2(sin(who.model.rotation.y), cos(who.model.rotation.y)) * 1.7) + Vector3.UP * 0.1
			await _wait(20)
			g._talked(b.who)
			await _wait(150)
			var side := (who.global_position - p.global_position).normalized().cross(Vector3.UP)
			_from((who.global_position + p.global_position) * 0.5 + side * 2.6 + Vector3.UP * 1.65, (who.global_position + p.global_position) * 0.5 + Vector3.UP * 1.2, 50.0)
		return
