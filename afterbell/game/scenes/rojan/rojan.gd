class_name Rojan
extends Node3D
## The Rojan map, a mode of its own (title screen: Rojan): one 4 x 4 km
## stretch of mountain country with Peshmerga ground in the south-west, the
## Varn Militia (fictional) in the mountains to the north-east, contested
## ground between and hunting grounds to the south-east.
##
## Stage 1 (docs/ROJAN.md): the land itself, streamed in chunks, with
## photo-scanned rocks and plants, roads between the places, the Peshmerga
## Forward Base with a car, and a message when you cross into another
## side's ground.
##
## Stage 2: soldiers (RojanForces): Varn Militia squads, snipers on the
## ridge and in the stronghold, Peshmerga at their own posts, at four bot
## levels; the player carries a scoped bolt-action rifle. Animals, hunting
## and PvP come in later stages.
##
## The old mythology game is retired (owner, 2026-12-27): nothing leads to it.

## How far the loading bar is once each part stands.
const STEPS := {"terrain": 0.3, "forces": 0.35, "settlements": 0.8, "river": 0.81, "scatter": 0.86,
	"grass": 0.87, "trees": 0.93, "base": 0.94, "wildlife": 0.97}
const SCENE_PATH := "res://scenes/rojan/rojan.tscn"
const TEX := "res://assets/rojan/textures/%s/%s_%s_1k.jpg"
## shader layer -> Poly Haven texture
const LAYERS := {
	"meadow": "rocky_terrain_02", "dry": "sparse_grass", "high": "withered_grass",
	"bare": "dry_ground_rocks", "cliff": "cliff_side", "snow": "snow_02", "road": "stony_dirt_path",
	"litter": "dry_decay_leaves", "yard": "dirt_floor",
}
## layers read for colour only
const COLOUR_ONLY := ["high", "snow", "litter", "yard"]
const SPAWN := "peshmerga_base"
## Where each side starts and wakes (Stage 4: in co-op a player can take
## the Varn Militia's side).
const HOMES := {"peshmerga": "peshmerga_base", "militia": "militia_stronghold"}
const CAMERA_FAR := 6000.0
## The sky: a Poly Haven photo (CC0, assets/rojan/sky/SOURCE.txt). Its sun
## stands at SKY_SUN_ELEVATION degrees, SKY_SUN_U of the way across it.
const SKY_HDR := "res://assets/rojan/sky/kloofendal_38d_partly_cloudy_puresky_2k.hdr"
const SKY_SUN_ELEVATION := 38.0
const SKY_SUN_U := 0.6
const SKY_ENERGY := 1.0
## The land's fine slope, mountain shadows and open sky, baked for one
## terrain (tools/assets/build_relief.py).
const RELIEF := "res://assets/rojan/relief/relief.png"
const RELIEF_SEED := 4096

var terrain: RojanTerrain
var chunks: RojanChunks
var scatter: RojanScatter
var crags: RojanCrags
var grass: RojanGrass
var trees: RojanTrees
var near_trees: RojanNearTrees
var ambience: RojanAmbience
var _dust_step := 0
var player: Player
var rig: CameraRig
var hud: HUD
var fishing: RojanFishing
var guide: RojanGuide        ## tells of each place that is come to
var atlas: RojanAtlas        ## the player's map: marks, what is seen, the way to the goal
var rides: RojanRides
var car: Car
var base_props: Node3D
var side := ""
var pause_menu: PauseMenu
var _held := false               ## the pause menu took the controls (co-op)
var perf_test: RojanPerfTest
var _sun: DirectionalLight3D
var _env: Environment
var look: RojanLook
var _rain: GPUParticles3D
var _snow: GPUParticles3D
var snow := RojanSnow.new()   # what lies of it on the land
var _terrain_mat: ShaderMaterial
## The season's values on the land now (S2, Season.land), for tests too.
var land_now := {}
## Time of day and weather (S1): the host advances the clock, everyone reads
## it, and the weather follows from it (WorldSky). The sun's direction stays
## the photographed one; the clock changes its strength and colour.
const CLOCK_SEED := 7
var weather_override := ""       # screenshots and tests
var _weather := ""
var _applied_h := -1.0
var _phase := ""
var _shot_camera: Camera3D       # screenshots: the streamers follow it
var forces: RojanForces
var wildlife: RojanWildlife
var flocks: RojanFlocks
var settlements: RojanSettlements
var river: RojanRiver
var minimap: RojanMinimap
var scope_view: RojanScope
var _down := false
## The side this player fights for: Peshmerga alone; in co-op, the one
## chosen in the co-op menu (Net.profile.side).
var my_side := "peshmerga"
var net: RojanNet
## People and missions (RojanMission); in co-op the host keeps them.
var mission: RojanMission
var grenades: RojanGrenades
var recover: RojanRecover    ## alone only
var hosts: RojanHosts
var commander: RojanCommander    ## alone only: what people think of the player
var glasses: RojanGlasses   ## alone only: binoculars, and what is watched
var pace: FramePace         ## keeps a phone from running hot
var tracks: RojanTracks      ## alone only: signs on the ground, and the wind
var pack: RojanPack          ## what is carried; empty of supplies in co-op and in the story
var market: RojanMarket     ## alone, not in the story: money, buying and selling
var indoors: RojanIndoors    ## sitting and lying down, in any house and on the ground
var saga: RojanSaga          ## the owner's story is played (SagaSave.on); most of the rest is not there then
var film: RojanFilm          ## alone only: a chapter's opening and closing
var land: Homestead          ## the Peshmerga's own ground; in co-op the host's
var race: RojanRace
var saver: RojanSave
var _objective_t := 0.0
var community := ""          ## the civilian place we are in, if any
## How long each step of building the map took, in ms (S7, B9): read by
## tests and `tools/screenshot.sh --perf`; nothing acts on it.
var load_ms := {}
var _look: Camera3D           ## only while loading
var building := false         ## true until the whole map stands (SceneLoader waits)
var progress := 0.0           ## how much of it does, 0..1
var _lap_at := 0


