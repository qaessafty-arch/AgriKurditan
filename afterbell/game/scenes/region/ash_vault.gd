class_name AshVault
extends Node3D
## The crown vault (M2.5): the Kingdom of Ash's dungeon, run inside the
## region scene. The shell (world/regions/vault_layout.gd) is built far from
## the island and high up, so the player, HUD, combat and save all carry on;
## the door in the vault mound teleports in and out.
##
##   hall of levers  three sun levers; the inscription gives the order
##                   (rising, high, setting). A wrong order burns and resets.
##   corridor        four fire vents burst in a rolling rhythm (dodge or time
##                   it); a cracked stone in the east wall hides the hoard
##   antechamber     two cinder knights hold the second gate
##   throne room     the Ash King (enemies/ash_king.gd): three phases, fire
##                   shield fed by four braziers, then a closing ring of fire
##
## Everything solved is a "vault:*" flag in Campaign.world.flags, so a reload
## keeps the gates open. Leaving or dying mid-fight resets the fight.

const FLAG := "vault:"
const VENT_PERIOD := 3.6
const VENT_OFFSET := 0.9
const VENT_WARN := 1.8       # warning glow starts
const VENT_BURST := 2.6      # flames start; they end with the period
const VENT_DAMAGE := 16.0
const LEVER_DAMAGE := 10.0
const RING_TIME := 25.0
const RING_DAMAGE := 7.0
const RING_TICK := 0.6
const BRAZIER_HEALTH := 45.0
const MAX_MINIONS := 4
const EMBER := Color(1.0, 0.45, 0.12)

var region: Region
var cfg: Dictionary
var layout: VaultLayout
var inside := false
var door: Interactable
var exit_door: Interactable
var inscription: Interactable
var levers := {}                   # id -> {it: Interactable, handle: Node3D}
var pulled: Array[String] = []
var gate_1: StaticBody3D
var gate_2: StaticBody3D
var vents: Array[Dictionary] = []  # {mat, flame, z, cycle}
var secret_wall: StaticBody3D
var push_it: Interactable
var hoard_it: Interactable
var knights: Array[Enemy] = []
var king: AshKing
var braziers: Array[Breakable] = []
var minions: Array[Enemy] = []
var ring: MeshInstance3D
var ring_radius := 0.0
var fighting := false
var crown_it: Interactable
var climb_it: Interactable
var _vent_t := 0.0
var _ring_t := 0.0
var _ring_tick := 0.0
var _busy := false


func setup(p_region: Region) -> AshVault:
	region = p_region
	cfg = region.data.vault
	name = "AshVault"
	return self


func _ready() -> void:
	layout = VaultLayout.new(cfg.origin)
	layout.build(self)
	for tp: Vector3 in layout.torch_points:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.62, 0.32)
		l.light_energy = 1.6
		l.omni_range = 7.5
		l.shadow_enabled = false
		add_child(l)
		l.global_position = tp
	# the throne room: a great fire light over the arena, the throne lit from
	# the front and four sconces where the braziers will stand
	var room_lights := [[VaultLayout.ARENA_CENTER + Vector3(0, 5.0, 0), 2.4, 18.0], [VaultLayout.THRONE + Vector3(0, 3.5, 3.0), 2.0, 10.0]]
	for b: Vector3 in VaultLayout.BRAZIERS:
		room_lights.append([b + Vector3(0, 3.0, 0), 1.6, 9.0])
	for rl: Array in room_lights:
		var p: Vector3 = rl[0]
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.5, 0.25)
		l.light_energy = rl[1]
		l.omni_range = rl[2]
		l.shadow_enabled = false
		add_child(l)
		l.global_position = layout.at(p)
	_place_door()
	_place_hall()
	_place_corridor()
	_place_throne()


func flag(k: String) -> bool:
	return bool(Campaign.world.flags.get(FLAG + k, false))


func _set_flag(k: String) -> void:
	Campaign.world.flags[FLAG + k] = true


## Where the player is in the vault ("" outside), by local position.
func room() -> String:
	if not inside:
		return ""
	return VaultLayout.room_of(region.player.global_position - layout.origin)


