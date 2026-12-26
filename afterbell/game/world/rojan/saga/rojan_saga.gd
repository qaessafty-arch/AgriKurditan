class_name RojanSaga
extends Node
## Plays the owner's story on the Rojan map (docs/SAGA.md): one tale at a
## time, step by step, from the data in quests/saga by the rules in
## SagaRules. Alone only. It stands in for RojanMission, which gives it the
## objective and lends it the dialogue; the war, the land and the race are
## not there while the story is played, and nobody carries a gun.

signal changed

const NEAR_TALK := 3.0
const CROWD := 14
## The year goes round with the story: autumn, winter, and Newroz at the
## first day of spring (Season: seven days to each).
const DAYS := [17, 18, 19, 20, 23, 24, 25, 24, 26, 27, 28, 29]
const HOME := ["old_village", 16, 22]

var rojan: Rojan
var state := {}
var stage: SagaStage            ## who and what stands on the map for it
var tuner: RadioTuner
var busy := false              ## a film, a talk or the radio is on
var caught := 0
var _story_clock := []
var _from := Vector3.INF       ## where the player was before a legend
var _t := 0.0


func setup(p_rojan: Rojan) -> RojanSaga:
	rojan = p_rojan
	name = "Saga"
	_story_clock = [Campaign.world.hour, Campaign.world.day]
	stage = SagaStage.new().setup(rojan)
	add_child(stage)
	stage.talked.connect(_talked)
	stage.used.connect(_used)
	return self


## What the map needs before it is built: whose story it is, and where they
## stand. Called by Rojan.
static func opening_state() -> Dictionary:
	if not SagaSave.begin.is_empty():
		return {"state": SagaSave.begin, "at": Vector2.INF}
	var d := SagaSave.read() if SagaSave.keeps else {}
	return d if not d.is_empty() else {"state": SagaRules.fresh(), "at": Vector2.INF}


static func hero_of(st: Dictionary) -> String:
	return SagaRules.hero(st.tale) if st.tale != "" else "aras"


## The hero of this part, before the player is built.
static func dress(p: Player, st: Dictionary) -> void:
	var looks: Array = SagaRules.LOOKS[hero_of(st)]
	p.outfit = looks[0]
	p.outfit_look = looks[1]
	p.outfit_head = looks[2]
	p.person = ""


func _ready() -> void:
	rojan.film = RojanFilm.new().setup(rojan)
	rojan.add_child.call_deferred(rojan.film)
	var all: Array = []
	for p: Dictionary in rojan.forces._posts:
		if str(p.id).begins_with("militia") or RojanForces.SQUADS[p.place][0][0] == "militia":
			all.append(p.id)
	rojan.forces.lay_down(all)
	rojan.player.peaceful = true
	rojan.hud.set_peaceful()
	rojan.hud.dialogue.chose.connect(_chose)
	rojan.player.stats.heal_full()


func _exit_tree() -> void:
	Campaign.world.hour = _story_clock[0]
	Campaign.world.day = _story_clock[1]


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED]:
		save()


func save() -> bool:
	if rojan == null or rojan.player == null or rojan.is_down() or state.is_empty() or (rojan.film and rojan.film.playing):
		return false
	return SagaSave.write(state, rojan.player.global_position, float(Campaign.world.hour))


## The map stands: go on from `d` (opening_state).
func go_on(d: Dictionary) -> void:
	state = d.state
	SagaSave.begin = {}
	await get_tree().physics_frame
	await get_tree().physics_frame
	if state.tale != "":
		if (d.at as Vector2) == Vector2.INF or state.beat == 0:
			begin(state.tale)
		else:
			_sky()
			Campaign.world.hour = float(d.get("hour", Campaign.world.hour))
			stage.people_for(state)
			_enter()
	elif state.done.is_empty():
		begin(SagaRules.next_chapter(state))
	else:
		rest()


# --- a tale begins and ends -------------------------------------------------------

func tale() -> Dictionary:
	return SagaRules.tale(state.tale) if state.tale != "" else {}


func beat() -> Dictionary:
	return {} if state.is_empty() or state.tale == "" else tale().beats[state.beat]


