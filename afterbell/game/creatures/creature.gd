class_name Creature
extends CharacterBody3D
## A wild animal of the open regions. One class, three ways to move:
##
##  land   (Ash Wolf)    walks, gallops and lunges on the ground under
##         gravity; leaves paw prints on soft ground, parts the grass,
##         wades into shallows (wake, splash) and will not swim.
##  air    (Storm Eagle) circles high over its home on the wind, then dives
##         at its prey, strikes and climbs away; its downdraft flattens the
##         grass when it flies low, and it snatches at the sea (splash).
##  water  (Reef Piranha) swims inside one body of water and never leaves
##         it; chases swimmers and bites; leaves a wake near the surface and
##         sometimes leaps clear, hitting the water hard on the way back.
##
## Models and their clips are Quaternius' (CC0): the wolf from *Ultimate
## Animated Animals*, the eagle and piranha from *Animal Pack Vol.2*. The
## eagle's dive and tumble and the piranha's leap and belly-up are motion
## laid on the authored clips here (those packs have no such clips).
##
## Combat speaks the same tongue as Enemy (team, combat_candidate, take_hit,
## the combatant group), so the player's blows, lock-on and abilities work
## on creatures unchanged. In co-op the host runs them; clients draw
## puppets (NetWorld) and ask the host to apply their blows.

signal died(c: Creature)
signal damaged(c: Creature, hit: Hit)

const GROUP := &"creature"
const GRAVITY := 22.0
## Far from the camera a creature stops thinking and its clips stop (and
## past HIDE_DIST it is not drawn): a region's wildlife costs nothing while
## the player is elsewhere.
const SLEEP_DIST := 85.0
const HIDE_DIST := 140.0

## Everything a species is. anims maps our names to the clip names (suffix
## match, so "Walk" finds "AnimalArmature|Walk"). colors re-tints surfaces
## by material name (the Vol.2 FBX materials import grey).
const SPECIES := {
	"ash_wolf": {
		"name": "Ash Wolf", "medium": "land",
		"model": "res://assets/creatures/Wolf_UAA.glb", "scale": 0.34,
		"health": 95.0, "walk": 2.0, "run": 7.8, "turn": 7.0,
		"damage": 13.0, "reach": 1.9, "aggro": 15.0, "leash": 32.0, "xp": 20,
		"radius": 0.42, "height": 0.95, "bend": 1.2, "paw": 0.85,
		"attack_cd": 1.4, "hit_at": 0.42, "lunge": 7.5,
		"anims": {"idle": "Idle", "idle_b": "Idle_2_HeadLow", "move": "Walk", "run": "Gallop",
			"attack": "Attack", "death": "Death", "hit_l": "Idle_HitReact_Left",
			"hit_r": "Idle_HitReact_Right", "eat": "Eating"},
		"loops": ["idle", "idle_b", "move", "run", "eat"],
		"colors": {},
		"cry": &"hollow_windup",
	},
	# The Frostmarch's wolf: the same body and clips, a pale winter coat,
	# a little tougher. Snow slows it like anyone; on ice it slides.
	"frost_wolf": {
		"name": "Frost Wolf", "medium": "land",
		"model": "res://assets/creatures/Wolf_UAA.glb", "scale": 0.36,
		"health": 110.0, "walk": 2.0, "run": 7.6, "turn": 7.0,
		"damage": 14.0, "reach": 1.9, "aggro": 16.0, "leash": 34.0, "xp": 24,
		"radius": 0.44, "height": 1.0, "bend": 1.2, "paw": 0.9,
		"attack_cd": 1.4, "hit_at": 0.42, "lunge": 7.5,
		"anims": {"idle": "Idle", "idle_b": "Idle_2_HeadLow", "move": "Walk", "run": "Gallop",
			"attack": "Attack", "death": "Death", "hit_l": "Idle_HitReact_Left",
			"hit_r": "Idle_HitReact_Right", "eat": "Eating"},
		"loops": ["idle", "idle_b", "move", "run", "eat"],
		"colors": {}, "tint": Color(1.6, 1.66, 1.78),
		"cry": &"hollow_windup",
	},
	"storm_eagle": {
		"name": "Storm Eagle", "medium": "air",
		"model": "res://assets/creatures/Eagle.fbx", "scale": 0.19,
		"health": 60.0, "walk": 6.5, "run": 15.0, "turn": 2.2,
		"damage": 11.0, "reach": 1.4, "aggro": 22.0, "leash": 45.0, "xp": 22,
		"radius": 0.45, "height": 0.6, "bend": 2.6, "paw": 0.0,
		"attack_cd": 3.5, "hit_at": 0.0, "lunge": 0.0,
		"altitude": 13.0, "orbit": 14.0,
		"anims": {"idle": "Flying", "move": "Flying", "run": "Flying", "glide": "Idle"},
		"loops": ["idle", "move", "run", "glide"],
		"colors": {"Wings": Color(0.27, 0.16, 0.1), "Head": Color(0.94, 0.93, 0.9),
			"Beak": Color(0.96, 0.72, 0.18), "Claws": Color(0.93, 0.7, 0.2)},
		"cry": &"whoosh_1",
	},
	"reef_piranha": {
		"name": "Reef Piranha", "medium": "water",
		"model": "res://assets/creatures/Piranha.fbx", "scale": 0.17,
		"health": 45.0, "walk": 1.6, "run": 5.6, "turn": 4.0,
		"damage": 9.0, "reach": 1.1, "aggro": 11.0, "leash": 24.0, "xp": 14,
		"radius": 0.4, "height": 0.5, "bend": 0.0, "paw": 0.0,
		"attack_cd": 1.1, "hit_at": 0.3, "lunge": 4.0,
		"anims": {"idle": "Swimming", "move": "Swimming", "run": "Swimming", "attack": "Bite"},
		"loops": ["idle", "move", "run"],
		"colors": {"Brown": Color(0.74, 0.36, 0.3), "LightYellow": Color(0.95, 0.86, 0.68),
			"Black": Color(0.05, 0.05, 0.05), "White": Color(0.95, 0.95, 0.95)},
		"cry": &"hit_light",
	},
	# ---------------------------------------------------------- mythic
	# Detailed models by Sketchfab artists under CC-BY 4.0; credits in
	# assets/creatures/myth/CREDITS.txt and on the title screen's credits.
	# "aura" wraps the body in a glowing rim (aura_rim.gdshader) with
	# drifting motes (not on low quality); "pbr" keeps the artist's
	# textures and roughness; "model_yaw" turns a model that faces away
	# from +Z; a clip the model lacks falls back to motion (a charge for
	# "attack", a topple for "death").
	"magma_hound": {
		"name": "Magma Hound", "title": "Hound of the Ember Fields", "medium": "land", "myth": true,
		"model": "res://assets/creatures/myth/magma_hound.glb", "scale": 1.45, "pbr": true,
		"health": 160.0, "walk": 2.2, "run": 8.2, "turn": 6.5,
		"damage": 18.0, "reach": 2.3, "aggro": 16.0, "leash": 34.0, "xp": 45,
		"radius": 0.55, "height": 1.3, "bend": 1.6, "paw": 1.1,
		"attack_cd": 1.6, "hit_at": 0.45, "lunge": 9.0,
		"anims": {"idle": "Idle", "move": "Walk", "run": "Walk"},
		"run_speed": 2.1,
		"loops": ["idle", "move", "run"],
		"colors": {},
		"aura": {"color": Color(1.0, 0.42, 0.08), "motes": "embers", "grow": 0.03, "power": 2.0, "strength": 1.4},
		"cry": &"hollow_windup",
	},
	"shade_hound": {
		"name": "Shade Hound", "title": "What Echoes Hunt", "medium": "land", "myth": true,
		"model_yaw": PI * 0.5, "model": "res://assets/creatures/myth/shade_hound.glb", "scale": 0.00085, "pbr": true,
		"health": 150.0, "walk": 2.0, "run": 8.6, "turn": 7.0,
		"damage": 17.0, "reach": 2.2, "aggro": 17.0, "leash": 34.0, "xp": 42,
		"radius": 0.5, "height": 1.2, "bend": 1.5, "paw": 1.0,
		"attack_cd": 1.5, "hit_at": 0.4, "lunge": 9.5,
		"anims": {"idle": "IddleBreathing", "idle_b": "IddleLook", "move": "Walk", "run": "Walk",
			"attack": "AttackStance", "roar": "Roar"},
		"run_speed": 2.2,
		"loops": ["idle", "idle_b", "move", "run"],
		"colors": {},
		"aura": {"color": Color(0.45, 0.62, 1.0), "motes": "wisps", "grow": 0.025, "power": 1.8, "strength": 1.6},
		"cry": &"hollow_windup",
	},
	"minotaur": {
		"name": "Minotaur", "title": "Bull of the Labyrinth", "medium": "land", "myth": true,
		"model": "res://assets/creatures/myth/minotaur.glb", "scale": 1.3, "pbr": true,
		"health": 260.0, "walk": 1.6, "run": 6.4, "turn": 4.5,
		"damage": 26.0, "reach": 2.6, "aggro": 15.0, "leash": 30.0, "xp": 70,
		"radius": 0.6, "height": 2.6, "bend": 1.4, "paw": 1.2,
		"attack_cd": 2.4, "hit_at": 0.55, "lunge": 11.0,
		"anims": {"idle": "Warrior_Idle", "move": "Warrior_Walk", "run": "Warrior_Walk"},
		"run_speed": 1.9,
		"loops": ["idle", "move", "run"],
		"colors": {},
		"aura": {"color": Color(1.0, 0.74, 0.3), "motes": "dust", "grow": 0.02, "power": 3.2, "strength": 0.75},
		"cry": &"hollow_windup",
	},
	# The Frostmarch's hound: the Shade Hound's body and clips in a rime-white
	# coat with a snow aura. A variant, not a new animal (the frost wyrm we
	# tried, 729 bones, broke on import and was too heavy for phones).
	"rime_hound": {
		"name": "Rime Hound", "title": "Hunter of the Frozen March", "medium": "land", "myth": true,
		"model_yaw": PI * 0.5, "model": "res://assets/creatures/myth/shade_hound.glb", "scale": 0.00085, "pbr": true,
		"health": 170.0, "walk": 2.0, "run": 8.0, "turn": 6.5,
		"damage": 19.0, "reach": 2.4, "aggro": 17.0, "leash": 34.0, "xp": 48,
		"radius": 0.55, "height": 1.3, "bend": 1.6, "paw": 1.1,
		"attack_cd": 1.6, "hit_at": 0.42, "lunge": 9.0,
		"anims": {"idle": "IddleBreathing", "idle_b": "IddleLook", "move": "Walk", "run": "Walk",
			"attack": "AttackStance", "roar": "Roar"},
		"run_speed": 2.1,
		"loops": ["idle", "idle_b", "move", "run"],
		"colors": {}, "tint": Color(1.7, 1.85, 2.1),
		"aura": {"color": Color(0.62, 0.86, 1.0), "motes": "snow", "grow": 0.03, "power": 2.0, "strength": 1.3},
		"cry": &"hollow_windup",
	},
	"pegasus": {
		"name": "Pegasus", "title": "Winged Horse of the Isles", "medium": "air", "myth": true,
		"model": "res://assets/creatures/myth/pegasus.glb", "scale": 1.6, "pbr": true,
		"health": 120.0, "walk": 6.0, "run": 13.0, "turn": 2.0,
		"damage": 12.0, "reach": 1.8, "aggro": 0.0, "leash": 50.0, "xp": 35,
		"radius": 0.7, "height": 1.6, "bend": 2.8, "paw": 0.0,
		"attack_cd": 4.0, "hit_at": 0.0, "lunge": 0.0,
		"altitude": 11.0, "orbit": 16.0,
		"anims": {"idle": "Fly", "move": "Fly", "run": "Fly", "glide": "Fly", "walk": "HorseWalk"},
		"loops": ["idle", "move", "run", "glide", "walk"],
		"colors": {},
		"aura": {"color": Color(0.86, 0.94, 1.0), "motes": "feathers", "grow": 0.02, "power": 2.6, "strength": 1.2},
		"cry": &"whoosh_1",
		# A mount (MountRider): it lands to graze, takes grain from a calm
		# hand, and once bonded carries a rider on the ground and in the air.
		# The model has a walk and a flight cycle only: trot and gallop play
		# the walk faster; takeoff and landing are flown, not clips.
		"ride": {"saddle": Vector3(0.0, 1.55, 0.25), "seat_drop": 0.62, "walk_clip_speed": 2.4,
			"walk": 2.6, "trot": 6.5, "gallop": 11.0, "turn": 2.6, "accel": 6.0,
			"fly": 12.0, "boost": 20.0, "climb": 5.5, "sink": 0.8, "dive": 9.0, "air_turn": 1.7, "ceiling": 70.0,
			"stamina": 100.0, "gallop_cost": 16.0, "boost_cost": 20.0, "climb_cost": 9.0, "takeoff_cost": 12.0,
			"regen": 12.0, "tame_item": "grain", "tame_need": 3, "graze_every": [22.0, 40.0], "graze_for": [20.0, 32.0],
			"hoof": 1.3},
	},
	# A land mount: the wolf's body and clips at nearly twice the size.
	# Neutral unless struck; it lies down to rest now and then, and only
	# then takes fish from a calm hand. Ridden it walks, gallops on its own
	# stamina and leaps (its Gallop_Jump clip); ATTACK is a bite.
	"dire_wolf": {
		"name": "Dire Wolf", "title": "Grey Runner of the Oak Hills", "medium": "land",
		"model": "res://assets/creatures/Wolf_UAA.glb", "scale": 0.62,
		"health": 160.0, "walk": 3.0, "run": 11.0, "turn": 4.0,
		"damage": 18.0, "reach": 2.4, "aggro": 0.0, "leash": 40.0, "xp": 40,
		"radius": 0.62, "height": 1.7, "bend": 1.8, "paw": 1.3,
		"attack_cd": 1.6, "hit_at": 0.42, "lunge": 8.0,
		"anims": {"idle": "Idle", "idle_b": "Idle_2_HeadLow", "move": "Walk", "walk": "Walk", "run": "Gallop",
			"leap": "Gallop_Jump", "attack": "Attack", "death": "Death", "hit_l": "Idle_HitReact_Left",
			"hit_r": "Idle_HitReact_Right", "eat": "Eating"},
		"loops": ["idle", "idle_b", "move", "walk", "run", "eat"],
		"colors": {}, "tint": Color(0.82, 0.8, 0.78),
		"cry": &"hollow_windup",
		"ride": {"saddle": Vector3(0.0, 1.36, 0.45), "seat_drop": 0.62,
			"walk_clip_speed": 3.6, "gallop_clip_speed": 14.0,
			"walk": 3.0, "trot": 7.0, "gallop": 13.0, "turn": 3.0, "accel": 7.0,
			"leap_v": 7.5, "leap_cost": 12.0,
			"stamina": 100.0, "gallop_cost": 14.0, "regen": 14.0,
			"tame_item": "river_fish", "tame_need": 3, "graze_every": [25.0, 45.0], "graze_for": [18.0, 30.0],
			"hoof": 1.2},
	},
	# The sea mount: an orca of the Aegean deep. Wild, it rests at the
	# surface now and then (the only time a swimmer can feed it); ridden it
	# carries you along the surface, breaches clear of the water and dives
	# with you on your own breath. Its own clips: Swim, SwimOnSurface,
	# Idle, BiteAttack, AlternativeAttack, Death.
	"tide_orca": {
		"name": "Tide Orca", "title": "Ketos of the Aegean Deep", "medium": "water", "myth": true,
		"model": "res://assets/creatures/myth/tide_orca.glb", "scale": 55.0,
		"model_shift": Vector3(-7.2577, 1.3725, 2.528), "pbr": true,
		"health": 260.0, "walk": 2.6, "run": 9.0, "turn": 2.2,
		"damage": 26.0, "reach": 3.0, "aggro": 0.0, "leash": 50.0, "xp": 60,
		"radius": 0.85, "height": 1.6, "bend": 0.0, "paw": 0.0,
		"attack_cd": 1.8, "hit_at": 0.45, "lunge": 7.0,
		"anims": {"idle": "Idle", "move": "SwimOnSurface", "walk": "SwimOnSurface", "run": "Swim",
			"dive": "Swim", "attack": "BiteAttack", "attack_b": "AlternativeAttack", "death": "Death"},
		"loops": ["idle", "move", "walk", "run", "dive"],
		"colors": {},
		"cry": &"splash",
		"ride": {"saddle": Vector3(0.0, 0.8, 1.25), "seat_drop": 0.6, "float": 0.2,
			"swim": 3.0, "cruise": 7.5, "sprint": 12.5, "turn": 1.9, "accel": 5.0,
			"breach_v": 9.0, "breach_cost": 20.0, "dive_v": 5.0, "clip_speed": 6.0,
			"stamina": 120.0, "sprint_cost": 12.0, "regen": 12.0,
			"tame_item": "smoked_fish", "tame_need": 2, "graze_every": [18.0, 32.0], "graze_for": [28.0, 42.0]},
	},
	# A wyvern that prowls the burned kingdom on foot, wings folded; it
	# rears with wings spread (its "Landing" clip) when it spots prey.
	"ember_drake": {
		"name": "Ember Drake", "title": "Wyvern of the Burned Kingdom", "medium": "land", "myth": true,
		"model": "res://assets/creatures/myth/ember_drake.glb", "scale": 4.6, "pbr": true,
		"health": 300.0, "walk": 1.8, "run": 6.8, "turn": 3.6,
		"damage": 28.0, "reach": 3.2, "aggro": 20.0, "leash": 36.0, "xp": 85,
		"radius": 0.9, "height": 1.8, "bend": 2.4, "paw": 1.4,
		"attack_cd": 2.4, "hit_at": 0.5, "lunge": 10.0,
		"anims": {"idle": "PoseLib", "move": "Walk", "run": "Walk", "roar": "Landing"},
		"run_speed": 2.6,
		"loops": ["move", "run"],
		"colors": {},
		"aura": {"color": Color(1.0, 0.36, 0.06), "motes": "embers", "grow": 0.02, "power": 2.0, "strength": 1.3},
		"cry": &"hollow_windup",
	},
}