func _ready() -> void:
	building = true
	LoadPacer.build_for(self)
	if LoadPacer.on:
		# nothing moves on a half-built map
		process_mode = Node.PROCESS_MODE_DISABLED
	_lap_at = Time.get_ticks_usec()
	# read meshes and models on worker threads while the terrain builds (S7)
	RojanPreload.start(FieldClothes.files() + FaceKit.files(PersonLook.read(Net.profile.person)) + GunModels.files() + RojanSettlements.PRELOAD + RojanDoorstep.paths() + RojanLandmarks.paths() + RojanCrags.paths() + RojanBystander.files() + RojanScatter.all_paths()
		+ RojanAnimal.model_paths() + HerdBody.files() + RojanRides.files() + Offroader.files() + [RojanWildlife.EAGLE])
	terrain = RojanTerrain.new()
	_make_sky()
	await LoadPacer.breathe()

	my_side = Net.side_of(Net.my_id()) if Net.active() else "peshmerga"
	var start := terrain.place_point(home())
	# a saved game starts where it was left
	var saved := RojanSave.read() if RojanSave.on and RojanSave.resume and not Net.active() else {}
	if RojanSave.on and not Net.active():
		saver = RojanSave.new().setup(self)
	if not saved.is_empty():
		Campaign.world.hour = saved.hour
		Campaign.world.day = saved.day
		start = RojanSave.standing(saved, terrain)
	var told := SagaSave.opening() if SagaSave.on else {}
	if not told.is_empty():
		start = terrain.ground(told.at if told.at != Vector2.INF else SagaRules.spot(RojanSaga.HOME))
	_terrain_mat = terrain_material(terrain)
	chunks = RojanChunks.new().setup(terrain, _terrain_mat)
	add_child(chunks)
	if LoadPacer.on:
		_lookout(start)
		chunks.ask_for_all(start)
	await chunks.build_all_now(start)
	await _step("terrain")

	if LoadPacer.on:
		await RojanPreload.ready(FieldClothes.files())   # never stand waiting for a file
	await FieldClothes.prewarm(["peshmerga", "militia", "villager"])
	var me := PersonLook.read(Net.profile.person)
	if not me.plain():
		CharacterModel.prewarm(my_side, str(Net.profile.outfit), "", me)
	forces = RojanForces.new()
	forces.name = "Forces"
	add_child(forces)
	await forces.build(terrain)
	await _step("forces")

	if LoadPacer.on:
		var files := maxi(1, RojanPreload.left())
		await RojanPreload.ready([], func(left: int) -> void: _within("forces", 0.2 * (1.0 - float(left) / files)))
	_lap("models")
	settlements = RojanSettlements.new()
	settlements.name = "Settlements"
	add_child(settlements)
	settlements.progressed.connect(func(part: float) -> void: _within("forces", 0.2 + 0.8 * part))
	await settlements.build(terrain, forces)
	forces.open_doors(settlements.buildings)
	await _step("settlements")

	river = RojanRiver.new()
	river.name = "River"
	add_child(river)
	river.build(terrain)
	await _step("river")

	scatter = RojanScatter.new().setup(terrain)
	scatter.keep_clear = settlements.clear
	add_child(scatter)
	await scatter.build_all_now(start)
	crags = RojanCrags.new().setup(terrain)
	add_child(crags)
	await crags.build_all_now(start)
	await _step("scatter")

	grass = RojanGrass.new().setup(terrain)
	grass.keep_clear = settlements.clear
	add_child(grass)
	await grass.build_all_now(start)
	await _step("grass")
	trees = RojanTrees.new().setup(terrain)
	trees.keep_clear = settlements.clear
	add_child(trees)
	await trees.build_all_now(start)
	near_trees = RojanNearTrees.new().setup()
	add_child(near_trees)
	await _step("trees")
	ambience = RojanAmbience.new().setup(terrain, trees)
	ambience.name = "Ambience"
	add_child(ambience)
	Reactions.surface_source = self   # prints in mud and snow (S6)

	base_props = Node3D.new()
	base_props.name = "BaseProps"
	add_child(base_props)
	_dress_base()
	await _step("base")

	wildlife = RojanWildlife.new()
	wildlife.name = "Wildlife"
	add_child(wildlife)
	await wildlife.build(terrain)
	flocks = RojanFlocks.new()
	flocks.name = "Flocks"
	add_child(flocks)
	var sown := PackedVector2Array()
	for n: Node in settlements.find_children("Fields*", "", true, false):
		for field: Array in n.get_meta("fields", []):
			sown.append(field[0])
	await flocks.build(terrain, sown)
	await _step("wildlife")

	player = Player.new()
	player.name = "Player"
	player.outfit = my_side
	player.outfit_look = str(Net.profile.outfit)   # the look picked in the fitting room
	player.person = str(Net.profile.person)
	if not told.is_empty():
		SagaRules.dress(player, told.state)
	player.add_to_group("player")
	player.team = RojanSoldier.TEAMS[my_side]
	player.add_to_group(RojanSoldier.FIGHTERS)
	add_child(player)
	RojanHouse.light_people(player.model)
	var at := start + Vector3(0, 0.3, 18.0)
	at.y = terrain.height(at.x, at.z) + 0.3
	if not saved.is_empty() or not told.is_empty():
		at = start
	player.global_position = at
	player.facing = Vector3(0, 0, -1)
	player.last_safe_position = at

	rig = CameraRig.new()
	rig.name = "CameraRig"
	add_child(rig)
	rig.set_target(player)
	rig.snap()
	rig.camera.far = CAMERA_FAR

	hud = HUD.new()
	hud.face_outfit = player.outfit
	hud.face_look = player.outfit_look
	hud.face_person = player.person
	add_child(hud)
	hud.look_drag.connect(rig.add_look_drag)
	hud.pause_pressed.connect(_toggle_pause)
	hud.sprint_toggled.connect(func(on: bool) -> void: player.sprint_toggled = on)
	hud.combat_overlay.camera = rig.camera
	minimap = hud.minimap.setup(terrain)
	hud.show_minimap()
	minimap.asked.connect(open_map)
	var compass := (HudParts.make("compass") as CompassStrip).setup(self)
	minimap.get_parent().add_child(compass)
	hud.director.adopt("compass", compass)
	_update_objective()
	player.respawned.connect(func() -> void: rig.snap())
	player.stepped.connect(_on_stepped)
	if told.is_empty():
		player.firearm.equip("rifle")
		player.firearm.granted = true
	player.firearm.gun_first = true
	rig.shoulder = 0.55
	rig.walk_near = 0.72
	rig.walk_lift = 0.12
	rig.may_be_first = true
	hud.show_view_button()
	if told.is_empty():
		minimap.get_parent().add_child(HoldChip.new().setup(hud, player.firearm))
	hud.set_armed(true, true)
	hud.weapon_card.set_gun(player.firearm.gun.id)
	Events.camera_shake_requested.connect(rig.add_shake)
	player.firearm.swapped.connect(func(id: String) -> void:
		hud.set_armed(true, player.firearm.has_scope())
		hud.weapon_card.set_gun(id)
		hud.toast(str(Firearm.KINDS[id].name), 1.2))
	grenades = RojanGrenades.new().setup(player)
	add_child(grenades)
	grenades.changed.connect(hud.set_grenades)
	hud.set_grenades(grenades.left)
	player.low.changed.connect(hud.set_low)
	scope_view = RojanScope.new()
	scope_view.firearm = player.firearm
	add_child(scope_view)
	add_child(RojanAim.new().setup(player, rig.camera, grenades))
	player.combat.downed.connect(_on_player_downed)
	forces.place_cleared.connect(func(id: String) -> void:
		hud.toast("%s cleared" % RojanForces.place_of(id).name, 3.0)
		_update_objective())
	forces.soldier_fell.connect(func(_s: RojanSoldier) -> void: _update_objective())
	wildlife.tally_changed.connect(_update_objective)
	wildlife.lodge.interacted.connect(func(_p: Node) -> void:
		hud.toast("Handed in. %d head of game at the lodge." % wildlife.delivered_count(), 3.0))
	for a in wildlife.animals:
		a.taken.connect(func(an: RojanAnimal, _by: Node3D) -> void:
			hud.toast(("Took the %s." if Demo.on() else "Took the %s. Hand it in at the Hunting Lodge.") % an.display_name().to_lower(), 2.6))
	Events.pause_requested.connect(_toggle_pause)

	_park_car(terrain.place_point(home()))
	rides = RojanRides.new().setup(self)
	add_child(rides)
	rides.bring(terrain.place_point(home()))
	fishing = RojanFishing.new().setup(self)
	add_child(fishing)
	if not Net.active():
		recover = RojanRecover.new().setup(player)
		add_child(recover)
	pack = RojanPack.new().setup(self)
	add_child(pack)
	mission = RojanMission.new().setup(self)
	add_child(mission)
	mission.changed.connect(_update_objective)
	if mission.playing():
		hosts = RojanHosts.new().setup(self)
		add_child(hosts)
		hosts.changed.connect(_update_objective)
		land = Homestead.new().setup(self)
		add_child(land)
		race = RojanRace.new().setup(self)
		add_child(race)
		if not Net.active():
			market = RojanMarket.new().setup(self)
			add_child(market)
			if RojanSave.on:     # a visit that is not saved (pictures, tests) carries every gun
				player.firearm.carried = market.purse.guns
			commander = RojanCommander.new().setup(self)
			add_child(commander)
			tracks = RojanTracks.new().setup(self)
			add_child(tracks)
			minimap.get_parent().add_child(TrackCard.new().setup(tracks))
			hud.show_track_button().pressed.connect(tracks.toggle)
			glasses = RojanGlasses.new().setup(self)
			add_child(glasses)
			hud.show_glasses_button().pressed.connect(glasses.press)
			film = RojanFilm.new().setup(self)
			add_child(film)
	Events.settings_changed.connect(func() -> void: _applied_h = -1.0)     # the air may have been changed
	add_child(RojanLamps.new().setup(self))
	add_child(RojanLens.new().setup(self))
	add_child(RojanDrift.new().setup(self))
	pace = FramePace.new()
	add_child(pace)
	indoors = RojanIndoors.new().setup(self)
	add_child(indoors)
	hud.show_sit_button()
	atlas = RojanAtlas.new().setup(self)
	add_child(atlas)
	minimap.get_parent().add_child((HudParts.make("way") as WayMarker).setup(self))
	if saver:
		_start_saving(saved)
	if not told.is_empty():
		saga = RojanSaga.new().setup(self)
		add_child(saga)
		saga.changed.connect(_update_objective)
	guide = RojanGuide.new().setup(self)
	add_child(guide)
	if Demo.on():
		add_child(DemoGuard.new().setup(self))
	_update_objective()
	chunks.focus = player
	scatter.focus = player
	crags.focus = player
	grass.focus = player
	add_child(GroundBend.new().setup(player))
	# before anything below that is put off to the next frame: it counts on the map being
	# at work by then, and until `building` ends no body is in the physics world
	if _look:
		await RojanFirstSight.show_all(self, _look)
	# the scope's tip is said once here, not kept on the objective card
	var how := "Hold FIRE to shoot, the target button is the scope, the arrows change gun" if Settings.touch_controls_visible() \
			else "Left mouse fires, right mouse scopes, %s reloads, %s throws a grenade, 1 to 7 or the wheel change gun" \
			% [KeyBinds.word(InputActions.RELOAD), KeyBinds.word(InputActions.GRENADE)]
	if saga:
		pass                    # its chapter card says hello
	elif RojanSave.on and RojanSave.resume and saved.is_empty() and not Net.active():
		hud.toast("The saved game could not be read. Starting fresh; the file is kept aside", 6.0)
	else:
		var hello := "%s\n%s" % ["Welcome back" if not saved.is_empty() else str(RojanTerrain.PLACES[home()].name), how]
		hud.toast(hello, 6.0)
		if film and RojanFilm.on and saved.is_empty():
			film.over.connect(func() -> void: hud.toast(hello, 6.0), CONNECT_ONE_SHOT)
	free_mouse(false)
	_man_towers.call_deferred()
	if Net.active():
		net = RojanNet.new()
		net.setup(self)
		add_child(net)
	RojanPreload.finish()
	_lap("player_hud_net")
	if _look:
		LoadPacer.unwatch()
		_look.queue_free()
		rig.camera.make_current()
	progress = 1.0
	building = false
	process_mode = Node.PROCESS_MODE_INHERIT
	if saga:
		saga.go_on(told)
	elif film and RojanFilm.on and saved.is_empty():
		film.play(RojanChapter.OPENING)


