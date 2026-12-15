class_name Chapter
extends Node3D
## One generated chapter (2-12): a dimension built by DimensionBuilder,
## three arena fights, two lore stones, three echo shards, a boss and the
## gate home.
##
## Flow: chapter card -> intro dialogue -> walk the route; entering an
## arena seals it (barriers) and starts its waves -> clearing it opens the
## way on -> the boss arena: intro, fight (phase two at half health) ->
## outro -> rewards -> step through the exit gate -> results -> next
## chapter (or the epilogue after Chapter Twelve).
##
## Falling (downed) returns Wren to the entrance of the current arena with
## the fight reset. Everything here is flow and presentation; combat rules
## live in combat/, enemies/ and abilities/.

const HIT_COLOR := Color(0.75, 0.55, 1.0)
## Waves per combat arena (the boss arena has the boss plus summons).
const WAVES := [1, 2, 2]
const LOOT_CHANCE := 0.12
const SCENE_PATH := "res://scenes/chapter/chapter.tscn"

## Tests and screenshots can force a chapter instead of Campaign.chapter.
static var chapter_override := 0

var chapter := 2
var data: Dictionary
var dim: StringName
var builder: DimensionBuilder
var player: Player
var rig: CameraRig
var hud: HUD
var overlay: TransitionOverlay
var director: CombatDirector
var pause_menu: PauseMenu
var loadout: LoadoutPanel
var boss: Boss
var exit_gate: Node3D
var weather: GPUParticles3D
var accent := Color.WHITE

var arena_state: Array[String] = []     # "idle" | "fighting" | "cleared"
var current_arena := -1
var wave := 0
var alive: Array[Enemy] = []
var run := {"time": 0.0, "kills": 0, "xp": 0, "shards": 0}
var finished := false
var _rewards := {}
var _amb: AudioStreamPlayer
var _music: AudioStreamPlayer
var _timefx_until := 0
var _step_accum := 0.0
var _step_i := 0
var _lightning_t := 6.0
var _sun: DirectionalLight3D
var _sun_energy := 1.0
var _loot_rng := RandomNumberGenerator.new()


func _ready() -> void:
	_loot_rng.randomize()
	for a in OS.get_cmdline_user_args():   # screenshot runner: --chapter=N
		if a.begins_with("--chapter="):
			chapter_override = int(a.get_slice("=", 1))
	chapter = chapter_override if chapter_override >= ChapterData.FIRST_GENERATED else Campaign.chapter
	chapter = clampi(chapter, ChapterData.FIRST_GENERATED, ChapterData.COUNT)
	Campaign.chapter = chapter
	Campaign.ensure_rewards_before(chapter)
	data = ChapterData.get_chapter(chapter)
	dim = ChapterData.dimension_of(chapter)
	accent = DimensionStyles.accent(dim)
	director = CombatDirector.new()
	director.name = "CombatDirector"
	add_child(director)

	var env := WorldEnvironment.new()
	env.environment = DimensionStyles.environment(dim)
	add_child(env)
	_sun = DirectionalLight3D.new()
	_sun.name = "Sun"
	add_child(_sun)
	DimensionStyles.configure_sun(_sun, dim)
	_sun_energy = _sun.light_energy

	ArtStyle.apply_chapter(chapter)
	add_child(ArtStyle.make_overlay(chapter))

	builder = DimensionBuilder.new(dim, chapter)
	builder.build(self)
	for i in builder.arenas.size():
		arena_state.append("idle")
		_make_barriers(i)
	_place_lore()
	_place_shards()

	player = Player.new()
	player.name = "Player"
	player.add_to_group("player")
	add_child(player)
	player.global_position = builder.spawn
	player.facing = builder.spawn_facing
	player.last_safe_position = builder.spawn
	player.respawned.connect(func() -> void:
		rig.snap()
		hud.toast("The ground gave way"))
	ArtStyle.tint_player(player, chapter)

	rig = CameraRig.new()
	rig.name = "CameraRig"
	add_child(rig)
	rig.set_target(player)
	rig.yaw = atan2(-builder.spawn_facing.x, -builder.spawn_facing.z)
	rig.snap()

	hud = HUD.new()
	add_child(hud)
	hud.style_alpha = float(ArtStyle.rule("hud_alpha"))
	hud.look_drag.connect(rig.add_look_drag)
	hud.pause_pressed.connect(_toggle_pause)
	hud.sprint_toggled.connect(func(on: bool) -> void: player.sprint_toggled = on)
	hud.combat_overlay.camera = rig.camera
	# Chapter levels are built to human scale: Titans rise in open regions.
	player.titan.restricted = "Only in open lands"
	hud.bind_titan(player.titan)
	overlay = TransitionOverlay.new()
	add_child(overlay)
	_wire_combat()
	Events.pause_requested.connect(_toggle_pause)
	Events.camera_shake_requested.connect(_on_shake)
	Events.damage_number.connect(_damage_number)
	Campaign.leveled_up.connect(_on_level_up)
	Events.shards_changed.emit(int(Campaign.shards.get(str(chapter), 0)), 3)
	hud.shard_label.visible = true

	_start_audio()
	_start_weather()
	_objective("Find the way through %s" % data.place)
	_intro()