enum State { WANDER, CHASE, ATTACK, RECOVER, DEAD }

var species := "ash_wolf"
var def: Dictionary = {}
var medium := "land"
var team: StringName = &"enemy"
var max_health := 90.0
var health := 90.0
var xp := 20
var state := State.WANDER
var home := Vector3.ZERO
var facing := Vector3.BACK
var target: Node3D
## Height of the ground at (x, z); set by the region (its builder). Without
## one the creature casts a ray.
var ground_at: Callable
## Water: the one body of water it lives in.
var water: WaterVolume
## Co-op: a client's copy, moved by the host's snapshots (NetWorld).
var puppet := false
var net_id := 0
var anim_key := ""
var model: Node3D
var anim: AnimationPlayer
var _clips := {}            # our key -> clip name
var _t := 0.0
var _think := 0.0
var _cd := 0.0
var _hit_done := false
var _wander_to := Vector3.ZERO
var _wander_t := 0.0
var _stride := 0.0
var _side := 1
var _waters: Array[WaterVolume] = []
var _wet := false
var _flash := 0.0
var _dead_t := 0.0
var _down_t := 0.0          # air: downdraft puffs
var _orbit_a := 0.0
var _dive_from := Vector3.ZERO
var _leap := false
var _yaw := 0.0
var _pitch := 0.0
var _roll := 0.0
var _net_to := Vector3.ZERO
var _net_yaw := 0.0
var _mats: Array[StandardMaterial3D] = []
## Mythic creatures: the aura's rim pass (shared by its surfaces) and motes.
var aura: ShaderMaterial
var motes: GPUParticles3D
var _flare := 0.0
## Time left in the threat display (rearing, roaring) before a charge.
var _roar_t := 0.0
var _wake_t := 0.0
var _far_t := 0.0
var asleep := false
## For tests and the profiler: prints, splashes, wakes and bends made.
var prints_made := 0
var splashes_made := 0
var wakes_made := 0
var puffs_made := 0          # snow kicked up (gallops, downdrafts)
## What the ground under it is (Reactions surfaces: &"snow", &"ice"...);
## refreshed by the paws and every half second.
var footing := &""
var _footing_t := 0.0