# --------------------------------------------------------------------------
# the way in and out

func _place_door() -> void:
	var c: Vector3 = region.builder.area_center(str(cfg.area))
	door = Interactable.create("Open the vault door", 2.0)
	add_child(door)
	door.global_position = c + Vector3(0, 0, 0.6)
	door.interacted.connect(func(_p: Player) -> void: enter())
	exit_door = Interactable.create("Leave the vault", 1.8)
	add_child(exit_door)
	exit_door.global_position = layout.at(VaultLayout.EXIT_DOOR + Vector3(0, 0, -0.8))
	exit_door.interacted.connect(func(_p: Player) -> void: leave())


func enter() -> void:
	if _busy:
		return
	if Net.active():
		region.hud.toast("The vault is a trial for one. Leave the co-op session to enter.", 3.0)
		return
	var need := str(cfg.requires)
	if not Campaign.quests.is_done(need):
		region.hud.toast("A hollow in the door, the shape of a seal. It will not open without one.", 3.0)
		return
	var qid := str(cfg.quest)
	if not Campaign.quests.is_active(qid) and not Campaign.quests.is_done(qid):
		Campaign.quests.start(qid)
	await _move(layout.at(VaultLayout.ARRIVE), Vector3(0, 0, -1))
	await region._notify("reach", str(cfg.area), region._ctx())


func leave() -> void:
	if _busy:
		return
	var c: Vector3 = region.builder.area_center(str(cfg.area))
	await _move(c + Vector3(0, 0.3, 2.4), Vector3(0, 0, 1))


func _move(to: Vector3, facing: Vector3) -> void:
	_busy = true
	var p := region.player
	p.input_enabled = false
	region.overlay.play(Color(0.08, 0.03, 0.02), 0.9)
	await region.overlay.midpoint
	p.teleport_to(to)
	p.facing = facing
	p.last_safe_position = to
	p.velocity = Vector3.ZERO
	_update_inside()
	p.input_enabled = true
	Campaign.save_to_disk()
	_busy = false


func _update_inside() -> void:
	var now := layout.bounds().has_point(region.player.global_position)
	if now == inside:
		return
	inside = now
	region.hud.show_minimap("" if inside else region.region_id)
	if not inside:
		_reset_fight()
		_clear_knights()
	region._apply_time(true)


## Called at the end of Region._apply_time while inside: torchlight only.
func light_interior(env: Environment, sun: DirectionalLight3D, rain: GPUParticles3D) -> void:
	sun.light_energy = 0.0
	env.ambient_light_color = Color(0.55, 0.4, 0.32)
	env.ambient_light_energy = 0.55
	env.ambient_light_sky_contribution = 0.0
	env.background_energy_multiplier = 0.0
	env.fog_light_color = Color(0.09, 0.05, 0.04)
	env.fog_height_density = 0.0
	if rain:
		rain.emitting = false


# --------------------------------------------------------------------------
# hall of levers

func _place_hall() -> void:
	inscription = Interactable.create("Read the inscription", 1.6)
	add_child(inscription)
	inscription.global_position = layout.at(VaultLayout.INSCRIPTION + Vector3(0, 0, 0.8))
	inscription.interacted.connect(func(_p: Player) -> void: region._say(cfg.inscription))
	var iron := DimensionBuilder._plain(Color(0.12, 0.1, 0.09), 0.5, 0.7)
	var brass := DimensionBuilder._plain(Color(0.75, 0.55, 0.25), 0.35, 0.9)
	for id: String in VaultLayout.LEVERS:
		var d: Array = VaultLayout.LEVERS[id]
		var base := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.3, 1.1, 0.6)
		base.mesh = bm
		base.material_override = iron
		add_child(base)
		base.global_position = layout.at(d[0] + Vector3(0, 0.55, 0))
		var pivot := Node3D.new()
		add_child(pivot)
		pivot.global_position = layout.at(d[0] + Vector3(0, 1.0, 0)) + (d[1] as Vector3) * 0.18
		var handle := MeshInstance3D.new()
		var hm := BoxMesh.new()
		hm.size = Vector3(0.08, 0.8, 0.08)
		handle.mesh = hm
		handle.material_override = brass
		handle.position.y = 0.4
		pivot.add_child(handle)
		var it := Interactable.create(str(d[2]), 1.4)
		add_child(it)
		it.global_position = layout.at(d[0]) + (d[1] as Vector3) * 0.9
		it.interacted.connect(func(_p: Player) -> void: pull_lever(id))
		levers[id] = {"it": it, "pivot": pivot, "facing": d[1]}
		_set_handle(id, flag("gate"))
	gate_1 = _gate(VaultLayout.GATE_1, flag("gate"))
	for id: String in levers:
		(levers[id].it as Interactable).enabled = not flag("gate")