## Begins a tale. The scene is built again when it is another's story.
func begin(id: String) -> void:
	if not SagaRules.is_open(id, state) and not state.done.has(id):
		return
	state.tale = id
	state.beat = 0
	state.got = []
	if SagaRules.hero(id) != _hero_now():
		_reload()
		return
	var kind := SagaRules.kind_of(id)
	if kind == "side":
		stage.people_for(state)
		_enter()
		return
	if kind == "legend":
		_from = rojan.player.global_position
	_sky()
	busy = true
	await bring(SagaRules.start(id))
	stage.people_for(state)
	if tale().has("festival"):
		stage.gather_crowd(tale().festival)
	if RojanFilm.on:
		await rojan.film.play(SagaRules.shots(tale().opening))
	busy = false
	if is_inside_tree():
		_enter()
		save()


func _hero_now() -> String:
	return "sherko" if rojan.player.outfit == "peshmerga" else "aras"


func _reload() -> void:
	SagaSave.write(state, rojan.player.global_position, float(Campaign.world.hour))
	SagaSave.begin = state
	busy = true
	SceneLoader.go(Rojan.SCENE_PATH, tale().get("title", "What Remains"))


## The hour, the season and the weather of the tale.
func _sky() -> void:
	var t := tale()
	if t.has("number"):
		Campaign.world.day = DAYS[int(t.number) - 1]
	elif t.get("weather", "") == "snow":
		Campaign.world.day = 23
	if t.has("hour"):
		Campaign.world.hour = float(t.hour)
	# snow is rain where it is winter (Season.falls_as_snow)
	rojan.weather_override = {"snow": "rain", "": ""}.get(t.get("weather", ""), "") if t.get("weather", "") != "" else "clear"
	rojan._applied_h = -1.0


## Puts the player down at `to` with the land built round them.
func bring(to: Vector2) -> void:
	var p := rojan.player
	p.exit_vehicle(true)
	if p.saddle.on:
		p.saddle.leave()
	var at := rojan.terrain.ground(to) + Vector3.UP * 0.3
	await rojan.build_round(at)
	if not is_inside_tree():
		return
	p.teleport_to(rojan.terrain.ground(stage.clear_ground(to)) + Vector3.UP * 0.3)
	p.velocity = Vector3.ZERO
	p.last_safe_position = p.global_position
	rojan.rig.snap()
	if rojan.rides and rojan.rides.horse:
		var h := rojan.terrain.ground(stage.clear_ground(to + Vector2(5, 4)))
		rojan.rides._stand(rojan.rides.horse, h, 0.6)


func _finish() -> void:
	var id: String = state.tale
	var t := SagaRules.tale(id)
	if not state.done.has(id):
		state.done.append(id)
	var kind := SagaRules.kind_of(id)
	busy = true
	stage.clear()
	if RojanFilm.on and not (t.get("closing", []) as Array).is_empty():
		await rojan.film.play(SagaRules.shots(t.closing))
	if not is_inside_tree():
		return
	busy = false
	state.tale = ""
	state.beat = 0
	state.got = []
	if kind == "legend" and _from != Vector3.INF:
		await bring(Vector2(_from.x, _from.z))
	_from = Vector3.INF
	rojan.weather_override = ""
	if _hero_now() != "aras":
		_reload()
		return
	Sfx.play_ui(&"unlock", -8.0)
	if kind == "side":
		rojan.hud.toast("%s: told" % t.title, 3.5)
	rest(kind == "chapter")


## Between two tales: those with something to tell stand about, and the next
## chapter waits to be asked for.
func rest(ask := true) -> void:
	stage.people_for(state)
	save()
	changed.emit()
	var next := SagaRules.next_chapter(state)
	if next == "" or not ask:
		return
	var t := SagaRules.tale(next)
	busy = true
	var picked: Array = await rojan.mission.say([{"speaker": "Chapter %d" % t.number, "text": t.summary, "choices": [
		{"id": "go", "text": "Go on to %s" % t.title}, {"id": "stay", "text": "Stay a while. Others have stories too"}]}])
	busy = false
	if picked.has("go"):
		begin(next)
	else:
		rojan.hud.toast("The next chapter waits under Missions", 5.0)


## Leaves a side story or a legend for now.
func set_aside() -> void:
	if state.tale == "" or SagaRules.kind_of(state.tale) == "chapter" or busy:
		return
	stage.clear()
	state.tale = ""
	state.got = []
	rojan.weather_override = ""
	if _from != Vector3.INF:
		var back := _from
		_from = Vector3.INF
		await bring(Vector2(back.x, back.z))
	rest(false)


# --- the step now ----------------------------------------------------------------------