# --- mounts (species with "ride") ------------------------------------------
## The player in the saddle: MountRider moves us and our AI rests.
var rider: Node3D = null
## Bonded to the player for good (saved): follows them between lands.
var bonded := false
## 0..100: grain taken from a calm hand. 100 bonds (wild ones only).
var trust := 0.0
## On foot: "" in the air as usual; "down" landing, "ground" standing or
## walking, "up" taking off again.
var ground_phase := ""
var follow_target: Node3D = null
var _graze_t := 0.0
var _graze_spot := Vector3.ZERO
var _bond_it: Interactable
var graze_landings := 0     # tests
var _stuck_t := 0.0
var catch_ups := 0          # tests
var hops := 0               # tests: ledges a land companion leapt up
var _sidestep := Vector3.ZERO
var _sidestep_t := 0.0
var _best_d := 0.0
var _progress_t := 0.0
signal bond_changed(c: Creature)
## Snow is heavy going; ice gives almost no grip.
const SNOW_SLOW := 0.82
const ICE_GRIP := 3.5


static func make(p_species: String) -> Creature:
	var c := Creature.new()
	c.species = p_species if SPECIES.has(p_species) else "ash_wolf"
	c.def = SPECIES[c.species]
	c.medium = str(c.def.medium)
	c.max_health = float(c.def.health)
	c.health = c.max_health
	c.xp = int(c.def.xp)
	c.name = str(c.def.name).replace(" ", "")
	return c


func rideable() -> bool:
	return def.has("ride")


static func mount_flag(sp: String) -> String:
	return "mount_" + sp


## The Interactable that offers grain (wild) or a ride (bonded).
func _make_bond_interactable() -> void:
	if not rideable() or _bond_it:
		return
	_bond_it = Interactable.create("Offer %s" % ItemDB_name(str(def.ride.tame_item)), float(def.radius) + 1.6, 2.4)
	_bond_it.name = "Bond"
	_bond_it.interact_priority = 2
	_bond_it.enabled = false
	add_child(_bond_it)
	_bond_it.interacted.connect(_on_bond_used)


func _refresh_bond_prompt() -> void:
	if _bond_it == null:
		return
	var on_ground := ground_phase == "ground" and rider == null and state != State.DEAD
	if bonded:
		_bond_it.prompt = "Ride"
		_bond_it.enabled = on_ground and not puppet
	else:
		var need := int(def.ride.tame_need)
		var got := int(round(trust / 100.0 * need))
		_bond_it.prompt = "Offer %s %d/%d" % [ItemDB_name(str(def.ride.tame_item)), got, need]
		_bond_it.enabled = on_ground and not puppet and not Net.is_client()


func _on_bond_used(player: Player) -> void:
	if bonded:
		if player.mount_rider:
			player.mount_rider.mount_on(self)
		return
	var item := str(def.ride.tame_item)
	if not Campaign.satchel.take(item):
		Events.toast_requested.emit("It sniffs your empty hand. Bring %s" % ItemDB_name(item))
		return
	Events.satchel_changed.emit()
	trust = minf(100.0, trust + 100.0 / float(def.ride.tame_need) + 0.01)
	Campaign.world.flags[mount_flag(species) + "_trust"] = trust
	_graze_t = maxf(_graze_t, 8.0)   # a fed animal stays a little longer
	if trust >= 100.0:
		bond(player)
		Events.toast_requested.emit("%s trusts you. It will follow you now" % display_name())
		Sfx.play_at(def.cry, global_position, -4.0, 0.9)
	else:
		Events.toast_requested.emit("%s eats from your hand" % display_name())
	_refresh_bond_prompt()


static func ItemDB_name(id: String) -> String:
	return str(Satchel.ITEMS.get(id, {}).get("name", id)).to_lower()


## Bonded for good: no longer wild game, it keeps near `player`.
func bond(player: Node3D) -> void:
	bonded = true
	trust = 100.0
	team = &"ally"
	remove_from_group(PlayerCombat.COMBATANT_GROUP)
	target = null
	state = State.WANDER
	follow_target = player
	Campaign.world.flags[mount_flag(species)] = true
	Campaign.world.flags[mount_flag(species) + "_trust"] = 100.0
	_make_bond_interactable()
	_refresh_bond_prompt()
	bond_changed.emit(self)


## Something frightened it on the ground: off it goes, a little less sure.
func spook() -> void:
	if bonded or not rideable():
		return
	if ground_phase == "ground" or ground_phase == "down":
		ground_phase = "up" if medium == "air" else ""
		if medium != "air":
			var away := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
			_wander_to = global_position + away * 14.0
			_wander_t = 4.0
		trust = maxf(0.0, trust - 100.0 / float(def.ride.tame_need))
		Campaign.world.flags[mount_flag(species) + "_trust"] = trust
		_graze_t = randf_range(def.ride.graze_every[0], def.ride.graze_every[1])
		Sfx.play_at(def.cry, global_position, -6.0, 1.2)
		_refresh_bond_prompt()


func display_name() -> String:
	return str(def.get("name", "Creature"))


func _ready() -> void:
	if def.is_empty():
		def = SPECIES[species]
	add_to_group(GROUP)
	add_to_group(PlayerCombat.COMBATANT_GROUP)
	collision_layer = 4
	collision_mask = 1 | 2 | 4 if medium == "land" else 1
	if medium != "land":
		motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = float(def.radius)
	cap.height = maxf(float(def.height), cap.radius * 2.0)
	cs.shape = cap
	if medium == "land":
		cs.position.y = cap.height * 0.5
	else:
		cs.rotation.x = PI * 0.5   # lying along the body
		cap.height = maxf(float(def.radius) * 2.0 + 0.3, cap.radius * 2.0)
		if def.has("ride") and medium == "air":
			cs.position.y = cap.radius + 0.05   # a mount stands: its origin is at the hooves
	add_child(cs)
	_build_model()
	home = global_position if home == Vector3.ZERO else home
	_wander_to = home
	_orbit_a = randf() * TAU
	_yaw = randf() * TAU
	facing = Vector3(sin(_yaw), 0, cos(_yaw))
	if medium == "land":
		add_to_group(Reactions.GROUP)
	if rideable():
		_make_bond_interactable()
		if not bonded:
			trust = float(Campaign.world.flags.get(mount_flag(species) + "_trust", 0.0))
		_graze_t = randf_range(def.ride.graze_every[0] * 0.4, def.ride.graze_every[1] * 0.6)
	_play("idle")


func _build_model() -> void:
	var ps := load(str(def.model)) as PackedScene
	if ps == null:
		push_error("Creature: no model for %s" % species)
		return
	model = ps.instantiate() as Node3D
	model.name = "Model"
	model.scale = Vector3.ONE * float(def.scale)
	if def.has("model_shift") and model.get_child_count() > 0:
		# a rig exported far from its own origin: bring the body home
		(model.get_child(0) as Node3D).position += def.model_shift
	add_child(model)
	var colors: Dictionary = def.colors
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for i in mi.mesh.get_surface_count():
			var src := mi.get_active_material(i)
			var m := (src.duplicate() if src is StandardMaterial3D else StandardMaterial3D.new()) as StandardMaterial3D
			var mn := src.resource_name if src else ""
			if colors.has(mn):
				m.albedo_color = colors[mn]
			m.albedo_color *= def.get("tint", Color.WHITE)
			if def.get("pbr", false):
				# keep the artist's maps; blended feathers and membranes become
				# alpha-tested, which sorts correctly and costs less on a phone
				if m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
					m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
					m.alpha_scissor_threshold = 0.4
			else:
				m.roughness = 0.85
			mi.set_surface_override_material(i, m)
			_mats.append(m)
	if def.has("aura"):
		_build_aura(def.aura)
	var aps := model.find_children("*", "AnimationPlayer", true, false)
	if aps.is_empty():
		return
	anim = aps[0]
	var names := anim.get_animation_list()
	var anims: Dictionary = def.anims
	for k: String in anims:
		var want := str(anims[k])
		for n: String in names:
			if n == want or n.ends_with("|" + want):
				_clips[k] = n
				break
	for k: String in def.loops:
		if _clips.has(k):
			var a := anim.get_animation(_clips[k])
			a.loop_mode = Animation.LOOP_LINEAR


