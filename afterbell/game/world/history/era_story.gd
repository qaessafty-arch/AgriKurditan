class_name EraStory
extends Node
## Plays a history chapter step by step (HistoryRules) on the ground the
## EraStage dresses. It never moves the player: a journey is walked or
## ridden, and only the films between states set them down where the next
## part begins, which the film says.

signal changed

const NEAR_TALK := 3.4
const DROP_TIME := 3.4            ## the look down at what the stone does

var scene: EraScene
var chapter: HistoryChapter
var state := {}
var stage: EraStage
var busy := false
var last_goal := Vector3.INF     ## where the last step was done: to wake at
var fight: EraFight              ## the one going on
var targets: EraTargets          ## the tins being shot at
var air: EraAir                  ## the aeroplane, in a chapter that has one
var raft: EraRaft                ## the one the player is taking over the water
var _load: Node3D
var _t := 0.0


func setup(p_scene: EraScene, p_state: Dictionary) -> EraStory:
	scene = p_scene
	chapter = scene.chapter
	stage = scene.stage
	state = p_state
	name = "Story"
	stage.talked.connect(_talked)
	stage.shells.near_miss.connect(_spill)
	return self


func beat() -> Dictionary:
	return HistoryRules.beat(chapter, state)


## Takes the chapter up where it stands.
func go_on() -> void:
	var now := HistoryRules.state_now(chapter, state)
	if beat().get("do", "") != "film" and stage.state != chapter.states[now]:
		stage.put(now)
		scene.weather(now)
		scene.wear(now)
	_sky(now)
	_ready_beat()


## The player's own way through a chapter already told: from the beginning.
func again() -> void:
	var pages: Array = state.pages
	state = HistoryRules.fresh(chapter.id)
	state.pages = pages
	go_on()


# --- one step ---------------------------------------------------------------------

func _ready_beat() -> void:
	stage.withdraw()
	_carry("")
	stage.shells.hunting = false
	var b := beat()
	var who: Array = []
	_hunted(b if b.get("do", "") != "fight" else {})
	match b.get("do", ""):
		"film":
			_film(b)
			return
		"talk":
			who = [b.who]
		"use", "fetch":
			stage.offer("take", _at(b.at), b.prompt).interacted.connect(_take)
			if b.has("load") and b.load in ["straw_bundle", "snow_block"]:
				stage.offer("look", _at(b.at) + Vector3(0.5, 0, 0.3), b.prompt, b.load).enabled = false
		"gather":
			for m: Dictionary in b.marks:
				if not state.got.has(m.id):
					stage.offer(m.id, _at(m.at), m.prompt, str(b.get("things", ""))).interacted.connect(_mark.bind(m))
		"fight", "shoot":
			state.held = 5
			state.holding = false
		"drop":
			stage.offer("drop", _at(b.at), b.prompt).interacted.connect(_drop)
		"raft":
			stage.offer("take", _at(b.at), b.prompt).interacted.connect(_cast_off)
		"lead":
			for i in b.who.size():
				var p: EraPerson = stage.people[b.who[i]]
				p.follow(scene.player, i)
	stage.listening(who)
	changed.emit()


func _at(v: Variant) -> Vector3:
	return stage.place.spot(v)


func _film(b: Dictionary) -> void:
	busy = true
	var to := HistoryRules.state_now(chapter, state)
	var turn: bool = stage.state != chapter.states[to]
	await scene.film.play(chapter.films[b.film], _change.bind(to) if turn else Callable())
	busy = false
	if is_inside_tree():
		_passed()


## Behind the black: the land of the next part, and the player where it starts.
func _change(to: String) -> void:
	stage.put(to)
	scene.wear(to)
	scene.weather(to)
	_sky(to)
	var where := HistoryRules.state_at(chapter, state.beat)
	var at := _entry(where)
	await get_tree().physics_frame
	await get_tree().physics_frame
	scene.put_player(at[0], at[1])


## Where a part begins: beside the first person or thing it asks for.
func _entry(where: String) -> Array:
	var st: Dictionary = chapter.states[where]
	if st.has("enter"):
		return [_at(st.enter[0]), deg_to_rad(st.enter[1])]
	return [stage.place.start(), PI]


func _talked(who: String) -> void:
	var b := beat()
	if busy or b.get("do", "") != "talk" or b.who != who:
		return
	busy = true
	(stage.people[who] as EraPerson).attend(scene.player)
	await scene.say(b.lines)
	if not is_inside_tree():
		return
	if stage.people.has(who):
		(stage.people[who] as EraPerson).attend(null)
	busy = false
	_passed()