# --------------------------------------------------------------------------
# story beats

func _intro() -> void:
	player.input_enabled = false
	var card := ChapterCard.show_chapter(self, chapter)
	await card.done
	await _say(data.intro)
	player.input_enabled = true
	hud.toast(_tip(), 4.0)


func _tip() -> String:
	var tips := {
		2: "Casters keep their distance: close it. The Cedar Forest's guardian fights at range.",
		3: "The cliffs here are islands: Blink across the gaps.",
		4: "Brutes ignore light cuts: finish the chain or use a power.",
		5: "The Frost Reach is islands too. Blink early; the snow hides the edges.",
		6: "Stalkers fade from sight until they are close. Listen for the hiss.",
		7: "Lore stones remember each world. Read them; the Wardens are bound, not wicked.",
	}
	return tips.get(chapter, "Clear each arena to open the way on. Lore stones remember this world.")


## Plays dialogue lines with the player held still. Awaitable.
func _say(lines: Array) -> void:
	if lines.is_empty():
		return
	var was := player.input_enabled
	player.input_enabled = false
	hud.release_all()
	hud.dialogue.play(lines)
	await hud.dialogue.finished
	player.input_enabled = was or not finished


func _objective(text: String) -> void:
	Events.objective_changed.emit(text)


# --------------------------------------------------------------------------
# world pieces

func _make_barriers(i: int) -> void:
	var a: Dictionary = builder.arenas[i]
	var c: Vector3 = a.center
	var r: float = a.radius
	var dirs: Array[Vector3] = [-(a.entry_dir as Vector3)]
	if i < builder.arenas.size() - 1:
		dirs.append(builder.arenas[i + 1].entry_dir)
	var gates: Array = []
	for d in dirs:
		var b := Barrier.create(accent)
		add_child(b)
		b.global_position = c + d * (r + 0.3)
		b.rotation.y = atan2(d.x, d.z)
		gates.append(b)
	a.gates = gates


func _place_lore() -> void:
	var lore: Array = data.lore
	for i in mini(lore.size(), builder.lore_spots.size()):
		var pos: Vector3 = builder.lore_spots[i]
		var stone := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.9, 1.7, 0.35)
		stone.mesh = bm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.2, 0.19, 0.22)
		m.roughness = 0.8
		stone.material_override = m
		add_child(stone)
		stone.global_position = pos + Vector3.UP * 0.85
		var face := Vector3(builder.spawn.x, stone.global_position.y, builder.spawn.z)
		if face.distance_to(stone.global_position) > 0.5:
			stone.look_at(face, Vector3.UP)
		var glyph := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.5, 0.9)
		glyph.mesh = qm
		var gm := StandardMaterial3D.new()
		gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		gm.albedo_color = accent.lightened(0.3)
		glyph.material_override = gm
		glyph.position = Vector3(0, 0.1, -0.18)
		glyph.rotation.y = PI
		stone.add_child(glyph)
		var id := "%d_%d" % [chapter, i]
		var it := Interactable.create("Read", 1.6)
		add_child(it)
		it.global_position = pos
		var entry: Array = lore[i]
		it.interacted.connect(func(_p: Player) -> void:
			var first := Campaign.find_lore(id)
			Sfx.play_ui(&"unlock", -8.0)
			await _say([[entry[0], entry[1]]])
			if first:
				Campaign.add_xp(15)
				hud.toast("Added to the Journal  +15 XP"))