func _set_handle(id: String, down: bool) -> void:
	var lv: Dictionary = levers[id]
	var f: Vector3 = lv.facing
	# tip the handle toward the room when pulled
	var axis := Vector3.UP.cross(f).normalized()
	(lv.pivot as Node3D).basis = Basis(axis, 0.9 if down else -0.25)


## Pulls one lever. The order is the inscription's: rising, high, setting.
func pull_lever(id: String) -> void:
	if flag("gate") or pulled.has(id):
		return
	pulled.append(id)
	_set_handle(id, true)
	var at: Vector3 = (levers[id].pivot as Node3D).global_position
	Sfx.play_at(&"unlock", at, -4.0, 0.7)
	var want := VaultLayout.LEVER_ORDER.slice(0, pulled.size())
	if pulled != Array(want):
		# wrong: the hall breathes fire and the levers spring back
		VFX.burst(self, at, EMBER, 40, 5.0, 0.7)
		VFX.flash(self, at, EMBER, 6.0, 0.4)
		Sfx.play_at(&"slam", at, 0.0, 0.8)
		if region.player.global_position.distance_to(at) < 3.5:
			region.player.take_hit(Hit.make(LEVER_DAMAGE, Hit.Kind.HEAVY, self))
		region.hud.toast("Fire roars from the floor. The levers spring back.", 2.5)
		for k in pulled:
			_set_handle(k, false)
		pulled.clear()
		return
	if pulled.size() < VaultLayout.LEVER_ORDER.size():
		region.hud.toast("Something turns inside the wall", 1.6)
		return
	_set_flag("gate")
	for k: String in levers:
		(levers[k].it as Interactable).enabled = false
	_open_gate(gate_1)
	region.hud.toast("The sealed gate rises", 2.0)
	await region._notify("examine", "vault_gate", region._ctx())
	Campaign.save_to_disk()


## An iron portcullis across a doorway; rises when opened.
func _gate(local: Vector3, open: bool) -> StaticBody3D:
	var g := StaticBody3D.new()
	add_child(g)
	g.global_position = layout.at(local)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(VaultLayout.GATE_WIDTH, 4.0, 0.3)
	cs.shape = bs
	cs.position.y = 2.0
	g.add_child(cs)
	var kit := MeshKit.new()
	var n := 7
	for i in n:
		var x := -VaultLayout.GATE_WIDTH * 0.5 + 0.2 + i * (VaultLayout.GATE_WIDTH - 0.4) / (n - 1)
		kit.box(&"iron", Vector3(x - 0.05, 0, -0.05), Vector3(0.1, 4.0, 0.1))
	for y: float in [0.6, 2.0, 3.4]:
		kit.box(&"iron", Vector3(-VaultLayout.GATE_WIDTH * 0.5, y, -0.07), Vector3(VaultLayout.GATE_WIDTH, 0.14, 0.14))
	var mi := MeshInstance3D.new()
	mi.mesh = kit.commit({&"iron": DimensionBuilder._plain(Color(0.1, 0.09, 0.09), 0.45, 0.8)})
	g.add_child(mi)
	g.set_meta(&"closed_y", g.position.y)
	if open:
		g.position.y += 4.1
		cs.disabled = true
	return g


