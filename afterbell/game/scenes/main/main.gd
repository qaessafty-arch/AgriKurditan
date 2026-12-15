extends Node3D
## The vertical slice: the academy courtyard, its mirror in the Veil, one
## portal between them, the player with Blink, and the mobile HUD.
##
## Flow: touch the dormant ring -> it opens -> walk through -> collect three
## echo shards in the Veil (two are across the chasm, reachable with Blink)
## -> return through the portal.

const SPAWN := Vector3(0, 0.05, 19.0)
const PORTAL_POS := Vector3.ZERO
const BLINK_COLOR := Color(0.45, 0.8, 1.0)
const CHAPTER_GATE_POS := Vector3(5.5, 0.05, 12.0)
const VEIL_RESPAWN := Vector3(0, 0.1, 3.2)
## Hollow posts in the Veil: two guard the arcade shard, two the north lawns.
const HOLLOW_POSTS := [Vector3(-17.0, 0.05, -3.0), Vector3(-17.5, 0.05, -9.5), Vector3(8.0, 0.05, -11.0), Vector3(13.0, 0.05, -6.0)]
const HIT_COLOR := Color(0.75, 0.55, 1.0)

var dims: DimensionManager
var player: Player
var rig: CameraRig
var hud: HUD
var overlay: TransitionOverlay
var pause_menu: PauseMenu
var chapter_gate: Node3D
var portal_view: SubViewport
var portal_cam: Camera3D
var _floaters: Array[Node3D] = []
var _float_base := {}
var _step_accum := 0.0
var _step_i := 0
var _time := 0.0
var director: CombatDirector
var _timefx_until := 0
var _met_hollows := false


func _ready() -> void:
	GameState.start_session(GameState.resume_requested)
	director = CombatDirector.new()
	director.name = "CombatDirector"
	add_child(director)
	dims = DimensionManager.new()
	dims.name = "Dimensions"
	add_child(dims)
	dims.world_env = WorldEnvironment.new()
	add_child(dims.world_env)

	ArtStyle.apply_chapter(1)
	add_child(ArtStyle.make_overlay(1))
	for dim in [&"academy", &"veil"]:
		_build_dimension(dim)

	player = Player.new()
	player.name = "Player"
	player.add_to_group("player")
	add_child(player)
	player.global_position = SPAWN
	player.facing = Vector3.FORWARD
	player.last_safe_position = SPAWN
	DimensionManager.set_shared(player)
	ArtStyle.tint_player(player, 1)
	player.blink.blinked.connect(_on_blinked)
	player.respawned.connect(func() -> void:
		rig.snap()
		hud.toast("The ground gave way"))

	rig = CameraRig.new()
	rig.name = "CameraRig"
	add_child(rig)
	rig.set_target(player)
	dims.camera = rig.camera

	hud = HUD.new()
	add_child(hud)
	hud.look_drag.connect(rig.add_look_drag)
	hud.pause_pressed.connect(_toggle_pause)
	hud.sprint_toggled.connect(func(on: bool) -> void: player.sprint_toggled = on)
	hud.combat_overlay.camera = rig.camera
	_wire_combat()
	Events.pause_requested.connect(_toggle_pause)

	overlay = TransitionOverlay.new()
	add_child(overlay)

	_setup_portal_view()
	dims.set_dimension(&"academy")
	Events.shards_changed.emit(GameState.shards.size(), GameState.SHARDS_TOTAL)
	Events.objective_changed.emit(GameState.objective_text())
	Events.camera_shake_requested.connect(func(a: float) -> void: rig.add_shake(a))
	if GameState.objective_key == "OBJ_DONE":
		_open_chapter_gate()
	get_tree().root.focus_exited.connect(func() -> void:
		if hud:
			hud.release_all())