## A camera behind the loading screen while the map goes up. The graphics
## driver prepares each new material when it is first drawn; seen only at
## the end, they all came at once and held the game for seconds (B19).
func _lookout(at: Vector3) -> void:
	_look = Camera3D.new()
	_look.name = "Lookout"
	_look.far = CAMERA_FAR
	add_child(_look)
	_look.position = at + Vector3(0, 6, 40)
	_look.make_current()
	LoadPacer.watch()


## A part of the map is done: its time, how far the loading bar is, and a
## frame back to the game when one is due.
func _step(step: String) -> void:
	_lap(step)
	progress = STEPS.get(step, progress)
	await LoadPacer.look()
	_lap_at = Time.get_ticks_usec()


## Moves the loading bar `part` (0..1) of the way from the end of `after` to
## the end of the settlements, the longest wait: it must not look stuck.
func _within(after: String, part: float) -> void:
	progress = maxf(progress, lerpf(STEPS[after], STEPS.settlements, clampf(part, 0.0, 1.0)))


## Records the time since the last lap under `step` (load_ms).
func _lap(step: String) -> void:
	var now := Time.get_ticks_usec()
	load_ms[step] = float(now - _lap_at) / 1000.0
	_lap_at = now


## The stronghold's snipers climb the fort's towers once its walls are in
## the physics world.
func home() -> String:
	return HOMES.get(my_side, SPAWN)


