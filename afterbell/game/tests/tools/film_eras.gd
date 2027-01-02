extends Node3D
## Upright film of the history chapters for a short video: many shots a load,
## a numbered picture for every second step of the physics.
##   --chapter=dimdim --out=DIR --shots=over:2.4,gate:2.0:3.5   (name:seconds[:not filmed before])

## Another hour and sky than the story's, for a picture that has to be read in two seconds.
const LIGHT := {"dim_over": [16.2, "clear"], "dim_wall": [16.6, "clear"], "raw_over": [8.4, "clear"], "raw_gorge": [9.0, "clear"], "raw_tents": [16.4, "clear"], "dim_camp": [16.2, "clear"]}
const SHOTS := {
	"dimdim": {
		# [state, "fly", from, to, look, look at the end, fov, where the player waits]
		"over": ["gates", "fly", Vector3(304, 92, 292), Vector3(268, 98, 256), Vector3(74, 112, 0), Vector3(74, 114, 0), 46.0],
		"wall": ["siege", "fly", Vector3(210, 150, 60), Vector3(196, 146, 46), Vector3(120, 118, -10), Vector3(120, 118, -20), 54.0],
		"camp": ["siege", "spot", ["camp", -26, 16], 9.0, ["camp", -16, 10], 6.0, ["camp", 10, 0], 3.0, 52.0],
		"guns": ["siege", "spot", ["battery", 5, -9], 2.4, ["battery", 4.4, -6.6], 2.0, ["battery", -2, 1], 1.0, 52.0],
		"water": ["climb", "walk", Vector2(101, 186), Vector2(88, 120)],
		"gate": ["", "fight", 2, 0, 0.7], "gate2": ["", "fight", 2, 1, -0.6],
		"stair": ["", "fight", 4, 0, 0.4, Vector3(1.6, 3.0, 1.9)], "stair2": ["", "fight", 4, 0, -0.4, Vector3(1.6, 3.0, 1.9)], "night": ["", "fight", 5, 1, 0.8], "rider": ["", "fight", 1, 0, 0.5], "raid": ["", "fight", 3, 0, -0.7],
	},
	"rawanduz": {
		"over": ["works", "fly", Vector3(-158, 116, 118), Vector3(-136, 108, 84), Vector3(-10, 62, 14), Vector3(-8, 64, 8), 56.0],
		"over2": ["works", "fly", Vector3(-20, 108, 190), Vector3(-10, 100, 160), Vector3(10, 62, 20), Vector3(10, 64, 10), 56.0],
		"over3": ["works", "fly", Vector3(150, 118, 150), Vector3(130, 110, 122), Vector3(0, 60, 0), Vector3(0, 62, 0), 56.0],
		"over4": ["works", "fly", Vector3(-20, 112, -190), Vector3(-10, 104, -160), Vector3(0, 60, 0), Vector3(0, 62, 0), 56.0],
		"gorge": ["works", "fly", Vector3(-112, 52, -34), Vector3(-108, 50, -22), Vector3(-98, 40, 30), Vector3(-98, 42, 40), 58.0],
		"street": ["works", "stroll", ["bazaar", -1, 6], ["bazaar", 1, -10], 2.4],
		"furnace": ["casting", "spot", ["furnace", 5.4, 5.6], 2.0, ["furnace", 4.2, 4.6], 1.8, ["furnace", -1.0, 0.0], 1.3, 54.0, ["furnace", 1.6, 1.6]],
		"cast": ["works", "spot", ["guns", -3.6, 3.4], 1.7, ["guns", -2.4, 3.0], 1.5, ["guns", 0.6, 0], 0.7, 50.0, ["guns", -1.0, 0.9]],
		"army": ["siege", "spot", ["battery", 12, 14], 3.4, ["battery", 9, 10], 2.8, ["battery", 1, -2], 1.4, 50.0],
		"tents": ["siege", "fly", Vector3(-214, 104, -26), Vector3(-226, 100, -34), Vector3(-268, 77, -70), Vector3(-268, 77, -74), 52.0],
		"bridge": ["", "fight", 3, 0, 0.6, Vector3(5.4, 0.6, 2.3), true], "bridge2": ["", "fight", 3, 0, -0.5, Vector3(1.1, 3.4, 2.5), true], "bridge3": ["", "fight", 3, 1, -0.6, Vector3(5.8, -0.5, 2.6), true], "battery": ["", "fight", 4, 0, 0.7], "garden": ["", "fight", 5, 0, 0.6], "bend": ["", "fight", 1, 1, 0.6],
	}}