## The aura: a glowing rim pass over every surface, and (above low
## quality) motes drifting off the body: embers, snow, wisps, dust or
## feathers. Both flare when it attacks or is hit and fade as it dies.
func _build_aura(a: Dictionary) -> void:
	aura = ShaderMaterial.new()
	aura.shader = preload("res://shaders/aura_rim.gdshader")
	var col: Color = a.get("color", Color(1, 0.5, 0.2))
	aura.set_shader_parameter("aura_color", col)
	# grow is in metres; the shell is pushed out in the mesh's own units,
	# which differ from model to model (centimetre rigs, scaled skeletons)
	var unit := float(def.scale)
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		unit = (global_transform.affine_inverse() * mi.global_transform).basis.get_scale().x
		break
	aura.set_shader_parameter("grow", float(a.get("grow", 0.02)) / maxf(0.000001, unit))
	aura.set_shader_parameter("power", float(a.get("power", 2.2)))
	aura.set_shader_parameter("strength", float(a.get("strength", 1.3)))
	aura.set_shader_parameter("phase", randf() * TAU)
	for m in _mats:
		m.next_pass = aura
	var n := int(Settings.quality_value(0, 18, 32))
	if n == 0 or not a.has("motes"):
		return
	motes = GPUParticles3D.new()
	motes.name = "AuraMotes"
	motes.amount = n
	motes.lifetime = 1.8
	motes.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	var hh := float(def.height) * 0.5
	pm.emission_box_extents = Vector3(float(def.radius) * 1.3, hh, float(def.radius) * 1.3)
	pm.direction = Vector3.UP
	pm.spread = 25.0
	pm.initial_velocity_min = 0.2
	pm.initial_velocity_max = 0.7
	pm.scale_min = 0.6
	pm.scale_max = 1.2
	var ramp := Gradient.new()
	ramp.set_color(0, Color(col, 0.0))
	ramp.add_point(0.2, Color(col.lightened(0.3), 0.95))
	ramp.set_color(ramp.get_point_count() - 1, Color(col, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = ramp
	pm.color_ramp = gt
	match str(a.motes):
		"embers":
			pm.gravity = Vector3(0, 1.2, 0)
			pm.turbulence_enabled = true
		"snow":
			pm.gravity = Vector3(0, -0.6, 0)
			pm.direction = Vector3.DOWN
		"wisps":
			pm.gravity = Vector3(0, 0.5, 0)
			pm.turbulence_enabled = true
			pm.turbulence_noise_strength = 2.0
		"feathers":
			pm.gravity = Vector3(0, -1.0, 0)
			pm.angular_velocity_min = -90.0
			pm.angular_velocity_max = 90.0
		_:
			pm.gravity = Vector3(0, 0.3, 0)
	motes.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.09, 0.09) if str(a.motes) != "feathers" else Vector2(0.12, 0.2)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if str(a.motes) != "feathers" else BaseMaterial3D.BLEND_MODE_MIX
	qm.vertex_color_use_as_albedo = true
	quad.material = qm
	motes.draw_pass_1 = quad
	motes.position = Vector3.UP * (hh if medium == "land" else 0.0)
	motes.visibility_aabb = AABB(Vector3(-4, -4, -4), Vector3(8, 8, 8))
	add_child(motes)


## Plays one of our clips ("idle", "run"...) blending from the last. A
## model without an attack clip charges on its run clip instead.
func _play(key: String, speed := 1.0, blend := 0.2) -> void:
	anim_key = key
	if anim == null:
		return
	if not _clips.has(key):
		if key == "attack" and _clips.has("run"):
			key = "run"
			speed *= 1.6
		else:
			return
	var clip: String = _clips[key]
	if key == "run":
		speed *= float(def.get("run_speed", 1.0))
	if anim.current_animation != clip:
		anim.play(clip, blend)
	anim.speed_scale = speed


func has_clip(key: String) -> bool:
	return _clips.has(key)


# --------------------------------------------------------------------------
# combat interface (same as Enemy)

func is_alive() -> bool:
	return state != State.DEAD


func health_fraction() -> float:
	return health / maxf(1.0, max_health)


func combat_candidate() -> Dictionary:
	var c := global_position + Vector3.UP * (float(def.height) * 0.5 if medium == "land" else 0.0)
	return {"pos": c, "radius": float(def.radius) + 0.15}


func bend_radius() -> float:
	return float(def.bend)


func take_hit(hit: Hit) -> bool:
	if bonded:
		return false   # your own mount does not take your blows
	spook()
	if not is_alive():
		return false
	if puppet:
		if NetWorld.creature_hit_hook.is_valid():
			NetWorld.creature_hit_hook.call(self, hit)
		_flash = 0.15
		return true
	health -= hit.amount
	_flash = 0.15
	damaged.emit(self, hit)
	var src := hit.source as Node3D
	if src and is_instance_valid(src) and (target == null or not is_instance_valid(target)):
		target = src
		state = State.CHASE
	var kb := Vector3(hit.knockback.x, 0, hit.knockback.z)
	if kb.length() > 0.1 and medium == "land":
		velocity += kb.limit_length(8.0) * 0.6
	Sfx.play_at(&"hit_light", global_position, -6.0, randf_range(0.8, 0.95))
	if health <= 0.0:
		_die(hit)
	elif medium == "land" and state != State.ATTACK:
		var side := (hit.point - global_position).dot(facing.cross(Vector3.UP))
		_play("hit_l" if side > 0.0 else "hit_r", 1.2, 0.08)
		_t = 0.0
		state = State.RECOVER
	return true


func _die(_hit: Hit) -> void:
	state = State.DEAD
	health = 0.0
	_dead_t = 0.0
	remove_from_group(PlayerCombat.COMBATANT_GROUP)
	remove_from_group(Reactions.GROUP)
	collision_layer = 0
	collision_mask = 1
	if has_clip("death"):
		_play("death", 1.0, 0.1)
		if anim:
			anim.get_animation(_clips["death"]).loop_mode = Animation.LOOP_NONE
	Sfx.play_at(&"hollow_die", global_position, -8.0, 1.35 if medium != "land" else 1.1)
	died.emit(self)


# --------------------------------------------------------------------------
# senses

## The nearest living player (or friend's character) this creature can
## reach in its own medium.
func _pick_target() -> Node3D:
	var best: Node3D = null
	var bd := float(def.aggro)
	var cands: Array = []
	var p := get_tree().get_first_node_in_group(&"player") as Node3D
	if p:
		cands.append(p)
	cands.append_array(get_tree().get_nodes_in_group(&"net_player"))
	for n: Node in cands:
		var b := n as Node3D
		if b == null or not b.has_method(&"is_alive") or not b.call(&"is_alive"):
			continue
		if not _reachable(b):
			continue
		var d := b.global_position.distance_to(global_position)
		if d < bd and b.global_position.distance_to(home) < float(def.leash):
			best = b
			bd = d
	return best


func _reachable(b: Node3D) -> bool:
	match medium:
		"water":
			return water != null and _in_volume(water, b.global_position + Vector3.UP * 0.6, 0.6)
		"land":
			# not someone swimming out of its depth
			return not (b is Player and (b as Player).traversal.swimming)
	return true


static func _in_volume(w: WaterVolume, p: Vector3, pad := 0.0) -> bool:
	var size: Vector3 = w.get_meta("size", Vector3.ONE)
	var c := w.global_position
	return absf(p.x - c.x) < size.x * 0.5 + pad and absf(p.z - c.z) < size.z * 0.5 + pad \
		and p.y < w.surface + pad and p.y > c.y - size.y * 0.5 - pad


func _ground(x: float, z: float) -> float:
	if ground_at.is_valid():
		return float(ground_at.call(x, z))
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, global_position.y + 30.0, z), Vector3(x, global_position.y - 60.0, z), 1)
	var r := space.intersect_ray(q)
	return (r.position as Vector3).y if not r.is_empty() else global_position.y


# --------------------------------------------------------------------------
# the loop

func _physics_process(delta: float) -> void:
	_flash = maxf(0.0, _flash - delta)
	_far_t -= delta
	if _far_t <= 0.0:
		_far_t = 0.5
		_check_far()
	if asleep:
		return
	if puppet:
		_puppet_step(delta)
		return
	if state == State.DEAD:
		_dead_step(delta)
		return
	if rider:
		return   # MountRider moves us
	if bonded:
		_companion(delta)
		_pose(delta)
		_refresh_bond_prompt()
		return
	if ground_phase != "":
		_graze(delta)
		_pose(delta)
		_refresh_bond_prompt()
		return
	_cd = maxf(0.0, _cd - delta)
	_think -= delta
	if _think <= 0.0:
		_think = 0.25
		var t := _pick_target()
		if t:
			target = t
			if state == State.WANDER:
				state = State.CHASE
				Sfx.play_at(def.cry, global_position, -10.0, 0.7 if medium == "land" else 1.3)
				if medium == "land" and has_clip("roar"):
					_roar_t = minf(_clip_len("roar", 1.5), 2.2)
					_flare = 1.0
		elif target and (not is_instance_valid(target) or not _reachable(target) \
				or target.global_position.distance_to(home) > float(def.leash) * 1.2 or not target.call(&"is_alive")):
			target = null
			if state == State.CHASE:
				state = State.WANDER
	match medium:
		"land":
			_land(delta)
		"air":
			_air(delta)
		"water":
			_swim(delta)
	_pose(delta)


func _check_far() -> void:
	var cam := get_viewport().get_camera_3d() if get_viewport() else null
	if cam == null:
		asleep = false
		return
	# weaker devices (quality low) stop animating and drawing wildlife sooner
	var d := cam.global_position.distance_to(global_position) / float(Settings.quality_value(0.7, 1.0, 1.2))
	var far := d > SLEEP_DIST and state != State.DEAD and target == null and rider == null and not bonded \
		and (ground_phase == "" or ground_phase == "ground")   # never asleep in mid-landing
	if far != asleep:
		asleep = far
		if anim:
			anim.active = not far
	if model:
		model.visible = d < HIDE_DIST


func _turn_to(dir: Vector3, delta: float, rate := -1.0) -> void:
	var d := Vector3(dir.x, 0, dir.z)
	if d.length_squared() < 0.0001:
		return
	var want := atan2(d.x, d.z)
	_yaw = lerp_angle(_yaw, want, clampf((float(def.turn) if rate < 0.0 else rate) * delta, 0.0, 1.0))
	facing = Vector3(sin(_yaw), 0, cos(_yaw))


func _pose(delta: float) -> void:
	if model:
		model.rotation = Vector3(_pitch, _yaw + float(def.get("model_yaw", 0.0)), _roll)
		if def.has("model_pitch"):
			# a model authored upright (the drake's flight clip) flies level
			model.rotate_object_local(Vector3.RIGHT, float(def.model_pitch))
	if aura:
		_flare = maxf(_flare - delta * 1.8, 0.6 if state == State.ATTACK else (0.3 if state == State.CHASE else 0.0))
		aura.set_shader_parameter("flare", maxf(_flare, _flash * 6.0))
		aura.set_shader_parameter("fade", clampf(1.0 - _dead_t / 2.5, 0.0, 1.0) if state == State.DEAD else 1.0)
		if motes:
			motes.emitting = state != State.DEAD
	for m in _mats:
		m.emission_enabled = _flash > 0.0
		if _flash > 0.0:
			m.emission = Color(1, 0.4, 0.3)
			m.emission_energy_multiplier = 1.5