func _man_towers() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	settlements.man_towers()


func _exit_tree() -> void:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_viewport().mesh_lod_threshold = 1.0
	if building:
		LoadPacer.unwatch()   # left while loading
	# the map's ground goes with it, unless another map has taken its place
	if RojanSoldier.terrain == terrain:
		RojanSoldier.terrain = null
	if RojanAnimal.terrain == terrain:
		RojanAnimal.terrain = null
	if Reactions.surface_source == self:
		Reactions.surface_source = null
	if Events.pause_requested.is_connected(_toggle_pause):
		Events.pause_requested.disconnect(_toggle_pause)


func _process(delta: float) -> void:
	# the host keeps the clock; a client has it from the host's messages
	if not Net.active() or Net.is_host():
		var t := WorldClock.advance(float(Campaign.world.hour), int(Campaign.world.day), delta)
		Campaign.world.hour = t.hour
		Campaign.world.day = t.day
	snow.step(delta, Season.name_of(int(Campaign.world.day)), WorldSky.is_rainy(_weather))
	Weather.step(WorldSky.is_rainy(_weather) and str(land_now.get("name", "")) != "winter", delta)
	_apply_time(delta)
	if player == null:
		return
	# rain falls round whatever camera is looking (the player's, a car's, a shot's)
	var cam := get_viewport().get_camera_3d()
	if _rain and cam:
		_rain.global_position = cam.global_position + Vector3.UP * 8.0
		_snow.global_position = cam.global_position + Vector3.UP * 4.0
		# rain or snow: snow in winter, and high up near the snow line (S2)
		var wet := WorldSky.is_rainy(_weather)
		var as_snow := wet and Season.falls_as_snow(str(land_now.get("name", "spring")),
			cam.global_position.y, float(land_now.get("snow_line", 820.0)))
		if _rain.emitting != (wet and not as_snow):
			_rain.emitting = wet and not as_snow
		if _snow.emitting != as_snow:
			_snow.emitting = as_snow
	# the streamers follow whatever the player moves in
	var mover: Node3D = player.vehicle if player.vehicle else player
	chunks.focus = _shot_camera if _shot_camera else mover
	chunks.held = null if player.vehicle else player
	scatter.focus = chunks.focus
	crags.focus = chunks.focus
	grass.focus = chunks.focus
	trees.focus = chunks.focus
	near_trees.focus = chunks.focus
	ambience.listener = mover
	forces.focus = chunks.focus
	wildlife.focus = chunks.focus
	flocks.focus = chunks.focus
	var p := Vector2(mover.global_position.x, mover.global_position.z)
	var fwd := -mover.global_transform.basis.z
	minimap.update_player(p, Vector2(fwd.x, fwd.z))
	_objective_t -= delta
	if _objective_t <= 0.0:
		_objective_t = 1.0
		_update_objective()   # the distance left
		_greet(RojanRegions.at(p))
	var s := terrain.side_at(p)
	if s != side:
		if side != "":
			hud.toast("Entering %s" % RojanTerrain.SIDES[s].name, 2.4)
		side = s
	# never off the map: the walling peaks should stop you, this is the net
	if mover.global_position.y < -50.0 or not terrain.inside(p):
		if mover == player:
			player.teleport_to(player.last_safe_position)


