class_name EraScene
extends HistoryWalk
## One chapter of the history anthology, playable: its own land (EraPlace),
## its light, the player and the HUD, and the story on top (EraStory). Alone
## only. The chapter is HistorySave.enter; it opens where it was left.
##
## Nobody is moved without being asked: leaving for the archive is a
## question, going straight to the next step is a setting that is off, and
## when the story is told the land stays open to walk in.

const SCENE_PATH := "res://scenes/history/era.tscn"
const QUICK := "gameplay/quick_travel"

var chapter: HistoryChapter
var place: EraPlace
var light: EraLight
var stage: EraStage
var story: EraStory
var film: EraFilm
var marker: EraMarker
var measuring := false            ## HistoryPerfTest has the chapter: nothing is saved
var _args := {}
var _edge_t := 0.0
var _saved_t := 0.0
var _breath: ColorRect            ## what darkens the eyes: smoke, or a blow
var _choking := false
var _dark := 0.0


## Screenshot hook: --chapter= --beat= --state= (dressed, no story)
## --at=spot[,east,south] --turn=degrees
func shot_setup(args: Dictionary) -> void:
	_args = args
	HistorySave.enter = str(args.get("chapter", "dimdim"))


func _ready() -> void:
	var t := Time.get_ticks_msec()
	LoadPacer.build_for(self)
	if LoadPacer.on:
		process_mode = Node.PROCESS_MODE_DISABLED
	await get_tree().process_frame      # shot_setup speaks first
	chapter = HistoryBook.chapter(HistorySave.enter)
	if chapter == null or not chapter.built():
		chapter = HistoryBook.chapter("dimdim")
	RideMount.terrain = null            # no map of Rojan here: a horse feels the ground itself
	var saved: Dictionary = HistorySave.read().get(chapter.id, {})
	var state: Dictionary = saved.get("state", HistoryRules.fresh(chapter.id))
	if _args.has("beat"):
		state.beat = int(_args.beat)
		state.told = state.beat >= chapter.beats.size()
	light = EraLight.new()
	add_child(light)
	RojanPreload.start(FieldClothes.files() + HerdBody.files() + RojanHorse.files())
	place = (load(chapter.land) as GDScript).new()
	add_child(place)
	place.progressed.connect(func(p: float) -> void: progress = 0.85 * p)
	await place.build()
	load_ms["place"] = Time.get_ticks_msec() - t
	await RojanPreload.ready([])
	await _cut_clothes()
	stage = EraStage.new().setup(place, chapter)
	add_child(stage)
	_make_player(chapter.characters[chapter.hero].looks)
	_breath = ColorRect.new()
	_breath.color = Color(0.05, 0.05, 0.05, 0.0)
	_breath.set_anchors_preset(Control.PRESET_FULL_RECT)
	_breath.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.toast_label.get_parent().add_child(_breath)
	_breath.get_parent().move_child(_breath, 0)
	film = EraFilm.new().setup(self)
	add_child(film)
	story = EraStory.new().setup(self, state)
	add_child(story)
	story.changed.connect(_goal)
	marker = EraMarker.new().setup(player, hud, story.goals)
	hud.toast_label.get_parent().add_child(marker)
	marker.get_parent().move_child(marker, 0)
	var now: String = str(_args.get("state", HistoryRules.state_now(chapter, state)))
	stage.shells.target = player
	Reactions.surface_source = self
	for i in 2:                         # the walls are solid from the next step on
		await get_tree().physics_frame
	weather(now)
	stage.put(now)
	wear(now)
	if saved.has("at") and _stands(saved.at):
		put_player(saved.at, PI)
	else:
		var at := story._entry(now)
		put_player(at[0], at[1])
	if _args.has("at"):
		var v := str(_args.at).split(",")
		var to := place.spot(str(v[0]) if v.size() == 1 else [str(v[0]), float(v[1]), float(v[2])])
		put_player(stage.settled(to), deg_to_rad(float(_args.get("turn", "180"))))
	RojanPreload.finish()
	load_ms["all"] = Time.get_ticks_msec() - t
	progress = 1.0
	building = false
	process_mode = Node.PROCESS_MODE_INHERIT
	free_mouse(false)
	if not _args.has("state"):
		story.go_on()