func _enter() -> void:
	stage.quiet()
	var b := beat()
	if not SagaRules.holds(b, SagaRules.flags(state)):
		_next()
		return
	if b.has("hour"):
		Campaign.world.hour = float(b.hour)
	stage.people_for(state)
	# all the tale's things stand there from the start: nothing appears
	for o: Dictionary in tale().beats:
		for m: Dictionary in [o] + o.get("marks", []):
			if m.has("thing"):
				stage.thing(m.thing, m.at)
	match str(b["do"]):
		"look": stage.usable(b.id, b.thing, b.at, b.prompt)
		"radio": stage.usable("radio", "radio", b.at, "Tune the radio")
		"gather":
			for m: Dictionary in b.marks:
				if m.has("thing") and not state.got.has(m.id):
					stage.usable(m.id, m.thing, m.at, m.prompt)
		"sneak":
			for w: Array in b.watch:
				stage.watch(w)
		"guide":
			for i in (b.who as Array).size():
				stage.people[b.who[i]].follow(rojan.player, i)
	for who: String in stage.people:
		stage.people[who].silent = not _may_talk(who)
	changed.emit()


func _next() -> void:
	for who: String in stage.people:
		if stage.people[who].follows:
			stage.people[who].follow(null)
	var b := beat()
	if b.get("evidence", "") != "":
		_found(b.evidence)
	state.got = []
	if state.beat + 1 >= (tale().beats as Array).size():
		_finish()
		return
	state.beat += 1
	_enter()
	save()


func _found(id: String) -> void:
	if id != "" and not state.found.has(id):
		state.found.append(id)
		rojan.hud.toast("Evidence: %s" % SagaThree.EVIDENCE[id][0], 3.0)
		Sfx.play_ui(&"pickup", -10.0)


func _may_talk(who: String) -> bool:
	if state.tale == "":
		return true
	var b := beat()
	match str(b["do"]):
		"talk", "puzzle", "ending": return b.who == who
		"gather": return b.marks.any(func(m: Dictionary) -> bool: return m.get("who", "") == who and not state.got.has(m.id))
	return false


func _chose(o: Dictionary) -> void:
	if o.has("key"):
		state.chose.erase(o.key)      # the last answer given counts last
		state.chose[o.key] = o.id


func _talked(who: String) -> void:
	if busy or rojan.is_down():
		return
	if state.tale == "":
		state.tale = who               # between tales a giver goes by their story
		state.beat = 0
		state.got = []
		stage.people_for(state)
		who = "giver"
		_enter()
	if not _may_talk(who):
		return
	var b := beat()
	match str(b["do"]):
		"talk":
			await _say(stage.people[who], SagaRules.lines(state.tale, state.beat, "", SagaRules.flags(state)))
			_next()
		"puzzle":
			var picked: Array = await _say(stage.people[who], [b.ask])
			var right: bool = b.ask.choices.any(func(o: Dictionary) -> bool: return o.get("right", false) and picked.has(o.id))
			await _say(stage.people[who], b.lines if right else b.wrong)
			if right:
				_next()
		"ending":
			var answers: Array = await _say(stage.people[who], [b.ask])
			if not answers.is_empty():
				_end(answers[0])
		"gather":
			for m: Dictionary in b.marks:
				if m.get("who", "") == who:
					await _say(stage.people[who], SagaRules.lines(state.tale, state.beat, m.id, SagaRules.flags(state)))
					_got(m)
					return


func _say(who: Node3D, lines: Array) -> Array:
	busy = true
	if who is SagaPerson:
		who.attend(rojan.player)
	var picked: Array = await rojan.mission.say(lines)
	if is_instance_valid(who) and who is SagaPerson:
		who.attend(null)
	busy = false
	return picked


func _used(id: String) -> void:
	if busy or not stage.use.has(id):
		return
	var b := beat()
	if b["do"] == "radio":
		_open_radio(b)
		return
	var mark: String = id if b["do"] == "gather" else ""
	var m: Dictionary = b
	if mark != "":
		m = b.marks.filter(func(x: Dictionary) -> bool: return x.id == id)[0]
	if m.thing in ["fire", "lamp"]:
		var n := stage.thing(m.thing, m.at)
		if not n.has_meta("lit"):
			n.set_meta("lit", true)
			RojanFire.light_at(n, Vector3.UP * (0.12 if m.thing == "fire" else 0.62), (2.4 if tale().has("festival") else 1.0) if m.thing == "fire" else 0.14, m.thing == "fire")
	Sfx.play_ui(&"pickup", -12.0)
	await _say(null, SagaRules.lines(state.tale, state.beat, mark, SagaRules.flags(state)))
	if mark != "":
		_got(m)
	else:
		_next()


