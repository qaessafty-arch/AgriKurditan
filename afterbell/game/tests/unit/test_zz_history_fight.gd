extends TestCase
## The fights of the history chapters: the rules of a duel by themselves, then
## Dimdim's fights on their own ground, played by FightBot. A chapter's fight
## has to be there to be won by somebody who looks, and lost by somebody who
## only hammers.

var _goes := 0                 ## each go has its own luck
const BOT := preload("res://tests/tools/fight_bot.gd")

var era: EraScene


func before_each() -> void:
	Settings.set_value("gameplay/difficulty", "normal", false)


func _shield(guard := 0.6, poise := 40.0) -> Dictionary:
	return {"guard": guard, "poise": poise, "wise": 0.0, "up": true, "open": false}


# --- the rules ---------------------------------------------------------------------

func test_a_shield_stops_a_light_blow_and_the_full_blow_beats_it_down() -> void:
	var s := _shield()
	assert_eq(DuelRules.struck(s, 14.0, false, true, 0.1).result, "stopped")
	assert_eq(DuelRules.struck(s, 14.0, false, true, 0.1).damage, 0.0)
	assert_eq(DuelRules.struck(s, 30.0, true, true, 0.1).result, "beaten")
	assert_eq(DuelRules.struck(s, 14.0, false, false, 0.1).result, "lands", "from behind")
	assert_eq(DuelRules.struck(s, 14.0, false, true, 0.99).result, "lands", "and not always")
	s.up = false
	assert_eq(DuelRules.struck(s, 14.0, false, true, 0.0).result, "lands", "not while his arm is up")
	s.open = true
	assert_near(DuelRules.struck(s, 10.0, false, true, 0.0).damage, 10.0 * DuelRules.OPEN_COSTS, 0.01)


func test_the_same_quick_blow_works_less_each_time() -> void:
	var s := _shield(0.2, 500.0)
	assert_eq(DuelRules.struck(s, 10.0, false, true, 0.5).result, "lands")
	for i in 3:
		s.wise = DuelRules.struck(s, 10.0, false, true, 0.99).wise
	assert_eq(DuelRules.struck(s, 10.0, false, true, 0.5).result, "stopped")
	assert_true(float(s.wise) <= DuelRules.WISE_MOST)


func test_enough_light_blows_tire_the_shield_arm() -> void:
	var s := _shield(1.0, 30.0)
	var out := DuelRules.struck(s, 14.0, false, true, 0.0)
	assert_eq(out.result, "stopped")
	s.poise = out.poise
	s.poise = DuelRules.struck(s, 14.0, false, true, 0.0).poise
	assert_eq(DuelRules.struck(s, 14.0, false, true, 0.0).result, "beaten")


func test_every_blow_can_be_seen_coming() -> void:
	for level: String in ["easy", "normal", "hard"]:
		Settings.set_value("gameplay/difficulty", level, false)
		for kind: String in DuelRules.KINDS:
			var n := DuelRules.numbers(kind)
			assert_true(float(n.raise) >= 0.35, "%s on %s" % [kind, level])
			assert_true(float(n.damage) < 60.0, "nobody kills at one blow")
			if n.has("aim"):
				assert_true(float(n.aim) >= 1.5 and float(n.load) > float(n.aim), "a matchlock is slow")
	assert_true(DuelRules.at_once(0) >= 1)
	assert_eq(DuelRules.at_once(2) - DuelRules.at_once(0), 2)


func test_those_who_wait_come_from_more_than_one_side() -> void:
	var at := Vector2(5, 5)
	var seen: Array[Vector2] = []
	for i in 4:
		var p := DuelRules.place_round(at, Vector2(20, 5), i, 4, 3.0)
		assert_near(p.distance_to(at), 3.0, 0.01)
		for q in seen:
			assert_true(q.distance_to(p) > 1.5, "not in one another's way")
		seen.append(p)


func test_a_fight_step_is_checked() -> void:
	var c := HistoryBook.chapter("dimdim")
	assert_eq(HistoryRules.faults(c).size(), 0)
	var fights := c.beats.filter(func(b: Dictionary) -> bool: return b["do"] == "fight")
	assert_eq(fights.size(), 6, "a practice bout and five fights")
	var bad := c.duplicate(true)
	for b: Dictionary in bad.beats:
		if b["do"] == "fight":
			b.waves = [[["dragon", Vector2.ZERO]]]
			break
	assert_true(HistoryRules.faults(bad).size() > 0, "who comes has to be somebody")


# --- on the ground -----------------------------------------------------------------

