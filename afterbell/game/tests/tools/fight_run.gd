extends Node3D
## How a chapter's fights go in each of FightBot's hands:
##   [--chapter=rawanduz]
##   --scene=res://tests/tools/fight_run.gd --fights=0,1 --hands=careful,hammer --times=2 [--level=hard] [--trace]
var building := true
var args := {}


func shot_setup(p_args: Dictionary) -> void:
	args = p_args


func _ready() -> void:
	await get_tree().process_frame
	HistorySave.keeps = false
	Settings.set_value("gameplay/difficulty", str(args.get("level", "normal")), false)
	var c := HistoryBook.chapter(str(args.get("chapter", "dimdim")))
	var fights: Array = []
	for i in c.beats.size():
		if c.beats[i]["do"] == "fight":
			fights.append(i)
	var which: Array = Array(str(args.get("fights", "0")).split(",")).map(func(s: String) -> int: return fights[int(s)])
	var era: EraScene = (load(EraScene.SCENE_PATH) as PackedScene).instantiate()
	HistorySave.enter = c.id
	era._args = {"state": c.opens}
	add_child(era)
	while era.building:
		await get_tree().process_frame
	for i: int in which:
		for hand: String in str(args.get("hands", "careful")).split(","):
			for k in int(args.get("times", "1")):
				await _one(era, i, hand, k)
	building = false
	get_tree().quit()          # there is no picture to wait for


func _one(era: EraScene, i: int, hand: String, k: int) -> void:
	seed(100 + k)
	era.story.busy = false
	era.story.state.beat = i
	era.story.state.got = []
	era.story.go_on()
	await get_tree().physics_frame
	await get_tree().physics_frame
	var b := era.story.beat()
	era.put_player(era.stage.settled(era.place.spot(b.at)), PI * 0.5)
	var bot: Node = (load("res://tests/tools/%s.gd" % ("rifle_bot" if RifleRules.GUNS.has(b.get("with", "")) else "fight_bot")) as GDScript).new().setup(era, hand, k)
	add_child(bot)
	var end := [""]
	var t := 0
	while era.story.fight == null and t < 200:
		t += 1
		await get_tree().physics_frame
	var f := era.story.fight
	if f == null:
		print("FIGHT %d did not begin" % i)
		bot.queue_free()
		return
	f.won.disconnect(era.story._fight_won)
	f.lost.disconnect(era.story._fight_lost)
	f.won.connect(func() -> void: end[0] = "won")
	f.lost.connect(func(how: String) -> void: end[0] = how)
	t = 0
	while end[0] == "" and t < 60 * 240:
		t += 1
		if args.has("trace") and (t % 60 == 0 or era.player.velocity.y < -4.0):
			print("FIGHT at %.1f s: %s going %s%s" % [t / 60.0, era.player.global_position, era.player.velocity, " mark %s crouched %s ammo %d foes %s" % [bot._mark, era.player.crouching, era.player.firearm.gun.ammo, f.foes.map(func(o: EraFighter) -> String: return "%s %s %d%s" % [o.global_position.round(), EraFighter.Is.keys()[o.state], o.health, " sees %s at %s fired %d hit %d times %d" % [o._sees, o.target.name if o.target else "-", o.fired, o.landed, o._times] if o is EraRifle else ""])] if bot.get("_mark") or f.rifles else ""])
		await get_tree().physics_frame
	print("FIGHT %d %s #%d: %s after %.0f s, attack %d of %d, health %.0f, kept %.2f, hurt %d, turned %d, shots %s, foes left %d %s at %s" % [i, hand, k, end[0] if end[0] else "no end", t / 60.0, f.wave, f.waves().size(), era.player.stats.health, f.kept, bot.hurts, bot.turned, bot.get("shots"), f.foes.size(), f.foes.map(func(o: EraFighter) -> String: return "%s@%s/%s" % [o.kind, o.global_position.round(), EraFighter.Is.keys()[o.state]]) if end[0] != "won" else "", era.player.global_position.round()])
	bot.queue_free()
	era.story.busy = true
	era.story._end_fight()
	if era.player.dead:
		era.player.revive()
	era.player.stats.heal_full()
	for n in 5:
		await get_tree().physics_frame