func _take(_p: Player) -> void:
	var b := beat()
	if busy:
		return
	if b["do"] == "use":
		await _say_and_pass(b.get("lines", []))
		return
	if not state.holding:
		state.holding = true
		Sfx.play_ui(&"splash" if b.load == "water_skin" else &"pickup", -8.0)
		scene.player.animator.play_action(&"PickUp_Table", 1.3)
		_carry(b.load)
		stage.withdraw()
		stage.offer("give", _at(b.to), b.get("prompt_to", "Set it down")).interacted.connect(_take)
		stage.shells.hunting = b.get("danger", false)
		changed.emit()
		return
	stage.shells.hunting = false
	_carry("")
	await _say_and_pass(b.get("lines", []))


## A ball fell too near: what was carried is lost, and is fetched again.
func _spill() -> void:
	var b := beat()
	if not state.get("holding", false) or not b.get("danger", false):
		return
	state.holding = false
	Events.haptic_requested.emit("heavy")
	scene.player.animator.play_action(&"Hit_Chest", 1.0)
	scene.hud.toast("The skin is torn. Fill another, and keep moving", 4.0)
	_ready_beat()


func _mark(_p: Player, m: Dictionary) -> void:
	if busy:
		return
	stage.withdraw_one(m.id)
	busy = true
	await scene.say(m.get("lines", []))
	busy = false
	if not is_inside_tree():
		return
	scene.learned(HistoryRules.learn(chapter, state, m.get("page", "")), m.get("page", ""))
	if HistoryRules.gather(chapter, state, m.id):
		_passed()
	else:
		scene.save()
		changed.emit()


func _drop(_p: Player) -> void:
	if busy:
		return
	busy = true
	var b := beat()
	var screen := _at(b.screens[state.got.size() % b.screens.size()])
	scene.player.animator.play_action(&"Interact", 1.0)
	var men := stage.diggers(screen)
	stage.roll_stone(_at(b.at) + Vector3(0, 1.2, 1.6), screen)
	get_tree().create_timer(0.7, false).timeout.connect(func() -> void:
		for m in men:
			if is_instance_valid(m):
				m.animator.set_idle(&"Idle")
				m.flee(stage.place.spot(Vector2(m.global_position.x + 26.0, m.global_position.z + 34.0))))
	await scene.film.glance(stage.place.spot(Vector2(screen.x - 13.0, screen.z + 13.0)) + Vector3.UP * 3.0, screen + Vector3(0, 3.0, 0), DROP_TIME)
	busy = false
	if not is_inside_tree():
		return
	if HistoryRules.gather(chapter, state, "stone_%d" % state.got.size()):
		await _say_and_pass(b.get("lines", []))
	else:
		changed.emit()


# --- fights -----------------------------------------------------------------------

## They have come to where it is fought. `wave`: the attack it is taken up at.
func _begin_fight(wave := 0) -> void:
	var b := beat()
	fight = EraFight.new().setup(scene, b, wave)
	fight.won.connect(_fight_won)
	fight.lost.connect(_fight_lost)
	fight.changed.connect(func() -> void:
		state.held = fight.held()[0]
		changed.emit())
	stage.add_child(fight)
	_hunted(b)
	fight.burnt = state.got.size()
	state.holding = true               # they are in it: the goals are what burns
	for m: Dictionary in b.get("burn", []):
		if not state.got.has(m.id):
			stage.offer(m.id, _at(m.at), m.prompt).interacted.connect(_burn.bind(m))
	changed.emit()


func _burn(_p: Player, m: Dictionary) -> void:
	if fight == null or fight.over or state.got.has(m.id):
		return
	stage.withdraw_one(m.id)
	scene.player.animator.play_action(&"Interact", 1.8)
	scene.player.lock_movement(0.7)
	match str(m.get("how", "")):
		"spike":
			stage.spike(_at(m.at))
		"roll":
			var way := _at(m.to) - _at(m.at)
			fight.add_child(EraRockfall.new().setup(fight, _at(m.at) + Vector3(way.x, 0, way.z).normalized() * 1.4, Vector3(way.x, 0, way.z).normalized()))
		"cut", "push":
			Sfx.play_at(&"impact_metal", _at(m.at) + Vector3.UP * 0.4, 0.0, 1.5 if m.how == "cut" else 0.6)
		_:
			stage.set_alight(_at(m.at))
	HistoryRules.gather(chapter, state, m.id)
	fight.burnt = state.got.size()
	changed.emit()


func _fight_won() -> void:
	var b := beat()
	_end_fight()
	state.holding = false
	last_goal = scene.player.global_position
	await _say_and_pass(b.get("lines", []))


## Struck down, or what they held is taken: the scene sets them on their feet,
## and it is fought again from the attack that beat them.
func _fight_lost(how: String) -> void:
	busy = true
	fight.process_mode = Node.PROCESS_MODE_DISABLED
	var b := beat()
	var wave := maxi(0, fight.wave - 1)
	await scene.beaten(str(b.keep.gone) if how == "taken" else str(b.get("fell", "You are struck down. It is not over")), _at(b.ground[wave][0] if b.has("ground") else b.at))
	if not is_inside_tree():
		return
	_end_fight()
	state.held = 5
	busy = false
	_begin_fight(wave)


