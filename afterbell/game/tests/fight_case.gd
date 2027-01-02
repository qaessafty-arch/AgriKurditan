class_name FightCase
extends TestCase
## What every chapter's fights are held to on their own ground, played by
## FightBot: somebody who looks can win them all, somebody who only hammers
## cannot.

const RIFLES := preload("res://tests/tools/rifle_bot.gd")
const GOES := 3                ## as often as a hard fight may take a careful hand
const BOT := preload("res://tests/tools/fight_bot.gd")

var chapter_id := "dimdim"
var era: EraScene
var _goes := 0                 ## each go has its own luck


func before_each() -> void:
	Settings.set_value("gameplay/difficulty", "normal", false)


func _open() -> void:
	HistorySave.keeps = false
	HistorySave.enter = chapter_id
	era = (load(EraScene.SCENE_PATH) as PackedScene).instantiate()
	era._args = {"state": HistoryBook.chapter(chapter_id).opens}
	add_child(era)
	while era.building:
		await get_tree().process_frame


func _shut() -> void:
	era.queue_free()
	era = null
	await frames(3)
	get_tree().paused = false


## Goes to the `n`th fight of the chapter and begins it at `wave`.
func _go(n: int, wave := 0) -> EraFight:
	var fights: Array = []
	for i in era.chapter.beats.size():
		if era.chapter.beats[i]["do"] == "fight":
			fights.append(i)
	seed(100 + _goes)
	_goes += 1
	era.story.busy = false
	era.story.state.beat = fights[n]
	era.story.state.got = []
	era.story.go_on()
	era.story.busy = true
	await physics_frames(3)
	era.put_player(era.stage.settled(era.place.spot(era.story.beat().at)), PI * 0.5)
	era.story.busy = false
	era.story._begin_fight(wave)
	return era.story.fight


## Plays it to its end, which is kept from the story: "won", "down", "taken".
func _play(f: EraFight, hand: String, most := 260.0) -> String:
	var end := [""]
	f.won.disconnect(era.story._fight_won)
	f.lost.disconnect(era.story._fight_lost)
	f.won.connect(func() -> void: end[0] = "won")
	f.lost.connect(func(how: String) -> void: end[0] = how)
	var bot: Node = (RIFLES if f.rifles else BOT).new().setup(era, hand, _goes)
	add_child(bot)
	var t := 0
	while end[0] == "" and t < most * 60.0:
		t += 1
		await get_tree().physics_frame
	if end[0] == "":
		end[0] = "no end: at %s, set alight %d, goals %s, %s" % [era.player.global_position, f.burnt, era.story.goals(), "dead" if era.player.dead else "on their feet" if era.player.input_enabled else "held"]
	bot.free()
	return end[0]


func _leave() -> void:
	era.story.busy = true
	era.story._end_fight()
	if era.player.dead:
		era.player.revive()
	era.player.stats.heal_full()
	await physics_frames(3)


## The careful hand wins the fights `from` to `to`, one after the other. As a
## player has it, a lost fight is taken up at the attack that was lost: the hard
## ones may take a second or a third go, and never more.
func looking_wins(from: int, to: int) -> void:
	await _open()
	for n in range(from, to + 1):
		var how := ""
		var wave := 0
		var told: Array[String] = []
		for go in GOES:
			var f := await _go(n, wave)
			how = await _play(f, "careful")
			wave = maxi(0, f.wave - 1)
			told.append("%s in attack %d of %d, left %s" % [how, f.wave, f.waves().size(), f.foes.map(func(o: EraFighter) -> String: return "%s %s at %s" % [o.kind, EraFighter.Is.keys()[o.state], o.global_position.round()])])
			await _leave()
			if how != "down" and how != "taken":
				break
		assert_eq(how, "won", "fight %d: %s" % [n, " / ".join(told)])
		assert_true(era.player.peaceful, "and the hands are empty again")
		assert_true(era.player.combat.arms.is_empty())
	await _shut()


## The hand that only strikes loses each of them.
func hammering_loses(from: int, to: int) -> void:
	await _open()
	for n in range(from, to + 1):
		var f := await _go(n)
		assert_true(await _play(f, "hammer") in ["down", "taken"], "fight %d" % n)
		await _leave()
	await _shut()


## A wall that is whole while the fight is on the other side of it stops a
## player and no machine's hand sees why: there must be a way on foot from
## where the fight begins to everybody who comes in it, or to where they can be hit.
func all_can_be_reached() -> void:
	await _open()
	var fights := era.chapter.beats.filter(func(b: Dictionary) -> bool: return b["do"] == "fight").size()
	assert_true(fights > 0, chapter_id + " has fights")
	for n in fights:
		var f := await _go(n)
		var find := RouteFinder.new(era.get_world_3d().direct_space_state, [era.player.get_rid()], 0.34)
		find.bounds = era.stage.state.get("bounds")
		find.lost = era.place.lost_in
		for o: EraFighter in f.foes + f.friends:            # they are not what stands in the way
			find.spare.append(o.get_rid())
		var start := _with_room(find, era.player.global_position)
		for w in f.waves().size():
			for m: Array in f.waves()[w]:
				var to := era.stage.settled(era.place.spot(m[1]))
				assert_true(not find.find(start, to, 2.5).is_empty() or _seen_from(find.nearest, to, find.spare), "fight %d, attack %d: no way on foot from %s to the %s at %s, nearest %s" % [n, w + 1, start.round(), m[0], to.round(), find.nearest.round()])
		await _leave()
	await _shut()


func _seen_from(a: Vector3, b: Vector3, spare: Array[RID]) -> bool:
	return a.distance_to(b) < 30.0 and era.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a + Vector3.UP * 1.5, b + Vector3.UP * 1.4, 1, spare)).is_empty()


## `p`, or the nearest place beside it with room for a body: the step names the
## wall one fights at, and nobody begins inside its stones.
func _with_room(find: RouteFinder, p: Vector3) -> Vector3:
	for r: float in [0.0, 0.6, 1.2, 1.8, 2.4]:
		for k in 8:
			var q := p + Vector3(cos(k * TAU / 8.0), 0, sin(k * TAU / 8.0)) * r
			var g := find._ground(q.x, q.y, q.z)
			if not g.is_empty() and find._room(g.position) and not find.find(g.position, g.position + Vector3(3.0, 0, 0), 2.2).is_empty():
				return g.position
	return p