func _got(m: Dictionary) -> void:
	state.got.append(m.id)
	_found(m.get("evidence", ""))
	stage.put_by(m.id)
	if state.got.size() >= (beat().marks as Array).size():
		_next()
		return
	for who: String in stage.people:
		stage.people[who].silent = not _may_talk(who)
	changed.emit()
	save()


func _open_radio(b: Dictionary) -> void:
	busy = true
	rojan.mission.talking = true
	rojan.player.input_enabled = false
	rojan.hud.release_all()
	rojan.hud.visible = false
	rojan.free_mouse(true)
	tuner = RadioTuner.new().setup(b.stations)
	var understood := [false]
	tuner.heard.connect(func() -> void: understood[0] = true)
	add_child(tuner)
	await tuner.closed
	tuner = null
	rojan.hud.visible = true
	rojan.mission.talking = false
	rojan.free_mouse(false)
	rojan.player.input_enabled = not rojan.is_down()
	busy = false
	if understood[0]:
		await _say(null, SagaRules.lines(state.tale, state.beat, "", SagaRules.flags(state)))
		_next()


# --- the end ------------------------------------------------------------------------------

func _end(answer: String) -> void:
	var came := SagaRules.ending(answer, state)
	await _say(null, SagaRules.ending_lines(answer, state))
	if not state.endings.has(came):
		state.endings.append(came)
	busy = true
	if RojanFilm.on:
		await rojan.film.play(SagaRules.shots(SagaThree.ENDINGS[came].film))
	busy = false
	if is_inside_tree():
		rojan.hud.toast("The story is told. Other endings, and other stories, are under Missions", 7.0)
		_finish()


# --- while it is played ---------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if busy or state.is_empty() or state.tale == "" or rojan.player == null or rojan.is_down():
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.2
	var b := beat()
	match str(b["do"]):
		"reach":
			if _there(b):
				_next()
		"guide":
			if _there(b) and b.who.all(func(w: String) -> bool: return stage.people[w].global_position.distance_to(rojan.player.global_position) < 16.0):
				_next()
		"sneak":
			if stage.watchers.any(_sees):
				_seen(b)
			elif _there(b):
				rojan.hud.toast("Nobody saw you", 2.0)
				_next()


func _there(b: Dictionary) -> bool:
	var p := rojan.player.global_position
	return Vector2(p.x, p.z).distance_to(SagaRules.spot(b.at)) <= float(b.near)


func _sees(w: SagaPerson) -> bool:
	var p := rojan.player.global_position
	if not SagaPerson.would_see(w.global_position, w.model.rotation.y, p, rojan.player.crouching):
		return false
	var q := PhysicsRayQueryParameters3D.create(w.global_position + Vector3.UP * 1.6, p + Vector3.UP * (0.7 if rojan.player.crouching else 1.4), 1)
	q.exclude = [rojan.player.get_rid()]
	return rojan.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _seen(b: Dictionary) -> void:
	caught += 1
	busy = true
	rojan.hud.toast("They have seen you. You slip away and try again", 4.0)
	await bring(SagaRules.spot(b.back))
	busy = false


## Where the player gets up again after a fall.
func wake_at() -> Vector2:
	return stage.clear_ground(SagaRules.start(state.tale) if state.tale != "" else SagaRules.spot(HOME))


# --- what the map and the pages ask ------------------------------------------------------------

func objective() -> String:
	if state.is_empty():
		return ""
	if state.tale == "":
		return "The next chapter waits under Missions" if SagaRules.next_chapter(state) != "" else ""
	var b := beat()
	return str(b.text) % [state.got.size(), b.marks.size()] if b.has("marks") else str(b.text)


func target() -> Vector2:
	if state.is_empty() or state.tale == "":
		return Vector2.INF
	var b := beat()
	if b.has("marks"):
		var here := Vector2(rojan.player.global_position.x, rojan.player.global_position.z)
		var best := Vector2.INF
		for m: Dictionary in b.marks:
			if state.got.has(m.id):
				continue
			var at := _where(m)
			if best == Vector2.INF or at.distance_to(here) < best.distance_to(here):
				best = at
		return best
	return _where(b)


func _where(d: Dictionary) -> Vector2:
	if d.has("at") and d.get("do", "") != "talk":
		var at := SagaRules.spot(d.at)
		return stage.spots.get(at, at)
	if stage.people.has(d.get("who", "")):
		var p: Vector3 = stage.people[d.who].position
		return Vector2(p.x, p.z)
	return Vector2.INF
