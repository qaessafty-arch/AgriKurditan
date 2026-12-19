class_name Region
extends Node3D
## An open region (Stage 3): free exploration of a settlement and its
## surroundings, with villagers on daily schedules, quests, a day/night
## clock, weather, enemy camps that come back over time, and props that
## stay broken. Everything persistent lives in Campaign (quests, world).
##
## Flow: arrive at the settlement -> talk to villagers to take quests ->
## explore (olive grove, ruins, watchtower) -> hand quests in -> the sea
## gate leads on to Chapter Three (Talos).

const SCENE_PATH := "res://scenes/region/region.tscn"
const HIT_COLOR := Color(0.75, 0.55, 1.0)
const LOOT_CHANCE := 0.12
## Camps exist only near the player: they appear within SPAWN_RADIUS of a
## camp's area and idle ones are removed past DESPAWN_RADIUS (no clear
## timer: they come back when the player returns). Keeps active hollows
## inside the performance budget (docs/ascension/09).
const CAMP_SPAWN_RADIUS := 45.0
const CAMP_DESPAWN_RADIUS := 65.0
## Real seconds per in-game minute is derived from WorldClock.DAY_MINUTES.

static var region_override := ""
static var arrive_from := ""      # region we came from by waystone ("" = normal spawn)
## Set when we walked in over a border (RegionBorders): where we were on
## the continent, facing and camera yaw. INF = not arriving that way.
static var arrive_at := Vector3.INF
static var arrive_facing := Vector3.FORWARD
static var arrive_yaw := 0.0

var region_id := "greece"
var data: Dictionary
var dim: StringName
var builder: RegionBuilder
var player: Player
var rig: CameraRig
var hud: HUD
var overlay: TransitionOverlay
var director: CombatDirector
var pause_menu: PauseMenu
var loadout: LoadoutPanel
var npcs := {}                   # id -> NPC
var camps: Array = []            # per camp: {def, enemies: Array[Enemy]}
var urns: Array[Breakable] = []
var gate: Interactable
var rest: Interactable
var vault_wall: TitanWall
var vault_cache: Interactable
var colossus: ColossusBoss
var portals: Array[Portal] = []
var minibosses := {}             # id -> Boss (alive)
# Offline world events (WorldEvents decides; these hold what is on the map)
var event_band: Array[Enemy] = []
var event_band_ev := {}
var event_star: Interactable
var event_star_ev := {}
var toll_ev := {}
var _event_tick := 0.0
var accent := Color.WHITE
var clock_running := true
var _env: Environment
var _sky: ShaderMaterial
var _sun: DirectionalLight3D
var _rain: GPUParticles3D
## Snowfall in a snowy region: light flurries in any weather, a storm in
## "snow" (what rain becomes there). Follows the player like the rain.
var snowfall: GPUParticles3D
var _area := ""
var _weather := ""
## Forces the weather (screenshots and tests); "" follows the clock.
var weather_override := ""
var _rain_audio: AudioStreamPlayer
## Phase 5: lightning, thunder and the storm wind's howl (weather "storm").
var storm: Storm
var _lightning: DirectionalLight3D
var _wind_audio: AudioStreamPlayer
var _phase := ""
var _hour_int := -1
var _life_tick := 0.0
var nav: NavigationRegion3D
var wayfinder: RegionTravel        # discovery, shrines, fast travel
var features: RegionFeatures       # gather spots, clues, digs, cisterns, climbs, caches
var gear: RegionGear               # a parked car and the sidearm, where the land's data has them
var vault: AshVault                # the region's dungeon, if it has one (M2.5)
var net: NetWorld                  # co-op layer while a session is active (M3)
var ocean: RegionOcean             # the swimmable sea and the underwater view (P1)
var borders: RegionBorders         # the passes to the continent's other lands
var elements: Elements             # fire, heat, water and cold on this land
## Everything the current land owns (its terrain, villagers, camps,
## creatures, props, shrines, sea...) lives under `land`, so the land can be
## swapped for the next one in place, without a reload (switch_land).
var land: Node3D
var streamer: RegionStreamer       # builds the next land as you near its border
var switching := false             # a land swap is under way
var _talking := false
var _loot_rng := RandomNumberGenerator.new()
var _timefx_until := 0
var _base := {}                  # daytime sky/env values from the style


func _ready() -> void:
	ArtStyle.clear()
	_loot_rng.randomize()
	if region_override != "":
		region_id = region_override
	data = RegionData.region(region_id)
	dim = StringName(data.dim)
	accent = DimensionStyles.accent(dim)
	# every region sets the snow cover, so leaving the Frostmarch clears it
	Weather.set_snow(float(data.get("snow", 0.0)))
	Campaign.ensure_rewards_before(int(data.chapter))
	director = CombatDirector.new()
	director.name = "CombatDirector"
	add_child(director)

	var env := WorldEnvironment.new()
	_env = DimensionStyles.environment(dim)
	env.environment = _env
	add_child(env)
	_sky = _env.sky.sky_material as ShaderMaterial
	var s := DimensionStyles.get_style(dim)
	_base = {"zenith": Color(s.zenith), "horizon": Color(s.horizon), "ambient": float(s.ambient_energy), "ambient_color": Color(s.ambient),
		"cloud": float(s.cloud_cover), "fog": Color(s.fog), "sun_energy": float(s.sun_energy), "exposure": float(s.exposure)}
	_sun = DirectionalLight3D.new()
	_sun.name = "Sun"
	add_child(_sun)
	DimensionStyles.configure_sun(_sun, dim)

	land = Node3D.new()
	land.name = "Land"
	add_child(land)
	builder = RegionBuilder.new(data)
	builder.build(land)
	Reactions.surface_source = self   # footprints read the ground from us
	for st: Callable in _land_logic():
		st.call()

	player = Player.new()
	player.name = "Player"
	player.add_to_group("player")
	add_child(player)
	var sp := builder.spawn
	var sf := builder.spawn_facing
	for pd: Dictionary in data.get("portals", []):
		if str(pd.to) == arrive_from:
			# step out of the waystone we arrived by
			sp = builder.waystones[str(pd.area)] + Vector3(0, 0.4, 3.0)
			sf = Vector3(0, 0, 1)
	arrive_from = ""
	var over_border := arrive_at.is_finite() and Continent.has(region_id)
	if over_border:
		# walked in over a border: the same spot on the continent
		var lp := RegionBorders.arrival_point(region_id, arrive_at)
		sp = Vector3(lp.x, maxf(builder.height_at(lp.x, lp.y), RegionBuilder.SEA_LEVEL - 0.6) + 0.3, lp.y)
		sf = arrive_facing
	arrive_at = Vector3.INF
	player.global_position = sp
	player.facing = sf
	player.last_safe_position = sp
	player.respawned.connect(func() -> void:
		rig.snap()
		hud.toast("The sea throws you back"))

	rig = CameraRig.new()
	rig.name = "CameraRig"
	add_child(rig)
	rig.set_target(player)
	rig.yaw = arrive_yaw if over_border else atan2(-builder.spawn_facing.x, -builder.spawn_facing.z)
	rig.snap()

	hud = HUD.new()
	add_child(hud)
	hud.look_drag.connect(rig.add_look_drag)
	hud.pause_pressed.connect(_toggle_pause)
	hud.sprint_toggled.connect(func(on: bool) -> void: player.sprint_toggled = on)
	hud.combat_overlay.camera = rig.camera
	hud.bind_titan(player.titan)
	hud.shard_label.visible = true
	overlay = TransitionOverlay.new()
	add_child(overlay)
	_wire_combat()
	Events.pause_requested.connect(_toggle_pause)
	# Methods, not lambdas: autoload signals must drop us when we are freed.
	Events.camera_shake_requested.connect(_on_shake)
	Events.damage_number.connect(_damage_number)
	Campaign.leveled_up.connect(_on_level_up)

	_make_rain()
	_land_logic_late()
	hud.toast(data.name, 3.0)
	streamer = RegionStreamer.new()
	streamer.name = "Streamer"
	add_child(streamer)
	streamer.setup(self)
	if Net.active():
		net = NetWorld.new().setup(self)
		add_child(net)


# --------------------------------------------------------------------------
# the land: set up, torn down and swapped in place

## The land's own life, as steps (switch_land spreads them over frames):
## villagers and their paths, urns, props, wildlife, the gate, the rest
## bench, the vault, waystones, shrines and features.
func _land_logic(streamed := false) -> Array[Callable]:
	var steps: Array[Callable] = []
	if streamed:
		# walking in: the navmesh bakes on a worker and villagers arrive one a
		# frame, so the crossing never stalls
		steps.append(_bake_nav.bind(true))
		var flame := DimensionBuilder._glow(Color(1.0, 0.6, 0.25), 6.0)
		for id: String in data.npcs:
			steps.append(_place_npc.bind(id, flame))
	else:
		steps.append(_bake_nav)
		steps.append(_place_npcs)
	steps.append_array(_land_logic_rest())
	return steps


func _land_logic_rest() -> Array[Callable]:
	return [
		func() -> void:
			_place_urns()
			prop_sync = PropSync.new().setup(self)
			land.add_child(prop_sync)
			_place_props.call_deferred()
			gear = RegionGear.new().setup(self)
			land.add_child(gear)
			gear.place.call_deferred()
			_place_wildlife.call_deferred()
			_place_companions.call_deferred(),
		func() -> void:
			_place_gate()
			_place_rest()
			_place_vault()
			_place_portals(),
		func() -> void:
			wayfinder = RegionTravel.new()
			wayfinder.name = "Wayfinder"
			land.add_child(wayfinder)
			wayfinder.setup(self)
			features = RegionFeatures.new()
			features.name = "Features"
			land.add_child(features)
			features.setup(self)
			if data.has("vault"):
				vault = AshVault.new().setup(self)
				land.add_child(vault),
	]


## The rest of a land's set-up, once the player is in it: the sea, its
## borders, snowfall, ambience, camps, the minimap, light and the quest.
func _land_logic_late() -> void:
	for st: Callable in _land_late_steps():
		st.call()


func _land_late_steps() -> Array[Callable]:
	return [
		func() -> void:
			ocean = RegionOcean.new()
			ocean.name = "Ocean"
			land.add_child(ocean)
			ocean.setup(self)
			borders = RegionBorders.new()
			borders.name = "Borders"
			land.add_child(borders)
			borders.setup(self)
			elements = Elements.new().setup(self, switching)
			land.add_child(elements),
		func() -> void:
			snowfall = null
			if builder.snowy():
				_make_snow()
			_start_audio(),
		func() -> void:
			camps.clear()
			for c: Dictionary in data.camps:
				camps.append({"def": c, "enemies": []})
			hud.show_minimap(region_id),
		func() -> void:
			_apply_time(true)
			_refresh_objective()
			_refresh_markers(),
	]


## Everything the current land owns, gone; its terrain is handed back to
## the caller (to stay in view as a neighbour) unless `keep_ground` is off.
func _teardown_land(keep_ground: bool) -> Node3D:
	var ground: Node3D = builder.root if keep_ground else null
	if ground:
		land.remove_child(ground)
	land.queue_free()
	npcs.clear()
	camps.clear()
	urns.clear()
	props.clear()
	creatures.clear()
	portals.clear()
	minibosses.clear()
	event_band.clear()
	event_band_ev = {}
	event_star = null
	event_star_ev = {}
	toll_ev = {}
	gate = null
	rest = null
	vault_wall = null
	vault_cache = null
	colossus = null
	vault = null
	wayfinder = null
	features = null
	gear = null
	ocean = null
	borders = null
	elements = null
	nav = null
	prop_sync = null
	snowfall = null
	_area = ""
	land = Node3D.new()
	land.name = "Land"
	add_child(land)
	return ground