func _build_dimension(dim: StringName) -> void:
	var b := AcademyBuilder.new(dim)
	var root := b.build(self)
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	root.add_child(sun)
	Atmosphere.configure_sun(sun, dim)
	var portal := Portal.new()
	portal.name = "Portal"
	root.add_child(portal)
	portal.position = PORTAL_POS
	portal.setup(dim, b.mats, dim == &"veil")
	if dim == &"academy" and GameState.portal_awakened:
		portal.awaken()   # resumed game: the ring is already open
	portal.traversed.connect(_on_portal_traversed)
	if portal.awaken_point:
		portal.awaken_point.interacted.connect(func(_p: Player) -> void: _awaken_portal(portal))
	if dim == &"veil":
		var motes := VFX.ambient_motes(Color(0.75, 0.6, 1.0))
		motes.name = "Motes"
		motes.position = Vector3(0, 4, 0)
		root.add_child(motes)
		for i in b.shard_spots.size():
			var shard_id := StringName("shard_%d" % i)
			if GameState.shards.has(shard_id):
				continue   # already recovered in an earlier session
			var s := EchoShard.create(shard_id)
			root.add_child(s)
			s.global_position = b.shard_spots[i]
		for n in get_tree().get_nodes_in_group("veil_float"):
			_floaters.append(n)
			_float_base[n] = (n as Node3D).position
		for pos: Vector3 in HOLLOW_POSTS:
			var h := Hollow.new()
			root.add_child(h)
			h.global_position = pos
			h.home = pos
			h.facing = Vector3.BACK
			h.died.connect(func(x: Hollow) -> void: ArtStyle.kill_word(self, x.global_position))
	dims.register(dim, root, sun, portal)


func _setup_portal_view() -> void:
	# Destination preview inside the open ring. Costs a second (reduced)
	# render of the scene, so it is skipped on the low preset.
	if Settings.get_value("graphics/quality") == "low":
		return
	portal_view = SubViewport.new()
	portal_view.name = "PortalView"
	portal_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(portal_view)
	portal_cam = Camera3D.new()
	portal_cam.near = 0.08
	portal_cam.far = 200.0
	portal_view.add_child(portal_cam)
	portal_cam.current = true
	_resize_portal_view()
	get_viewport().size_changed.connect(_resize_portal_view)
	for d in dims.portals:
		(dims.portals[d] as Portal).set_view_texture(portal_view.get_texture())


func _resize_portal_view() -> void:
	if portal_view == null:
		return
	var s := Vector2(get_viewport().size) * float(Settings.quality_value(0.3, 0.4, 0.55))
	portal_view.size = Vector2i(maxi(64, int(s.x)), maxi(64, int(s.y)))


func _awaken_portal(portal: Portal) -> void:
	if GameState.portal_awakened:
		return
	GameState.portal_awakened = true
	portal.awaken()
	player.animator.play_upper(&"Interact", 1.2)
	Events.haptic_requested.emit("heavy")
	GameState.objective_key = "OBJ_ENTER_PORTAL"
	hud.toast("The ring answers")


func _on_portal_traversed(portal: Portal) -> void:
	if overlay.busy or portal.dimension != dims.current:
		return
	var target := DimensionManager.other(dims.current)
	player.input_enabled = false
	Sfx.play_ui(&"dimension_shift")
	Events.haptic_requested.emit("heavy")
	rig.kick_fov(14.0)
	overlay.play(Color(0.55, 0.45, 1.0) if target == &"veil" else Color(1.0, 0.8, 0.5))
	await overlay.midpoint
	dims.set_dimension(target)
	(dims.portals[target] as Portal).ignore_for(1.0)
	player.input_enabled = true
	match target:
		&"veil":
			if GameState.shards.size() < GameState.SHARDS_TOTAL:
				GameState.objective_key = "OBJ_FIND_SHARDS"
			if not _met_hollows:
				_met_hollows = true
				hud.toast("Hollows guard the shards. STRIKE, dodge their glow, PULSE when surrounded.", 4.5)
		&"academy":
			if GameState.shards.size() >= GameState.SHARDS_TOTAL:
				GameState.objective_key = "OBJ_DONE"
				hud.toast("You brought the echoes home", 3.0)
				_open_chapter_gate()


## Chapter One ends here: the bell remembers its first echo, and a second
## gate opens in the courtyard onto the rest of the campaign.
func _open_chapter_gate() -> void:
	if chapter_gate:
		return
	Campaign.complete_chapter(1)
	Campaign.chapter = maxi(Campaign.chapter, 2)
	Campaign.save_to_disk()
	var accent := DimensionStyles.accent(ChapterData.dimension_of(2))
	chapter_gate = Node3D.new()
	chapter_gate.name = "ChapterGate"
	(dims.roots[&"academy"] as Node3D).add_child(chapter_gate)
	chapter_gate.global_position = CHAPTER_GATE_POS
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.3
	tm.outer_radius = 1.5
	tm.rings = 48
	ring.mesh = tm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = accent
	mat.emission_enabled = true
	mat.emission = accent
	mat.emission_energy_multiplier = 3.0
	ring.material_override = mat
	ring.rotation.x = PI * 0.5
	ring.position.y = 1.8
	chapter_gate.add_child(ring)
	var parts := VFX.portal_particles(accent)
	parts.position.y = 1.8
	chapter_gate.add_child(parts)
	var it := Interactable.create("Chapter Two", 2.2, 3.0)
	chapter_gate.add_child(it)
	it.interacted.connect(func(_p: Player) -> void: _enter_chapter_two(accent))
	VFX.flash(self, CHAPTER_GATE_POS + Vector3.UP * 1.8, accent, 8.0, 0.6)
	hud.toast("A new gate opens by the fountain: Chapter Two awaits", 3.5)