func _open() -> void:
	HistorySave.keeps = false
	HistorySave.enter = "dimdim"
	era = (load(EraScene.SCENE_PATH) as PackedScene).instantiate()
	era._args = {"state": HistoryBook.chapter("dimdim").opens}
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
func _play(f: EraFight, hand: String, most := 200.0) -> String:
	var end := [""]
	f.won.disconnect(era.story._fight_won)
	f.lost.disconnect(era.story._fight_lost)
	f.won.connect(func() -> void: end[0] = "won")
	f.lost.connect(func(how: String) -> void: end[0] = how)
	var bot: Node = BOT.new().setup(era, hand, 0)
	add_child(bot)
	var t := 0
	while end[0] == "" and t < most * 60.0:
		t += 1
		await get_tree().physics_frame
	if end[0] == "":
		var p := era.player
		var near: Array = f.friends.map(func(o: EraFighter) -> Vector3: return o.global_position.round())
		end[0] = "no end: at %s, set alight %d, goals %s, friends %s, aside %s, busy %s" % [p.global_position, f.burnt, era.story.goals(), near, bot._aside, era.story.busy]
	bot.free()
	return end[0]


func _leave() -> void:
	era.story.busy = true
	era.story._end_fight()
	if era.player.dead:
		era.player.revive()
	era.player.stats.heal_full()
	await physics_frames(3)


## As a player has it: a lost fight is taken up at the attack that was lost.
## The hard ones may take a second or a third go, and never more.
func test_whoever_looks_can_win_every_fight() -> void:
	await _open()
	for n in 6:
		var how := ""
		var from := 0
		var told: Array[String] = []
		for go in 3:
			var f := await _go(n, from)
			how = await _play(f, "careful")
			from = maxi(0, f.wave - 1)
			told.append("%s in attack %d of %d, left %s" % [how, f.wave, f.waves().size(), f.foes.map(func(o: EraFighter) -> String: return "%s %s at %s, player %s" % [o.kind, EraFighter.Is.keys()[o.state], o.global_position.round(), era.player.global_position.round()])])
			await _leave()
			if how != "down" and how != "taken":
				break
		assert_eq(how, "won", "fight %d: %s" % [n, " / ".join(told)])
		assert_true(era.player.peaceful, "and the hands are empty again")
		assert_true(era.player.combat.arms.is_empty())
	await _shut()


## Below the last screen the ridge falls away: whoever slid down there could
## not come back to what was still to be burnt.
func test_nobody_can_be_shut_out_of_the_fight_on_the_ridge() -> void:
	await _open()
	var c := era.chapter
	var land := era.place.land
	var room: Rect2 = c.states["raid"].bounds
	for x in range(206, int(room.end.x)):
		for z in range(-12, 13, 2):
			var a := Vector2(x, z)
			var rise := absf(land.height(a.x + 1.0, a.y) - land.height(a.x, a.y))
			assert_true(rise < tan(era.player.floor_max_angle) * 0.95, "can be walked up again at %s" % a)
	await _shut()


func test_whoever_only_hammers_loses() -> void:
	await _open()
	for n in range(1, 6):
		var f := await _go(n)
		assert_true(await _play(f, "hammer") in ["down", "taken"], "fight %d" % n)
		await _leave()
	await _shut()


func test_a_lost_fight_is_taken_up_where_it_was_lost() -> void:
	await _open()
	var f := await _go(2, 1)
	assert_eq(f.wave, 2)
	var beat: int = era.story.state.beat
	era.player.stats.damage(9999.0, true)
	era.player.combat.downed.emit()
	assert_true(f.over)
	var t := 0
	while (era.story.fight == null or era.story.fight.over) and t < 600:
		t += 1
		await get_tree().physics_frame
	assert_eq(era.story.state.beat, beat, "the same step")
	assert_eq(era.story.fight.wave, 2, "the same attack")
	assert_false(era.player.dead)
	assert_near(era.player.stats.health, era.player.stats.max_health, 0.1)
	assert_false(era.player.peaceful, "armed again")
	await _leave()
	await _shut()


## "Too easy" was the answer to the first of these fights (30 December 2026).
func test_a_shield_that_is_tapped_turns_nothing() -> void:
	await _open()
	await _go(2)
	var c := era.player.combat
	var hit := Hit.make(10.0, Hit.Kind.LIGHT, era.story.fight.foes[0], Vector3.ZERO, 0.3)
	era.story.fight.foes[0].global_position = era.player.global_position + era.player.facing * 1.4
	c._mercy = 0.0
	await physics_frames(int(PlayerCombat.FLUTTER * 60.0) + 4)
	c._mercy = 0.0
	c.set_guard(true)
	assert_eq(c._guard(hit), 0.0, "up as it falls: turned")
	c.set_guard(false)
	await physics_frames(2)
	c.set_guard(true)
	assert_eq(c._guard(hit), 1.0, "tapped again at once: only stopped")
	c.set_guard(false)
	await _leave()
	await _shut()