## Walks on into the next land without a reload: its ground is already
## built (RegionStreamer). The world shifts so the new land sits at the
## origin; the old land's ground stays in view next door; the new land's
## life is set up over a few frames while the sky turns to its colours.
func switch_land(to: String, nb: RegionBuilder, ground: Node3D) -> void:
	if switching:
		return
	switching = true
	var from := region_id
	var d2 := Continent.offset(to) - Continent.offset(from)
	var d3 := Vector3(d2.x, 0, d2.y)
	# the old land's life ends; its ground stays, as the new neighbour
	var old_ground := _teardown_land(true)
	var old_builder := builder
	# the new ground becomes the land, at the origin; everything else moves
	# by the same step, so nothing on screen jumps
	if ground.get_parent():
		ground.get_parent().remove_child(ground)
	ground.position = Vector3.ZERO
	land.add_child(ground)
	for c: Node in get_children():
		if c is Node3D and c != land and c != streamer:
			(c as Node3D).global_position -= d3
	if player:
		player.last_safe_position -= d3
		player.reset_physics_interpolation()
	if rig:
		rig.reset_physics_interpolation()
	builder = nb
	builder.activate(true)
	old_builder.activate(false)
	region_id = to
	data = RegionData.region(to)
	var old_dim := dim
	dim = StringName(data.dim)
	accent = DimensionStyles.accent(dim)
	Weather.set_snow(float(data.get("snow", 0.0)))
	Campaign.ensure_rewards_before(int(data.chapter))
	_blend_style(old_dim, dim)
	streamer.adopt(from, old_builder, old_ground)
	# the land's life, a step a frame
	for st: Callable in _land_logic(true):
		st.call()
		await get_tree().process_frame
		if not is_inside_tree():
			return
	for st: Callable in _land_late_steps():
		st.call()
		await get_tree().process_frame
		if not is_inside_tree():
			return
	hud.toast(data.name, 3.0)
	Campaign.save_to_disk()
	switching = false
	Events.land_entered.emit(to)


# --------------------------------------------------------------------------
# style blend: sky, fog and light turn to the next land's over a few seconds

const BLEND_SECONDS := 4.0
var _blend_from := {}
var _blend_to := {}
var _blend_t := 1.0


static func _style_base(d: StringName) -> Dictionary:
	var s := DimensionStyles.get_style(d)
	var out := {"zenith": Color(s.zenith), "horizon": Color(s.horizon), "ambient": float(s.ambient_energy), "ambient_color": Color(s.ambient),
		"cloud": float(s.cloud_cover), "fog": Color(s.fog), "sun_energy": float(s.sun_energy), "exposure": float(s.exposure),
		"fog_density": float(s.fog_density), "saturation": float(s.saturation)}
	for k in ["ground", "cloud_color", "cloud_shadow", "nebula", "sun_tint"]:
		out["sky_" + k] = Color(s[k])
	return out


func _blend_style(a: StringName, b: StringName) -> void:
	if a == b:
		return
	_blend_from = _style_base(a)
	_blend_to = _style_base(b)
	_blend_t = 0.0


func _blend_step(delta: float) -> void:
	if _blend_t >= 1.0:
		return
	_blend_t = minf(1.0, _blend_t + delta / BLEND_SECONDS)
	var t := smoothstep(0.0, 1.0, _blend_t)
	for k: String in _blend_to:
		var v: Variant = _blend_from[k]
		var w: Variant = _blend_to[k]
		var m: Variant = (v as Color).lerp(w, t) if v is Color else lerpf(float(v), float(w), t)
		if k.begins_with("sky_"):
			if _sky:
				_sky.set_shader_parameter(k.trim_prefix("sky_"), m)
		elif k == "fog_density":
			_env.fog_density = m
		elif k == "saturation":
			_env.adjustment_saturation = m
		else:
			_base[k] = m


# --------------------------------------------------------------------------
# time and weather

func hour() -> float:
	return float(Campaign.world.hour)


func day() -> int:
	return int(Campaign.world.day)


func is_night() -> bool:
	return WorldClock.is_night(hour())


## Absolute in-game hours since day 1 (for camp respawn timers).
func abs_hours() -> float:
	return (day() - 1) * 24.0 + hour()


func set_time(h: float, d := -1) -> void:
	Campaign.world.hour = clampf(h, 0.0, 23.99)
	if d >= 1:
		Campaign.world.day = d
	_apply_time(true)


func _apply_time(force := false) -> void:
	var h := hour()
	var sun := WorldClock.sun(h)
	var night: bool = sun.night
	var was := _weather
	_weather = weather_override if weather_override != "" else WorldClock.weather_at(day(), h, int(data.seed))
	if builder.snowy() and _weather in ["rain", "storm"]:
		_weather = "snow"   # it does not rain on the Frostmarch
	var cloudy := _weather != "clear"
	if force or was == "":
		# Arriving in rain finds the ground already wet.
		Weather.set_wetness(1.0 if _weather in ["rain", "storm"] else 0.0)
		builder.set_wetness(Weather.wetness)
	_sun.rotation_degrees = Vector3(-float(sun.elevation), 150.0 if not night else 320.0, 0)
	_sun.light_color = sun.color
	_sun.light_energy = float(sun.energy) * {"rain": 0.3, "storm": 0.18, "snow": 0.4, "cloudy": 0.55}.get(_weather, 1.0) * float(_base.sun_energy) / 1.5
	var k := clampf(float(sun.ambient), 0.0, 1.0)
	# Overcast light is soft: rain and cloud fade the sun's shadows.
	_sun.shadow_opacity = {"rain": 0.35, "storm": 0.2, "snow": 0.45, "cloudy": 0.7}.get(_weather, 1.0)
	# night_floor: how much ambient light the region keeps at night (the
	# Echo Realm glows faintly; Greece is dark)
	_env.ambient_light_energy = float(_base.ambient) * lerpf(float(data.get("night_floor", 0.12)), 1.0, k) * (1.3 if _weather in ["rain", "storm"] else 1.0)
	_env.tonemap_exposure = float(_base.exposure) * lerpf(0.6, 1.0, k)
	_env.background_energy_multiplier = lerpf(0.25, 1.0, k)
	_env.fog_light_color = (_base.fog as Color).lerp(Color(0.06, 0.08, 0.14), 1.0 - k)
	if cloudy:
		_env.fog_light_color = _env.fog_light_color.lerp(Color(0.55, 0.58, 0.62) * lerpf(0.2, 1.0, k), 0.45)
	# Milestone F: moonlight. At night the sky is too dark to light the
	# ground on its own, so the ambient turns to a cool moon colour; by day
	# it is the style's own ambient (a fixed moon blue all day turned every
	# shaded wall blue).
	_env.ambient_light_color = (_base.ambient_color as Color).lerp(Color(0.4, 0.48, 0.7), 1.0 - smoothstep(0.15, 0.7, k))
	_env.ambient_light_sky_contribution = lerpf(0.35, 1.0, smoothstep(0.2, 0.6, k))
	# Height fog: mist in the low ground at dawn and in rain.
	_env.fog_height = Weather.FOG_HEIGHT + builder.SETTLE_HEIGHT
	_env.fog_height_density = Weather.height_fog(h, _weather)
	if builder.horizon_material:
		builder.horizon_material.set_shader_parameter("haze", _env.fog_light_color)
	if builder.far_material:
		builder.far_material.set_shader_parameter("haze", _env.fog_light_color)
	if _rain_audio:
		var want := _weather in ["rain", "storm"]
		if want and not _rain_audio.playing:
			_rain_audio.play()
		elif not want and _rain_audio.playing:
			_rain_audio.stop()
	if _sky:
		var night_zen := Color(0.02, 0.03, 0.08)
		var night_hor := Color(0.08, 0.1, 0.18)
		var dusk := Color(0.95, 0.55, 0.35)
		var hor := (_base.horizon as Color).lerp(dusk, 0.6 * (1.0 - smoothstep(0.0, 0.5, k))) if not night else night_hor
		var zen := (_base.zenith as Color).lerp(night_zen, 1.0 - k)
		if _weather == "storm":   # low, dark slate cloud
			zen = zen.lerp(Color(0.24, 0.26, 0.3) * lerpf(0.15, 1.0, k), 0.85)
			hor = hor.lerp(Color(0.4, 0.42, 0.45) * lerpf(0.15, 1.0, k), 0.75)
		elif _weather == "rain":
			zen = zen.lerp(Color(0.42, 0.45, 0.5) * lerpf(0.15, 1.0, k), 0.75)
			hor = hor.lerp(Color(0.62, 0.64, 0.67) * lerpf(0.15, 1.0, k), 0.6)
		elif _weather == "snow":   # a white-out: pale, flat sky
			zen = zen.lerp(Color(0.62, 0.66, 0.72) * lerpf(0.15, 1.0, k), 0.7)
			hor = hor.lerp(Color(0.84, 0.86, 0.9) * lerpf(0.15, 1.0, k), 0.7)
		_sky.set_shader_parameter("zenith", zen)
		_sky.set_shader_parameter("horizon", hor)
		_sky.set_shader_parameter("stars", 0.9 if night else 0.0)
		_sky.set_shader_parameter("moon_size", 0.0008 if night else 0.0)
		_sky.set_shader_parameter("cloud_cover", 1.0 if _weather in ["rain", "storm", "snow"] else clampf(float(_base.cloud) + (0.45 if cloudy else 0.0), 0.0, 1.0))
	if _rain:
		_rain.emitting = _weather in ["rain", "storm"]
		_rain.amount_ratio = 1.0 if _weather == "storm" else 0.625
		var rpm := _rain.process_material as ParticleProcessMaterial
		rpm.gravity = Vector3(7.0, -34, 5.2) if _weather == "storm" else Vector3(3.5, -30, 2.6)
	var wind: float = {"rain": 2.2, "storm": Storm.WIND, "snow": 2.0, "clear": 0.8}.get(_weather, 1.3)
	_set_storm(_weather == "storm")
	if builder.snowy():
		wind += 0.3   # the high, open island is always windy
	Foliage.set_wind(wind, WIND_DIR)
	if snowfall:
		snowfall.amount_ratio = 1.0 if _weather == "snow" else (0.45 if cloudy else 0.22)
		var pm := snowfall.process_material as ParticleProcessMaterial
		pm.gravity = Vector3(WIND_DIR.x * wind * 1.3, -1.2, WIND_DIR.y * wind * 1.3)
	var lit := night or k < 0.25
	for l in builder.lamps:
		l.light_energy = 2.2 if lit else 0.0
	builder.set_lamps_lit(lit)
	var beacon := builder.root.get_node_or_null("Beacon") as OmniLight3D
	if beacon:
		var bd: Dictionary = data.get("beacon", {})
		var done := Campaign.quests.is_done(str(bd.get("quest", "")))
		match str(bd.get("lit", "")):
			"until_done":   # a warning light while the trouble lasts
				beacon.light_energy = 2.5 if night and not done else 0.0
			"after_done":   # a lamp the player relit
				beacon.light_energy = (2.5 if night else 0.8) if done else 0.0
			_:
				beacon.light_energy = 0.0
	var ph := WorldClock.phase(h)
	if ph != _phase:
		if _phase != "" and not force:
			hud.toast({"night": "Night falls", "dawn": "Dawn", "day": "Morning", "dusk": "Dusk"}[ph], 2.0)
		_phase = ph
	if int(h) != _hour_int or force:
		_hour_int = int(h)
		for n: NPC in npcs.values():
			if force:
				n.settle(h)
			else:
				n.set_hour(h)
		_update_camps()
	if vault and vault.inside:
		vault.light_interior(_env, _sun, _rain)
	hud.shard_label.text = "Day %d  ·  %s  ·  %s" % [day(), WorldClock.label(h), _weather.capitalize()]


const WIND_DIR := Vector2(0.8, 0.6)


## Snowfall: soft flakes drifting down and sideways with the wind (the same
## direction the trees lean), round the player. The count scales with the
## quality setting; amount_ratio thins it to flurries in fair weather.
func _make_snow() -> void:
	var p := GPUParticles3D.new()
	p.name = "Snowfall"
	p.amount = int(Settings.quality_value(400, 800, 1400))
	p.lifetime = 3.0
	p.preprocess = 3.0
	p.visibility_aabb = AABB(Vector3(-16, -12, -16), Vector3(32, 22, 32))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	# a tight box round the camera: flakes are only seen up close, so
	# spreading them wide spends the count where no one looks
	pm.emission_box_extents = Vector3(11, 4, 11)
	pm.direction = Vector3(0, -1, 0)
	pm.spread = 25.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 1.4
	pm.gravity = Vector3(1.6, -1.2, 1.2)
	# flakes wander as they fall
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.turbulence_noise_scale = 3.0
	pm.turbulence_influence_min = 0.05
	pm.turbulence_influence_max = 0.15
	pm.scale_min = 0.6
	pm.scale_max = 1.3
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.14, 0.14)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1, 1, 1, 0.9)
	m.albedo_texture = VFX.soft_dot()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	q.material = m
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = true
	land.add_child(p)
	snowfall = p