## The ground's material: the six Poly Haven layers and the road mask.
static func terrain_material(t: RojanTerrain) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://world/rojan/rojan_terrain%s.gdshader" % ("_phone" if Settings.as_phone else ""))
	m.set_shader_parameter("noise_map", load(RojanGrass.NOISE))
	m.set_shader_parameter("turf_map", load("res://assets/rojan/textures/turf/turf.png"))
	for layer: String in LAYERS:
		var asset: String = LAYERS[layer]
		m.set_shader_parameter(layer + "_alb", load(TEX % [asset, asset, "diff"]))
		if not layer in COLOUR_ONLY:
			m.set_shader_parameter(layer + "_nor", load(TEX % [asset, asset, "nor_gl"]))
	RojanBeds.dress(m)
	m.set_shader_parameter("road_mask", t.road_mask())
	var trails := RojanTrails.mask()
	m.set_shader_parameter("trail_mask", trails[0])
	var tr: Rect2 = trails[1]
	m.set_shader_parameter("trail_rect", Vector4(tr.position.x, tr.position.y, tr.size.x, tr.size.y))
	RojanForest.plan(t)
	m.set_shader_parameter("forest_mask", RojanForest.mask())
	m.set_shader_parameter("canopy_from", RojanTrees.far_reach_for_preset() - 60.0)
	m.set_shader_parameter("map_size", RojanTerrain.SIZE)
	if t.seed == RELIEF_SEED:
		m.set_shader_parameter("relief", load(RELIEF))
		m.set_shader_parameter("relief_on", 1.0)
	return m


## Rain: the shared streaks (WorldSky.make_rain), on only in rain or storm.
func _make_rain() -> void:
	_rain = WorldSky.make_rain()
	add_child(_rain)
	_snow = WorldSky.make_snowfall()
	add_child(_snow)


## The clock's light and the place's colour on the map (RojanLook), and what
## else follows the hour: lamps, fires, rain, the season. Those change only
## when the hour or the weather does.
func _apply_time(delta := 0.0) -> void:
	if look == null:
		return
	var h := float(Campaign.world.hour)
	var w := WorldSky.weather_for(int(Campaign.world.day), h, CLOCK_SEED, false, weather_override)
	var cam := get_viewport().get_camera_3d()
	var eye := cam.global_position if cam else Vector3.ZERO
	var touched := look.step(delta, h, w, eye, maxf(snow.lying, 0.0), _applied_h < 0.0)
	if touched:
		RojanSurfaces.set_night(look.light.dark)
		RojanLamps.set_dark(look.light.dark)
		RojanFire.set_air(look.light.dark, look.light.haze, WorldSky.is_rainy(w))
		RojanRooms.set_day(get_tree(), look.light.day)
	if w == _weather and absf(h - _applied_h) < 0.01:
		return
	var was := _phase
	_applied_h = h
	_weather = w
	WildAir.weather = w
	WildAir.hour = h
	WildAir.snow = maxf(snow.lying, 0.0)
	if ambience:
		ambience.rainy = WorldSky.is_rainy(w)
		ambience.hour = h
	_rain.amount_ratio = WorldSky.rain_amount(w)
	(_rain.process_material as ParticleProcessMaterial).gravity = WorldSky.rain_gravity(w)
	_apply_season(h)
	var ph := WorldClock.phase(h)
	if ph != _phase:
		if _phase != "" and hud and was != "":
			hud.toast({"night": "Night falls", "dawn": "Dawn", "day": "Morning", "dusk": "Dusk"}[ph], 2.0)
		_phase = ph


## The season on the land (S2): the terrain's dry gold and snow line, the
## grass's dryness, height and flowers. Shader values only; nothing is
## rebuilt. A new season is announced.
func _apply_season(h: float) -> void:
	var was := str(land_now.get("name", ""))
	land_now = snow.on_land(Season.land(int(Campaign.world.day), h))
	if _terrain_mat:
		_terrain_mat.set_shader_parameter("dryness", land_now.dryness)
		_terrain_mat.set_shader_parameter("snow_line", land_now.snow_line)
		_terrain_mat.set_shader_parameter("dormant", land_now.dormant)
		_terrain_mat.set_shader_parameter("bloom", land_now.bloom)
		# their shadows need the sun, and gaps for it to come through
		_terrain_mat.set_shader_parameter("clouds", Settings.phone_value(0.0, Settings.quality_value(0.0, 0.6, 0.6)) if _weather == "clear" and h > 7.0 and h < 17.0 else 0.0)
	if grass:
		grass.set_season(land_now.dryness, land_now.grass_height, land_now.bloom, land_now.dormant)
	RojanLeaves.set_season(land_now.leaves, land_now.turn)
	RojanTussock.set_season(land_now.dryness, land_now.dormant)
	RojanFields.set_season(land_now.dryness, land_now.dormant)
	if ambience:
		ambience.season = str(land_now.name)
		ambience.snow_line = float(land_now.snow_line)
	if was != "" and was != land_now.name and hud:
		hud.toast(str(land_now.name).capitalize(), 2.4)


func _make_sky() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = make_sky()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	# haze: far ridges take the sky's own colour (aerial perspective), so the
	# ranges fade blue-grey as they do in the hills
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 18.0
	env.fog_depth_curve = 0.62
	env.fog_aerial_perspective = 0.0
	_env = env
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	_make_rain()
	_sun = DirectionalLight3D.new()
	_sun.name = "Sun"
	# shine from where the sun is in the sky photo
	_sun.basis = Basis.looking_at(-sun_direction(), Vector3.UP)
	_sun.shadow_enabled = Settings.get_value("graphics/quality") != "low"
	_sun.directional_shadow_mode = Settings.phone_value(DirectionalLight3D.SHADOW_ORTHOGONAL, DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS)
	_sun.directional_shadow_max_distance = Settings.phone_value(40.0, Settings.quality_value(60.0, 100.0, 150.0, 220.0))
	_sun.shadow_bias = 0.04
	_sun.shadow_blur = 0.35      # few samples: a wide blur is a dotted pattern on cloth and walls
	# A phone's sharp little screen would pick people's finest detail from far
	# off. The same share of the picture on every phone, however many pixels.
	var wide := float(maxi(get_window().size.x, get_window().size.y))
	get_viewport().mesh_lod_threshold = Settings.phone_value(3.0 * maxf(wide, 1.0) / 1600.0, 1.0)
	_sun.shadow_normal_bias = 2.0
	add_child(_sun)
	AdvancedGraphics.dress(_env, Settings.get_value("graphics/quality"))
	look = RojanLook.new(_env, _sun)
	look.terrain = terrain