func _strike(tgt: Node3D, amount: float) -> void:
	if tgt == null or not is_instance_valid(tgt) or not tgt.has_method(&"take_hit"):
		return
	var kb := (tgt.global_position - global_position)
	kb.y = 0.0
	var hit := Hit.make(amount, Hit.Kind.LIGHT, self, kb.normalized() * 4.0)
	hit.point = tgt.global_position + Vector3.UP
	tgt.call(&"take_hit", hit)


# ----------------------------------------------------------------- land

func _land(delta: float) -> void:
	var hv := Vector3(velocity.x, 0, velocity.z)
	var want := Vector3.ZERO
	var key := "idle"
	match state:
		State.WANDER:
			if rideable():
				_graze_t -= delta
				if _graze_t <= 0.0:
					_begin_rest()
			_wander_t -= delta
			if _wander_t <= 0.0:
				_wander_t = randf_range(3.0, 7.0)
				var a := randf() * TAU
				_wander_to = home + Vector3(cos(a), 0, sin(a)) * randf_range(2.0, 9.0)
			var to := _wander_to - global_position
			to.y = 0.0
			if to.length() > 0.8:
				want = to.normalized() * float(def.walk)
				key = "move"
			else:
				key = "idle_b" if fmod(_wander_t, 6.0) > 3.0 and has_clip("idle_b") else "idle"
		State.CHASE:
			if _roar_t > 0.0:
				# the threat display: it rears and roars, facing its prey
				_roar_t -= delta
				key = "roar"
				if target:
					_turn_to(target.global_position - global_position, delta)
			elif target:
				var to := target.global_position - global_position
				to.y = 0.0
				var d := to.length()
				if d < float(def.reach) and _cd <= 0.0:
					_begin_attack()
				elif d > float(def.reach) * 0.8:
					want = to.normalized() * float(def.run)
					key = "run"
				else:
					_turn_to(to, delta)
		State.ATTACK:
			_t += delta
			key = "attack"
			var hit_at := float(def.hit_at)
			if _t < hit_at:
				want = facing * float(def.lunge) * (_t / hit_at)
			if not _hit_done and _t >= hit_at:
				_hit_done = true
				if target and target.global_position.distance_to(global_position) < float(def.reach) + 0.9:
					_strike(target, float(def.damage))
					Sfx.play_at(&"sword_hit", global_position + facing, -6.0, 0.6)
			if _t > _clip_len("attack", 1.0):
				state = State.RECOVER
				_t = 0.0
				_cd = float(def.attack_cd)
		State.RECOVER:
			_t += delta
			key = anim_key if anim_key.begins_with("hit") else "idle"
			if _t > 0.5:
				state = State.CHASE if target else State.WANDER
	want = _avoid_water(want)
	# wading: slow in water
	if _wet:
		want *= 0.55
	_footing_t -= delta
	if _footing_t <= 0.0:
		_footing_t = 0.5
		footing = Reactions.ground_at(global_position) if is_on_floor() else footing
	if footing == &"snow":
		want *= SNOW_SLOW
		if hv.length() > float(def.run) * 0.6 and randf() < delta * 3.0:
			_snow_puff(global_position, 0.7)   # powder flung up by the gallop
	hv = hv.move_toward(want, (ICE_GRIP if footing == &"ice" else 18.0) * delta)
	if want.length() > 0.1 and state != State.ATTACK:
		_turn_to(want, delta)
	velocity.x = hv.x
	velocity.z = hv.z
	velocity.y = velocity.y - GRAVITY * delta if not is_on_floor() else -1.0
	_slide()
	if key != anim_key or (state == State.ATTACK and anim_key != "attack"):
		var sp := 1.0
		if key == "move":
			sp = clampf(hv.length() / float(def.walk), 0.6, 1.5)
		_play(key, sp, 0.15 if key != "attack" else 0.08)
	_paws(delta, hv.length())
	_land_water(delta, hv)


func _begin_attack() -> void:
	state = State.ATTACK
	_t = 0.0
	_hit_done = false
	if target:
		var to := target.global_position - global_position
		_yaw = atan2(to.x, to.z)
		facing = Vector3(sin(_yaw), 0, cos(_yaw))
	_play("attack", 1.25, 0.08)
	Sfx.play_at(&"hollow_windup", global_position, -9.0, 1.4)


func _clip_len(key: String, fallback: float) -> float:
	if anim and _clips.has(key):
		return anim.get_animation(_clips[key]).length / maxf(0.1, anim.speed_scale)
	return fallback


## Land animals turn back from water deeper than their shoulder.
func _avoid_water(want: Vector3) -> Vector3:
	if want.length_squared() < 0.01:
		return want
	var ahead := global_position + want.normalized() * 1.6
	var g := _ground(ahead.x, ahead.z)
	for w: WaterVolume in _all_waters():
		if _in_volume(w, Vector3(ahead.x, g + 0.1, ahead.z)) and w.surface - g > float(def.height) * 0.75:
			return Vector3.ZERO
	return want


func _all_waters() -> Array:
	var out := []
	for n: Node in get_tree().get_nodes_in_group(&"water_volume"):
		out.append(n)
	return out


## A paw print per stride on soft ground (Reactions decides which is soft),
## front and back feet on alternate sides.
func _paws(delta: float, speed: float) -> void:
	if not is_on_floor() or speed < 0.4:
		return
	_stride += speed * delta
	var stride := lerpf(0.55, 1.3, clampf(speed / float(def.run), 0.0, 1.0))
	if _stride < stride:
		return
	_stride = 0.0
	_side = -_side
	var right := facing.cross(Vector3.UP).normalized()
	var half_len := 0.5
	for k: float in [half_len, -half_len * 0.8]:
		var at := global_position + facing * k + right * 0.13 * _side
		at.y = _ground(at.x, at.z)
		var surf := Reactions.step(at, facing, _side, Vector3.UP, float(def.paw))
		if surf != &"" and surf != &"ice":
			prints_made += 1
		footing = surf
	if speed > float(def.walk) * 1.5:
		Sfx.play_at(&"step_%d" % (randi() % 4), global_position, -22.0, 1.4)


func _land_water(delta: float, hv: Vector3) -> void:
	_waters = _waters.filter(func(w: WaterVolume) -> bool: return is_instance_valid(w))
	var wet := not _waters.is_empty() and global_position.y < _waters[0].surface - 0.05
	if wet and not _wet and hv.length() + absf(velocity.y) > 1.5:
		WaterFx.splash(get_parent(), Vector3(global_position.x, _waters[0].surface, global_position.z), 0.8)
		splashes_made += 1
	_wet = wet
	if wet and hv.length() > 0.8:
		_wake_t -= delta
		if _wake_t <= 0.0:
			_wake_t = 0.2
			WaterFx.wake(get_parent(), Vector3(global_position.x, _waters[0].surface, global_position.z), hv, 0.9)
			wakes_made += 1


func enter_water(w: WaterVolume) -> void:
	if w not in _waters:
		_waters.append(w)


func leave_water(w: WaterVolume) -> void:
	_waters.erase(w)


# ------------------------------------------------------------------ air

func _air(delta: float) -> void:
	var alt := float(def.altitude)
	var g := _ground(global_position.x, global_position.z)
	var want := Vector3.ZERO
	var key := "move"
	match state:
		State.WANDER, State.RECOVER:
			if rideable() and state == State.WANDER:
				_graze_t -= delta
				if _graze_t <= 0.0:
					_begin_graze()
			# circle the home on the wind; glide most of the time
			_orbit_a += delta * float(def.walk) / float(def.orbit)
			var p := home + Vector3(cos(_orbit_a), 0, sin(_orbit_a)) * float(def.orbit)
			var gp := _ground(p.x, p.z)
			p.y = maxf(home.y, gp) + alt
			want = (p - global_position).limit_length(1.0) * float(def.walk)
			key = "glide" if sin(_orbit_a * 3.0) > -0.2 and has_clip("glide") else "move"
			if state == State.RECOVER:
				_t += delta
				if _t > 2.0:
					state = State.CHASE if target else State.WANDER
			elif target and _cd <= 0.0:
				state = State.CHASE
		State.CHASE:
			if target == null:
				state = State.WANDER
			elif _cd > 0.0:
				state = State.RECOVER
				_t = 0.0
			else:
				# dive: aim at the prey's chest, from above
				var aim := target.global_position + Vector3.UP * 1.1
				var to := aim - global_position
				want = to.normalized() * float(def.run)
				key = "move"
				if to.length() < float(def.reach) + 0.4:
					_strike(target, float(def.damage))
					Sfx.play_at(&"whoosh_0", global_position, -4.0, 0.7)
					_cd = float(def.attack_cd)
					state = State.RECOVER
					_t = 0.0
					velocity.y = 6.0
	velocity = velocity.move_toward(want, (9.0 if state == State.CHASE else 4.0) * delta)
	# never into the ground
	var h := global_position.y - g
	if h < 0.8 and velocity.y < 0.0:
		velocity.y = maxf(velocity.y, 2.0)
	_turn_to(velocity, delta, float(def.turn) * (2.0 if state == State.CHASE else 1.0))
	# bank into turns, pitch with the climb
	var lat := velocity.normalized().dot(facing.cross(Vector3.UP))
	_roll = lerpf(_roll, clampf(-lat * 1.2, -0.7, 0.7), 3.0 * delta)
	_pitch = lerpf(_pitch, clampf(-velocity.y / maxf(4.0, velocity.length()), -0.8, 0.6), 3.0 * delta)
	_slide()
	if key != anim_key:
		_play(key, 1.0, 0.4)
	if anim and anim_key == "move":
		anim.speed_scale = 1.6 if state == State.CHASE else 1.0
	# downdraft: low over the ground, grass flattens under the wings; low
	# over the sea, it snatches at the water
	h = global_position.y - _ground(global_position.x, global_position.z)
	if h < 3.0:
		if not is_in_group(Reactions.GROUP):
			add_to_group(Reactions.GROUP)
		_down_t -= delta
		if _down_t <= 0.0:
			_down_t = 0.35
			var below := Vector3(global_position.x, _ground(global_position.x, global_position.z), global_position.z)
			Reactions.blast(below, 2.2, 0.0, 0.5)
			if Reactions.ground_at(below) == &"snow":
				_snow_puff(below, 1.6)   # the wings lift a cloud of powder
			for w: WaterVolume in _all_waters():
				if _in_volume(w, Vector3(below.x, w.surface - 0.1, below.z)) and global_position.y - w.surface < 2.0:
					WaterFx.splash(get_parent(), Vector3(below.x, w.surface, below.z), 0.6)
					splashes_made += 1
					break
	elif is_in_group(Reactions.GROUP):
		remove_from_group(Reactions.GROUP)