## Starts or ends the storm's lightning and wind howl.
func _set_storm(on: bool) -> void:
	if on == (storm != null):
		return
	if not on:
		storm = null
		if _lightning:
			_lightning.light_energy = 0.0
		if _wind_audio:
			_wind_audio.stop()
		return
	storm = Storm.new(int(data.seed) + day())
	if _lightning == null:
		_lightning = DirectionalLight3D.new()
		_lightning.name = "Lightning"
		_lightning.light_color = Color(0.82, 0.86, 1.0)
		_lightning.rotation_degrees = Vector3(-70, 40, 0)
		_lightning.shadow_enabled = false
		_lightning.light_energy = 0.0
		add_child(_lightning)
	if _wind_audio == null:
		_wind_audio = AudioStreamPlayer.new()
		_wind_audio.name = "WindAudio"
		_wind_audio.bus = &"SFX"
		_wind_audio.stream = Sfx.stream(&"amb_wind")
		_wind_audio.volume_db = -10.0
		add_child(_wind_audio)
	if is_inside_tree():
		_wind_audio.play()


func _make_rain() -> void:
	var p := GPUParticles3D.new()
	p.name = "Rain"
	# 1.6x room so a storm can pour; ordinary rain uses 1/1.6 of it (as before)
	p.amount = int(Settings.quality_value(480, 960, 1600))
	p.lifetime = 1.0
	p.visibility_aabb = AABB(Vector3(-20, -14, -20), Vector3(40, 30, 40))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(18, 4, 18)
	# Slanted with the wind that bends the trees (Foliage wind direction).
	pm.direction = Vector3(0.22, -1.0, 0.16).normalized()
	pm.spread = 4.0
	pm.gravity = Vector3(3.5, -30, 2.6)
	pm.initial_velocity_min = 14.0
	pm.initial_velocity_max = 18.0
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.03, 0.4)
	var m := VFX.additive(Color(0.75, 0.82, 0.95), 1.2)
	m.albedo_texture = VFX.soft_dot()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	q.material = m
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false
	add_child(p)
	_rain = p
	_rain_audio = AudioStreamPlayer.new()
	_rain_audio.name = "RainAudio"
	_rain_audio.bus = &"SFX"
	_rain_audio.stream = Sfx.stream(&"amb_rain")
	_rain_audio.volume_db = -8.0
	add_child(_rain_audio)


func _start_audio() -> void:
	var amb := AudioStreamPlayer.new()
	amb.bus = &"SFX"
	amb.stream = Sfx.stream(StringName(DimensionStyles.get_style(dim).ambience))
	amb.volume_db = -10.0
	land.add_child(amb)
	amb.play()


# --------------------------------------------------------------------------
# villagers and quests

## Bakes a navigation mesh over the settlement and its fields from the
## static collision (terrain heightmap, houses, benches), so villagers walk
## round buildings instead of through them. About 40 ms on load.
func _bake_nav(threaded := false) -> void:
	var st: Dictionary = data.settlement
	var half := float(st.radius) + 24.0
	var c: Vector2 = st.center
	var nm := NavigationMesh.new()
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_collision_mask = 1
	nm.cell_size = 0.25
	nm.cell_height = 0.2
	nm.agent_radius = 0.5
	nm.agent_height = 1.8
	nm.agent_max_climb = 0.4
	nm.agent_max_slope = 40.0
	nm.filter_baking_aabb = AABB(Vector3(c.x - half, -20.0, c.y - half), Vector3(half * 2.0, 80.0, half * 2.0))
	var src := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nm, src, builder.body)
	nav = NavigationRegion3D.new()
	nav.name = "VillageNav"
	if not threaded:
		NavigationServer3D.bake_from_source_geometry_data(nm, src)
		nav.navigation_mesh = nm
		land.add_child(nav)
		return
	# the region joins the map once its mesh is baked; a land left before
	# that just drops it
	var r := nav
	land.add_child(r)
	NavigationServer3D.bake_from_source_geometry_data_async(nm, src, func() -> void:
		if is_instance_valid(r):
			r.navigation_mesh = nm)


func _place_npcs() -> void:
	var flame := DimensionBuilder._glow(Color(1.0, 0.6, 0.25), 6.0)
	for id: String in data.npcs:
		_place_npc(id, flame)


func _place_npc(id: String, flame: Material) -> void:
	var n := NPC.create(id, data.npcs[id], builder.height_at)
	var hs: Variant = NPC.home_spot(n.schedule)
	var anchor: Vector2 = hs if hs != null else NPC.schedule_spot(n.schedule, 0.0)
	var best := 1e9
	for d: Array in builder.doors:
		var dd := (d[0] as Vector2).distance_to(anchor)
		if dd < best and (hs != null or dd < 10.0):
			best = dd
			n.home_door = d[1]
			n.has_home = true
	for b: Array in builder.benches:
		for e: Array in n.schedule:
			if e.size() > 2 and str(e[2]) == "sit" and Vector2((b[0] as Vector3).x, (b[0] as Vector3).z).distance_to(e[1]) < 0.5:
				n.seat_facing = b[1]
	land.add_child(n)
	for e: Array in n.schedule:
		if e.size() > 2 and str(e[2]) == "torch":
			n.add_torch(flame)
	n.settle(hour())
	n.talked.connect(_talk)
	npcs[id] = n


func _talk(n: NPC) -> void:
	if _talking:
		return
	_talking = true
	n.busy = true
	n.face(player.global_position)
	var ql := Campaign.quests
	var done_any := false
	# 1. a decision this villager waits for, then hand-ins and talk steps
	for qid in ql.active_ids():
		var cs := ql.current_step(qid)
		if cs.type == "choose" and cs.target == n.id:
			await _say(QuestDB.lines(qid, "choose"))
			done_any = true
			break
	if not done_any:
		for ev: Dictionary in ql.notify("talk", n.id, _ctx()):
			await _on_quest_event(ev)
			done_any = true
	if not done_any:
		# 2. a quest to offer
		for qid in QuestDB.given_by(n.id):
			if ql.can_start(qid):
				await _say(QuestDB.lines(qid, "offer"))
				ql.start(qid)
				Sfx.play_ui(&"unlock", -6.0)
				hud.toast("New quest: %s" % QuestDB.quest(qid).title, 2.5)
				for ev: Dictionary in ql.notify("talk", n.id, _ctx()):
					await _on_quest_event(ev)
				done_any = true
				break
	if not done_any:
		# 3. a reminder for their active quest, else small talk
		var reminded := false
		for qid in QuestDB.given_by(n.id):
			if ql.is_active(qid):
				await _say(QuestDB.lines(qid, "remind"))
				reminded = true
				break
		if not reminded:
			var nd: Dictionary = data.npcs[n.id]
			var talked_key := "talked:%s:%s" % [region_id, n.id]
			if nd.has("talk") and not bool(Campaign.world.flags.get(talked_key, false)):
				# a first proper conversation, with a choice
				Campaign.world.flags[talked_key] = true
				await _say(nd.talk)
			else:
				var idle: Array = nd.idle
				# what they say can change with what you have done
				var alt: Dictionary = nd.get("idle_if", {})
				for flag: String in alt:
					if bool(Campaign.world.flags.get(flag, false)):
						idle = alt[flag]
				await _say([[n.display_name, idle[1] if is_night() else idle[0]]])
	n.busy = false
	_talking = false
	Campaign.save_to_disk()
	_refresh_objective()
	_refresh_markers()


## What each villager sees: the player, the nearest hollow, the weather,
## who is close by (to keep their distance) and who to talk with.
func _update_villagers() -> void:
	var enemies: Array[Vector3] = []
	for e in get_tree().get_nodes_in_group(&"enemy"):
		if e is Enemy and (e as Enemy).is_alive():
			enemies.append((e as Node3D).global_position)
	var raining := _weather in ["rain", "storm"]   # villagers shelter from storms too
	var night := is_night()
	var all: Array = npcs.values()
	for n: NPC in all:
		var threat: Variant = null
		var td := NPC.THREAT_RANGE
		for p in enemies:
			var dd := p.distance_to(n.global_position)
			if dd < td:
				td = dd
				threat = p
		n.neighbours.clear()
		n.neighbours.append(player.global_position)
		n.partner = null
		var pd := 5.0
		for o: NPC in all:
			if o == n or o.indoors:
				continue
			n.neighbours.append(o.global_position)
			var od := o.global_position.distance_to(n.global_position)
			if n.activity == "talk" and o.activity == "talk" and od < pd:
				pd = od
				n.partner = o
		n.sense(player.global_position, threat, raining, night)


func _ctx() -> Dictionary:
	return {"night": is_night(), "area": builder.area_at(player.global_position)}


## Reacts to one quest update: progress toasts, step changes, completion
## dialogue and rewards. Awaitable.
func _on_quest_event(ev: Dictionary) -> void:
	var qid: String = ev.id
	var q := QuestDB.quest(qid)
	match ev.event:
		"progress":
			hud.toast(Campaign.quests.objective_text(qid), 1.8)
		"step":
			Sfx.play_ui(&"unlock", -8.0)
			hud.toast(Campaign.quests.objective_text(qid), 2.5)
		"done":
			await _say(QuestDB.lines(qid, "complete"))
			_reward(qid)
			hud.toast("Quest complete: %s" % q.title, 3.0)
			Sfx.play_ui(&"level_up", -4.0)
		"started":
			Sfx.play_ui(&"unlock", -6.0)
			hud.toast("New quest: %s" % q.title, 2.5)
		"failed":
			hud.toast("Quest failed: %s" % q.title, 3.0)
	_refresh_objective()
	_refresh_markers()
	Campaign.save_to_disk()


func _reward(qid: String) -> void:
	var r: Dictionary = QuestDB.rewards(qid, Campaign.quests.outcome(qid))
	Campaign.add_xp(int(r.xp))
	Campaign.inventory.essence += int(r.essence)
	for fid: String in Factions.apply(Campaign.world.flags, QuestDB.standing_reward(qid, Campaign.quests.outcome(qid))).keys():
		var st := Factions.standing(Campaign.world.flags, fid)
		hud.toast("%s: %s (%d)" % [Factions.FACTIONS[fid].name, Factions.tier(st).capitalize(), st], 2.5)
	if str(r.item) != "":
		var it := ItemDB.roll(_loot_rng, int(data.chapter), false, "", str(r.item))
		var stored := Campaign.loot(it)
		if not stored.is_empty():
			hud.toast("%s  %s" % [ItemDB.rarity(str(it.rarity)).name, ItemDB.display_name(stored)], 2.5)


func _notify(kind: String, target: String, ctx: Dictionary) -> void:
	for ev: Dictionary in Campaign.quests.notify(kind, target, ctx):
		await _on_quest_event(ev)


func _refresh_objective() -> void:
	var lines: Array[String] = []
	var ev_line := event_objective()
	if ev_line != "":
		lines.append(ev_line)
	for qid in Campaign.quests.active_ids():
		if str(QuestDB.quest(qid).region) == region_id:
			lines.append(Campaign.quests.objective_text(qid))
	if lines.is_empty():
		var any := false
		for n: NPC in npcs.values():
			for qid in QuestDB.given_by(n.id):
				if Campaign.quests.can_start(qid):
					any = true
		var gd: Dictionary = data.get("gate", {})
		var idle := str(data.get("idle_objective", "Explore"))
		if not gd.is_empty() and Campaign.quests.is_done(str(gd.requires)):
			idle = str(gd.done_objective)
		lines.append("Talk to the villagers (!)" if any else idle)
	Events.objective_changed.emit("\n".join(lines.slice(0, 2)))