## Coming into a village or hamlet: its name, whose tradition it keeps and
## which Kurdish is spoken there.
func _greet(id: String) -> void:
	if id == community:
		return
	community = id
	if id != "" and hud:
		hud.toast("%s\n%s" % [RojanTerrain.PLACES[id].name, RojanRegions.line(id)], 4.0)


## The photographed sky, or the drawn one if the photo is missing.
static func make_sky() -> Sky:
	var sky := Sky.new()
	var pano: Texture2D = load(SKY_HDR) if ResourceLoader.exists(SKY_HDR) else null
	if pano:
		var m := PanoramaSkyMaterial.new()
		m.panorama = pano
		m.energy_multiplier = SKY_ENERGY
		sky.sky_material = m
	else:
		var m := ProceduralSkyMaterial.new()
		m.sky_top_color = Color(0.36, 0.52, 0.74)
		m.sky_horizon_color = Color(0.72, 0.76, 0.8)
		sky.sky_material = m
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	return sky


## Unit vector toward the sun in the sky photo. Godot reads a panorama at
## u = (atan2(x, z) + PI) / TAU, v = acos(y) / PI.
## `round` turns it on from there, in degrees (RojanLight.where).
static func sun_direction(round := 0.0, up := SKY_SUN_ELEVATION) -> Vector3:
	var a := SKY_SUN_U * TAU - PI + deg_to_rad(round)
	var e := deg_to_rad(up)
	return Vector3(sin(a) * cos(e), sin(e), cos(a) * cos(e)).normalized()


## The Peshmerga Forward Base for now: a chain-link fence along its open
## side and two covered vehicles. Buildings wait for real assets (the gap
## list in docs/ASSETS.md); nothing here pretends to be one.
func _dress_base() -> void:
	var c: Vector3 = terrain.place_point(SPAWN)
	var fence: Mesh = load("res://assets/rojan/structures/modular_chainlink_fence/modular_chainlink_fence_game.res")
	var span := fence.get_aabb().size.x
	var half := 40.0
	var n := int(ceil(half * 2.0 / span))
	# one MultiMesh for every fence panel: a draw call per surface, not
	# per panel per surface (S7: 530 surfaces at the base before)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = fence
	mm.instance_count = n * 2
	var k := 0
	for side_z: float in [-half, half]:
		for i in n:
			var x := c.x - half + span * (i + 0.5)
			mm.set_instance_transform(k, Transform3D(Basis.IDENTITY,
				Vector3(x, terrain.height(x, c.z + side_z), c.z + side_z) - c))
			k += 1
	var fences := MultiMeshInstance3D.new()
	fences.name = "Fence"
	fences.multimesh = mm
	fences.position = c
	fences.visibility_range_end = 450.0
	base_props.add_child(fences)
	var cover: Mesh = load("res://assets/rojan/structures/covered_car/covered_car_game.res")
	for off: Vector3 in [Vector3(-22, 0, -14), Vector3(-17, 0, -15)]:
		var mi := MeshInstance3D.new()
		mi.mesh = cover
		var p := c + off
		mi.position = Vector3(p.x, terrain.height(p.x, p.z), p.z)
		mi.rotation.y = deg_to_rad(8.0)
		mi.visibility_range_end = 450.0
		base_props.add_child(mi)


func _park_car(start: Vector3) -> void:
	car = Car.make("offroader")
	car.solid = chunks.is_solid
	car.ground_height = chunks.ground_height
	add_child(car)
	var p := start + Vector3(1.0, 0, -3.0)
	p.y = terrain.height(p.x, p.z) + 0.75
	# facing the way out, with nothing in the way of it: beside the tents the
	# first press of the pedal ran into one
	var out := RojanTerrain.ROADS[0][1] as Vector2 - Vector2(p.x, p.z)
	car.global_transform = Transform3D(Basis.looking_at(Vector3(out.x, 0.0, out.y)), p)


func _update_objective() -> void:
	var war := ""
	if my_side == "militia":
		var pl := forces.alive("peshmerga")
		war = "The Peshmerga are gone from Rojan." if pl == 0 else \
				"Peshmerga to the south-west: %d fighters left." % pl
	else:
		var left := forces.alive("militia")
		war = "Rojan is quiet. The Varn Militia are gone." if left == 0 else \
				"Varn Militia in the country: %d fighters left." % left
	var hunt := wildlife.summary() if wildlife else ""
	var lines: Array[String] = [war]
	if wildlife and wildlife.carried_count() + wildlife.delivered_count() > 0:
		lines.append(hunt)
	var here := Vector2(player.global_position.x, player.global_position.z)
	var goal := mission.objective() if mission else ""
	var to := mission.target() if mission else Vector2.INF
	if hosts and mission.done():
		goal = hosts.objective()   # with the road open, the country is yours
		to = hosts.target(here)
		if Demo.on():
			goal = "Walk, ride and drive where you like"
			to = Vector2.INF
	if commander and commander.base.word() != "":
		lines.push_front(commander.base.word())
	if goal != "" and lines[0] == war:
		lines.pop_front()       # one thing to do at a time; the count is for who has none
	if saga:
		lines.clear()           # no war, no hunt: the story's step alone
		goal = saga.objective()
		to = saga.target()
	if goal != "" and to == Vector2.INF:
		lines.push_front(goal)
	elif goal != "":
		var far := to.distance_to(here)
		lines.push_front(goal + ("" if far < 15.0 else " (%s)" % distance_text(far)))
	minimap.marker = to
	if mission:
		minimap.told = mission.told_posts()
	var text := "\n".join(lines)
	if hud.objective_label.text != text:
		hud.objective_label.text = text
		hud.director.note_goal(text)


## Metres near by, kilometres far off, in steps that do not flicker.
static func distance_text(m: float) -> String:
	return "%.1f\u00a0km" % (m / 1000.0) if m >= 950.0 else "%d\u00a0m" % (roundi(m / 10.0) * 10)