## Every look that appears in the chapter is made ready on the worker threads
## now, so that no new part of the story stops to sew.
func _cut_clothes() -> void:
	var looks := {}
	for c: Dictionary in chapter.characters.values():
		looks[[c.looks[0], c.looks[1], c.looks[2]]] = true
	for s: Dictionary in chapter.states.values():
		for f: Array in s.get("folk", []) + s.get("crowd_folk", []):
			looks[[f[0], str(f[1]), ""]] = true
		if s.get("army", false):
			for i in 4:
				looks[[chapter.army, str(i), ""]] = true
	for l: Array in looks:
		CharacterModel.prewarm(l[0], l[1], l[2] if l[2] != "" else FieldClothes.others_head(l[0], int(l[1])))
		await LoadPacer.breathe()


# --- what the story asks of the scene ----------------------------------------------

## The hero grows old between two parts: their clothes and face with them.
func wear(state: String) -> void:
	var looks: Array = chapter.states[state].get("hero", chapter.characters[chapter.hero].looks)
	if [player.outfit, player.outfit_look, player.outfit_head] == looks:
		return
	var old := player
	old.name = "Before"
	old.remove_from_group(&"player")
	_body(looks)
	player.global_transform = old.global_transform
	player.input_enabled = old.input_enabled
	old.queue_free()
	rig.set_target(player)
	stage.shells.target = player
	marker.player = player
	_wire()


func weather(state: String) -> void:
	var st: Dictionary = chapter.states[state]
	light.put(float(st.hour), str(st.weather), float(st.get("snow", 0.0)))


func put_player(at: Vector3, yaw: float) -> void:
	player.teleport_to(at + Vector3.UP * 0.15)
	player.velocity = Vector3.ZERO
	player.facing = Vector3(sin(yaw), 0.0, cos(yaw))
	player.last_safe_position = player.global_position
	rig.yaw = yaw + PI
	rig.snap()


## Whether someone may be put down there: over ground, and inside the land.
func _stands(at: Vector3) -> bool:
	return place.land.inside(at.x, at.z, 8.0) and at.y > place.land.height(at.x, at.z) - 6.0 and _allowed(at)


func say(lines: Array) -> Array[String]:
	if lines.is_empty():
		return []
	hold(true)
	hud.set_cinematic(true)
	hud.dialogue.play(lines)
	await hud.dialogue.finished
	hud.set_cinematic(false)
	hold(false)
	return hud.dialogue.picked.duplicate()


## Nothing of the HUD over a film.
func hold(still: bool) -> void:
	super(still)
	hud.visible = not (still and film and film.playing)


func learned(fresh: bool, page: String) -> void:
	if fresh:
		hud.toast("%s\n%s" % ["A page for the archive", chapter.codex[page].title], 3.5)


## The last step is behind the player.
func told() -> void:
	question("This chapter is told", "Thank you for playing the demo. The other chapters of the archive are in the full game. You can walk here as long as you like." if Demo.on() else "The land stays open. You can walk here as long as you like, and leave from the pause menu.",
		"Back to the archive", "Stay here", leave)


func _goal() -> void:
	var text := HistoryRules.goal_text(chapter, story.state)
	if story.state.told:
		text = "Walk where you like"
	goal(text)


func ground_surface(p: Vector3) -> StringName:
	if light.snow > 0.5:
		return &"snow"
	return &"mud" if light.weather == "rain" else place.surface(p)


# --- each frame --------------------------------------------------------------------

func _process(delta: float) -> void:
	if building or player == null:
		return
	var choke := 0.0
	if stage.smoke and stage.smoke.on:
		var left := stage.smoke.breathe(rig.camera.global_position - Vector3.UP * 0.6, player.low.level() > 0, delta)
		choke = (1.0 - left) * 0.85
		light.choke(snappedf(stage.smoke.depth(rig.camera.global_position), 0.05))
		if not stage.smoke.choked.is_connected(_choked):
			stage.smoke.choked.connect(_choked)
		_choking = true
	elif _choking:
		_choking = false
		light.choke(0.0)
	_breath.color.a = maxf(choke, _dark)
	_saved_t += delta
	if _saved_t > 20.0:
		_saved_t = 0.0
		save()