func _refresh_markers() -> void:
	var ql := Campaign.quests
	for n: NPC in npcs.values():
		var mark := ""
		for qid in ql.active_ids():
			var s := ql.current_step(qid)
			if s.type in ["talk", "choose"] and s.target == n.id:
				mark = "?"
		if mark == "":
			for qid in QuestDB.given_by(n.id):
				if ql.can_start(qid):
					mark = "!"
		n.set_marker(mark)
	if features:
		features.refresh()
	if gate:
		gate.enabled = ql.is_done(str(data.gate.requires))
		gate.prompt = str(data.gate.prompt)


## Plays dialogue lines with the player held still. Awaitable. Choices
## made in the lines apply their effects; quest events they cause are
## shown once the conversation ends.
func _say(lines: Array) -> void:
	if lines.is_empty():
		return
	player.input_enabled = false
	hud.release_all()
	var events: Array = []
	var on_chose := func(opt: Dictionary) -> void: events.append_array(DialogueEffects.apply(opt))
	hud.dialogue.chose.connect(on_chose)
	hud.dialogue.play(lines)
	await hud.dialogue.finished
	hud.dialogue.chose.disconnect(on_chose)
	player.input_enabled = true
	for ev: Dictionary in events:
		await _on_quest_event(ev)


# --------------------------------------------------------------------------
# world pieces

## What a foot at `pos` steps in (Reactions.ground_at): sand, ash, mud in
## the rain, or &"" for hard ground.
func ground_surface(pos: Vector3) -> StringName:
	if elements:
		var k := elements.ground_kind(pos)
		if k != &"":
			return k
	return builder.ground_kind(pos, Weather.wetness)


## Loose crates and barrels (PhysicsProp): a few stacks at the edge of the
## village and some barrels washed up on the beach. They are scenery, so
## they come back on every visit. Spots that overlap a building or sit on a
## slope or a path are skipped, so the count can come out lower.
var props: Array[PhysicsProp] = []
var prop_sync: PropSync      # who owns the props (the host in co-op)
const PROP_CLUSTERS := 4
const BEACH_BARRELS := 3
const CACHES := 1


func _place_props() -> void:
	await get_tree().physics_frame   # the static world is in the physics space
	if not is_inside_tree():
		return
	if Net.is_client():
		return   # the host's props arrive as a roster (PropSync)
	_place_props_now()
	if prop_sync:
		prop_sync.placed = true   # now a client may have the roster


func _place_props_now() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(data.seed) * 31 + 7
	var st: Dictionary = data.settlement
	var c0: Vector2 = st.center
	var made := 0
	for i in PROP_CLUSTERS * 12:
		if made >= PROP_CLUSTERS:
			break
		var a := rng.randf() * TAU
		var p := c0 + Vector2(cos(a), sin(a)) * (float(st.radius) + rng.randf_range(1.0, 10.0))
		if _prop_spot_ok(p, false):
			_prop_stack(p, rng)
			made += 1
	var placed := 0
	for i in 60:
		if placed >= BEACH_BARRELS:
			break
		var a := rng.randf() * TAU
		var p := Vector2(cos(a), sin(a)) * rng.randf_range(0.5, 1.0) * float(data.island_radius)
		if builder.sand_weight(p.x, p.y) > 0.6 and builder.height_at(p.x, p.y) > RegionBuilder.SEA_LEVEL + 0.25 \
				and _prop_spot_ok(p, true):
			_add_prop("barrel", builder.ground(p), rng.randf() * TAU)
			placed += 1
	# A loot cache just outside the settlement: opens once per save.
	var caches := 0
	for i in 40:
		if caches >= CACHES:
			break
		var a := rng.randf() * TAU
		var p := c0 + Vector2(cos(a), sin(a)) * (float(st.radius) + rng.randf_range(3.0, 14.0))
		if _prop_spot_ok(p, false):
			var g := builder.ground(p)
			_add_prop("cache", g, atan2(c0.x - p.x, c0.y - p.y), "%s/cache/%d" % [region_id, caches])
			caches += 1


func _prop_spot_ok(p: Vector2, beach: bool) -> bool:
	var g := builder.ground(p)
	if g.y < RegionBuilder.SEA_LEVEL + 0.2 or builder.path_distance(p) < 2.2:
		return false
	if not beach and builder.sand_weight(p.x, p.y) > 0.3:
		return false
	var n := Vector3(builder.height_at(p.x - 0.5, p.y) - builder.height_at(p.x + 0.5, p.y), 1.0,
		builder.height_at(p.x, p.y - 0.5) - builder.height_at(p.x, p.y + 0.5)).normalized()
	if n.y < 0.93:
		return false
	var q := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	# Clear of buildings, trees and other props. The box starts 0.6 m up, so
	# the terrain itself (the slope limit allows 0.5 m rise across it) and
	# low path edges do not count.
	box.size = Vector3(2.6, 1.4, 2.6)
	q.shape = box
	q.transform = Transform3D(Basis(), g + Vector3.UP * 1.3)
	q.collision_mask = 1
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## Two or three props: crates side by side, maybe one on top, and a barrel.
func _prop_stack(p: Vector2, rng: RandomNumberGenerator) -> void:
	var yaw := rng.randf() * TAU
	var b := Basis(Vector3.UP, yaw)
	var g := builder.ground(p)
	_add_prop("crate", g + b * Vector3(-0.5, 0, 0), yaw)
	if rng.randf() < 0.7:
		_add_prop("crate", g + b * Vector3(0.5, 0, 0.05), yaw + rng.randf_range(-0.2, 0.2))
		if rng.randf() < 0.5:
			_add_prop("crate", g + b * Vector3(0.0, 0.92, 0), yaw + rng.randf_range(-0.4, 0.4))
	_add_prop("barrel", g + b * Vector3(0.2, 0, 1.0), rng.randf() * TAU)
	# a small box to pick up and throw
	_add_prop("box", g + b * Vector3(-1.2, 0, 0.9), rng.randf() * TAU)


func _add_prop(kind: String, at: Vector3, yaw: float, key := "") -> PhysicsProp:
	var pr := PhysicsProp.make(kind)
	land.add_child(pr)
	pr.global_transform = Transform3D(Basis(Vector3.UP, yaw), at + Vector3.UP * 0.02)
	props.append(pr)
	pr.broken.connect(func(x: PhysicsProp) -> void: props.erase(x))
	if prop_sync:
		prop_sync.register(pr, key if key != "" else "%s/prop/%d" % [region_id, props.size() - 1])
	return pr


# --------------------------------------------------------------------------
# wildlife (Creature): a wolf pair in the wilds, an eagle over the island,
# piranhas in the shallows. The host runs them in co-op.

var creatures: Array[Creature] = []
const WOLVES := 2
const EAGLES := 1
const PIRANHAS := 3


func _place_wildlife() -> void:
	await get_tree().physics_frame
	if not is_inside_tree() or Net.is_client():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = int(data.seed) * 53 + 11
	var st: Dictionary = data.settlement
	var c0: Vector2 = st.center
	var ir := float(data.island_radius)
	# what lives here (region data "wildlife"; the defaults are Ash's)
	var wl: Dictionary = data.get("wildlife", {})
	var wolf := str(wl.get("wolf", "ash_wolf"))
	var wolves := int(wl.get("wolves", WOLVES))
	if wl.has("den"):
		var dc: Vector2 = data.areas[str(wl.den)].center
		for k in wolves:
			_add_creature(wolf, builder.ground(dc + Vector2(k * 1.6 - 1.6, (k % 2) * 1.2)))
		wolves = 0
	# wolves: a den well away from the settlement and its paths
	for i in (60 if wolves > 0 else 0):
		var a := rng.randf() * TAU
		var p := Vector2(cos(a), sin(a)) * rng.randf_range(0.3, 0.75) * ir
		if p.distance_to(c0) < float(st.radius) + 22.0 or builder.path_distance(p) < 5.0:
			continue
		if builder.height_at(p.x, p.y) < RegionBuilder.SEA_LEVEL + 1.5:
			continue
		for k in wolves:
			_add_creature(wolf, builder.ground(p + Vector2(k * 1.6, k * 0.9)))
		break
	# an eagle circling over the high ground
	for i in int(wl.get("eagles", EAGLES)):
		var a := rng.randf() * TAU
		var p := Vector2(cos(a), sin(a)) * rng.randf_range(0.1, 0.4) * ir
		var g := builder.ground(p)
		var e := _add_creature("storm_eagle", g + Vector3.UP * 13.0)
		e.home = g
	# mythic beasts at their haunts: land ones on the ground round the
	# area's centre, flyers circling above it
	for entry: Array in wl.get("myth", []):
		var area: Dictionary = data.areas.get(str(entry[1]), {})
		if area.is_empty():
			continue
		var ac: Vector2 = area.center
		for k in int(entry[2]):
			var off := Vector2.from_angle(k * 2.4 + 0.6) * (2.5 + k * 1.5)
			var g := builder.ground(ac + off)
			var sp := str(entry[0])
			if Campaign.world.flags.get(Creature.mount_flag(sp), false):
				continue   # that one is yours now, and travels with you
			if str(Creature.SPECIES.get(sp, {}).get("medium", "land")) == "air":
				var b := _add_creature(sp, g + Vector3.UP * float(Creature.SPECIES[sp].altitude))
				b.home = g
			else:
				_add_creature(sp, g)
	# piranhas: in the shallows off the beach
	if ocean and ocean.sea:
		var n := 0
		for i in 120:
			if n >= int(wl.get("piranhas", PIRANHAS)):   # none in the Frostmarch's cold sea
				break
			var a := rng.randf() * TAU
			var p := Vector2(cos(a), sin(a)) * rng.randf_range(0.95, 1.25) * ir
			var h := builder.height_at(p.x, p.y)
			if h > RegionBuilder.SEA_LEVEL - 2.2 or h < RegionBuilder.SEA_LEVEL - 9.0:
				continue
			var f := _add_creature("reef_piranha", Vector3(p.x, lerpf(h, RegionBuilder.SEA_LEVEL, 0.5), p.y))
			f.water = ocean.sea
			n += 1
	# sea beasts: in deep water off the shore nearest their haunt
	if ocean and ocean.sea:
		for entry: Array in wl.get("sea", []):
			var sp := str(entry[0])
			if Campaign.world.flags.get(Creature.mount_flag(sp), false):
				continue   # yours now: it travels with you
			var area: Dictionary = data.areas.get(str(entry[1]), {})
			var ac: Vector2 = area.get("center", Vector2.ZERO)
			for k in int(entry[2]):
				var at := sea_spot(ac + Vector2.from_angle(k * 2.4) * 6.0, 7.0)
				if at == Vector3.INF:
					continue
				var o := _add_creature(sp, at)
				o.water = ocean.sea


## Bonded mounts (Campaign flags) come with the player into every land.
## They are the Region's children, not the land's, so a land swap under a
## rider in the air keeps them; each device places its own player's mounts.
var companions: Array[Creature] = []


func _place_companions() -> void:
	await get_tree().physics_frame
	if not is_inside_tree() or player == null:
		return
	for sp: String in Creature.SPECIES:
		if not Creature.SPECIES[sp].has("ride") or not Campaign.world.flags.get(Creature.mount_flag(sp), false):
			continue
		var have := false
		for c: Creature in companions:
			if is_instance_valid(c) and c.species == sp:
				have = true
				c.ground_at = builder.height_at
				if c.medium == "water" and ocean:
					c.water = ocean.sea
		if have:
			continue
		summon_companion(sp)


func summon_companion(sp: String) -> Creature:
	var c := Creature.make(sp)
	c.ground_at = builder.height_at
	var side := player.facing.cross(Vector3.UP).normalized()
	var at := player.global_position + side * 3.5 - player.facing * 1.5
	at.y = builder.height_at(at.x, at.z)
	if c.medium == "water":
		# a sea mount waits in the deep water nearest you
		if ocean == null or ocean.sea == null:
			return null
		at = sea_near(player.global_position, 4.0)
		if at == Vector3.INF:
			at = sea_spot(Vector2(player.global_position.x, player.global_position.z), 4.0)
		if at == Vector3.INF:
			return null
		at.y = RegionBuilder.SEA_LEVEL - float(c.def.ride.float)
		c.water = ocean.sea
	elif at.y < RegionBuilder.SEA_LEVEL:
		if c.medium == "air":
			at.y = player.global_position.y + 6.0
		else:
			at = player.global_position   # a land mount stands where you do
	c.home = at
	add_child(c)
	c.global_position = at
	c.bond(player)
	c.ground_phase = "ground" if c.medium != "air" or at.y <= builder.height_at(at.x, at.z) + 0.2 else "fly"
	companions.append(c)
	c.tree_exited.connect(func() -> void: companions.erase(c))
	return c