func _open_gate(g: StaticBody3D) -> void:
	(g.get_child(0) as CollisionShape3D).set_deferred("disabled", true)
	var tw := create_tween()
	tw.tween_property(g, "position:y", float(g.get_meta(&"closed_y")) + 4.1, 1.6).set_trans(Tween.TRANS_SINE)
	Sfx.play_at(&"gate", g.global_position + Vector3.UP * 2.0)
	Events.camera_shake_requested.emit(0.25)


func _close_gate(g: StaticBody3D) -> void:
	(g.get_child(0) as CollisionShape3D).set_deferred("disabled", false)
	var tw := create_tween()
	tw.tween_property(g, "position:y", float(g.get_meta(&"closed_y")), 0.4)
	Sfx.play_at(&"slam", g.global_position + Vector3.UP * 2.0, 0.0, 0.7)


func is_gate_open(g: StaticBody3D) -> bool:
	return (g.get_child(0) as CollisionShape3D).disabled


# --------------------------------------------------------------------------
# corridor: fire vents and the secret wall

func _place_corridor() -> void:
	for z: float in VaultLayout.VENTS:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.12, 0.07, 0.05)
		mat.emission_enabled = true
		mat.emission = EMBER
		mat.emission_energy_multiplier = 0.0
		var strip := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(3.8, 0.04, VaultLayout.VENT_DEPTH)
		strip.mesh = sm
		strip.material_override = mat
		add_child(strip)
		strip.global_position = layout.at(Vector3(0, 0.03, z))
		# the burst: a row of flame tongues and a light, flickered while on
		var flame := Node3D.new()
		flame.visible = false
		add_child(flame)
		flame.global_position = layout.at(Vector3(0, 0.05, z))
		var hot := VFX.additive(Color(1.0, 0.5, 0.15), 0.7)
		var core := VFX.additive(Color(1.0, 0.8, 0.4), 0.6)
		for k in 7:
			var x := -1.6 + k * 0.533
			for layer in 2:
				var tongue := MeshInstance3D.new()
				var pm := PrismMesh.new()
				var h := (1.7 + 0.6 * sin(k * 2.3)) * (1.0 if layer == 0 else 0.6)
				pm.size = Vector3(0.6 if layer == 0 else 0.35, h, 0.6 if layer == 0 else 0.35)
				tongue.mesh = pm
				tongue.material_override = hot if layer == 0 else core
				tongue.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				tongue.position = Vector3(x, h * 0.5, 0.25 * sin(k * 1.7))
				flame.add_child(tongue)
		var fl := OmniLight3D.new()
		fl.light_color = Color(1.0, 0.55, 0.2)
		fl.light_energy = 2.5
		fl.omni_range = 5.0
		fl.position.y = 1.2
		flame.add_child(fl)
		vents.append({"mat": mat, "flame": flame, "z": z, "cycle": -1})
	# the cracked stone fills the gap in the corridor's east wall
	secret_wall = StaticBody3D.new()
	add_child(secret_wall)
	secret_wall.global_position = layout.at(VaultLayout.SECRET_WALL)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(VaultLayout.WALL, 3.6, 2.0)
	cs.shape = bs
	cs.position.y = 1.8
	secret_wall.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = bs.size
	mi.mesh = bm
	mi.position.y = 1.8
	var mats := WorldMaterials.get_all(&"academy")
	var crack := (mats[&"brick"] as StandardMaterial3D).duplicate() as StandardMaterial3D
	crack.albedo_color = crack.albedo_color * Color(0.8, 0.72, 0.68)
	mi.material_override = crack
	secret_wall.add_child(mi)
	push_it = Interactable.create("Push the cracked stone", 1.4)
	add_child(push_it)
	push_it.global_position = layout.at(VaultLayout.SECRET_WALL + Vector3(-1.0, 0, 0))
	push_it.interacted.connect(func(_p: Player) -> void: push_secret())
	if flag("secret"):
		_secret_open(false)
	# the hoard
	if not flag("hoard"):
		hoard_it = Interactable.create("Open the king's hoard", 1.6)
		add_child(hoard_it)
		hoard_it.global_position = layout.at(VaultLayout.HOARD + Vector3(-0.9, 0, 0))
		var chest := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.8, 0.7, 1.2)
		chest.mesh = cm
		chest.material_override = DimensionBuilder._plain(Color(0.45, 0.28, 0.14), 0.6, 0.3)
		chest.name = "HoardChest"
		add_child(chest)
		chest.global_position = layout.at(VaultLayout.HOARD + Vector3(0, 0.35, 0))
		hoard_it.interacted.connect(func(_p: Player) -> void: take_hoard())