# --------------------------------------------------------------------------
# a mount on its own: grazing (wild) and keeping near its rider (bonded)

func _begin_graze() -> void:
	_graze_spot = _open_ground_near(home, 1.0, 7.0)
	ground_phase = "down"
	_t = 0.0
	_stuck_t = 0.0


## A spot round `c` with nothing standing on it (no tree, rock or roof
## above the bare ground), so a landing body can reach it. Falls back to
## the last try.
func _open_ground_near(c: Vector3, r0: float, r1: float) -> Vector3:
	var p := c
	var space := get_world_3d().direct_space_state if is_inside_tree() else null
	for i in 10:
		var a := randf() * TAU
		p = c + Vector3(cos(a), 0.0, sin(a)) * randf_range(r0, r1)
		p.y = _ground(p.x, p.z)
		if p.y < RegionBuilder.SEA_LEVEL + 0.2:
			continue
		if space == null:
			return p
		var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 25.0, p + Vector3.DOWN * 0.5, 1)
		q.exclude = [get_rid()]
		var hit := space.intersect_ray(q)
		if hit.is_empty() or (hit.position as Vector3).y < p.y + 0.35:
			var ok := true
			for o: Vector3 in [Vector3(1.2, 0, 0), Vector3(-1.2, 0, 0), Vector3(0, 0, 1.2), Vector3(0, 0, -1.2)]:
				var q2 := PhysicsRayQueryParameters3D.create(p + o + Vector3.UP * 25.0, p + o + Vector3.DOWN * 0.5, 1)
				q2.exclude = [get_rid()]
				var h2 := space.intersect_ray(q2)
				if not h2.is_empty() and (h2.position as Vector3).y > _ground(p.x + o.x, p.z + o.z) + 0.6:
					ok = false
					break
			if ok:
				return p
	return p


## Wild: lands near home, grazes a while (the only time a hand can reach
## it), then takes to the air again. A player running at it spooks it.
func _graze(delta: float) -> void:
	_t += delta
	if medium == "water":
		_sea_rest(delta)
		return
	if medium != "air":
		_rest(delta)
		return
	match ground_phase:
		"down":
			if _descend_to(_graze_spot, delta):
				ground_phase = "ground"
				graze_landings += 1
				_graze_t = randf_range(def.ride.graze_for[0], def.ride.graze_for[1])
				_touchdown()
		"ground":
			_graze_t -= delta
			_stand(delta, Vector3.ZERO)
			for pl: Node in get_tree().get_nodes_in_group(&"player"):
				var pp := pl as Player
				if pp and pp.global_position.distance_to(global_position) < 7.0 and pp.is_sprinting() \
						and Vector2(pp.velocity.x, pp.velocity.z).length() > 5.0:
					spook()
					return
			if _graze_t <= 0.0:
				ground_phase = "up"
		"up":
			if _ascend(delta, float(def.altitude) * 0.8):
				ground_phase = ""
				state = State.WANDER
				_graze_t = randf_range(def.ride.graze_every[0], def.ride.graze_every[1])


## A land mount lies down where it is for a while (eating, head low): the
## only time a hand can reach it.
func _begin_rest() -> void:
	ground_phase = "ground"
	graze_landings += 1
	_graze_t = randf_range(def.ride.graze_for[0], def.ride.graze_for[1])
	_t = 0.0


func _rest(delta: float) -> void:
	_graze_t -= delta
	_stand(delta, Vector3.ZERO)
	_play_if("eat" if fmod(_t, 14.0) < 8.0 and has_clip("eat") else "idle_b", 1.0)
	for pl: Node in get_tree().get_nodes_in_group(&"player"):
		var pp := pl as Player
		if pp and pp.global_position.distance_to(global_position) < 7.0 and pp.is_sprinting() \
				and Vector2(pp.velocity.x, pp.velocity.z).length() > 5.0:
			spook()
			return
	if _graze_t <= 0.0:
		ground_phase = ""
		state = State.WANDER
		_graze_t = randf_range(def.ride.graze_every[0], def.ride.graze_every[1])


## Bonded: walks after its rider on the ground, flies to catch up when far
## (or over water), lands beside them.
func _companion(delta: float) -> void:
	var t := follow_target
	if t == null or not is_instance_valid(t):
		for pl: Node in get_tree().get_nodes_in_group(&"player"):
			t = pl as Node3D
			break
		follow_target = t
	if medium == "water":
		_sea_companion(delta, t)
		return
	if t == null:
		_stand(delta, Vector3.ZERO)
		return
	var to := t.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	if ground_phase == "":
		ground_phase = "ground" if medium != "air" or global_position.y - _ground(global_position.x, global_position.z) < 0.5 else "fly"
	match ground_phase:
		"ground":
			var spot := t.global_position - to.normalized() * 3.5
			var want := Vector3.ZERO
			if dist > 4.5:
				var sp: float = def.ride.walk if dist < 9.0 else def.ride.trot
				want = to.normalized() * sp
			var ahead := global_position + to.normalized() * 1.5
			var wet := _ground(ahead.x, ahead.z) < RegionBuilder.SEA_LEVEL - 0.5
			if medium != "air":
				# on foot: gallop to catch up, stop at deep water, and if left
				# far behind come round to you (a land mount cannot fly)
				if dist > 14.0:
					want = to.normalized() * float(def.ride.gallop) * 0.85
				if wet:
					want = Vector3.ZERO
				if dist > 70.0:
					_catch_up(t)
					return
				if _sidestep_t > 0.0:
					_sidestep_t -= delta
					want = _sidestep * want.length()
				# no metre gained on you in 5 s (a wall it cannot get round):
				# it comes round to you
				if dist < 6.0 or dist > _best_d + 3.0 or dist < _best_d - 1.0:
					_best_d = dist
					_progress_t = 0.0
				else:
					_progress_t += delta
					if _progress_t > 5.0:
						_progress_t = 0.0
						_catch_up(t)
						return
				if _blocked(delta, want):
					return
			elif dist > 30.0 or (dist > 6.0 and wet) or absf(t.global_position.y - global_position.y) > 6.0:
				ground_phase = "up"
				_t = 0.0
			_stand(delta, want)
			_graze_spot = spot
		"hop":
			_t += delta
			velocity.y -= 22.0 * delta
			_slide()
			if _t > 0.15 and velocity.y <= 0.0 and (is_on_floor() \
					or global_position.y - _ground(global_position.x, global_position.z) < 0.08):
				ground_phase = "ground"
				_touchdown()
			elif _t > 2.5:
				ground_phase = "ground"
		"up":
			if _ascend(delta, 7.0):
				ground_phase = "fly"
		"fly":
			var aim := t.global_position + Vector3.UP * 6.0 - to.normalized() * 4.0
			var v := (aim - global_position)
			var sp2 := clampf(v.length() * 1.2, 4.0, float(def.ride.fly))
			velocity = velocity.move_toward(v.normalized() * sp2, 10.0 * delta)
			_turn_to(velocity, delta, float(def.ride.air_turn) * 2.0)
			_pitch = lerpf(_pitch, clampf(-velocity.y / maxf(4.0, velocity.length()), -0.6, 0.5), 3.0 * delta)
			_slide()
			_play_if("move", 1.2)
			var below := t.global_position
			var dry := _ground(below.x, below.z) > RegionBuilder.SEA_LEVEL + 0.2
			if dist < 7.0 and dry and t is Player and (t as Player).is_on_floor():
				_graze_spot = _open_ground_near(t.global_position, 3.0, 5.0)
				ground_phase = "down"
				_stuck_t = 0.0
		"down":
			if _descend_to(_graze_spot, delta):
				ground_phase = "ground"
				_touchdown()


# ------------------------------------------------------------- the sea mount

## The sea's surface over us (waves and all).
func sea_top() -> float:
	if water and is_instance_valid(water):
		return water.surface + water.wave_at(global_position)
	return RegionBuilder.SEA_LEVEL


## Deep enough here for a sea mount's body (the bed well under it).
func sea_deep_at(x: float, z: float, need := 2.4) -> bool:
	return _ground(x, z) < RegionBuilder.SEA_LEVEL - need


## A wild sea mount lies at the surface for a while, its back out of the
## water: the only time a swimmer can reach it with food.
func _sea_rest(delta: float) -> void:
	_graze_t -= delta
	_bob(delta, Vector3.ZERO)
	if _graze_t <= 0.0:
		ground_phase = ""
		state = State.WANDER
		_graze_t = randf_range(def.ride.graze_every[0], def.ride.graze_every[1])


## At the surface, its back out: moves along `want` (flat), never into the
## shallows, turning at its own rate.
func _bob(delta: float, want: Vector3) -> void:
	var top := sea_top()
	var fy := top - float(def.ride.float)
	want.y = 0.0
	if want.length() > 0.1:
		var v := Vector2(velocity.x, velocity.z).length()
		var ahead := global_position + want.normalized() * (float(def.radius) + 2.0 + v * v / 8.0)
		if not sea_deep_at(ahead.x, ahead.z):
			want = Vector3.ZERO   # shallows ahead: it will not beach itself
	var hv := Vector3(velocity.x, 0.0, velocity.z).move_toward(want, 4.0 * delta)
	velocity = Vector3(hv.x, clampf((fy - global_position.y) * 3.0, -4.0, 4.0), hv.z)
	if want.length() > 0.1:
		_turn_to(want, delta, float(def.ride.turn))
	_pitch = lerpf(_pitch, 0.0, 3.0 * delta)
	_roll = lerpf(_roll, 0.0, 3.0 * delta)
	_slide()
	sea_anim(hv.length(), false)
	sea_wake(delta, hv, top)