## Deep water (the bed `depth` m down) out from the island's centre through
## `from`: the first such spot going seaward, within the swimmable sea.
## Vector3.INF if there is none.
func sea_spot(from: Vector2, depth: float) -> Vector3:
	var dir := from.normalized() if from.length() > 1.0 else Vector2.RIGHT
	var limit := float(data.size) * 0.5 + 14.0
	for da: float in [0.0, 0.2, -0.2, 0.45, -0.45, 0.8, -0.8]:
		var d := dir.rotated(da)
		var r := maxf(from.length(), 8.0)
		while r < limit:
			var q := d * r
			if builder.height_at(q.x, q.y) < RegionBuilder.SEA_LEVEL - depth:
				return Vector3(q.x, RegionBuilder.SEA_LEVEL - 1.0, q.y)
			r += 2.0
	return Vector3.INF


## Deep water (bed `depth` m down) within 80 m of `p`, nearest first.
func sea_near(p: Vector3, depth: float) -> Vector3:
	var r := 4.0
	while r <= 80.0:
		for i in 16:
			var a := TAU * float(i) / 16.0
			var q := Vector2(p.x, p.z) + Vector2(cos(a), sin(a)) * r
			if builder.height_at(q.x, q.y) < RegionBuilder.SEA_LEVEL - depth:
				return Vector3(q.x, RegionBuilder.SEA_LEVEL - 1.0, q.y)
		r += 4.0
	return Vector3.INF


func _add_creature(sp: String, at: Vector3) -> Creature:
	var c := Creature.make(sp)
	c.ground_at = builder.height_at
	c.home = at
	land.add_child(c)
	c.global_position = at + Vector3.UP * (0.1 if c.medium == "land" else 0.0)
	c.died.connect(_on_creature_died)
	c.bond_changed.connect(_adopt_companion)
	creatures.append(c)
	return c


## A creature tamed where it lived becomes yours: the Region takes it from
## the land (which is freed when you ride on into the next land), and it
## travels with you from then on like any companion.
func _adopt_companion(c: Creature) -> void:
	if not c.bonded or companions.has(c) or not is_instance_valid(c):
		return
	creatures.erase(c)
	if c.get_parent() != self:
		c.reparent(self)   # keeps where it is
	companions.append(c)
	c.tree_exited.connect(func() -> void: companions.erase(c))


func _on_creature_died(c: Creature) -> void:
	creatures.erase(c)
	Campaign.kills += 1
	Campaign.record_kill(c.species)
	Campaign.add_xp(c.xp)
	hud.toast("%s  +%d XP" % [c.display_name(), c.xp])
	var roll := randf()
	if roll < 0.35:
		Pickup.drop(self, c.global_position + Vector3.UP * 0.3, Pickup.Kind.HEALTH)


func _place_urns() -> void:
	var spots: Array = data.urns
	var ids: Array[String] = []
	for i in spots.size():
		ids.append("%s_urn_%d" % [region_id, i])
	# Never leave the bronze quest unfinishable: if too few urns remain for
	# what is still needed, the villagers have set out new ones.
	var ql := Campaign.quests
	var uq := str(data.get("urn_quest", ""))
	if uq != "" and not ql.is_done(uq):
		var intact := 0
		for id in ids:
			if not Campaign.is_destroyed(id):
				intact += 1
		# the collect step and how many are still needed
		var need := 0
		var steps: Array = QuestDB.quest(uq).steps
		for si in steps.size():
			if steps[si].type == "collect":
				need = int(steps[si].count)
				if ql.is_active(uq) and int(ql.states[uq].step) == si:
					need -= int(ql.states[uq].count)
				elif ql.is_active(uq) and int(ql.states[uq].step) > si:
					need = 0
		if intact < need:
			for id in ids:
				(Campaign.world.destroyed as Array).erase(id)
	for i in spots.size():
		if Campaign.is_destroyed(ids[i]):
			continue
		var u := Breakable.crystal(ids[i], str(data.urn_item)) if data.get("urn_look", "urn") == "crystal" \
			else Breakable.urn(ids[i], str(data.urn_item))
		land.add_child(u)
		u.global_position = builder.ground(spots[i])
		u.broken.connect(_on_urn_broken)
		urns.append(u)


func _on_urn_broken(u: Breakable) -> void:
	urns.erase(u)
	var counted := false
	for ev: Dictionary in Campaign.quests.notify("collect", u.drop, _ctx()):
		counted = true
		await _on_quest_event(ev)
	if not counted:
		Campaign.inventory.essence += 1
		hud.toast(("Splinters of light" if data.get("urn_look", "urn") == "crystal" else "Shards of clay") + "  +1 essence", 1.4)
	Campaign.save_to_disk()


func _place_gate() -> void:
	if not data.has("gate"):
		return
	gate = Interactable.create(str(data.gate.prompt), 2.4)
	land.add_child(gate)
	gate.global_position = builder.gate_pos
	gate.interacted.connect(func(_p: Player) -> void:
		if not Campaign.quests.is_done(str(data.gate.requires)):
			return
		player.input_enabled = false
		Campaign.chapter = int(data.chapter)
		Campaign.save_to_disk()
		overlay.play(accent, 1.0)
		await overlay.midpoint
		SceneLoader.go(Chapter.SCENE_PATH))


## Waystones to other regions: the starter portal's ring, tinted with the
## destination's accent. Dormant until touched (the touch is remembered),
## cold while the destination is still closed, and walked through to travel.
func _place_portals() -> void:
	for pd: Dictionary in data.get("portals", []):
		var to := str(pd.to)
		var flag := "portal:" + str(pd.area)
		var unlocked := RegionData.is_unlocked(to)
		var accent := DimensionStyles.accent(StringName(RegionData.region(to).dim))
		var ring := Portal.new()
		ring.name = "Waystone_" + str(pd.area)
		land.add_child(ring)
		ring.global_position = builder.waystones[str(pd.area)]
		if unlocked and to == arrive_from:
			Campaign.world.flags[flag] = true   # came through it: it stays awake
		var woke: bool = unlocked and bool(Campaign.world.flags.get(flag, false))
		ring.setup_gate(accent, woke, "Touch the ring" if unlocked else "Touch the cold ring")
		if ring.awaken_point:
			ring.awaken_point.interacted.connect(func(_p: Player) -> void:
				if not RegionData.is_unlocked(to):
					hud.toast("The ring is cold. %s is not open yet." % RegionData.region(to).get("name", "That land"), 2.5)
					return
				Campaign.world.flags[flag] = true
				ring.awaken())
		ring.traversed.connect(func(_r: Portal) -> void: travel(to))
		portals.append(ring)


## Leaves for another region through a waystone.
func travel(to: String) -> void:
	if not RegionData.is_unlocked(to) or player.titan.is_giant():
		return
	if Net.is_client():
		hud.toast("The host leads the way between lands")
		return
	if borders and borders.crossing:
		return
	if Net.is_host():
		Net.go_region(to)
	player.input_enabled = false
	arrive_from = region_id
	region_override = to
	Campaign.save_to_disk()
	overlay.play(DimensionStyles.accent(StringName(RegionData.region(to).dim)), 1.0)
	await overlay.midpoint
	SceneLoader.go(SCENE_PATH)


## A bench by the fountain: rest until nightfall or until morning.
func _place_rest() -> void:
	rest = Interactable.create("Rest", 1.6)
	land.add_child(rest)
	var c: Vector2 = data.agora
	rest.global_position = builder.ground(c + Vector2(3.2, 0))
	rest.interacted.connect(func(_p: Player) -> void:
		player.input_enabled = false
		overlay.play(Color(0.05, 0.05, 0.1), 1.4)
		await overlay.midpoint
		if is_night():
			set_time(7.0, day() + (1 if hour() >= 12.0 else 0))
		else:
			set_time(20.5)
		player.stats.heal_full()
		player.input_enabled = true
		hud.toast("You rest until %s" % ("morning" if not is_night() else "nightfall"), 2.0)
		Campaign.save_to_disk())


# --------------------------------------------------------------------------
# Stage 4: the Titan vault and the bronze watchman

## A small stone vault in the ruins. Its door is a TitanWall; inside, a
## cache that pays out once.
func _place_vault() -> void:
	var v: Dictionary = data.get("titan_vault", {})
	if v.is_empty():
		return
	var door: Vector3 = builder.ground(v.door)
	var f: Vector2 = v.facing
	var rot := atan2(f.x, f.y)
	var stone := StandardMaterial3D.new()
	stone.albedo_texture = load("res://assets/materials/rock/rock_color.jpg")
	stone.albedo_color = Color(0.82, 0.78, 0.7)
	stone.uv1_triplanar = true
	stone.uv1_scale = Vector3.ONE * 0.4
	stone.roughness = 0.92
	var shell := StaticBody3D.new()
	shell.name = "TitanVault"
	shell.collision_layer = 1
	land.add_child(shell)
	shell.global_position = door
	shell.rotation.y = rot
	# local: the door spans x in [-3, 3] at z = 0; the room is behind it (-z)
	var parts := [
		[Vector3(-3.4, 1.0, -2.75), Vector3(0.8, 6.0, 6.3)],    # left wall (sunk 2 m)
		[Vector3(3.4, 1.0, -2.75), Vector3(0.8, 6.0, 6.3)],     # right wall
		[Vector3(0, 1.0, -5.5), Vector3(7.6, 6.0, 0.8)],        # back wall
		[Vector3(0, 4.35, -2.75), Vector3(7.6, 0.7, 6.3)],      # roof slab
	]
	for pr: Array in parts:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = pr[1]
		mi.mesh = bm
		mi.material_override = stone
		mi.position = pr[0]
		shell.add_child(mi)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = pr[1]
		cs.shape = bs
		cs.position = pr[0]
		shell.add_child(cs)
	vault_wall = TitanWall.create(str(v.id), Vector3(6.0, 4.0, 1.0), stone)
	land.add_child(vault_wall)
	vault_wall.global_position = door
	vault_wall.rotation.y = rot
	if Campaign.is_destroyed(vault_wall.id):
		vault_wall.set_broken()
	vault_wall.broken.connect(func(_w: TitanWall) -> void:
		hud.toast("The vault stands open", 2.0)
		Campaign.save_to_disk())
	var opened: bool = Campaign.world.flags.get(str(v.id) + "_opened", false)
	if not opened:
		vault_cache = Interactable.create("Open the cache", 1.6)
		land.add_child(vault_cache)
		vault_cache.global_position = door + Basis(Vector3.UP, rot) * Vector3(0, 0, -3.2)
		var chest := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(1.2, 0.7, 0.8)
		chest.mesh = cm
		chest.material_override = DimensionBuilder._plain(Color(0.55, 0.38, 0.2), 0.6, 0.4)
		chest.position.y = 0.35
		vault_cache.add_child(chest)
		vault_cache.interacted.connect(_open_cache.bind(str(v.id)))


func _open_cache(_p: Player, vid: String) -> void:
	if vault_cache == null:
		return
	Campaign.world.flags[vid + "_opened"] = true
	var it := ItemDB.roll(_loot_rng, int(data.chapter), false, "", "epic")
	var stored := Campaign.loot(it)
	Campaign.inventory.essence += 15
	VFX.burst(self, vault_cache.global_position + Vector3.UP, ItemDB.rarity_color(str(it.rarity)), 50, 4.0, 0.8)
	Sfx.play_at(&"unlock", vault_cache.global_position, 0.0)
	hud.toast("%s  %s  · +15 essence" % [ItemDB.rarity(str(it.rarity)).name, ItemDB.display_name(stored if not stored.is_empty() else it)], 2.6)
	vault_cache.queue_free()
	vault_cache = null
	Campaign.save_to_disk()