func test_a_veteran_strikes_whoever_draws_back_before_him() -> void:
	await _open()
	var f := await _go(2, 3)
	assert_eq(f.waves().size(), 4, "the gate is attacked four times")
	var c := era.player.combat
	for o in f.foes:
		if o.kind == "veteran":
			c.charging = false
			assert_false(o._drawn_back(era.player))
			c.charging = true
			c.charge = DuelRules.SEEN + 0.05
			assert_true(o._drawn_back(era.player))
			c.charge = 0.05
			assert_false(o._drawn_back(era.player), "nobody sees it before it is there")
		elif o.kind == "footman":
			c.charge = 0.8
			assert_false(o._drawn_back(era.player), "a footman has not learnt it")
	c.charging = false
	await _leave()
	await _shut()


func test_the_gate_can_be_taken() -> void:
	await _open()
	var f := await _go(2, 2)
	era.put_player(era.stage.settled(era.place.spot(["east_gate", -20, 0])), 0.0)
	era.player.combat._mercy = 9999.0
	for one in f.friends:
		one.queue_free()
	f.friends.clear()
	var end := [""]
	f.lost.disconnect(era.story._fight_lost)
	f.lost.connect(func(how: String) -> void: end[0] = how)
	var t := 0
	while end[0] == "" and t < 60 * 90:
		t += 1
		if f.wave < f.waves().size():
			f._come()
		era.put_player(era.stage.settled(era.place.spot(["east_gate", -20, 0])), 0.0)
		await get_tree().physics_frame
	assert_eq(end[0], "taken", "nobody stood in their way")
	await _leave()
	await _shut()


func test_the_raid_is_over_when_the_screens_burn() -> void:
	await _open()
	var f := await _go(3)
	var burns: Array = era.story.beat().burn
	for m: Dictionary in burns:
		assert_true(era.stage.use.has(m.id), "%s can be lit" % m.id)
	f.foes.clear()
	f.wave = f.waves().size()
	f._gap = 5.0
	await physics_frames(5)
	assert_false(f.over, "beating them is not enough")
	for m: Dictionary in burns:
		(era.stage.use[m.id] as Interactable).use(era.player)
	assert_eq(f.burnt, burns.size())
	f._gap = 5.0
	f.won.disconnect(era.story._fight_won)
	await physics_frames(5)
	assert_true(f.over)
	await _leave()
	await _shut()


func test_a_rider_is_struck_out_of_the_saddle() -> void:
	await _open()
	var f := await _go(1)
	var i := f.foes.find_custom(func(o: EraFighter) -> bool: return o.charge != null)
	assert_true(i >= 0, "riders come first down the road")
	if i < 0:
		await _leave()
		await _shut()
		return
	var o := f.foes[i]
	var horse := o.charge.horse
	var hit := Hit.make(12.0, Hit.Kind.LIGHT, era.player, Vector3.RIGHT, 0.3)
	assert_true(o.take_hit(hit))
	assert_true(o.charge == null, "on his feet")
	assert_true(o.is_alive())
	assert_true(is_instance_valid(horse), "and the horse runs off, unhurt")
	await physics_frames(4)
	assert_near(o.global_position.y, o.ground(o.global_position), 0.6)
	await _leave()
	await _shut()


func test_a_guard_leaves_the_last_breath_and_a_ball_goes_through_it() -> void:
	await _open()
	var f := await _go(0)
	for o in f.foes:
		o.process_mode = Node.PROCESS_MODE_DISABLED
	var p := era.player
	p.stats.damage(p.stats.health - 1.0, true)
	p.combat.set_guard(true)
	await physics_frames(40)
	p.combat._mercy = 0.0
	p.facing = Vector3.FORWARD
	var from := Node3D.new()
	add_child(from)
	from.global_position = p.global_position + Vector3.FORWARD * 1.5
	p.combat.take_hit(Hit.make(20.0, Hit.Kind.LIGHT, from, Vector3.BACK, 0.3))
	assert_false(p.stats.is_down(), "a blow that was stopped does not kill")
	p.stats.heal_full()
	p.combat.set_guard(true)
	p.combat._mercy = 0.0
	var ball := Hit.make(20.0, Hit.Kind.HEAVY, from, Vector3.BACK, 0.3)
	ball.gun = "ball"
	ball.ranged = true
	var was := p.stats.health
	assert_true(p.combat.take_hit(ball))
	assert_true(was - p.stats.health > 15.0, "hide does not stop lead")
	from.free()
	await _leave()
	await _shut()


func test_the_screen_has_a_shield_only_while_there_is_one() -> void:
	await _open()
	var hud := era.hud
	assert_eq(hud.btn_shoot.action, InputActions.SHOOT)
	await _go(0)
	assert_eq(hud.btn_shoot.action, InputActions.GUARD)
	assert_eq(hud.btn_shoot.mode, "hold")
	assert_true(hud.btn_attack.visible or not hud.touch)
	await _leave()
	assert_eq(hud.btn_shoot.action, InputActions.SHOOT)
	assert_true(hud.peaceful)
	assert_false(hud.btn_shoot.visible)
	await _shut()