func _place_shards() -> void:
	for i in builder.shard_spots.size():
		var s := EchoShard.create(StringName("c%d_shard_%d" % [chapter, i]))
		add_child(s)
		s.global_position = builder.shard_spots[i]
		s.collected.connect(func(_s: EchoShard) -> void:
			run.shards += 1
			Campaign.add_shard(chapter)
			Campaign.add_xp(10)
			Sfx.play_ui(&"shard", -4.0)
			VFX.burst(self, _s.global_position, Color(0.55, 0.9, 1.0), 30, 3.0, 0.5)
			Events.shards_changed.emit(run.shards, 3)
			hud.toast("Echo shard  %d / 3" % run.shards))


func _start_audio() -> void:
	_amb = AudioStreamPlayer.new()
	_amb.bus = &"SFX"
	_amb.stream = Sfx.stream(StringName(DimensionStyles.get_style(dim).ambience))
	_amb.volume_db = -10.0
	add_child(_amb)
	_amb.play()
	_music = AudioStreamPlayer.new()
	_music.bus = &"SFX"
	_music.volume_db = -80.0
	add_child(_music)


func _set_music(id: StringName) -> void:
	var tw := create_tween()
	if id == &"":
		tw.tween_property(_music, "volume_db", -80.0, 1.5)
		tw.tween_callback(_music.stop)
		return
	if _music.stream != Sfx.stream(id) or not _music.playing:
		_music.stream = Sfx.stream(id)
		_music.volume_db = -40.0
		_music.play()
	tw.tween_property(_music, "volume_db", -12.0, 1.0)


func _start_weather() -> void:
	var s := DimensionStyles.get_style(dim)
	var kind: String = s.weather
	var col := Color(s.weather_color)
	var p := GPUParticles3D.new()
	p.name = "Weather"
	p.amount = int(Settings.quality_value(120, 260, 420))
	p.lifetime = 6.0
	p.preprocess = 4.0
	p.visibility_aabb = AABB(Vector3(-20, -12, -20), Vector3(40, 30, 40))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(18, 6, 18)
	pm.gravity = Vector3.ZERO
	pm.direction = Vector3.DOWN
	pm.spread = 25.0
	var size := 0.06
	match kind:
		"rain":
			pm.gravity = Vector3(0, -30, 0)
			pm.initial_velocity_min = 14.0
			pm.initial_velocity_max = 18.0
			p.lifetime = 1.0
			p.amount *= 3
			size = 0.03
		"embers":
			pm.direction = Vector3.UP
			pm.gravity = Vector3(0, 0.6, 0)
			pm.initial_velocity_min = 0.3
			pm.initial_velocity_max = 1.0
			pm.turbulence_enabled = true
		"ash", "pages":
			pm.gravity = Vector3(0.4, -0.6, 0.2)
			pm.initial_velocity_min = 0.1
			pm.initial_velocity_max = 0.5
			pm.angular_velocity_min = -90.0
			pm.angular_velocity_max = 90.0
			size = 0.16 if kind == "pages" else 0.07
		"snow":
			pm.gravity = Vector3(0.3, -1.4, 0.1)
			pm.initial_velocity_min = 0.2
			pm.initial_velocity_max = 0.6
			pm.turbulence_enabled = true
			size = 0.07
		"petals", "leaves":
			pm.gravity = Vector3(0.5, -0.7, 0.2)
			pm.initial_velocity_min = 0.1
			pm.initial_velocity_max = 0.5
			pm.angular_velocity_min = -120.0
			pm.angular_velocity_max = 120.0
			pm.turbulence_enabled = true
			size = 0.11 if kind == "petals" else 0.14
		"sand":
			pm.direction = Vector3(1, 0.05, 0.3)
			pm.spread = 12.0
			pm.initial_velocity_min = 3.0
			pm.initial_velocity_max = 5.5
			p.lifetime = 4.0
			size = 0.05
		"wind":
			pm.direction = Vector3(1, 0, 0.2)
			pm.spread = 8.0
			pm.initial_velocity_min = 8.0
			pm.initial_velocity_max = 12.0
			p.lifetime = 2.5
		_:
			pm.gravity = Vector3(0, 0.05, 0)
			pm.initial_velocity_min = 0.05
			pm.initial_velocity_max = 0.3
			pm.turbulence_enabled = true
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(size, size * (8.0 if kind == "rain" else 1.0))
	var m := VFX.additive(col, 1.2 if kind in ["pages", "ash", "petals", "leaves", "sand"] else 2.0)
	m.albedo_texture = VFX.soft_dot() if kind not in ["pages", "petals", "leaves"] else null
	if kind in ["pages", "ash"]:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if kind == "rain":
		m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	q.material = m
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	weather = p