func push_secret() -> void:
	if flag("secret"):
		return
	_set_flag("secret")
	_secret_open(true)
	region.hud.toast("The stone grinds away into the dark", 2.0)
	Campaign.save_to_disk()


func _secret_open(animate: bool) -> void:
	push_it.enabled = false
	(secret_wall.get_child(0) as CollisionShape3D).set_deferred("disabled", true)
	var to := layout.at(VaultLayout.SECRET_WALL + Vector3(1.6, -3.4, 0))
	if animate:
		var tw := create_tween()
		tw.tween_property(secret_wall, "global_position", to, 1.4).set_trans(Tween.TRANS_QUAD)
		Sfx.play_at(&"slam", secret_wall.global_position, -4.0, 0.6)
	else:
		secret_wall.global_position = to


func take_hoard() -> void:
	if flag("hoard") or hoard_it == null:
		return
	_set_flag("hoard")
	var parts: Array[String] = []
	for k: String in cfg.hoard:
		var n := Campaign.satchel.add(k, int(cfg.hoard[k]))
		if n > 0:
			parts.append("%s ×%d" % [k.capitalize(), n])
	Events.satchel_changed.emit()
	Campaign.inventory.essence += 30
	var it := ItemDB.roll(RandomNumberGenerator.new(), int(region.data.chapter), false, "", "epic")
	var stored := Campaign.loot(it)
	VFX.burst(self, hoard_it.global_position + Vector3.UP, ItemDB.rarity_color(str(it.rarity)), 50, 4.0, 0.8)
	Sfx.play_at(&"unlock", hoard_it.global_position)
	region.hud.toast("The king's hoard: %s, 30 essence, %s" % [", ".join(parts), ItemDB.display_name(stored if not stored.is_empty() else it)], 3.5)
	hoard_it.enabled = false
	var chest := get_node_or_null("HoardChest") as Node3D
	if chest:
		chest.queue_free()
	Campaign.save_to_disk()


func _update_vents(delta: float) -> void:
	var on := room() == "corridor"
	_vent_t = fmod(_vent_t + delta, VENT_PERIOD * 1000.0) if on else 0.0
	var lp := region.player.global_position - layout.origin
	for i in vents.size():
		var v: Dictionary = vents[i]
		var t := fmod(_vent_t + i * VENT_OFFSET, VENT_PERIOD)
		var burst := on and t >= VENT_BURST
		var warn := on and t >= VENT_WARN
		(v.mat as StandardMaterial3D).emission_energy_multiplier = (4.0 if burst else (lerpf(0.4, 2.0, (t - VENT_WARN) / (VENT_BURST - VENT_WARN)) if warn else 0.15))
		var fn := v.flame as Node3D
		fn.visible = burst
		if not burst:
			continue
		var ms := Time.get_ticks_msec() / 1000.0
		for c in fn.get_children():
			if c is MeshInstance3D:
				(c as Node3D).scale.y = 0.8 + 0.3 * sin(ms * 17.0 + (c as Node3D).position.x * 5.0)
		var cycle := int((_vent_t + i * VENT_OFFSET) / VENT_PERIOD)
		if cycle == int(v.cycle):
			continue
		if absf(lp.z - float(v.z)) < VaultLayout.VENT_DEPTH * 0.5 + 0.2 and absf(lp.x) < 2.0 and lp.y < 2.2:
			v.cycle = cycle
			region.player.take_hit(Hit.make(VENT_DAMAGE, Hit.Kind.HEAVY, self))