var building := true
var era: EraScene
var cam: Camera3D
var args := {}
var frame := 0
var step := 0
var every := 2
var skip := 0
var into := ""


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	every = int(args.get("every", "2"))
	Settings.set_value("graphics/quality", str(args.get("quality", "high")), false)
	HistorySave.keeps = false
	HistorySave.enter = str(args.chapter)
	var c := HistoryBook.chapter(HistorySave.enter)
	_draw(false)
	era = (load(EraScene.SCENE_PATH) as PackedScene).instantiate()
	era._args = {"state": c.opens}
	add_child(era)
	while era.building:
		await get_tree().process_frame
	era.film.skip()
	cam = Camera3D.new()
	cam.far = EraLight.FAR
	add_child(cam)
	for one: String in str(args.shots).split(","):
		var p := one.split(":")
		var s: Array = SHOTS[HistorySave.enter][p[0]]
		into = "%s/%s_%s" % [args.out, HistorySave.enter.left(3), p[0]]
		DirAccess.make_dir_recursive_absolute(into)
		frame = 0
		step = 0
		skip = int(float(p[2]) * 60.0) if p.size() > 2 else 0
		var n := int(float(p[1]) * 60.0) + skip
		cam.fov = 54.0
		print("BEGIN %s_%s" % [HistorySave.enter.left(3), p[0]])
		if s[0] != "":
			_state(s[0])
			var own: Array = LIGHT.get(into.get_file(), [])
			if own:
				era.light.put(own[0], own[1])
			for k in 30:
				await get_tree().physics_frame
		await call("_" + str(s[1]), s, n)
		_draw(false)
		era.player.move_override = Vector2.INF
		print("FILM %s_%s %d frames" % [HistorySave.enter.left(3), p[0], frame])
	get_tree().quit()


func _state(id: String) -> void:
	era.weather(id)
	era.stage.put(id)
	era.wear(id)
	era.player.input_enabled = false


func _draw(on: bool) -> void:
	get_viewport().disable_3d = not on


func _keep(at: Vector3, to: Vector3) -> void:
	step += 1
	if step <= skip or step % every != 0 or args.has("dry"):
		_draw(false)
		return
	var play := get_viewport().get_camera_3d()
	cam.current = true
	for l: CanvasLayer in get_tree().root.find_children("*", "CanvasLayer", true, false):
		l.visible = false
	_draw(true)
	cam.global_position = at
	cam.look_at(to)
	if frame == 0:
		for i in 4:
			await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/f%04d.jpg" % [into, frame], 0.93)
	frame += 1
	if play and play != cam:
		play.current = true
	_draw(false)


func _fly(s: Array, n: int) -> void:
	cam.fov = s[6]
	era.put_player(era.stage.settled(era.place.spot(s[7]) if s.size() > 7 else era.story._entry(s[0])[0]), 0.0)
	era.player.visible = false
	for i in n:
		var t := i / float(n)
		await get_tree().process_frame
		await _keep((s[2] as Vector3).lerp(s[3], t), (s[4] as Vector3).lerp(s[5], t))
	era.player.visible = true


## Between two spots at a man's height or so; the player may stand in it.
func _spot(s: Array, n: int) -> void:
	cam.fov = s[8]
	var look := era.place.spot(s[6]) + Vector3.UP * float(s[7])
	if s.size() > 9:
		var at := era.stage.settled(era.place.spot(s[9]))
		var to := look - at
		era.put_player(at, atan2(-to.x, -to.z))
		era.player.facing = Vector3(to.x, 0, to.z).normalized()
	else:
		era.put_player(era.stage.settled(era.place.spot(s[4])), 0.0)
		era.player.visible = false
	for k in 90:
		await get_tree().physics_frame
	var a := era.place.spot(s[2]) + Vector3.UP * float(s[3])
	var b := era.place.spot(s[4]) + Vector3.UP * float(s[5])
	for i in n:
		await get_tree().process_frame
		await _keep(a.lerp(b, i / float(n)), look)
	era.player.visible = true


func _stroll(s: Array, n: int) -> void:
	var a := era.stage.settled(era.place.spot(s[2]))
	var b := era.place.spot(s[3])
	await _going(a, b, n, float(s[4]))


## The step with the water skin: on the player's back, up the path.
func _walk(_s: Array, n: int) -> void:
	var c := era.chapter
	for i in c.beats.size():
		if c.beats[i]["do"] == "fetch" and c.beats[i].load == "water_skin":
			era.story.busy = false
			era.story.state.beat = i
			era.story.state.holding = false
			era.story.go_on()
			for k in 5:
				await get_tree().physics_frame
			var a := era.stage.settled(era.place.spot(c.beats[i].at))
			era.put_player(a, 0.0)
			(era.stage.use.take as Interactable).use(era.player)
			# on the path up to the castle, not at the spring's own wall
			var from := era.stage.settled(era.place.spot(_s[2]))
			era.put_player(from, 0.0)
			await _going(from, era.place.spot(_s[3]), n, 3.0)
			return