# --------------------------------------------------------------------------
# arenas and waves

func _check_arenas() -> void:
	if current_arena >= 0 or finished:
		return
	for i in builder.arenas.size():
		if arena_state[i] != "idle":
			continue
		var a: Dictionary = builder.arenas[i]
		var d := Vector2(player.global_position.x - a.center.x, player.global_position.z - a.center.z).length()
		if d < float(a.radius) - 1.5 and absf(player.global_position.y - (a.center as Vector3).y) < 3.0:
			_begin_arena(i)
			return


func _begin_arena(i: int) -> void:
	current_arena = i
	arena_state[i] = "fighting"
	wave = 0
	var a: Dictionary = builder.arenas[i]
	player.last_safe_position = a.center
	for g: Barrier in a.gates:
		g.raise()
	Sfx.play_ui(&"gate", -4.0)
	if a.boss:
		_begin_boss()
		return
	_objective("Defeat the echoes")
	_set_music(&"music_combat")
	_spawn_wave()


func _wave_size(i: int) -> int:
	return 3 + i + int((chapter - 2) * 0.35)


func _spawn_wave() -> void:
	var a: Dictionary = builder.arenas[current_arena]
	var kinds: Array = data.enemies
	var n := _wave_size(current_arena) + wave
	var c: Vector3 = a.center
	var toward := (c - player.global_position)
	toward.y = 0
	toward = toward.normalized() if toward.length() > 0.1 else Vector3.FORWARD
	for k in n:
		var kind: String = kinds[(k + wave + current_arena) % kinds.size()]
		if kind == "swarm":
			n += 1   # swarms come in numbers
		var ang := (k - n * 0.5) * 0.45
		var pos := c + toward.rotated(Vector3.UP, ang) * (float(a.radius) * randf_range(0.35, 0.7))
		_spawn(kind, pos)
	wave += 1


func _spawn(kind: String, pos: Vector3) -> Enemy:
	var e := Enemy.new().setup(kind, ChapterData.difficulty(chapter), accent)
	add_child(e)
	e.global_position = pos + Vector3.UP * 0.1
	e.home = pos
	e.facing = (player.global_position - pos).normalized()
	e.aggro()
	e.died.connect(_on_enemy_died)
	alive.append(e)
	VFX.burst(self, pos + Vector3.UP, accent, 24, 3.0, 0.5)
	VFX.shockwave(self, pos, accent, 1.4, 0.4)
	Sfx.play_at(&"spawn", pos + Vector3.UP, -6.0, randf_range(0.9, 1.1))
	return e


func _on_enemy_died(e: Enemy) -> void:
	ArtStyle.kill_word(self, e.global_position)
	alive.erase(e)
	run.kills += 1
	Campaign.kills += 1
	Campaign.record_kill(e.archetype if not e is Boss else (e as Boss).boss_name.to_snake_case())
	run.xp += e.xp
	Campaign.add_xp(e.xp)
	player.add_toll(Player.TOLL_PER_KILL)
	var heal := Campaign.stat("kill_heal")
	if heal > 0.0:
		player.stats.heal(heal)
	var roll := randf()
	if roll < 0.3:
		Pickup.drop(self, e.global_position, Pickup.Kind.HEALTH)
	elif roll < 0.6:
		Pickup.drop(self, e.global_position, Pickup.Kind.ENERGY)
	_drop_loot(e)
	if current_arena < 0 or e is Boss:
		return
	var a: Dictionary = builder.arenas[current_arena]
	if alive.is_empty() and not a.boss:
		if wave < WAVES[current_arena]:
			await get_tree().create_timer(1.0, false).timeout
			hud.toast("Another wave", 1.4)
			_spawn_wave()
		else:
			_clear_arena()