## Test and screenshot hook: the burst state of vent i at the current time.
func vent_bursting(i: int) -> bool:
	return (vents[i].flame as Node3D).visible


# --------------------------------------------------------------------------
# antechamber

func _update_knights() -> void:
	if flag("knights"):
		return
	if knights.is_empty():
		if room() != "ante":
			return
		for p: Vector3 in VaultLayout.ANTE_KNIGHTS:
			var e := region._spawn_enemy("cinder_knight", layout.at(p))
			e.died.connect(_on_knight_died)
			e.aggro()
			knights.append(e)
		Sfx.play_at(&"boss_roar", layout.at(Vector3(0, 2, -39.5)), -6.0, 1.3)
		region.hud.toast("The guard wakes", 1.6)


func _on_knight_died(e: Enemy) -> void:
	knights.erase(e)
	region._on_enemy_died(e)
	if knights.is_empty() and not flag("knights"):
		_set_flag("knights")
		_open_gate(gate_2)
		region.hud.toast("The throne room opens", 2.0)
		Campaign.save_to_disk()


func _clear_knights() -> void:
	for e in knights:
		if is_instance_valid(e):
			e.queue_free()
	knights.clear()


# --------------------------------------------------------------------------
# throne room: the Ash King

func _place_throne() -> void:
	gate_2 = _gate(VaultLayout.GATE_2, flag("knights"))
	ring = MeshInstance3D.new()
	ring.name = "FireRing"
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.0
	cm.height = 2.6
	cm.cap_top = false
	cm.cap_bottom = false
	cm.radial_segments = 48
	ring.mesh = cm
	var rm := VFX.additive(EMBER, 2.2)
	rm.cull_mode = BaseMaterial3D.CULL_DISABLED
	ring.material_override = rm
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.visible = false
	add_child(ring)
	ring.global_position = layout.at(VaultLayout.ARENA_CENTER + Vector3(0, 1.3, 0))
	if flag("king"):
		_after_king()


func _update_fight(delta: float) -> void:
	if fighting:
		if ring.visible:
			_ring_t = minf(RING_TIME, _ring_t + delta)
			ring_radius = lerpf(VaultLayout.RING_START, VaultLayout.RING_END, _ring_t / RING_TIME)
			ring.scale = Vector3(ring_radius, 1.0, ring_radius)
			_ring_tick -= delta
			var d := region.player.global_position - layout.at(VaultLayout.ARENA_CENTER)
			d.y = 0.0
			if _ring_tick <= 0.0 and d.length() > ring_radius:
				_ring_tick = RING_TICK
				region.player.take_hit(Hit.make(RING_DAMAGE, Hit.Kind.LIGHT, self))
		return
	if flag("king") or not flag("knights") or room() != "throne":
		return
	if region.player.global_position.z - layout.origin.z < VaultLayout.ARENA_TRIGGER_Z:
		start_fight()


## Wakes the king. `intro` plays the cinematic and his lines.
func start_fight(intro := true) -> void:
	if fighting or flag("king"):
		return
	fighting = true
	if is_gate_open(gate_2):
		_close_gate(gate_2)
	king = AshKing.make(cfg.boss, ChapterData.difficulty(int(region.data.chapter)))
	add_child(king)
	var at := layout.at(VaultLayout.THRONE + Vector3(0, 0.2, 4.0))
	king.global_position = at
	king.home = at
	king.hold(true)
	king.died.connect(_on_king_died)
	king.shield_changed.connect(_on_shield)
	king.phase_changed.connect(_on_phase)
	king.summon_requested.connect(_on_summon)
	king.deflected.connect(func(_k: AshKing) -> void: region.hud.toast("The fire takes the blow: break the braziers", 1.4))
	VFX.burst(self, at + Vector3.UP * 2.0, EMBER, 60, 5.0, 0.8)
	Sfx.play_at(&"boss_roar", at + Vector3.UP * 2.0)
	if intro:
		var cine := CinematicCamera.new()
		add_child(cine)
		region.hud.set_cinematic(true)
		cine.play(CinematicCamera.boss_shots(region.player.global_position, king, king.scale_factor()), region.rig.camera)
		await region._say(cfg.intro)
		cine.stop()
		cine.queue_free()
		region.hud.set_cinematic(false)
	if not is_instance_valid(king) or not fighting:
		return
	king.hold(false)
	king.aggro()
	Events.boss_changed.emit(king.boss_name, king.title, 1.0, true)


