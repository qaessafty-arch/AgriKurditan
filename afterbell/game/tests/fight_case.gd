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