## Gear from a defeated enemy: 12% for ordinary foes, two boss-grade
## pieces from a Warden. Items go straight into the bag.
func _drop_loot(e: Enemy) -> void:
	var is_boss := e is Boss
	var count := 2 if is_boss else (1 if _loot_rng.randf() < LOOT_CHANCE else 0)
	for i in count:
		var it := ItemDB.roll(_loot_rng, chapter, is_boss)
		var stored := Campaign.loot(it)
		var col := ItemDB.rarity_color(str(it.rarity))
		VFX.burst(self, e.global_position + Vector3.UP * 1.2, col, 30, 3.5, 0.6)
		if stored.is_empty():
			hud.toast("Bag full: %s salvaged" % ItemDB.display_name(it), 2.0)
		else:
			hud.toast("%s  %s" % [ItemDB.rarity(str(it.rarity)).name, ItemDB.display_name(stored)], 2.2)
		Sfx.play_ui(&"unlock", -10.0 if ItemDB.rarity_index(str(it.rarity)) < 2 else -4.0)


func _clear_arena() -> void:
	var a: Dictionary = builder.arenas[current_arena]
	arena_state[current_arena] = "cleared"
	for g: Barrier in a.gates:
		g.drop()
	Sfx.play_ui(&"unlock", -4.0)
	_set_music(&"")
	var next := current_arena + 1
	current_arena = -1
	Campaign.add_xp(20)
	run.xp += 20
	if next < builder.arenas.size() and builder.arenas[next].boss:
		_objective("Face the guardian of %s" % data.place)
		hud.toast("The way is open. Something waits ahead.", 2.5)
	else:
		_objective("Press on")
		hud.toast("The way is open", 1.8)
		if builder.path_has_gap(next):
			hud.toast("The path breaks ahead: BLINK across the gap", 3.0)


# --------------------------------------------------------------------------
# boss

func _begin_boss() -> void:
	var a: Dictionary = builder.arenas[current_arena]
	var dir: Vector3 = a.entry_dir
	var at: Vector3 = (a.center as Vector3) + dir * (float(a.radius) * 0.45)
	boss = Boss.new().setup_boss(data.boss, ChapterData.difficulty(chapter))
	add_child(boss)
	boss.global_position = at + Vector3.UP * 0.1
	boss.home = at
	boss.facing = -dir
	boss.hold(true)
	boss.died.connect(_on_boss_died)
	boss.died.connect(_on_enemy_died)
	boss.summon_requested.connect(_on_summon)
	boss.phase_changed.connect(func(_b: Boss, _p: int) -> void:
		hud.toast("%s grows desperate" % boss.boss_name, 2.0)
		time_fx(0.3, 0.4))
	VFX.burst(self, at + Vector3.UP * 2.0, Color(data.boss.color), 60, 5.0, 0.8)
	Sfx.play_at(&"boss_roar", at + Vector3.UP * 2.0)
	rig.lock_target = boss
	_set_music(&"music_boss")
	var cine := CinematicCamera.new()
	add_child(cine)
	hud.set_cinematic(true)
	cine.play(CinematicCamera.boss_shots(player.global_position, boss, boss.scale_factor()), rig.camera)
	await _say(data.boss_intro)
	cine.stop()
	cine.queue_free()
	hud.set_cinematic(false)
	rig.lock_target = player.combat.lock_target
	boss.hold(false)
	boss.aggro()
	_objective("Defeat %s" % boss.boss_name)
	Events.boss_changed.emit(boss.boss_name, boss.title, 1.0, true)


func _on_summon(b: Boss, count: int) -> void:
	var kinds: Array = data.enemies
	for k in count:
		var ang := TAU * k / count
		var pos := b.global_position + Vector3(cos(ang), 0, sin(ang)) * 3.0
		var a: Dictionary = builder.arenas[current_arena]
		var off := pos - (a.center as Vector3)
		off.y = 0
		if off.length() > float(a.radius) - 1.5:
			pos = (a.center as Vector3) + off.normalized() * (float(a.radius) - 2.0)
		_spawn(kinds[k % kinds.size()], pos)