func _on_shield(_k: AshKing, on: bool) -> void:
	if not on:
		return
	region.hud.toast("He draws the fire into the braziers", 2.5)
	for i in VaultLayout.BRAZIERS.size():
		var b := _brazier("ash_vault_brazier_%d" % i)
		add_child(b)
		b.global_position = layout.at(VaultLayout.BRAZIERS[i])
		b.broken.connect(_on_brazier_broken)
		braziers.append(b)


func _brazier(id: String) -> Breakable:
	var b := Breakable.new()
	b.id = id
	b.health = BRAZIER_HEALTH
	b.name = "Brazier_" + id.get_slice("_", 3)
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 0.6
	sh.height = 1.4
	cs.shape = sh
	cs.position.y = 0.7
	b.add_child(cs)
	var kit := MeshKit.new()
	kit.cylinder(&"iron", Vector3.ZERO, 0.35, 0.25, 0.9, 10)
	kit.cylinder(&"iron", Vector3(0, 0.9, 0), 0.4, 0.65, 0.4, 12)
	kit.cylinder(&"coal", Vector3(0, 1.2, 0), 0.55, 0.3, 0.15, 12)
	var mi := MeshInstance3D.new()
	mi.mesh = kit.commit({&"iron": DimensionBuilder._plain(Color(0.1, 0.09, 0.08), 0.5, 0.7),
		&"coal": DimensionBuilder._glow(EMBER, 3.5)})
	b.add_child(mi)
	var fire := VFX.portal_particles(EMBER)
	fire.position.y = 1.5
	fire.scale = Vector3.ONE * 0.4
	b.add_child(fire)
	var l := OmniLight3D.new()
	l.light_color = EMBER
	l.light_energy = 2.0
	l.omni_range = 6.0
	l.position.y = 1.8
	b.add_child(l)
	return b


func _on_brazier_broken(b: Breakable) -> void:
	braziers.erase(b)
	Campaign.world.destroyed.erase(b.id)   # braziers are rebuilt every fight
	if braziers.is_empty() and is_instance_valid(king) and king.shielded:
		king.set_shield(false)
		region.hud.toast("The fire gutters. Strike now!", 2.5)


func _on_phase(_k: Boss, p: int) -> void:
	if p == 3:
		_ring_t = 0.0
		_ring_tick = RING_TICK
		ring_radius = VaultLayout.RING_START
		ring.scale = Vector3(ring_radius, 1.0, ring_radius)
		ring.visible = true
		region.hud.toast("The fire closes in on the throne", 2.5)


func _on_summon(b: Boss, count: int) -> void:
	minions = minions.filter(func(e: Enemy) -> bool: return is_instance_valid(e) and e.is_alive())
	var n := mini(count, MAX_MINIONS - minions.size())
	for k in n:
		var ang := TAU * k / maxf(1.0, n) + 0.4
		var p := b.global_position + Vector3(cos(ang), 0, sin(ang)) * 3.0
		var e := region._spawn_enemy("ash_hound", p)
		e.died.connect(region._on_enemy_died)
		e.aggro()
		minions.append(e)


func _on_king_died(e: Enemy) -> void:
	fighting = false
	_set_flag("king")
	ring.visible = false
	for b in braziers:
		if is_instance_valid(b):
			b.queue_free()
	braziers.clear()
	for m in minions:
		if is_instance_valid(m):
			m.queue_free()
	minions.clear()
	Campaign.kills += 1
	Campaign.record_kill("ash_king")
	Campaign.add_xp(e.xp)
	Events.boss_changed.emit("", "", 0.0, false)
	region.hud.toast("The Ash King falls. The fire in the vault goes out.", 3.0)
	_after_king()
	await region._notify("kill", "ash_king", region._ctx())
	Campaign.save_to_disk()