func is_down() -> bool:
	return _down


## Takes up the save, then saves at everything worth keeping.
func _start_saving(saved: Dictionary) -> void:
	add_child(saver)
	if not saved.is_empty():
		RojanSave.apply(self, saved)
	var keep := func() -> void: saver.save()
	mission.changed.connect(keep)
	hosts.changed.connect(keep)
	forces.place_cleared.connect(func(_id: String) -> void: saver.save())
	wildlife.lodge.interacted.connect(func(_p: Node) -> void: saver.save())
	player.combat.downed.connect(func() -> void: saver._t = RojanSave.EVERY)


## Down: a moment on the ground, then back on your feet at the base.
func _on_player_downed() -> void:
	if _down:
		return
	_down = true
	player.input_enabled = false
	player.firearm.set_scoped(false)
	hud.release_all()
	var retry := mission != null and mission.attack_lost()
	if saga:
		hud.toast("You come to yourself not far from there", 2.5)
	elif not retry:
		hud.toast("You are carried back to the %s" % RojanTerrain.PLACES[home()].name.trim_prefix("Peshmerga "), 2.5)
	await get_tree().create_timer(2.2, true, false, true).timeout
	var at := terrain.place_point(home()) + Vector3(0, 0, 18.0)
	if retry:
		at = terrain.ground(await mission.wake_at())
	if saga:
		at = terrain.ground(saga.wake_at())
	at.y = terrain.height(at.x, at.z) + 0.3
	build_round(at)
	# a long jump: announced, so a co-op host takes it at once (MoveGuard)
	player.teleport_to(at)
	player.velocity = Vector3.ZERO
	player.last_safe_position = at
	player.stats.heal_full()
	player.revive()
	rig.snap()
	player.input_enabled = true
	_down = false
	if saver:
		saver.save()


## The land round `at`, there and solid before anyone is put down on it.
func build_round(at: Vector3) -> void:
	await chunks.build_all_now(at)
	scatter.build_all_now(at)
	crags.build_all_now(at)
	grass.build_all_now(at)
	trees.build_all_now(at)


## On a PC the mouse is held by the window and aims; menus let it go.
func free_mouse(free: bool) -> void:
	var hold := not free and not Settings.touch_controls_visible() and DisplayServer.get_name() != "headless"
	rig.mouse_aim = hold
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if hold else Input.MOUSE_MODE_VISIBLE
	if free:
		player.firearm.trigger_held = false


func _toggle_pause() -> void:
	if film and film.playing:
		film.skip()
		return
	free_mouse(pause_menu == null)
	if pause_menu:
		pause_menu.queue_free()
		pause_menu = null
		get_tree().paused = false
		hud.process_mode = Node.PROCESS_MODE_INHERIT
		if _held and not _down:
			player.input_enabled = true
		_held = false
		return
	hud.release_all()
	if saver:
		saver.save()
	if saga:
		saga.save()
	pause_menu = PauseMenu.new()
	pause_menu.rojan = self
	if PauseMenu.perf_allowed():
		pause_menu.perf_text = "Stop performance test" if perf_test else "Performance test (4 min)"
	pause_menu.perf_requested.connect(_toggle_perf_test)
	add_child(pause_menu)
	pause_menu.resume_requested.connect(_toggle_pause)
	pause_menu.quit_requested.connect(func() -> void:
		get_tree().paused = false
		if saver:
			saver.save()
		if saga:
			saga.save()
		SceneLoader.go(TitleScreen.SCENE_PATH))
	_hold_still()


## Alone the world waits for the menu. With others it goes on for them, so
## only this player's controls are let go.
func _hold_still() -> void:
	if not Net.active():
		get_tree().paused = true
		return
	hud.process_mode = Node.PROCESS_MODE_DISABLED
	_held = player.input_enabled
	player.input_enabled = false


## The whole map at once (M, or a tap on the corner map).
func open_map() -> void:
	if pause_menu == null and not building and not (mission and mission.talking):
		_toggle_pause()
		pause_menu.open_map()


func open_pack() -> void:
	if pause_menu == null and not building and not (mission and mission.talking) and not (film and film.playing) and not _down:
		BackpackPanel.open(self)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(InputActions.MAP):
		open_map()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(InputActions.BACKPACK) and not event.is_echo():
		open_pack()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(InputActions.VIEW) and not event.is_echo():
		FirstPerson.toggle()
		get_viewport().set_input_as_handled()


func _toggle_perf_test() -> void:
	_toggle_pause()
	if perf_test:
		perf_test.stop()
		return
	_start_perf_test(RojanPerfTest.SHORT)


func _start_perf_test(seconds: float) -> void:
	perf_test = RojanPerfTest.new().setup(self)
	perf_test.seconds = seconds
	perf_test.ended.connect(func() -> void:
		perf_test.queue_free()
		perf_test = null)
	perf_test.full_wanted.connect(func() -> void:
		perf_test.queue_free()
		_start_perf_test(RojanPerfTest.FULL))
	add_child(perf_test)


# --------------------------------------------------------------------------
# screenshot hooks: --at=x,z  --yaw=deg  --pitch=deg  --place=id  --drive
#   --soldier=N  --side_view  --scope  --animal=species[,n]