func _enter_chapter_two(accent: Color) -> void:
	if overlay.busy:
		return
	player.input_enabled = false
	hud.release_all()
	Sfx.play_ui(&"dimension_shift")
	overlay.play(accent)
	await overlay.midpoint
	GameState.save_to_disk()
	Campaign.chapter = maxi(Campaign.chapter, 2)
	get_tree().change_scene_to_file(Chapter.SCENE_PATH)


func _on_blinked(from: Vector3, to: Vector3) -> void:
	var up := Vector3.UP * 0.9
	VFX.burst(self, from + up, BLINK_COLOR, 36, 3.5, 0.5)
	VFX.streak(self, from + up, to + up, BLINK_COLOR)
	VFX.burst(self, to + up, BLINK_COLOR, 28, 2.5, 0.45)
	VFX.shockwave(self, to + Vector3.UP * 0.05, BLINK_COLOR, 1.4)
	VFX.flash(self, to + up, BLINK_COLOR)
	rig.kick_fov(9.0)
	Sfx.play_at(&"blink", to + up)


# --------------------------------------------------------------------------
# combat feedback (everything here is presentation; rules live in combat/)

func _wire_combat() -> void:
	var c := player.combat
	c.landed_hit.connect(_on_landed_hit)
	c.hurt.connect(func(_h: Hit) -> void:
		rig.add_shake(0.45)
		time_fx(0.25, 0.06))
	c.perfect_dodge.connect(func() -> void:
		hud.toast("Perfect dodge  +energy", 1.2)
		VFX.flash(self, player.global_position + Vector3.UP, BLINK_COLOR, 2.0, 0.4)
		time_fx(0.3, 0.35))
	c.lock_changed.connect(func(t: Node3D) -> void:
		rig.lock_target = t
		hud.combat_overlay.lock_target = t
		hud.btn_lock.active = t != null
		hud.btn_lock.queue_redraw())
	c.downed.connect(_on_player_downed)
	player.pulse.pulsed.connect(func(center: Vector3, _n: int) -> void:
		VFX.shockwave(self, center + Vector3.UP * 0.1, HIT_COLOR, Pulse.RADIUS, 0.5)
		VFX.burst(self, center + Vector3.UP, HIT_COLOR, 60, 7.0, 0.6)
		VFX.flash(self, center + Vector3.UP, HIT_COLOR, 4.0, 0.35)
		Sfx.play_at(&"pulse", center + Vector3.UP)
		rig.add_shake(0.55)
		rig.kick_fov(10.0))


func _on_landed_hit(target: Node3D, hit: Hit) -> void:
	var heavy := hit.kind != Hit.Kind.LIGHT
	VFX.burst(self, hit.point, HIT_COLOR, 30 if heavy else 16, 5.0 if heavy else 3.0, 0.35)
	VFX.flash(self, hit.point, HIT_COLOR, 2.5 if heavy else 1.2, 0.15)
	Sfx.play_at(&"hit_heavy" if heavy else &"hit_light", hit.point, 0.0, randf_range(0.92, 1.08))
	rig.add_shake(0.35 if heavy else 0.15)
	hud.combat_overlay.note_damage(target)
	Events.haptic_requested.emit("medium" if heavy else "light")
	time_fx(0.05, 0.085 if heavy else 0.045)   # hit-stop


## Brief global time scaling (hit-stop, perfect-dodge slow motion). Measured
## in real time so it always ends; the longest request wins.
func time_fx(scale: float, seconds: float) -> void:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	if until > _timefx_until:
		_timefx_until = until
		Engine.time_scale = scale