## The swim cycle for how fast it goes: lying still, swimming along the
## surface, or the full stroke at speed and under the water.
func sea_anim(speed: float, under: bool) -> void:
	var r: Dictionary = def.ride
	if speed < 0.4 and not under:
		_play_if("idle", 1.0)
	elif under or speed > float(r.cruise) * 0.8:
		_play_if("run", clampf(speed / float(r.clip_speed), 0.6, 2.0))
	else:
		_play_if("move", clampf(speed / (float(r.clip_speed) * 0.6), 0.6, 1.8))


## A wake while it moves along the surface.
func sea_wake(delta: float, hv: Vector3, top: float) -> void:
	if top - global_position.y > 1.4 or hv.length() < 1.5:
		return
	_wake_t -= delta
	if _wake_t <= 0.0:
		_wake_t = 0.2
		WaterFx.wake(get_parent(), Vector3(global_position.x, top, global_position.z), hv, 1.2)
		wakes_made += 1


## Bonded, at sea: it swims beside you while you are in the water, waits
## off the shore while you are on land, and comes round to you (on
## open water near you) when left far behind.
func _sea_companion(delta: float, t: Node3D) -> void:
	ground_phase = "ground"
	if t == null:
		_bob(delta, Vector3.ZERO)
		return
	var pl := t as Player
	var in_sea := pl != null and pl.traversal.swimming
	var to := t.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	var want := Vector3.ZERO
	if in_sea:
		if dist > 90.0 and _sea_catch_up(t):
			return
		if dist > 5.0:
			var r: Dictionary = def.ride
			var sp := float(r.swim) if dist < 12.0 else (float(r.cruise) if dist < 30.0 else float(r.sprint))
			want = to.normalized() * sp
	elif global_position.distance_to(home) > 4.0:
		var back := home - global_position
		back.y = 0.0
		want = back.normalized() * float(def.ride.swim)   # waits where you left the water
	_bob(delta, want)


## Left far behind at sea: placed on open water near you, with a splash.
func _sea_catch_up(t: Node3D) -> bool:
	var c := t.global_position
	for i in 16:
		var a := TAU * float(i) / 16.0
		var q := c + Vector3(cos(a), 0.0, sin(a)) * 6.0
		if sea_deep_at(q.x, q.z):
			global_position = Vector3(q.x, sea_top() - float(def.ride.float), q.z)
			velocity = Vector3.ZERO
			reset_physics_interpolation()
			home = global_position
			WaterFx.splash(get_parent(), Vector3(q.x, sea_top(), q.z), 1.6)
			catch_ups += 1
			return true
	return false


## A land companion running into a ledge or a wall: it leaps up a ledge it
## can clear and runs along one it cannot. True when it leapt (the step is
## done).
func _blocked(delta: float, want: Vector3) -> bool:
	var moving := Vector2(velocity.x, velocity.z).length()
	if want.length() < 2.0 or moving > want.length() * 0.35:
		_stuck_t = maxf(0.0, _stuck_t - delta * 2.0)
		return false
	_stuck_t += delta
	if _stuck_t < 0.35:
		return false
	var dir := Vector3(want.x, 0.0, want.z).normalized()
	var g0 := _ground(global_position.x, global_position.z)
	var top := g0
	for d: float in [1.0, 1.6, 2.2]:
		var q := global_position + dir * d
		top = maxf(top, _surface(q))
	var rise := top - g0
	if rise > 0.3 and rise < 3.2 and _sidestep_t <= 0.0:
		# a ledge: leap up onto it
		ground_phase = "hop"
		_t = 0.0
		_stuck_t = 0.0
		hops += 1
		velocity = dir * 5.0 + Vector3.UP * sqrt(2.0 * 22.0 * (rise + 0.7))
		_turn_to(dir, 1.0, 50.0)
		_play_if("leap" if has_clip("leap") else "run", 1.0)
		Sfx.play_at(&"whoosh_0", global_position, -6.0, 0.8)
		return true
	if _sidestep_t <= 0.0:
		# too tall: run along it for a moment, towards the side nearer to you
		var side := dir.cross(Vector3.UP)
		if randf() < 0.5:
			side = -side
		_sidestep = (side * 0.8 + dir * 0.2).normalized()
		_sidestep_t = 1.4
	return false


## The top of whatever stands at `p` (terrain, rock, a wall), by a ray.
func _surface(p: Vector3) -> float:
	var g := _ground(p.x, p.z)
	if not is_inside_tree():
		return g
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, global_position.y + 6.0, p.z), Vector3(p.x, g - 0.5, p.z), 1)
	q.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return maxf(g, (hit.position as Vector3).y) if not hit.is_empty() else g


## A land mount left far behind (over the sea, through a fast-travel)
## comes round to you: placed on open ground near you, with a puff of dust.
func _catch_up(t: Node3D) -> void:
	var at := _open_ground_near(t.global_position, 4.0, 7.0)
	if at.y < RegionBuilder.SEA_LEVEL + 0.2:
		# no dry ground about: at your heels, if you stand on dry land
		var tp := t.global_position
		at = Vector3(tp.x, maxf(tp.y, _ground(tp.x, tp.z)), tp.z) - Vector3(facing.x, 0.0, facing.z).normalized() * 1.5
		at.y = maxf(_ground(at.x, at.z), tp.y - 0.5)
		if _ground(tp.x, tp.z) < RegionBuilder.SEA_LEVEL + 0.2:
			return
	_best_d = 0.0
	_progress_t = 0.0
	global_position = at
	velocity = Vector3.ZERO
	reset_physics_interpolation()
	VFX.dust(get_parent(), at, 1.4, Color(0.7, 0.66, 0.58))
	catch_ups += 1


## Flies down to `spot`; true once standing on it.
func _descend_to(spot: Vector3, delta: float) -> bool:
	var to := spot - global_position
	var flat := Vector3(to.x, 0.0, to.z)
	var hv := flat.limit_length(1.0) * minf(float(def.walk), flat.length() * 1.5 + 1.0)
	# settle steadily (never an ever-slower creep): at least 1.4 m/s down
	# until the hooves touch, slower when still well off to the side
	var vy := clampf(to.y * 1.5, -5.0, 1.0)
	if to.y < 0.0:
		vy = minf(vy, -1.4 if flat.length() < 2.5 else -0.4)
	velocity = velocity.move_toward(Vector3(hv.x, vy, hv.z), 10.0 * delta)
	_turn_to(flat if flat.length() > 0.3 else facing, delta)
	_pitch = lerpf(_pitch, 0.15, 3.0 * delta)
	_roll = lerpf(_roll, 0.0, 3.0 * delta)
	_slide()
	_play_if("move", 1.3)
	var touched := get_slide_collision_count() > 0 and global_position.y - spot.y < 0.6
	# caught on something above the spot (a branch, a roof): try elsewhere
	if get_slide_collision_count() > 0 and not touched and velocity.length() < 1.0 + absf(vy):
		_stuck_t += delta
		if _stuck_t > 1.2:
			_stuck_t = 0.0
			_graze_spot = _open_ground_near(global_position, 3.0, 9.0)
			velocity.y = 3.0
	return (global_position.y - spot.y < 0.15 or touched) and flat.length() < 1.5


## Climbs to `alt` above the ground; true once there.
func _ascend(delta: float, alt: float) -> bool:
	var g := _ground(global_position.x, global_position.z)
	velocity = velocity.move_toward(facing * 3.0 + Vector3.UP * 5.0, 10.0 * delta)
	_pitch = lerpf(_pitch, -0.35, 4.0 * delta)
	_slide()
	_play_if("move", 1.6)
	if anim and _t < 0.1:
		Reactions.blast(Vector3(global_position.x, g, global_position.z), 3.0, 0.0, 0.7)
	return global_position.y - g > alt


## On its feet: walks toward `want` (m/s, flat), held on the ground.
func _stand(delta: float, want: Vector3) -> void:
	var g := _ground(global_position.x, global_position.z)
	var hv := Vector3(velocity.x, 0.0, velocity.z).move_toward(want, 6.0 * delta)
	velocity = Vector3(hv.x, (g - global_position.y) * 10.0, hv.z)
	if want.length() > 0.1:
		_turn_to(want, delta, float(def.ride.turn))
	_pitch = lerpf(_pitch, 0.0, 4.0 * delta)
	_roll = lerpf(_roll, 0.0, 4.0 * delta)
	_slide()
	var sp := hv.length()
	walk_anim(sp)
	if def.ride.has("hoof") and sp > 0.4:
		_paws_with(delta, sp, float(def.ride.hoof))


## The walk cycle at the speed we cover ground (a still pose when stopped).
func walk_anim(speed: float) -> void:
	var r: Dictionary = def.ride
	if medium != "air" and speed < 0.3 and has_clip("idle"):
		_play_if("idle", 1.0)
		return
	if r.has("gallop_clip_speed") and speed > (float(r.walk) + float(r.trot)) * 0.5:
		# a gallop cycle, matched to the ground it covers
		_play_if("run", clampf(speed / float(r.gallop_clip_speed), 0.45, 1.8))
		return
	_play_if("walk", 1.0)
	if anim and anim_key == "walk":
		anim.speed_scale = clampf(speed / float(r.walk_clip_speed), 0.0, 4.5)


func _play_if(key: String, speed: float) -> void:
	if anim_key != key:
		_play(key, 1.0, 0.35)
	if anim and key != "walk":
		anim.speed_scale = speed


## Hooves on the ground after a landing: a thud, dust, the grass pressed.
func _touchdown() -> void:
	var at := global_position
	Reactions.blast(at, 2.6, 0.0, 0.8)
	Sfx.play_at(&"step_2", at, -6.0, 0.55)
	if Reactions.ground_at(at) == &"snow":
		_snow_puff(at, 1.6)
	velocity = Vector3.ZERO