func _going(a: Vector3, b: Vector3, n: int, back: float) -> void:
	var way := ((b - a) * Vector3(1, 0, 1)).normalized()
	var yaw := atan2(-way.x, -way.z)
	era.put_player(a, yaw)
	era.player.input_enabled = true
	era.player.peaceful = true
	var side := way.cross(Vector3.UP)
	var eye := era.player.global_position
	for i in 50 + n:
		era.rig.yaw = yaw
		era.player.move_override = Vector2(0, -0.55)
		await get_tree().process_frame
		eye = eye.lerp(era.player.global_position, 0.2)
		if i < 50:
			continue
		var t := (i - 50) / float(n)
		await _keep(eye - way * lerpf(back, back * 0.8, t) + side * lerpf(0.9, 1.3, t) + Vector3.UP * lerpf(1.7, 1.9, t), eye + way * 1.2 + Vector3.UP * 1.25)
	era.player.move_override = Vector2.INF


## A fight as FightBot plays it, seen from beside the player and a little ahead
## of the blow, so that both faces are in the picture.
func _fight(s: Array, n: int) -> void:
	var fights: Array = []
	for i in era.chapter.beats.size():
		if era.chapter.beats[i]["do"] == "fight":
			fights.append(i)
	seed(int(args.get("seed", "3")))
	_state(HistoryRules.state_at(era.chapter, fights[s[2]]))
	era.story.busy = false
	era.story.state.beat = fights[s[2]]
	era.story.state.got = []
	era.story.go_on()
	era.story.busy = true
	for k in 5:
		await get_tree().physics_frame
	era.film.skip()
	era.put_player(era.stage.settled(era.place.spot(era.story.beat().at)), PI * 0.5)
	era.story.busy = false
	era.player.input_enabled = true
	era.story._begin_fight(int(s[3]))
	var bot: Node = (load("res://tests/tools/fight_bot.gd") as GDScript).new().setup(era, "careful", 3)
	add_child(bot)
	print("FILM skip at %.2f" % (skip / 60.0))
	era.player.combat.landed_hit.connect(func(_t: Node3D, _h: Hit) -> void: print("FILM landed at %.2f" % (step / 60.0)))
	era.player.combat.blocked.connect(func(_h: Hit) -> void: print("FILM blocked at %.2f" % (step / 60.0)))
	era.player.combat.attacked.connect(func(_i: int) -> void: print("FILM swing at %.2f" % (step / 60.0)))
	era.player.combat.hurt.connect(func(_h: Hit) -> void: print("FILM hurt at %.2f" % (step / 60.0)))
	era.player.combat.parried.connect(func(_h: Node) -> void: print("FILM parry at %.2f" % (step / 60.0)))
	var mid := era.player.global_position
	var dir := Vector3.RIGHT
	for i in n:
		await get_tree().process_frame
		var p := era.player.global_position
		var near: Node3D = null
		var f := era.story.fight
		if f:
			for o: EraFighter in f.foes:
				if is_instance_valid(o) and o.is_alive() and (near == null or o.global_position.distance_to(p) < near.global_position.distance_to(p)):
					near = o
		if i % 15 == 0 and args.has("dry"):
			var c := 0
			for o: EraFighter in (f.foes if f else []):
				if is_instance_valid(o) and o.is_alive() and o.global_position.distance_to(p) < 5.0:
					c += 1
			print("FILM near %.1f of %d t %.2f" % [near.global_position.distance_to(p) if near else 99.0, c, i / 60.0])
		var to := (near.global_position - p) * Vector3(1, 0, 1) if near else dir * 2.0
		if to.length() > 0.2:
			dir = dir.slerp(to.normalized(), 0.035).normalized() if dir.dot(to.normalized()) > -0.98 else to.normalized()
		mid = mid.lerp(p + dir * minf(to.length(), 2.4) * 0.45, 0.09)
		var side := dir.cross(Vector3.UP) * signf(float(s[4]))
		var off: Vector3 = s[5] if s.size() > 5 else Vector3(3.3, 3.3 * absf(float(s[4])), 1.55)
		var eye := mid + side * off.x - dir * off.y + Vector3.UP * off.z
		# from outside a railing nothing is in the way that matters
		if s.size() < 7:
			eye = _free(mid + Vector3.UP * 1.4, eye)
		await _keep(eye, mid + Vector3.UP * 1.05)
	bot.free()
	era.story.busy = true
	era.story._end_fight()
	if era.player.dead:
		era.player.revive()
	era.player.stats.heal_full()
	for k in 5:
		await get_tree().physics_frame


## As far towards `to` as nothing solid is in the way.
func _free(from: Vector3, to: Vector3) -> Vector3:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
	return to if hit.is_empty() else (hit.position as Vector3).lerp(from, 0.12)