## The bronze watchman wakes when the player reaches its shore, once a
## Titan has been awakened (without one the fight's last third would be a
## slog, so the region says what is missing instead).
func _check_colossus() -> void:
	var c: Dictionary = data.get("colossus", {})
	if c.is_empty() or Campaign.world.flags.get("colossus_defeated", false):
		return
	if is_instance_valid(colossus):
		# leaving the shore puts it back to sleep, at full health
		if player.global_position.distance_to(builder.area_center(c.area)) > builder.area_radius(c.area) * 3.5:
			colossus.queue_free()
			colossus = null
			Events.boss_changed.emit("", "", 0.0, false)
		return
	if _area != str(c.area):
		return
	if Campaign.titans.is_empty():
		hud.toast("A bronze giant sleeps in the surf. A sword will not wake it.", 3.0)
		return
	spawn_colossus()


## Regional mini-bosses: each wakes when the player reaches its area,
## once, until defeated (world flag); leaving resets it.
func _check_minibosses() -> void:
	for mb: Dictionary in data.get("minibosses", []):
		var id := str(mb.id)
		if Campaign.world.flags.get(str(mb.flag), false):
			continue
		var b: Boss = minibosses.get(id)
		if is_instance_valid(b):
			if player.global_position.distance_to(builder.area_center(mb.area)) > builder.area_radius(mb.area) * 3.5:
				b.queue_free()
				minibosses.erase(id)
				Events.boss_changed.emit("", "", 0.0, false)
		elif _area == str(mb.area):
			spawn_miniboss(id)


func spawn_miniboss(id: String) -> Boss:
	var mb: Dictionary = {}
	for m: Dictionary in data.get("minibosses", []):
		if m.id == id:
			mb = m
	var b := Boss.new()
	b.setup_boss(mb, ChapterData.difficulty(int(data.chapter)))
	b.name = "Miniboss_" + id
	land.add_child(b)
	var at := builder.area_center(mb.area)
	b.global_position = at + Vector3.UP * 0.5
	b.home = at
	b.set_meta(&"miniboss", id)
	b.died.connect(_on_miniboss_died)
	b.aggro()
	minibosses[id] = b
	Sfx.play_at(&"boss_roar", at + Vector3.UP * 2.0, 0.0, 0.9)
	return b


func _on_miniboss_died(e: Enemy) -> void:
	var id := str(e.get_meta(&"miniboss", ""))
	var mb: Dictionary = {}
	for m: Dictionary in data.get("minibosses", []):
		if m.id == id:
			mb = m
	minibosses.erase(id)
	Campaign.world.flags[str(mb.flag)] = true
	Campaign.record_kill(id)
	Campaign.kills += 1
	var r: Dictionary = mb.reward
	Campaign.add_xp(int(r.xp))
	Campaign.inventory.essence += int(r.essence)
	var it := ItemDB.roll(_loot_rng, int(data.chapter), false, "", str(r.item))
	var stored := Campaign.loot(it)
	Events.boss_changed.emit("", "", 0.0, false)
	hud.toast("%s falls  · %s %s" % [mb.name, ItemDB.rarity(str(it.rarity)).name, ItemDB.display_name(stored if not stored.is_empty() else it)], 3.0)
	await _notify("kill", id, {"night": is_night(), "area": str(mb.area)})
	Campaign.save_to_disk()


func spawn_colossus() -> ColossusBoss:
	var c: Dictionary = data.colossus
	colossus = ColossusBoss.new()
	colossus.setup_boss(c, ChapterData.difficulty(int(data.chapter)))
	land.add_child(colossus)
	var center := builder.area_center(c.area)
	var to_p := player.global_position - center
	to_p.y = 0.0
	var at := center - to_p.normalized() * 4.0 if to_p.length() > 0.5 else center
	at.y = builder.height_at(at.x, at.z)
	colossus.global_position = at + Vector3.UP * 0.2
	colossus.home = at
	colossus.died.connect(_on_colossus_died)
	colossus.hide_closed.connect(func(_b: ColossusBoss) -> void:
		hud.toast("Its hide turns to bronze: only a Titan can break it", 3.0))
	colossus.aggro()
	Sfx.play_at(&"boss_roar", at + Vector3.UP * 4.0, 3.0, 0.6)
	Events.camera_shake_requested.emit(0.6)
	return colossus


func _on_colossus_died(_e: Enemy) -> void:
	var r: Dictionary = data.colossus.reward
	Campaign.world.flags["colossus_defeated"] = true
	Campaign.kills += 1
	Campaign.record_kill("bronze_watchman")
	Campaign.add_xp(int(r.xp))
	Campaign.inventory.essence += int(r.essence)
	var it := ItemDB.roll(_loot_rng, int(data.chapter), false, "", str(r.item))
	var stored := Campaign.loot(it)
	Events.boss_changed.emit("", "", 0.0, false)
	hud.toast("The watchman falls  · %s %s" % [ItemDB.rarity(str(it.rarity)).name, ItemDB.display_name(stored if not stored.is_empty() else it)], 3.0)
	colossus = null
	Campaign.save_to_disk()


# --------------------------------------------------------------------------
# camps

## Spawns or clears each camp for the current time.
func _update_camps() -> void:
	var flags: Dictionary = Campaign.world.flags
	for i in camps.size():
		var c: Dictionary = camps[i]
		var def: Dictionary = c.def
		var alive: Array = c.enemies.filter(func(e: Enemy) -> bool: return is_instance_valid(e) and e.is_alive())
		c.enemies = alive
		var key := "camp_%d_cleared" % i
		var wanted: bool = not def.get("night_only", false) or is_night()
		if flags.has(key) and abs_hours() - float(flags[key]) < float(def.respawn_hours):
			wanted = false
		var dist := INF
		if player:
			dist = player.global_position.distance_to(builder.area_center(def.area))
		if not alive.is_empty() and dist > CAMP_DESPAWN_RADIUS:
			var busy := alive.any(func(e: Enemy) -> bool: return not e.is_calm())
			if not busy:
				for e: Enemy in alive:
					e.queue_free()
				c.enemies = []
				continue
		if wanted and alive.is_empty() and dist < CAMP_SPAWN_RADIUS:
			flags.erase(key)
			_spawn_camp(i)
		elif not wanted and not alive.is_empty() and def.get("night_only", false):
			# night visitors leave at dawn unless they are fighting
			var engaged := alive.any(func(e: Enemy) -> bool: return not e.is_calm())
			if not engaged:
				for e: Enemy in alive:
					e.queue_free()
				c.enemies = []


func _spawn_camp(i: int) -> void:
	var c: Dictionary = camps[i]
	var def: Dictionary = c.def
	var center := builder.area_center(def.area)
	var r := builder.area_radius(def.area) * 0.6
	var kinds: Array = def.kinds
	for k in kinds.size():
		var a := TAU * k / kinds.size() + 0.4
		var p := center + Vector3(cos(a) * r, 0, sin(a) * r)
		p.y = builder.height_at(p.x, p.z)
		var e := _spawn_enemy(kinds[k], p)
		e.set_meta(&"camp", i)
		e.set_meta(&"area", def.area)
		e.died.connect(_on_enemy_died)
		c.enemies.append(e)
		# every other member walks a beat around the camp; the rest stand guard
		if k % 2 == 0 and float(Enemy.ARCHETYPES.get(kinds[k], {}).get("speed", 0.0)) > 0.0:
			for j in 4:
				var pa := a + TAU * (j + 1) / 5.0
				var q := center + Vector3(cos(pa) * r, 0, sin(pa) * r)
				q.y = builder.height_at(q.x, q.z)
				e.patrol.append(q)
			e.patrol.append(p)


## One hollow on the ground at p. Toll Night makes it tougher and richer.
func _spawn_enemy(kind: String, p: Vector3) -> Enemy:
	var e := Enemy.new().setup(kind, ChapterData.difficulty(int(data.chapter)), accent)
	if not toll_ev.is_empty():
		e.max_health *= WorldEvents.TOLL_HEALTH
		e.health = e.max_health
		e.xp = int(e.xp * WorldEvents.TOLL_XP)
	land.add_child(e)
	e.global_position = p + Vector3.UP * 0.1
	e.home = p
	return e


func _on_enemy_died(e: Enemy) -> void:
	Campaign.kills += 1
	Campaign.record_kill(e.archetype)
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
	var i := int(e.get_meta(&"camp", -1))
	if i >= 0:
		var c: Dictionary = camps[i]
		c.enemies.erase(e)
		if c.enemies.filter(func(x: Enemy) -> bool: return is_instance_valid(x) and x.is_alive()).is_empty():
			Campaign.world.flags["camp_%d_cleared" % i] = abs_hours()
	await _notify("kill", e.archetype, {"night": is_night(), "area": str(e.get_meta(&"area", ""))})


func _drop_loot(e: Enemy) -> void:
	if _loot_rng.randf() >= LOOT_CHANCE:
		return
	var it := ItemDB.roll(_loot_rng, int(data.chapter), false)
	var stored := Campaign.loot(it)
	VFX.burst(self, e.global_position + Vector3.UP * 1.2, ItemDB.rarity_color(str(it.rarity)), 30, 3.5, 0.6)
	if stored.is_empty():
		hud.toast("Bag full: %s salvaged" % ItemDB.display_name(it), 2.0)
	else:
		hud.toast("%s  %s" % [ItemDB.rarity(str(it.rarity)).name, ItemDB.display_name(stored)], 2.2)


# --------------------------------------------------------------------------
# Stage 12: offline world events

## Starts, tracks and ends the events WorldEvents schedules. Called twice a
## second and after anything that moves the clock.
func update_events() -> void:
	var flags: Dictionary = Campaign.world.flags
	var before := event_objective()
	# Toll Night: announce at dusk, quiet at dawn.
	var tev := WorldEvents.active(data, day(), hour(), "toll_night")
	if not tev.is_empty() and toll_ev.is_empty():
		toll_ev = tev
		hud.toast(str(WorldEvents.INFO.toll_night.start), 3.5)
		Sfx.play_ui(&"toll", -2.0)
	elif tev.is_empty() and not toll_ev.is_empty():
		toll_ev = {}
	# Incursion.
	var iev := WorldEvents.active(data, day(), hour(), "incursion")
	if event_band_ev.is_empty():
		if not iev.is_empty() and not WorldEvents.resolved(flags, iev):
			_start_incursion(iev)
	else:
		var alive := event_band.filter(func(e: Enemy) -> bool: return is_instance_valid(e) and e.is_alive())
		event_band.assign(alive)
		if alive.is_empty():
			_end_event(event_band_ev, true)
			event_band_ev = {}
		elif iev.is_empty() or int(iev.day) != int(event_band_ev.day):
			var engaged := alive.any(func(e: Enemy) -> bool: return not e.is_calm())
			if not engaged:
				for e: Enemy in alive:
					e.queue_free()
				event_band.clear()
				_end_event(event_band_ev, false)
				event_band_ev = {}
	# Starfall.
	var sev := WorldEvents.active(data, day(), hour(), "starfall")
	if event_star_ev.is_empty():
		if not sev.is_empty() and not WorldEvents.resolved(flags, sev):
			_start_starfall(sev)
	elif sev.is_empty() or int(sev.day) != int(event_star_ev.day):
		if is_instance_valid(event_star):
			event_star.queue_free()
		event_star = null
		_end_event(event_star_ev, false)
		event_star_ev = {}
	if event_objective() != before:
		_refresh_objective()


## The HUD line for a running event, or "".
func event_objective() -> String:
	if not event_band_ev.is_empty():
		return str(WorldEvents.INFO.incursion.objective) % [WorldEvents.area_name(event_band_ev.area), event_band.size()]
	if not event_star_ev.is_empty():
		return str(WorldEvents.INFO.starfall.objective) % WorldEvents.area_name(event_star_ev.area)
	return ""


## Area of the running event (for the map), or "".
func event_area() -> String:
	if not event_band_ev.is_empty():
		return str(event_band_ev.area)
	if not event_star_ev.is_empty():
		return str(event_star_ev.area)
	return ""