## Hoof prints at a stride for any body size (`size` the print scale).
func _paws_with(delta: float, speed: float, size: float) -> void:
	_stride += speed * delta
	var stride := lerpf(0.7, 1.8, clampf(speed / 11.0, 0.0, 1.0))
	if _stride < stride:
		return
	_stride = 0.0
	_side = -_side
	var at := global_position + facing.cross(Vector3.UP) * 0.25 * float(_side)
	var surf := Reactions.step(at, facing, _side, Vector3.UP, size)
	if surf != &"":
		prints_made += 1


## Powder snow thrown up round `at` (a dust burst in white).
func _snow_puff(at: Vector3, radius: float) -> void:
	VFX.dust(get_parent(), at, radius, Color(0.92, 0.95, 1.0))
	puffs_made += 1


# ---------------------------------------------------------------- water

func _swim(delta: float) -> void:
	if water == null or not is_instance_valid(water):
		return
	var top := water.surface + water.wave_at(global_position)
	var floor_y := _ground(global_position.x, global_position.z)
	var want := Vector3.ZERO
	var key := "move"
	if _leap:
		# out of the water: a ballistic arc back in
		velocity.y -= GRAVITY * delta
		_slide()
		_pitch = lerpf(_pitch, clampf(-velocity.y * 0.12, -1.2, 1.2), 6.0 * delta)
		if global_position.y < top and velocity.y < 0.0:
			_leap = false
			WaterFx.splash(get_parent(), Vector3(global_position.x, top, global_position.z), 1.3)
			Sfx.play_at(&"splash", global_position, -6.0, 1.1)
			splashes_made += 1
		_pose(delta)
		return
	match state:
		State.WANDER:
			if rideable():
				_graze_t -= delta
				if _graze_t <= 0.0:
					_begin_rest()
					return
			_wander_t -= delta
			if _wander_t <= 0.0 or global_position.distance_to(_wander_to) < 0.8:
				_wander_t = randf_range(3.0, 6.0)
				var a := randf() * TAU
				_wander_to = home + Vector3(cos(a), randf_range(-0.6, 0.6), sin(a)) * randf_range(1.5, 6.0)
			want = (_wander_to - global_position).normalized() * float(def.walk)
		State.CHASE:
			if target:
				var aim := target.global_position + Vector3.UP * 0.5
				var to := aim - global_position
				if to.length() < float(def.reach) and _cd <= 0.0:
					state = State.ATTACK
					_t = 0.0
					_hit_done = false
					_play("attack", 1.6, 0.08)
				else:
					want = to.normalized() * float(def.run)
				# a fast fish just under the surface sometimes leaps clear
				if top - global_position.y < 0.7 and velocity.length() > 3.5 and randf() < delta * 0.35:
					_leap = true
					velocity = Vector3(velocity.x, 6.5, velocity.z)
					WaterFx.splash(get_parent(), Vector3(global_position.x, top, global_position.z), 0.9)
					splashes_made += 1
		State.ATTACK:
			_t += delta
			key = "attack"
			if target:
				want = (target.global_position + Vector3.UP * 0.5 - global_position).normalized() * float(def.lunge)
			if not _hit_done and _t >= float(def.hit_at):
				_hit_done = true
				if target and target.global_position.distance_to(global_position) < float(def.reach) + 0.8:
					_strike(target, float(def.damage))
					# a fire beast's bite sets the ground under its prey alight
					if str(def.get("aura", {}).get("motes", "")) == "embers":
						Elements.ignite_at(target.global_position, 1.5)
					Sfx.play_at(&"hit_light", global_position, -4.0, 1.6)
			if _t > 0.6:
				state = State.RECOVER
				_t = 0.0
				_cd = float(def.attack_cd)
		State.RECOVER:
			_t += delta
			want = -facing * float(def.walk)
			if _t > 0.5:
				state = State.CHASE if target else State.WANDER
	velocity = velocity.move_toward(want, 8.0 * delta)
	# stay in the water: under the surface, over the bed, inside the box
	var p := global_position + velocity * delta
	var size: Vector3 = water.get_meta("size", Vector3.ONE)
	var c := water.global_position
	var lo := Vector3(c.x - size.x * 0.5 + 0.5, floor_y + 0.3, c.z - size.z * 0.5 + 0.5)
	var hi := Vector3(c.x + size.x * 0.5 - 0.5, top - 0.25, c.z + size.z * 0.5 - 0.5)
	if p.y > hi.y:
		velocity.y = minf(velocity.y, (hi.y - global_position.y) / maxf(delta, 0.001))
	if p.y < lo.y:
		velocity.y = maxf(velocity.y, (lo.y - global_position.y) / maxf(delta, 0.001))
	for ax: int in [0, 2]:
		if p[ax] < lo[ax] or p[ax] > hi[ax]:
			velocity[ax] = 0.0
	_turn_to(velocity, delta)
	_pitch = lerpf(_pitch, clampf(-velocity.y / maxf(2.0, velocity.length()), -0.6, 0.6), 4.0 * delta)
	_slide()
	if key != anim_key:
		_play(key, 1.0, 0.15)
	if anim and anim_key == "move":
		anim.speed_scale = clampf(velocity.length() / float(def.walk), 0.7, 2.5)
	# a wake when it runs just under the surface
	if top - global_position.y < 0.6 and Vector2(velocity.x, velocity.z).length() > 1.5:
		_wake_t -= delta
		if _wake_t <= 0.0:
			_wake_t = 0.25
			WaterFx.wake(get_parent(), Vector3(global_position.x, top, global_position.z), velocity, 0.6)
			wakes_made += 1


## Making it leap now (tests, and a hook for later behaviour).
func leap() -> void:
	if medium == "water" and not _leap:
		_leap = true
		velocity = Vector3(facing.x * 3.0, 6.5, facing.z * 3.0)


func is_leaping() -> bool:
	return _leap


# ----------------------------------------------------------------- death

func _dead_step(delta: float) -> void:
	_dead_t += delta
	match medium:
		"land":
			velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
			velocity.y = velocity.y - GRAVITY * delta if not is_on_floor() else -1.0
			_slide()
			if not has_clip("death"):
				# no death clip: it staggers and topples onto its side
				_roll = lerpf(_roll, PI * 0.5 * float(_side), clampf(delta * 3.2, 0.0, 1.0))
				if anim:
					anim.speed_scale = maxf(0.0, anim.speed_scale - delta * 1.5)
		"air":
			# tumbles out of the sky, wings limp
			velocity.y -= GRAVITY * 0.7 * delta
			velocity.x = move_toward(velocity.x, 0.0, 2.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 2.0 * delta)
			_roll += delta * 6.0
			_pitch = lerpf(_pitch, -1.2, 2.0 * delta)
			if anim:
				anim.speed_scale = maxf(0.0, anim.speed_scale - delta * 2.0)
			var g := _ground(global_position.x, global_position.z)
			if global_position.y > g + 0.2:
				_slide()
			else:
				velocity = Vector3.ZERO
		"water":
			# belly up, drifting to the surface
			_roll = lerpf(_roll, PI, 2.5 * delta)
			if anim:
				anim.speed_scale = maxf(0.0, anim.speed_scale - delta)
			if water and is_instance_valid(water):
				var top := water.surface + water.wave_at(global_position)
				global_position.y = move_toward(global_position.y, top - 0.15, 0.8 * delta)
	_pose(delta)
	if _dead_t > 6.0:
		var k := clampf((_dead_t - 6.0) / 1.0, 0.0, 1.0)
		if model:
			model.scale = Vector3.ONE * float(def.scale) * (1.0 - k * 0.98)
		if k >= 1.0:
			queue_free()


# ---------------------------------------------------------------- co-op

## Host side: what a client needs to draw us.
func net_state() -> Array:
	return [net_id, species, global_position, _yaw, _pitch, _roll, anim_key, health_fraction(), not is_alive()]


## Client side: the host's word.
func net_update(pos: Vector3, yaw: float, pitch: float, roll: float, key: String, frac: float, dead: bool) -> void:
	if _net_to == Vector3.ZERO or global_position.distance_to(pos) > 15.0:
		global_position = pos
	_net_to = pos
	_net_yaw = yaw
	_pitch = pitch
	_roll = roll
	health = frac * max_health
	if dead and state != State.DEAD:
		state = State.DEAD
		remove_from_group(PlayerCombat.COMBATANT_GROUP)
		remove_from_group(Reactions.GROUP)
		collision_layer = 0
	if key != "" and key != anim_key:
		_play(key, 1.0, 0.15)


func _puppet_step(delta: float) -> void:
	var k := 1.0 - exp(-12.0 * delta)
	var before := global_position
	global_position = global_position.lerp(_net_to, k)
	_yaw = lerp_angle(_yaw, _net_yaw, k)
	facing = Vector3(sin(_yaw), 0, cos(_yaw))
	var v := (global_position - before) / maxf(delta, 0.001)
	if medium == "land" and is_alive():
		_paws(delta, Vector2(v.x, v.z).length())
	elif def.has("ride") and def.ride.has("hoof") and is_alive() \
			and global_position.y - _ground(global_position.x, global_position.z) < 0.3:
		_paws_with(delta, Vector2(v.x, v.z).length(), float(def.ride.hoof))   # a mount on its feet
	_pose(delta)


## move_and_slide, then lean on any loose prop the body ran into
## (PhysicsProp), harder for a bigger body: a galloping horse shoves a crate
## aside instead of stopping dead against it, as a character body would.
func _slide() -> void:
	move_and_slide()
	var r := float(def.get("radius", 0.4)) if def else 0.4
	var strength := clampf(r * r * 12.0, 1.0, 10.0)
	var delta := get_physics_process_delta_time()
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var prop := c.get_collider() as PhysicsProp
		if prop == null:
			continue
		var n := -c.get_normal()
		n.y = 0.0
		if n.length_squared() < 0.0001:
			continue
		if Vector3(velocity.x, 0.0, velocity.z).dot(n.normalized()) > -0.5:
			prop.push_from(n, delta, strength)