func _on_player_downed() -> void:
	player.input_enabled = false
	hud.release_all()
	hud.toast("The Veil pulls you back", 2.5)
	await get_tree().create_timer(1.8, true, false, true).timeout
	overlay.play(Color(0.5, 0.3, 0.8), 1.2)
	await overlay.midpoint
	for h in get_tree().get_nodes_in_group(&"hollow"):
		(h as Hollow).reset_to_home()
	director._holders.clear()
	var spot := VEIL_RESPAWN if dims.current == &"veil" else SPAWN
	player.global_position = spot
	player.velocity = Vector3.ZERO
	player.last_safe_position = spot
	player.facing = Vector3.BACK if dims.current == &"veil" else Vector3.FORWARD
	player.stats.heal_full()
	player.revive()
	rig.snap()
	player.input_enabled = true


func _toggle_pause() -> void:
	if pause_menu:
		_resume()
		return
	hud.release_all()
	hud.set_sprint(false)
	pause_menu = PauseMenu.new()
	add_child(pause_menu)
	pause_menu.resume_requested.connect(_resume)
	pause_menu.quit_requested.connect(func() -> void:
		get_tree().paused = false
		get_tree().change_scene_to_file(TitleScreen.SCENE_PATH))
	pause_menu.edit_layout_requested.connect(func() -> void:
		_resume()
		hud.set_editing(true))
	get_tree().paused = true
	Events.pause_state_changed.emit(true)


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	Enemy.time_scale = 1.0
	ArtStyle.clear()


func _resume() -> void:
	if pause_menu:
		pause_menu.queue_free()
		pause_menu = null
	get_tree().paused = false
	Events.pause_state_changed.emit(false)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(InputActions.PAUSE) and pause_menu == null:
		_toggle_pause()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_time += delta
	if _timefx_until > 0 and Time.get_ticks_msec() >= _timefx_until:
		_timefx_until = 0
		Engine.time_scale = 1.0
	if dims.current == &"veil":
		for n in _floaters:
			var base: Vector3 = _float_base[n]
			n.position.y = base.y + sin(_time * 0.6 + base.x * 0.3) * 0.5
			n.rotation.y += delta * 0.05
	if portal_cam:
		var src := rig.camera
		portal_cam.global_transform = src.global_transform
		portal_cam.fov = src.fov
		portal_cam.keep_aspect = src.keep_aspect
		var other := DimensionManager.other(dims.current)
		portal_cam.cull_mask = dims.layer_of(other)
		portal_cam.environment = dims.envs[other]
		var open: bool = (dims.portals[dims.current] as Portal).is_open()
		portal_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if open else SubViewport.UPDATE_DISABLED


func _physics_process(delta: float) -> void:
	# Footsteps by distance travelled on the ground.
	if player.is_on_floor() and not player.is_dodging():
		var v := Vector2(player.velocity.x, player.velocity.z).length()
		if v > 0.6:
			_step_accum += v * delta
			var stride := lerpf(0.75, 1.55, clampf(v / Player.SPRINT_SPEED, 0.0, 1.0))
			if _step_accum >= stride:
				_step_accum = 0.0
				_step_i += 1
				Sfx.play_at(&"step_%d" % (_step_i % 4), player.global_position, -12.0, randf_range(0.92, 1.08))


# --------------------------------------------------------------------------
# screenshot / test hooks (tests/tools/shot.gd)

func shot_setup(args: Dictionary) -> void:
	if args.has("touch"):
		Settings.set_value("ui/touch_controls", "on", false)
		hud._layout()
	if args.has("awaken"):
		_awaken_portal(dims.portals[&"academy"])
	if args.has("dim"):
		dims.set_dimension(StringName(args["dim"]))
	if args.has("at"):
		var p: PackedStringArray = (args["at"] as String).split(",")
		player.global_position = Vector3(float(p[0]), float(p[1]), float(p[2]))
	if args.has("yaw"):
		rig.yaw = deg_to_rad(float(args["yaw"]))
		player.facing = Vector3.FORWARD.rotated(Vector3.UP, rig.yaw)
	if args.has("pitch"):
		rig.pitch = float(args["pitch"])
	rig.snap()
	if args.has("move"):
		player.move_override = Vector2(0, -1)
	await get_tree().create_timer(float(args.get("wait", "1.5"))).timeout
	if args.has("fight"):
		player.stats.health = 1000.0   # stay up for the shot
		player.combat.toggle_lock(player.view_direction())
		for i in int(args.get("swings", "2")):
			player.combat.request_attack()
			await get_tree().create_timer(0.42).timeout
		if args.has("pulse"):
			player.pulse.try_activate()
			await get_tree().create_timer(0.12).timeout