func _start_incursion(ev: Dictionary) -> void:
	event_band_ev = ev
	var center := builder.area_center(ev.area)
	var r := builder.area_radius(ev.area) * 0.5
	var kinds := ["grunt", "grunt", "brute", "caster", "grunt"] if int(data.chapter) >= 3 else ["grunt", "stalker", "grunt", "caster", "stalker"]
	for k in kinds.size():
		var a := TAU * k / kinds.size()
		var p := center + Vector3(cos(a) * r, 0, sin(a) * r)
		p.y = builder.height_at(p.x, p.z)
		var e := _spawn_enemy(kinds[k], p)
		e.set_meta(&"area", ev.area)
		e.set_meta(&"event", "incursion")
		e.died.connect(_on_enemy_died)
		event_band.append(e)
	hud.toast(str(WorldEvents.INFO.incursion.start) % WorldEvents.area_name(ev.area), 3.5)
	Sfx.play_at(&"boss_roar", builder.area_center(ev.area) + Vector3.UP * 2.0, -2.0, 1.1)


func _start_starfall(ev: Dictionary) -> void:
	event_star_ev = ev
	# On open ground at the island side of the area, clear of whatever
	# landmark stands at its centre.
	var c := builder.area_center(ev.area)
	var inward := Vector2(-c.x, -c.z).normalized()
	var off := inward * (builder.area_radius(ev.area) * 0.5 + 4.0)
	var at := builder.ground(Vector2(c.x, c.z) + off)
	event_star = Interactable.create("Claim the star", 1.8)
	event_star.name = "FallenStar"
	land.add_child(event_star)
	event_star.global_position = at
	var m := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.55
	mesh.height = 1.1
	m.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("fff2c0")
	mat.emission_enabled = true
	mat.emission = Color("ffd27a")
	mat.emission_energy_multiplier = 2.2
	m.material_override = mat
	m.position.y = 0.7
	event_star.add_child(m)
	var light := OmniLight3D.new()
	light.light_color = Color("ffd27a")
	light.light_energy = 2.5
	light.omni_range = 9.0
	light.position.y = 1.5
	event_star.add_child(light)
	for k in 2:
		var p := at + Vector3(3.0 if k == 0 else -3.0, 0, 2.0)
		p.y = builder.height_at(p.x, p.z)
		var e := _spawn_enemy("stalker", p)
		e.set_meta(&"area", ev.area)
		e.died.connect(_on_enemy_died)
	event_star.interacted.connect(func(_p: Player) -> void:
		if event_star_ev.is_empty():
			return
		VFX.burst(self, event_star.global_position + Vector3.UP, Color("ffd27a"), 40, 4.0, 0.8)
		Sfx.play_at(&"pickup", event_star.global_position, 0.0, 0.8)
		event_star.queue_free()
		event_star = null
		_end_event(event_star_ev, true)
		event_star_ev = {}
		_refresh_objective())
	hud.toast(str(WorldEvents.INFO.starfall.start) % WorldEvents.area_name(ev.area), 3.5)
	Sfx.play_ui(&"shard", -4.0)


func _end_event(ev: Dictionary, won: bool) -> void:
	WorldEvents.resolve(Campaign.world.flags, ev)
	var info: Dictionary = WorldEvents.INFO[ev.id]
	hud.toast(str(info.win if won else info.lose), 3.0)
	if won:
		var r: Dictionary = info.reward
		Campaign.add_xp(int(r.xp))
		Campaign.inventory.essence += int(r.essence)
		var it := ItemDB.roll(_loot_rng, int(data.chapter), false, "", str(r.item))
		var stored := Campaign.loot(it)
		if not stored.is_empty():
			hud.toast("%s  %s" % [ItemDB.rarity(str(it.rarity)).name, ItemDB.display_name(stored)], 2.5)
		Sfx.play_ui(&"unlock")
	Campaign.save_to_disk()


# --------------------------------------------------------------------------
# combat feedback (same rules as chapters)

func _wire_combat() -> void:
	var c := player.combat
	c.landed_hit.connect(func(target: Node3D, hit: Hit) -> void:
		var heavy := hit.kind != Hit.Kind.LIGHT or hit.crit
		if Campaign.weapon == "" or hit.kind == Hit.Kind.PULSE:
			VFX.burst(self, hit.point, HIT_COLOR, 20 if heavy else 12, 4.0, 0.35)
			Sfx.play_at(&"hit_heavy" if heavy else &"hit_light", hit.point, 0.0, randf_range(0.92, 1.08))
		rig.add_shake(0.35 if heavy else 0.15)
		hud.combat_overlay.note_damage(target)
		time_fx(0.05, 0.085 if heavy else 0.04))
	c.hurt.connect(func(_h: Hit) -> void:
		rig.add_shake(0.45)
		time_fx(0.25, 0.06))
	c.perfect_dodge.connect(func() -> void:
		hud.toast("Perfect dodge  +energy", 1.2)
		time_fx(0.3, 0.35))
	c.lock_changed.connect(func(t: Node3D) -> void:
		rig.lock_target = t
		hud.combat_overlay.lock_target = t
		hud.btn_lock.active = t != null
		hud.btn_lock.queue_redraw())
	c.downed.connect(_on_player_downed)
	player.blink.blinked.connect(func(from: Vector3, to: Vector3) -> void:
		var up := Vector3.UP * 0.9
		VFX.streak(self, from + up, to + up, Color(0.45, 0.8, 1.0))
		Sfx.play_at(&"blink", to + up))
	player.pulse.pulsed.connect(func(center: Vector3, _n: int) -> void:
		VFX.shockwave(self, center + Vector3.UP * 0.1, HIT_COLOR, Pulse.RADIUS, 0.5)
		Sfx.play_at(&"pulse", center + Vector3.UP)
		rig.add_shake(0.55))


func _on_shake(a: float) -> void:
	rig.add_shake(a)


func _on_level_up(lvl: int) -> void:
	hud.toast("Level %d  ·  +1 skill point (Loadout)" % lvl, 2.5)
	Sfx.play_ui(&"level_up")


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
	add_child(l)
	l.global_position = pos + Vector3(randf_range(-0.3, 0.3), 0.4, randf_range(-0.3, 0.3))
	var tw := l.create_tween()
	tw.tween_property(l, "global_position:y", l.global_position.y + 0.9, 0.7)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.7).set_delay(0.3)
	tw.tween_callback(l.queue_free)


func time_fx(scale: float, seconds: float) -> void:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	if until > _timefx_until:
		_timefx_until = until
		Engine.time_scale = scale


func _on_player_downed() -> void:
	player.input_enabled = false
	hud.release_all()
	Campaign.deaths += 1
	hud.toast("You wake at the shrine", 2.5)
	await get_tree().create_timer(1.8, true, false, true).timeout
	overlay.play(Color(0.3, 0.3, 0.5), 1.2)
	await overlay.midpoint
	director._holders.clear()
	Enemy.time_scale = 1.0
	player.global_position = builder.spawn
	player.velocity = Vector3.ZERO
	player.last_safe_position = builder.spawn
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
	loadout.map_region = region_id
	loadout.map_player = Vector2(player.global_position.x, player.global_position.z)
	loadout.map_facing = Vector2(player.facing.x, player.facing.z)
	loadout.map_event = event_area()
	loadout.map_travel_block = wayfinder.blocked_reason()
	loadout.travel_requested.connect(func(id: String) -> void:
		loadout.closed.emit()
		_resume()
		wayfinder.fast_travel(id))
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
	if Reactions.surface_source == self:
		Reactions.surface_source = null


# --------------------------------------------------------------------------
# per frame

func _process(delta: float) -> void:
	_blend_step(delta)
	if _timefx_until > 0 and Time.get_ticks_msec() >= _timefx_until:
		_timefx_until = 0
		Engine.time_scale = 1.0
	Campaign.play_seconds += delta
	if clock_running and not (_talking and not Net.active()):
		var t := WorldClock.advance(hour(), day(), delta)
		Campaign.world.hour = t.hour
		Campaign.world.day = t.day
		_apply_time()
	if player and hud.minimap.visible:
		hud.minimap.target_area = LoadoutPanel.tracked_area()
		hud.minimap.update_player(Vector2(player.global_position.x, player.global_position.z), Vector2(player.facing.x, player.facing.z))
	if _rain and player:
		_rain.global_position = player.global_position + Vector3.UP * 8.0
	if snowfall and rig and rig.camera:
		snowfall.global_position = rig.camera.global_position + Vector3.UP * 4.0
	var w0 := Weather.wetness
	if storm:
		for vol: float in storm.step(delta):
			Sfx.play_ui(&"thunder", vol - 4.0)
		_lightning.light_energy = storm.flash * 2.4
	if absf(Weather.step(_weather in ["rain", "storm"], delta) - w0) > 0.0 or Engine.get_process_frames() % 30 == 0:
		builder.set_wetness(Weather.wetness)
	_life_tick -= delta
	if _life_tick <= 0.0 and player:
		_life_tick = 0.25
		_update_villagers()
	_event_tick -= delta
	if _event_tick <= 0.0 and player and not _talking:
		_event_tick = 0.5
		if not Net.is_client():
			update_events()
			_update_camps()


func _physics_process(_delta: float) -> void:
	if player == null:
		return
	var a := builder.area_at(player.global_position)
	if a != _area:
		_area = a
		if a != "":
			wayfinder.on_area(a)
			_notify("reach", a, _ctx())
	if not Net.is_client():   # a co-op client draws the host's enemies instead
		_check_colossus()
		_check_minibosses()
	# No Titans among the houses.
	var st: Dictionary = data.settlement
	var pv := Vector2(player.global_position.x, player.global_position.z)
	player.titan.restricted = "Not in the village" if pv.distance_to(st.center) < float(st.radius) + 4.0 else ""
	if vault and vault.inside:
		player.titan.restricted = "Not in the vault"


# --------------------------------------------------------------------------
# screenshot / test hooks