func _on_boss_died(_e: Enemy) -> void:
	finished = true
	time_fx(0.2, 0.8)
	for e in alive.duplicate():
		if is_instance_valid(e) and e.is_alive():
			e.take_hit(Hit.make(99999.0, Hit.Kind.HEAVY, player))
	_set_music(&"")
	await get_tree().create_timer(2.2, false).timeout
	await _say(data.boss_outro)
	var rewards := Campaign.complete_chapter(chapter)
	_rewards = rewards
	if rewards.get("power", "") != "":
		var p := Arsenal.power(rewards.power)
		Sfx.play_ui(&"unlock")
		await _say([["", "New power: %s. %s" % [p.name, p.desc]]])
	if rewards.get("weapon", "") != "":
		var w := Arsenal.weapon(rewards.weapon)
		Sfx.play_ui(&"unlock")
		await _say([["", "New blade: %s. %s" % [w.name, w.desc]]])
	await _say(data.outro)
	var a: Dictionary = builder.arenas[builder.arenas.size() - 1]
	for g: Barrier in a.gates:
		g.drop()
	_open_exit()


func _open_exit() -> void:
	exit_gate = Node3D.new()
	add_child(exit_gate)
	exit_gate.global_position = builder.exit_pos
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.5
	tm.outer_radius = 1.75
	tm.rings = 48
	ring.mesh = tm
	ring.material_override = VFX.additive(accent, 3.0)
	(ring.material_override as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	(ring.material_override as StandardMaterial3D).vertex_color_use_as_albedo = false
	ring.rotation.x = PI * 0.5
	ring.position.y = 2.0
	exit_gate.add_child(ring)
	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.5
	cm.bottom_radius = 1.5
	cm.height = 0.02
	disc.mesh = cm
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	dm.albedo_color = Color(accent, 0.35)
	disc.material_override = dm
	disc.rotation.x = PI * 0.5
	disc.position.y = 2.0
	exit_gate.add_child(disc)
	var parts := VFX.portal_particles(accent)
	parts.position.y = 2.0
	exit_gate.add_child(parts)
	var it := Interactable.create("Step through" if chapter < ChapterData.COUNT else "Ring the bell", 2.2, 3.0)
	exit_gate.add_child(it)
	it.interacted.connect(func(_p: Player) -> void: _finish())
	VFX.flash(self, builder.exit_pos + Vector3.UP * 2.0, accent, 10.0, 0.8)
	Sfx.play_at(&"gate", builder.exit_pos + Vector3.UP * 2.0)
	_objective("Step through the gate")
	hud.toast("A gate opens", 2.0)


func _finish() -> void:
	if not player.input_enabled:
		return
	player.input_enabled = false
	hud.release_all()
	Sfx.play_ui(&"dimension_shift")
	overlay.play(accent)
	await overlay.midpoint
	Campaign.chapter = mini(chapter + 1, ChapterData.COUNT)
	Campaign.save_to_disk()
	var panel := ResultsPanel.new().setup(chapter, run, _rewards)
	add_child(panel)
	panel.menu_requested.connect(func() -> void:
		get_tree().paused = false
		SceneLoader.go(TitleScreen.SCENE_PATH))
	panel.next_requested.connect(func() -> void:
		panel.queue_free()
		_next_chapter())


func _next_chapter() -> void:
	if chapter >= ChapterData.COUNT:
		var end := EndingScreen.new()
		add_child(end)
		await end.finished
		SceneLoader.go(TitleScreen.SCENE_PATH)
		return
	chapter_override = 0
	get_tree().reload_current_scene()


# --------------------------------------------------------------------------
# combat feedback

func _wire_combat() -> void:
	var c := player.combat
	c.landed_hit.connect(_on_landed_hit)
	c.hurt.connect(func(_h: Hit) -> void:
		rig.add_shake(0.45)
		time_fx(0.25, 0.06))
	c.perfect_dodge.connect(func() -> void:
		hud.toast("Perfect dodge  +energy", 1.2)
		VFX.flash(self, player.global_position + Vector3.UP, accent, 2.0, 0.4)
		time_fx(0.3, 0.35))
	c.lock_changed.connect(func(t: Node3D) -> void:
		rig.lock_target = t
		hud.combat_overlay.lock_target = t
		hud.btn_lock.active = t != null
		hud.btn_lock.queue_redraw())
	c.downed.connect(_on_player_downed)
	player.blink.blinked.connect(func(from: Vector3, to: Vector3) -> void:
		var up := Vector3.UP * 0.9
		VFX.burst(self, from + up, Color(0.45, 0.8, 1.0), 30, 3.5, 0.5)
		VFX.streak(self, from + up, to + up, Color(0.45, 0.8, 1.0))
		VFX.shockwave(self, to, Color(0.45, 0.8, 1.0), 1.4)
		rig.kick_fov(9.0)
		Sfx.play_at(&"blink", to + up))
	player.pulse.pulsed.connect(func(center: Vector3, _n: int) -> void:
		VFX.shockwave(self, center + Vector3.UP * 0.1, HIT_COLOR, Pulse.RADIUS, 0.5)
		VFX.burst(self, center + Vector3.UP, HIT_COLOR, 60, 7.0, 0.6)
		Sfx.play_at(&"pulse", center + Vector3.UP)
		rig.add_shake(0.55)
		rig.kick_fov(10.0))


func _on_landed_hit(target: Node3D, hit: Hit) -> void:
	var heavy := hit.kind != Hit.Kind.LIGHT or hit.crit
	if Campaign.weapon == "" or hit.kind == Hit.Kind.PULSE:
		VFX.burst(self, hit.point, HIT_COLOR, 20 if heavy else 12, 4.0, 0.35)
		Sfx.play_at(&"hit_heavy" if heavy else &"hit_light", hit.point, 0.0, randf_range(0.92, 1.08))
	rig.add_shake(0.35 if heavy else 0.15)
	hud.combat_overlay.note_damage(target)
	Events.haptic_requested.emit("medium" if heavy else "light")
	time_fx(0.05, 0.085 if heavy else 0.04)


func _damage_number(pos: Vector3, amount: float, crit: bool, color: Color) -> void:
	if amount < 0.5:
		return
	var l := Label3D.new()
	l.text = str(int(round(amount))) + ("!" if crit else "")
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = true
	l.pixel_size = 0.0011 if not crit else 0.0015
	l.font_size = 48
	l.outline_size = 10
	l.modulate = color
	l.outline_modulate = Color(0, 0, 0, 0.8)
	add_child(l)
	l.global_position = pos + Vector3(randf_range(-0.3, 0.3), 0.4, randf_range(-0.3, 0.3))
	var tw := l.create_tween()
	tw.tween_property(l, "global_position:y", l.global_position.y + 0.9, 0.7).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.7).set_delay(0.3)
	tw.tween_callback(l.queue_free)