## After the king: the gate stands open, the crown waits on the throne and a
## stair behind it climbs back to the surface.
func _after_king() -> void:
	if not is_gate_open(gate_2):
		_open_gate(gate_2)
	if not flag("crown") and crown_it == null:
		crown_it = Interactable.create("Take the Ash Crown", 1.8)
		add_child(crown_it)
		crown_it.global_position = layout.at(VaultLayout.THRONE + Vector3(0, 0, 2.2))
		var crown := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.18
		tm.outer_radius = 0.26
		crown.mesh = tm
		crown.material_override = DimensionBuilder._plain(Color(0.85, 0.62, 0.22), 0.3, 1.0)
		crown.name = "Crown"
		add_child(crown)
		crown.global_position = layout.at(VaultLayout.THRONE + Vector3(0, 1.4, 0.3))
		crown_it.interacted.connect(func(_p: Player) -> void: take_crown())
	if climb_it == null:
		climb_it = Interactable.create("Climb the king's stair to the surface", 1.6)
		add_child(climb_it)
		climb_it.global_position = layout.at(VaultLayout.THRONE + Vector3(4.5, 0, 0))
		climb_it.interacted.connect(func(_p: Player) -> void: leave())


func take_crown() -> void:
	if flag("crown"):
		return
	_set_flag("crown")
	Campaign.inventory.essence += 60
	var it := ItemDB.roll(RandomNumberGenerator.new(), int(region.data.chapter), false, "", "epic")
	var stored := Campaign.loot(it)
	region.hud.toast("The Ash Crown, cold at last  · 60 essence, %s" % ItemDB.display_name(stored if not stored.is_empty() else it), 3.5)
	crown_it.enabled = false
	var c := get_node_or_null("Crown") as Node3D
	if c:
		c.queue_free()
	Campaign.save_to_disk()


## Leaving the vault (or falling in the fight) puts the king back on his
## throne for the next attempt.
func _reset_fight() -> void:
	if not fighting:
		return
	fighting = false
	if is_instance_valid(king):
		king.queue_free()
	king = null
	for b in braziers:
		if is_instance_valid(b):
			Campaign.world.destroyed.erase(b.id)
			b.queue_free()
	braziers.clear()
	for m in minions:
		if is_instance_valid(m):
			m.queue_free()
	minions.clear()
	ring.visible = false
	Events.boss_changed.emit("", "", 0.0, false)
	if flag("knights"):
		_open_gate(gate_2)


## Screenshot hook (--vault=<room>): stands the player in a room with the
## way there solved; "boss" also wakes the king without the cinematic.
func shot(where: String) -> void:
	var spots := {"hall": VaultLayout.ARRIVE, "levers": Vector3(0, 0, -6.0), "corridor": Vector3(0, 0, -16.5),
		"secret": Vector3(0.5, 0, -24.0), "ante": Vector3(0, 0, -35.5), "throne": Vector3(0, 0, -46.0), "boss": Vector3(0, 0, -50.0)}
	if where != "hall" and where != "levers":
		_set_flag("gate")
		gate_1.position.y = float(gate_1.get_meta(&"closed_y")) + 4.1
		(gate_1.get_child(0) as CollisionShape3D).disabled = true
	if where == "throne" or where == "boss":
		_set_flag("knights")
		gate_2.position.y = float(gate_2.get_meta(&"closed_y")) + 4.1
		(gate_2.get_child(0) as CollisionShape3D).disabled = true
	if where == "secret" and not flag("secret"):
		_set_flag("secret")
		_secret_open(false)
	var p := region.player
	p.global_position = layout.at(spots.get(where, VaultLayout.ARRIVE) + Vector3(0, 0.2, 0))
	p.facing = Vector3(0, 0, -1)
	p.velocity = Vector3.ZERO
	_update_inside()
	if where == "boss":
		start_fight(false)


func _physics_process(delta: float) -> void:
	if region == null or region.player == null:
		return
	_update_inside()
	if not inside:
		return
	_update_vents(delta)
	_update_knights()
	_update_fight(delta)