func _physics_process(delta: float) -> void:
	if building or player == null or _still:
		return
	_edge_t = maxf(0.0, _edge_t - delta)
	var at := player.global_position
	if place.lost_in(at) or (story.fight and at.y < place.spot(story.beat().at).y - float(story.beat().get("deep", 12.0))):
		_fell()
		return
	if _allowed(at):
		return
	# back inside by the shortest way, and a word why
	var r: Rect2 = stage.state.bounds
	var to := Vector2(clampf(at.x, r.position.x, r.end.x), clampf(at.z, r.position.y, r.end.y))
	var by := Vector2(at.x, at.z).move_toward(to, delta * 7.0)
	var who: Node3D = player.saddle.mount if player.saddle.on else player
	who.global_position.x = by.x
	who.global_position.z = by.y
	if _edge_t <= 0.0:
		_edge_t = 6.0
		hud.toast("The army holds the ground out there" if stage.state.get("army", false) else "Not that way now", 3.0)


func _allowed(at: Vector3) -> bool:
	if stage == null or not stage.state.has("bounds"):
		return true
	return (stage.state.bounds as Rect2).has_point(Vector2(at.x, at.z))


func _choked() -> void:
	if _down:
		return
	hud.toast("You cannot breathe down there. Keep low", 4.0)
	put_player(place.spots.get(str(stage.state.smoke) + "_door", player.last_safe_position) + Vector3(2.0, 0, 0), PI * 0.5)


## A bad fall: up again where the last step was done, the step still to do. In
## a fight the story says where it is taken up.
func _fell() -> void:
	if _down:
		return
	if story.fight and not story.fight.over:
		story.fight.lose("down")
		return
	var at := story.last_goal
	if at == Vector3.INF or not _allowed(at):
		at = story._entry(HistoryRules.state_now(chapter, story.state))[0]
	await _come_to("You come to yourself not far from there", at)


## A fight is lost: dark for a moment, and up again where it is fought.
func beaten(text: String, at: Vector3) -> void:
	await _come_to(text, at)


func _come_to(text: String, at: Vector3) -> void:
	_down = true
	hold(true)
	hud.toast(text, 3.0)
	var tw := create_tween()
	tw.tween_interval(1.6)
	tw.tween_property(self, "_dark", 1.0, 0.7)
	await get_tree().create_timer(2.5, true, false, true).timeout
	if not is_inside_tree():
		return
	player.stats.heal_full()
	if player.dead:
		player.revive()
	put_player(at, rig.yaw + PI)
	_down = false
	hold(false)
	create_tween().tween_property(self, "_dark", 0.0, 0.8)


# --- saving, pausing, leaving -------------------------------------------------------

func save() -> bool:
	if building or measuring or story == null or film.playing or _down:
		return false
	return HistorySave.write(chapter.id, story.state, player.global_position)


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED]:
		save()


func _toggle_pause() -> void:
	if film.playing:
		film.skip()
	else:
		super()


func _before_pause() -> void:
	save()


func _pause_rows() -> Array:
	var rows := [["The archive's pages", "journal", _open_codex]]
	if Settings.get_value(QUICK) and not story.goals().is_empty():
		rows.append(["Go to the next step", "map", _ask_quick])
	rows.append(["Back to the archive", "map", _ask_leave])
	if PauseMenu.perf_allowed() and not measuring:
		rows.append(["Test the speed of this chapter", "settings", func() -> void:
			_toggle_pause()
			add_child(HistoryPerfTest.new().setup(self))])
	return rows


func _open_codex() -> void:
	pause_menu._open_page(HistoryCodex.new().setup(chapter, story.state.pages))


func _ask_leave() -> void:
	_toggle_pause()
	question("Back to the archive?", "The chapter keeps your place. You come back to where you stand now.", "Leave", "Stay here", leave)


## Off unless chosen in the settings, and even then a question.
func _ask_quick() -> void:
	_toggle_pause()
	question("Go straight there?", "You would be set down near the next step. The way there stays unwalked.", "Set me down", "I will walk", func() -> void:
		var to := EraMarker.nearest(story.goals(), player.global_position)
		if to != Vector3.INF:
			player.saddle.throw_off()
			put_player(to + (player.global_position - to).limit_length(2.5) * Vector3(1, 0, 1), rig.yaw + PI))


func leave() -> void:
	save()
	SceneLoader.go(HistoryArchive.SCENE_PATH, "The archive")


func _exit_tree() -> void:
	super()
	if building:
		LoadPacer.unwatch()
	if Reactions.surface_source == self:
		Reactions.surface_source = null