func _on_shake(a: float) -> void:
	rig.add_shake(a)


func _on_level_up(lvl: int) -> void:
	hud.toast("Level %d  ·  +1 skill point (Loadout)" % lvl, 2.5)
	Sfx.play_ui(&"level_up")
	VFX.burst(self, player.global_position + Vector3.UP, UITheme.MUSTARD, 40, 3.0, 0.8)
	VFX.shockwave(self, player.global_position, UITheme.MUSTARD, 2.0, 0.5)


func time_fx(scale: float, seconds: float) -> void:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	if until > _timefx_until:
		_timefx_until = until
		Engine.time_scale = scale


func _on_player_downed() -> void:
	player.input_enabled = false
	hud.release_all()
	Campaign.deaths += 1
	hud.toast("The dimension pulls you back", 2.5)
	await get_tree().create_timer(1.8, true, false, true).timeout
	overlay.play(Color(0.4, 0.3, 0.6), 1.2)
	await overlay.midpoint
	var spot := builder.spawn
	if current_arena >= 0:
		var a: Dictionary = builder.arenas[current_arena]
		spot = (a.from as Vector3) + Vector3.UP * 0.1
		for e in alive.duplicate():
			if is_instance_valid(e) and not (e is Boss):
				e.queue_free()
		alive.clear()
		for g: Barrier in a.gates:
			g.drop()
		arena_state[current_arena] = "idle"
		if boss and is_instance_valid(boss):
			boss.queue_free()
			boss = null
			Events.boss_changed.emit("", "", 0.0, false)
		current_arena = -1
		_set_music(&"")
	else:
		for wp in builder.waypoints:
			if wp.distance_to(player.global_position) < spot.distance_to(player.global_position):
				spot = wp
	director._holders.clear()
	Enemy.time_scale = 1.0
	player.global_position = spot
	player.velocity = Vector3.ZERO
	player.last_safe_position = spot
	player.stats.heal_full()
	player.revive()
	rig.snap()
	player.input_enabled = true


# --------------------------------------------------------------------------
# pause and loadout