## Tins on a wall, and a rifle to learn with.
func _begin_targets() -> void:
	state.holding = true
	targets = EraTargets.new().setup(scene, beat(), state.got)
	targets.struck.connect(func(id: String) -> void:
		if HistoryRules.gather(chapter, state, id):
			_targets_done()
		changed.emit())
	stage.add_child(targets)
	changed.emit()


func _targets_done() -> void:
	busy = true
	await get_tree().create_timer(0.7, false).timeout
	if not is_inside_tree():
		return
	_end_targets()
	state.holding = false
	await _say_and_pass(beat().get("lines", []))


func _end_targets() -> void:
	if targets:
		targets.end()
		targets = null


func _end_fight() -> void:
	if fight:
		fight.end()
		fight = null
		_hunted({})


func _say_and_pass(lines: Array) -> void:
	busy = true
	stage.withdraw()
	await scene.say(lines)
	busy = false
	if is_inside_tree():
		_passed()


func _passed() -> void:
	var b := beat()
	last_goal = scene.player.global_position
	if b.get("do", "") == "lead":
		for w: String in b.who:
			if stage.people.has(w):
				(stage.people[w] as EraPerson).follow(null)
	var page := str(b.get("page", ""))
	var fresh: bool = page != "" and not state.pages.has(page)
	var more := HistoryRules.pass_beat(chapter, state)
	scene.learned(fresh, page)
	scene.save()
	if more:
		_ready_beat()
	else:
		stage.withdraw()
		stage.listening([])
		changed.emit()
		scene.told()


# --- the sky, and the water ---------------------------------------------------------

## What flies over the land in state `id`.
func _sky(id: String) -> void:
	var every := float(chapter.states[id].get("air", 0.0))
	if air == null:
		if every <= 0.0 and not chapter.beats.any(func(b: Dictionary) -> bool: return b.has("air")):
			return
		air = (EraHelicopter.new() if chapter.flies == "helicopter" else EraAir.new()).setup(scene)
		stage.add_child(air)
	if every <= 0.0:
		air.still()
	air.every = every
	air.field = chapter.states[id].get("bounds", Rect2(-200, -200, 400, 400))


## Whether it is after the player in step `b`.
func _hunted(b: Dictionary) -> void:
	if air == null:
		return
	air.hunt(b.get("air", null))
	if not air.hunting:
		air.every = float(stage.state.get("air", 0.0))


func _cast_off(_p: Player) -> void:
	if busy or raft:
		return
	var b := beat()
	stage.withdraw()
	state.holding = true
	raft = EraRaft.new().setup(scene, _at(b.from), _at(b.to), b.get("rocks", []), (b.get("who", []) as Array).map(func(w: String) -> EraPerson: return stage.people[w]))
	raft.landed.connect(func() -> void:
		raft.queue_free()
		raft = null
		state.holding = false
		_say_and_pass(b.get("lines", [])))
	stage.add_child(raft)
	changed.emit()


# --- what is carried --------------------------------------------------------------

func _carry(kind: String) -> void:
	if is_instance_valid(_load):
		_load.queue_free()
	_load = EraPerson.give(scene.player.model, kind) if kind != "" else null


# --- each frame -------------------------------------------------------------------

func _process(delta: float) -> void:
	_t += delta
	if _t < 0.2 or busy or scene.player == null or state.is_empty():
		return
	_t = 0.0
	var b := beat()
	var me := scene.player.global_position
	match b.get("do", ""):
		"reach":
			if _there(me, _at(b.at), float(b.near)):
				_say_and_pass(b.get("lines", []))
		"fight":
			if fight == null and _there(me, _at(b.at), float(b.get("near", 6.0))):
				_begin_fight()
		"shoot":
			if targets == null and _there(me, _at(b.at), float(b.get("near", 3.0))):
				_begin_targets()
		"lead":
			var all: bool = b.who.all(func(w: String) -> bool: return (stage.people[w] as EraPerson).global_position.distance_to(me) < 16.0)
			if all and _there(me, _at(b.to), float(b.near)):
				_say_and_pass(b.get("lines", []))


static func _there(a: Vector3, b: Vector3, near: float) -> bool:
	return Vector2(a.x - b.x, a.z - b.z).length() < near and absf(a.y - b.y) < 4.0


## Vector3s the goal's sign may stand over.
func goals() -> Array:
	if busy:
		return []
	if fight and fight.foes.is_empty() and fight.called_to() != Vector3.INF:
		return [fight.called_to()]
	return HistoryRules.goals(chapter, state).map(func(v: Variant) -> Vector3: return _goal(v))


func _goal(v: Variant) -> Vector3:
	var b := beat()
	if b.get("do", "") == "talk" and stage.people.has(b.who):
		return (stage.people[b.who] as EraPerson).global_position
	return _at(v)