func shot_setup(args: Dictionary) -> void:
	if args.has("hour"):
		Campaign.world.hour = clampf(float(args.hour), 0.0, 23.99)
	if args.has("weather"):
		weather_override = str(args.weather)
	if args.has("day"):
		Campaign.world.day = maxi(int(args.day), 1)
	_applied_h = -1.0
	var p := Vector2(player.global_position.x, player.global_position.z)
	if args.has("place"):
		var c: Vector2 = RojanTerrain.PLACES[str(args.place)].at
		p = c + Vector2(0, float(RojanTerrain.PLACES[str(args.place)].radius) + 12.0)
	if args.has("at"):
		var a: PackedStringArray = (args["at"] as String).split(",")
		p = Vector2(float(a[0]), float(a[1]))
	var g := terrain.ground(p)
	chunks.build_all_now(g)
	scatter.build_all_now(g)
	crags.build_all_now(g)
	grass.build_all_now(g)
	trees.build_all_now(g, 2500.0)   # every tree cell a shot can see, far crowns too
	player.teleport_to(g + Vector3.UP * (float(args.get("lift", "0.2"))))
	if args.has("yaw"):
		rig.yaw = deg_to_rad(float(args["yaw"]))
		var fa := rig.yaw
		player.facing = Vector3(-sin(fa), 0, -cos(fa))
	if args.has("pitch"):
		rig.pitch = float(args["pitch"])
	if args.has("lift"):
		player.set_physics_process(false)   # hold an aerial view still
	rig.snap()
	if args.has("cam"):
		# a free camera: --cam=x,up,z (up: metres above the ground there)
		# --look=x,z[,up] (looks at the ground there)
		var cp: PackedStringArray = (args["cam"] as String).split(",")
		var cam := Camera3D.new()
		cam.far = CAMERA_FAR
		add_child(cam)
		var cx := float(cp[0])
		var cz := float(cp[2])
		cam.global_position = Vector3(cx, terrain.height(cx, cz) + float(cp[1]), cz)
		var lp: PackedStringArray = (args.get("look", "0,0") as String).split(",")
		cam.look_at(terrain.ground(Vector2(float(lp[0]), float(lp[1]))) + Vector3.UP * (float(lp[2]) if lp.size() > 2 else 0.0))
		cam.current = true
		_shot_camera = cam
		hud.visible = false
		var c2 := Vector2(cam.global_position.x, cam.global_position.z)
		chunks.build_all_now(terrain.ground(c2))
		scatter.build_all_now(terrain.ground(c2))
		crags.build_all_now(terrain.ground(c2))
		grass.build_all_now(terrain.ground(c2))
	if args.has("soldier") or args.has("side_view"):
		# a close look: --soldier=N (one of forces.soldiers) or --side_view
		# (the player from the right, for the rifle in hand)
		var who: Node3D = player
		var fwd := player.facing
		if args.has("soldier"):
			var sd := forces.soldiers[int(args["soldier"])]
			sd.set_physics_process(false)
			who = sd
			fwd = sd.facing
		var right := fwd.cross(Vector3.UP).normalized()
		var eye := who.global_position + (fwd * 3.2 if args.has("soldier") else right * 2.4 + fwd * 0.6) + Vector3.UP * 1.4
		var cam2 := Camera3D.new()
		add_child(cam2)
		cam2.global_position = eye
		cam2.look_at(who.global_position + Vector3.UP * 1.1)
		cam2.current = true
		_shot_camera = cam2
		chunks.build_all_now(terrain.ground(Vector2(eye.x, eye.z)))
		scatter.build_all_now(terrain.ground(Vector2(eye.x, eye.z)))
		crags.build_all_now(terrain.ground(Vector2(eye.x, eye.z)))
		grass.build_all_now(terrain.ground(Vector2(eye.x, eye.z)))
	if args.has("animal"):
		# a close look at an animal: --animal=species[,n] (e.g. stag,2)
		var spec: PackedStringArray = (args["animal"] as String).split(",")
		var pick := wildlife.animals.filter(func(a: RojanAnimal) -> bool: return a.species == spec[0])
		var an := pick[int(spec[1]) if spec.size() > 1 else 0] as RojanAnimal
		an.set_physics_process(false)
		var side := an.facing.cross(Vector3.UP).normalized()
		var span := 1.6 if an.species == "hare" else 5.5
		var eye2 := an.global_position + side * span + an.facing * span * 0.45
		eye2.y = terrain.height(eye2.x, eye2.z) + (0.5 if an.species == "hare" else 1.5)
		var cam3 := Camera3D.new()
		add_child(cam3)
		cam3.global_position = eye2
		cam3.look_at(an.aim_point())
		cam3.current = true
		_shot_camera = cam3
		hud.visible = false
		chunks.build_all_now(terrain.ground(Vector2(eye2.x, eye2.z)))
		scatter.build_all_now(terrain.ground(Vector2(eye2.x, eye2.z)))
		crags.build_all_now(terrain.ground(Vector2(eye2.x, eye2.z)))
		grass.build_all_now(terrain.ground(Vector2(eye2.x, eye2.z)))
		wildlife.focus = cam3
	if args.has("scope"):
		player.firearm.set_scoped(true)
	if args.has("drive"):
		player.teleport_to(car.global_transform * Vector3(-2.0, 0, -0.2))
		await get_tree().physics_frame
		player.enter_vehicle(car)
		player.move_override = Vector2(0, -1)
		for i in 120:
			await get_tree().physics_frame
			rig.yaw = atan2(car.global_basis.z.x, car.global_basis.z.z)


## What the ground is at `pos`, for the shared footprints (S6): snow, mud,
## dust or hard (`RojanGround`). Called by `Reactions.step`.
func ground_surface(pos: Vector3) -> StringName:
	if terrain == null:
		return &""
	var p := Vector2(pos.x, pos.z)
	return RojanGround.surface(str(land_now.get("name", "spring")), terrain.height(p.x, p.y),
		float(land_now.get("snow_line", 820.0)), float(land_now.get("dryness", 0.0)),
		WorldSky.is_rainy(_weather), terrain.river_distance(p))


## Dry summer ground puffs a little dust at every other step (S6).
func _on_stepped(pos: Vector3, surface: StringName) -> void:
	if not scatter.rocks_near(Vector2(pos.x, pos.z), 0.8, "bushes").is_empty():   # through a bush
		Sfx.play_at(&"bush_push", pos + Vector3.UP * 0.6, -10.0, randf_range(0.88, 1.12))
		GunImpact.leaves(self, pos + Vector3.DOWN * 1.3)
	if surface != RojanGround.SURFACE_DUST:
		return
	_dust_step += 1
	if _dust_step % 2 == 0:
		VFX.dust(self, pos + Vector3.UP * 0.05, 0.35, Color(0.62, 0.54, 0.4))