func _toggle_pause() -> void:
	if loadout:
		return
	if pause_menu:
		_resume()
		return
	hud.release_all()
	hud.set_sprint(false)
	pause_menu = PauseMenu.new()
	pause_menu.show_loadout = true
	add_child(pause_menu)
	pause_menu.resume_requested.connect(_resume)
	pause_menu.quit_requested.connect(func() -> void:
		get_tree().paused = false
		Campaign.save_to_disk()
		SceneLoader.go(TitleScreen.SCENE_PATH))
	pause_menu.edit_layout_requested.connect(func() -> void:
		_resume()
		hud.set_editing(true))
	pause_menu.loadout_requested.connect(_open_loadout)
	get_tree().paused = true
	Events.pause_state_changed.emit(true)


func _open_loadout() -> void:
	pause_menu.visible = false
	var layer := CanvasLayer.new()
	layer.layer = 31
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UITheme.build(Settings.get_value("ui/text_scale"))
	layer.add_child(root)
	loadout = LoadoutPanel.new()
	loadout.set_anchors_preset(Control.PRESET_FULL_RECT)
	var m := 16.0 if Screen.is_portrait() else 50.0
	loadout.offset_left = m
	loadout.offset_right = -m
	loadout.offset_top = 20
	loadout.offset_bottom = -20
	root.add_child(loadout)
	loadout.closed.connect(func() -> void:
		layer.queue_free()
		loadout = null
		Campaign.save_to_disk()
		if pause_menu:
			pause_menu.visible = true)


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


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	Enemy.time_scale = 1.0
	ArtStyle.clear()


func _process(delta: float) -> void:
	if _timefx_until > 0 and Time.get_ticks_msec() >= _timefx_until:
		_timefx_until = 0
		Engine.time_scale = 1.0
	if not finished:
		run.time += delta
		Campaign.play_seconds += delta
	if weather and player:
		weather.global_position = player.global_position + Vector3.UP * 5.0
	if DimensionStyles.get_style(dim).get("lightning", false):
		_lightning_t -= delta
		if _lightning_t <= 0.0:
			_lightning_t = randf_range(5.0, 11.0)
			var at := player.global_position + Vector3(randf_range(-40, 40), -8, randf_range(-40, 40))
			VFX.lightning(self, at, Color(0.7, 0.85, 1.0), 40.0)
			_sun.light_energy = _sun_energy * 3.0
			create_tween().tween_property(_sun, "light_energy", _sun_energy, 0.4)
			Sfx.play_at(&"lightning", at, -2.0, 0.6)


func _physics_process(delta: float) -> void:
	_check_arenas()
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
# screenshot / test hooks

func shot_setup(args: Dictionary) -> void:
	if args.has("touch"):
		Settings.set_value("ui/touch_controls", "on", false)
		hud._layout()
	hud.dialogue.visible = false
	for c in get_children():
		if c is ChapterCard:
			c.queue_free()
	player.input_enabled = true
	if args.has("arena"):
		var i := int(args.arena)
		player.global_position = (builder.arenas[i].center as Vector3) - (builder.arenas[i].entry_dir as Vector3) * 4.0 + Vector3.UP * 0.1
		_begin_arena(i)
		hud.dialogue.visible = false
		if boss and args.has("cine"):
			# the boss intro track, still in progress
			var c := CinematicCamera.new()
			add_child(c)
			hud.set_cinematic(true)
			c.play(CinematicCamera.boss_shots(player.global_position, boss, boss.scale_factor()), rig.camera)
		elif boss:
			boss.hold(false)
	if args.has("view"):
		# stand at an arena's entrance looking in, without starting the fight
		var a: Dictionary = builder.arenas[int(args.view)]
		var d: Vector3 = a.entry_dir
		player.global_position = (a.to as Vector3) - d * 2.0 + Vector3.UP * 0.1
		player.facing = d
		rig.yaw = atan2(-d.x, -d.z)
	if args.has("at"):
		var p: PackedStringArray = (args["at"] as String).split(",")
		player.global_position = Vector3(float(p[0]), float(p[1]), float(p[2]))
	if args.has("yaw"):
		rig.yaw = deg_to_rad(float(args["yaw"]))
	if args.has("pitch"):
		rig.pitch = float(args["pitch"])
	if args.has("attack"):
		player.combat.request_attack()
	if args.has("toast"):
		hud.toast(str(args.toast), 30.0)
	rig.snap()