func shot_setup(args: Dictionary) -> void:
	hud.dialogue.visible = false
	player.input_enabled = true
	clock_running = false
	if args.has("weather"):
		weather_override = str(args.weather)
		_apply_time(true)
	if args.has("hour"):
		set_time(float(args.hour))
	if args.has("at"):
		var p: PackedStringArray = (args["at"] as String).split(",")
		player.global_position = builder.ground(Vector2(float(p[0]), float(p[1]))) + Vector3.UP * 0.2
	if args.has("swim"):
		# afloat at the sea surface (P1)
		player.global_position.y = RegionBuilder.SEA_LEVEL - PlayerTraversal.FLOAT_DEPTH
	if args.has("dive"):
		# under the sea, `dive` metres down (P1)
		player.global_position.y = RegionBuilder.SEA_LEVEL - float(args.dive)
		player.traversal.diving = true
		player.set_physics_process(false)   # hold the diver still for the shot
	if args.has("yaw"):
		rig.yaw = deg_to_rad(float(args["yaw"]))
	if args.has("pitch"):
		rig.pitch = float(args["pitch"])
	if args.has("face"):
		# which way the player faces, in the same degrees as --yaw
		var fa := deg_to_rad(float(args["face"]))
		player.facing = Vector3(-sin(fa), 0, -cos(fa))
	if args.has("gear"):
		await _shot_gear(str(args.gear))
	if args.has("fire") and elements:
		# a grass fire lit ahead of the player, `fire` seconds old
		var ahead := player.global_position - Vector3(sin(rig.yaw), 0, cos(rig.yaw)) * 9.0
		Elements.ignite_at(ahead, 3.0)
		for i in int(float(args.fire) / Elements.TICK):
			elements.step(Elements.TICK)
	if args.has("douse") and elements:
		# water poured on the ground ahead (crusts lava, puts out fire)
		var spot := player.global_position - Vector3(sin(rig.yaw), 0, cos(rig.yaw)) * float(args.douse)
		Elements.douse_at(spot, 4.0)
		elements.step(Elements.TICK)
		elements._upload()
	if args.has("physics"):
		await _shot_physics(str(args.physics))
	if args.has("vault") and vault:
		vault.shot(str(args.vault))
	if args.has("downed"):
		# the death fall, held (the scene's revive is not run)
		player.dead = true
		player.animator.play_death()
	if args.has("bestiary"):
		for id: String in ["grunt", "brute", "caster", "talos", "humbaba", "hollow_hound"]:
			Campaign.record_kill(id)
		_toggle_pause()
		pause_menu._open_bestiary()
		await get_tree().process_frame
		(pause_menu.bestiary.rows["brute"] as Button).pressed.emit()
	if args.has("event"):
		# Jump to the first day that has this event, start it, stand near it.
		for d in range(1, 200):
			var hit := false
			for ev: Dictionary in WorldEvents.schedule(data, d):
				if ev.id == str(args.event):
					set_time(float(ev.start) + (1.0 if ev.id != "incursion" else 0.3), d)
					hit = true
			if hit:
				break
		update_events()
		var a := event_area()
		if a != "":
			var c := builder.area_center(a)
			player.global_position = builder.ground(Vector2(c.x, c.z + 9.0)) + Vector3.UP * 0.3
			rig.yaw = 0.0
		for e: Enemy in event_band:
			e.aggro_range = 0.0
	if args.has("guard"):
		# A hollow 3 m ahead of the camera's view, guard raised (milestone D).
		var fwd := Vector3(-sin(rig.yaw), 0, -cos(rig.yaw))
		var side := Vector3(fwd.z, 0, -fwd.x)
		var at := player.global_position + fwd * 2.6 + side * 1.6
		var g := _spawn_enemy("grunt", builder.ground(Vector2(at.x, at.z)))
		g.aggro_range = 0.0
		await get_tree().physics_frame
		g.facing = -fwd
		g._start_guard()
	if args.has("loadout_tab"):
		Campaign.titans.assign(["stone"])
		Campaign.quests.start("q_talos_gate")
		Campaign.quests.start("q_lost_flock")
		_toggle_pause()
		_open_loadout()
		await get_tree().process_frame
		for i in loadout._tabs.get_tab_count():
			if str(loadout._tabs.get_child(i).name).to_lower() == str(args.loadout_tab):
				loadout._tabs.current_tab = i
	if args.has("colossus"):
		Campaign.titans.assign(["stone"])
		var b := spawn_colossus()
		b.state = Enemy.State.IDLE
		b.aggro_range = 0.0      # posed for the shot, not fighting
	if args.has("titan"):
		Campaign.titans.assign(["stone"])
		hud._layout()
		player.stats.add_energy(player.stats.max_energy)
		for i in 40:
			await get_tree().physics_frame
			if player.is_on_floor():
				break
		if not player.titan.activate():
			push_warning("shot: Titan refused: " + player.titan.activation_error())
		# The software renderer runs many physics ticks per drawn frame:
		# keep the form standing for the picture.
		player.titan.time_left = 600.0
	rig.snap()


## Screenshot set-ups for the physics-driven world (stage 8):
##  grass   the player standing in a patch of tall grass, which parts
##  blast   the same patch flattened by a blast in front of the player
##  props   a stack of crates and a barrel, one crate just smashed
##  prints  footprints left walking along the beach
## The grass patch is added for the shot (the same Foliage meshes and
## shader the island uses), so the effect is seen up close.
## Screenshots of the land's gear (RegionGear): "car" stands back to look
## at the parked car and its crate; "drive" is under way at the wheel;
## "shoot" holds the sidearm, just fired at a foe ahead.
func _shot_gear(mode: String) -> void:
	for i in 400:
		if gear and gear.car:
			break
		await get_tree().physics_frame
	if gear == null or gear.car == null:
		return
	var car := gear.car
	for i in 40:
		await get_tree().physics_frame
	var look := func(from: Vector3, at: Vector3) -> void:
		var d := at - from
		var fa := atan2(-d.x, -d.z)
		player.facing = Vector3(-sin(fa), 0, -cos(fa))
		rig.yaw = fa
	match mode:
		"car":
			var at := car.global_transform * Vector3(-5.5, 0, 5.5)
			player.teleport_to(builder.ground(Vector2(at.x, at.z)) + Vector3.UP * 0.1)
			look.call(player.global_position, car.global_position + (gear.crate.global_position - car.global_position) * 0.4 if gear.crate else car.global_position)
		"seated":
			# The driver in the parked car, seen from ahead and to the left.
			var at := car.global_transform * Vector3(-2.0, 0, -0.2)
			player.teleport_to(builder.ground(Vector2(at.x, at.z)) + Vector3.UP * 0.1)
			await get_tree().physics_frame
			player.enter_vehicle(car)
			var d := car.global_basis.z.rotated(Vector3.UP, deg_to_rad(-40.0))
			for i in 30:
				await get_tree().physics_frame
				rig.yaw = atan2(-d.x, -d.z)
				rig.pitch = -10.0
		"drive":
			var at := car.global_transform * Vector3(-2.0, 0, -0.2)
			player.teleport_to(builder.ground(Vector2(at.x, at.z)) + Vector3.UP * 0.1)
			await get_tree().physics_frame
			player.enter_vehicle(car)
			player.move_override = Vector2(-0.25, -1)
			for i in 75:
				await get_tree().physics_frame
				rig.yaw = atan2(car.global_basis.z.x, car.global_basis.z.z)
			player.move_override = Vector2(0, -0.6)
		"shoot":
			Equipment.grant(Campaign.world.flags, "sidearm")
			Settings.set_value("ui/touch_controls", "on", false)
			hud._layout()
			# Stand in the car's clear lane, which the placer checked is
			# open for 20 m, and face down it at a held grunt.
			var at := car.global_transform * Vector3(0, 0, -4.0)
			player.teleport_to(builder.ground(Vector2(at.x, at.z)) + Vector3.UP * 0.1)
			var fwd := -car.global_basis.z
			fwd.y = 0
			var foe := player.global_position + fwd.normalized() * 10.0
			var e := _spawn_enemy("grunt", builder.ground(Vector2(foe.x, foe.z)))
			e.status["root"] = 99.0
			look.call(player.global_position, e.global_position)
			for i in 10:
				await get_tree().physics_frame
			player.firearm.shoot()
			for i in 6:
				await get_tree().physics_frame
			player.firearm.shoot()


func _shot_physics(mode: String) -> void:
	match mode:
		"grass", "blast":
			# A dense patch of the island's own grass tufts at their usual
			# size; the player stands at its edge looking in. The two shots
			# differ only by the blast at the patch centre.
			var c2 := _shot_open_spot()
			var c := builder.ground(c2)
			var f := Vector3(player.facing.x, 0.0, player.facing.z).normalized()
			player.global_position = builder.ground(c2 - Vector2(f.x, f.z) * 3.4) + Vector3.UP * 0.1
			var xf: Array[Transform3D] = []
			var rng := RandomNumberGenerator.new()
			rng.seed = 5
			for i in 1100:
				var p := c2 + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * 3.0
				xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.4, 0.6)), builder.ground(p)))
			Foliage.set_wind(0.2)
			Foliage.scatter(self, "Grass_Common_Short", xf, Color(1, 1, 1), 32.0, 0.0, false)
			rig.yaw = atan2(-f.x, -f.z)
			rig.pitch = -32.0   # degrees
			for i in 4:
				await get_tree().physics_frame
			if mode == "blast":
				Reactions.blast(c, 3.2, 0.0, 30.0)   # held for the shot
		"props":
			for i in 30:   # placement waits a physics frame after load
				if not props.is_empty():
					break
				await get_tree().physics_frame
			if props.is_empty():
				return
			var pr: PhysicsProp = props[0]
			var to := pr.global_position
			player.global_position = builder.ground(Vector2(to.x + 3.2, to.z + 1.2)) + Vector3.UP * 0.2
			var d := (to - player.global_position)
			player.facing = Vector3(d.x, 0, d.z).normalized()
			rig.yaw = atan2(-d.x, -d.z) + 0.35
			for i in 10:
				await get_tree().physics_frame
			# a crate in front of the player, smashed just before the shot
			var right := player.facing.cross(Vector3.UP).normalized()
			var victim := _add_prop("crate", builder.ground(Vector2(player.global_position.x, player.global_position.z)
				+ Vector2(player.facing.x + right.x * 0.5, player.facing.z + right.z * 0.5) * 1.9), 0.3)
			for i in 12:
				await get_tree().physics_frame
			for i in 3:
				victim.take_hit(Hit.make(15.0, Hit.Kind.HEAVY, player, (victim.global_position - player.global_position).normalized() * 6.0))
		"creatures":
			# the three creatures side on in front of the player, heads to
			# the right of the screen: a wolf galloping, the eagle low, a
			# piranha leaping (each held in its pose for the shot)
			for c: Creature in creatures:
				c.queue_free()
			creatures.clear()
			var c2 := _shot_open_spot()
			var f3 := Vector3(player.facing.x, 0.0, player.facing.z).normalized()
			player.global_position = builder.ground(c2 - Vector2(f3.x, f3.z) * 4.5) + Vector3.UP * 0.1
			rig.yaw = atan2(-f3.x, -f3.z)
			rig.pitch = -8.0
			player.visible = false
			for i in 40:   # let the camera settle behind the player
				await get_tree().process_frame
			var cam := get_viewport().get_camera_3d()
			var right := cam.global_basis.x
			right.y = 0.0
			right = right.normalized()
			var fwd := -cam.global_basis.z
			fwd.y = 0.0
			fwd = fwd.normalized()
			var o := cam.global_position
			var at := func(k_fwd: float, k_right: float) -> Vector3:
				var q := o + fwd * k_fwd + right * k_right
				return builder.ground(Vector2(q.x, q.z))
			var w := _add_creature("ash_wolf", at.call(6.0, -1.6))
			var e := _add_creature("storm_eagle", at.call(7.5, 0.6) + Vector3.UP * 2.4)
			var f := _add_creature("reef_piranha", at.call(5.0, 1.9) + Vector3.UP * 0.7)
			for i in 3:
				await get_tree().physics_frame
			for c: Creature in [w, e, f]:
				c.set_physics_process(false)
				c._yaw = atan2(right.x, right.z)
			w._play("run")
			e._play("move")
			f._pitch = -0.3
			for c: Creature in [w, e, f]:
				c._pose(0.0)
			for i in 6:
				await get_tree().physics_frame
		"prints":
			Weather.set_wetness(0.0)
			var beach := _shot_beach()        # [start, walking direction]
			var t: Vector2 = beach[1]
			player.global_position = builder.ground(beach[0]) + Vector3.UP * 0.1
			for i in 150:
				var d := Vector3(t.x, 0.0, t.y).rotated(Vector3.UP, -player.camera_yaw)
				player.move_override = Vector2(d.x, d.z)
				await get_tree().physics_frame
			player.move_override = Vector2.ZERO
			for i in 10:
				await get_tree().physics_frame
			player.move_override = Vector2.INF
			# look back along the trail
			rig.yaw = atan2(t.x, t.y)
			rig.pitch = -35.0   # degrees


## A flat, open, unburned spot off the paths (screenshots).
func _shot_open_spot() -> Vector2:
	for i in 200:
		var a := i * 2.4
		var p := Vector2(cos(a), sin(a)) * (24.0 + (i % 16))
		if builder.is_burned(p) or builder.sand_weight(p.x, p.y) > 0.1 or builder.path_distance(p) < 6.0:
			continue
		if _prop_spot_ok(p, false):
			return p
	return Vector2(builder.spawn.x, builder.spawn.z)


## A stretch of beach at least 8 m long (screenshots): [start, direction].
func _shot_beach() -> Array:
	for i in 180:
		var a := i * TAU / 180.0
		for r: float in [44.0, 48.0, 52.0, 56.0]:
			var p := Vector2(cos(a), sin(a)) * r
			var t := Vector2(-sin(a), cos(a))
			var ok := true
			for k in 9:
				var q := p + t * k
				if builder.ground_kind(builder.ground(q), 0.0) != &"sand" or builder.height_at(q.x, q.y) < 0.4:
					ok = false
					break
			if ok:
				return [p, t]
	return [Vector2(builder.spawn.x, builder.spawn.z), Vector2(0, -1)]
