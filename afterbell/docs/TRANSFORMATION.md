# null-mythology: transformation audit and plan

Brief: the owner's "Complete gameplay, graphics, physics & UI transformation"
(2026-12-16), with two reference shots: a dusty ruined arena with a monster
fight, and a sunlit forest path. This file is the audit the brief asks for
first, the staged plan, and the running report (implemented, remaining,
missing assets, limits, measurements, test results). Statuses follow the
project rule: VERIFIED only after real play; TESTED = automated tests pass.

## 1. Audit: what exists (keep), what is weak, what is missing

| Brief section | Exists now (file) | Gap against the brief and references |
|---|---|---|
| 1 Environment | Continent of 10 lands streamed without fades; PBR terrain (grass, rock, sand) with wetness, snow, scorch; day/night, weather, rain; fire and elements; Sketchfab set pieces (temple, ruins, towers, cliffs, lighthouse); depth fog; AgX tonemap and glow | Lighting is already layered (sun follows the clock, ambient mixes sky colour, height mist at dawn and in rain, cloud softens shadows), but the ground is one grass tone over whole hillsides with visible tiling and no bare earth, and midday has almost no aerial haze; houses are plain whitewashed boxes; no caves or castles; forests sparse next to the reference |
| 2 Movement | Acceleration, turning, sprint with stamina, coyote time, jump buffer, landing weight, slopes, climbing, swimming, speed-blended loco, stride fitting, **foot planting IK** (0.12) | No turn-in-place or stop clips (library has none); momentum OK |
| 3 Combat | Light chain, held charged strike, aerial strikes and plunge, dodge roll with i-frames and perfect dodge, block with chip and stamina, parry with stun, lock-on, weapon families, specials, hit numbers, hitstop (`Region.time_fx`), shake, hit sparks, slash trails, sounds, combo window, stamina costs, enemy telegraphs | Swings share a few library clips; the hero's own weapon trail is generic |
| 4 Physics | Collision layers, knockback, PhysicsProp crates and loose props, breakables, grab and throw, explosion pushes | No ragdolls (none of the rigs ship physical bones) |
| 5 Enemy AI | `enemy.gd`, `enemy_senses.gd` (sight, hearing), patrol, chase, ranges, attack patterns, dodges, stagger, retreat, group token director (`combat_director.gd`), bosses with phases | Good base; boss intros exist |
| 6 Camera | SpringArm collision, orbit, distance setting, recentre, combat framing, lock-on, shake, FOV kick, cinematic camera | Fine |
| 7 HUD | Two layouts (landscape/portrait), editable layout, vitals and XP bars, minimap, contextual interact, icon set | Round buttons carry text labels (SPRINT, STRIKE...), no portrait or level badge styling, mixed sizes; looks like debug controls next to the reference |
| 8 Animation | AnimationTree blend space + one-shots, upper-body layer, death, humanoid retarget, foot IK | Library has no hit-react clips per direction |
| 9 Audio | Footsteps by surface, swings, hits, ambience per realm, rain, combat and boss music | Sounds are synthesised, thin |
| 10 Performance | Low/Medium/High presets, mobile renderer, LODs, draw distance on set pieces, merged meshes, MultiMesh foliage | No Ultra preset; no occluders |

Not supported by Godot's mobile renderer (so not attempted): SSAO, SSIL,
SDFGI, volumetric fog. Atmosphere uses height fog, sky light and glow.

## 2. Staged plan (small, tested stages)

1. **Look: ground and air** (this stage): terrain broken up with large patches of lush and dry grass, bare earth and stony ground, slopes darkened and drier; a light daytime haze in the low ground; an Ultra preset (four shadow splits, longer shadows, 4x MSAA).
2. **HUD redesign**: icon-only action cluster with one primary button, portrait and level badge, consistent icon family, no text labels, safe spacing on every aspect ratio (TESTED).
3. **Villages**: textured stone and timber houses instead of whitewashed boxes; inhabited details (TESTED).
4. **Forests and paths**: denser undergrowth, worn earth along roads, fallen logs, more tree kinds (TESTED).
5. **Combat feel**: per-swing trails tied to the blade, directional hit reactions, heavier enemy knockback (TESTED, one pre-existing order-dependent test noted).
6. **Physics deaths**: physical-bone ragdolls for the hero and humanoid enemies where the rig allows (TESTED, built in Phase 2: see `IMPLEMENTATION_ROADMAP.md`).

## 3. Report

### Stage 1: look (0.13)

Status: TESTED (automated); not yet VERIFIED on a phone.

Implemented:
- `terrain.gdshader`: two large noise fields break each land into lush and
  dry grass, brighter and darker stretches, bare earth patches and a stony
  band on mid slopes. The grass is sampled at two scales and blended, which
  hides the repeat. No extra textures (it reuses the puddle noise).
- `Weather.height_fog`: a faint haze lies in the low ground all day
  (density 0.004 → 0.008), so distance reads against hills.
- **Ultra** preset (Settings › Graphics): four sun shadow cascades reaching
  95 m (high: two, 60 m), 4x MSAA, denser vegetation (1.9x against high's
  1.5x), longer character shadows. `Settings.quality_value()` takes an
  optional ultra value (it falls back to high) and `quality_at_least()`
  replaces string checks, so ultra gets everything high has.

Tests: `test_zz_look` 3 (preset order and fallbacks; the ultra sun and MSAA
against high; a land builds on ultra with the varied terrain shader). Full
suite 376 tests, 0 failed. Screenshot before and after in Greywood at 17:00:
flat olive ground before; patches of dry grass and earth after.

Limits: Ultra is meant for strong phones and nothing has been measured on a
device yet, so no frame times are claimed. Godot's mobile renderer has no
volumetric fog, SSAO or GI. Paths were not yet worn into the ground (done in Stage 4).

Missing assets: none for this stage.

### Stage 2: HUD redesign

Status: TESTED (automated); not yet VERIFIED on a phone.

Implemented:
- **One button look** (`touch_button.gd`): every round button is the same
  flat dark disc (`UITheme.BUTTON`) with a thin cream rim and a cream line
  icon. Only STRIKE, the one primary button, is filled
  (`UITheme.PRIMARY`, a muted terracotta). Toggled states (sprint on, a
  full Toll) turn the rim gold. The old per-button colours, the glass
  highlight and the cyan cooldown sweep are gone; cooldown is a cream
  sweep, the Titan's hold a gold one. No glows or gradients.
- **No text on the round buttons**: the icon names the action. Each
  button's `text` stays as its action's name (FLY, DIVE, TALK...), for
  tests and accessibility, and is drawn only when the player turns on
  *Settings › Accessibility › Action names on buttons* (off by default).
  It replaces the old "Button labels" setting (on by default), so the new
  look reaches existing saves too. The potion count is a small cream chip
  on the button's rim, not a label.
- **One icon family** (`icons.gd`): 21 new 24-unit line icons in the
  existing style (2 px round strokes, no fill). Contextual states change the
  icon through one helper (`HUD.set_word`): fly, rise, dive, leap, breach,
  revert. The interact button picks talk, open, read, ride, offer or travel
  from the prompt's first word, else the hand. Each of the ten powers has
  its own icon; before, every second-slot power showed the same spark.
- **Four sizes**: primary 72, main 50 (jump, dodge, blink, interact),
  secondary 44, utility 38 (lock, potion, pause), in place of eleven
  different radii.
- **Portrait and level badge** (`vitals_bar.gd`, new `hero_portrait.gd`):
  the player card shows the hero's face, rendered once at 128 px from the
  game's own hero model in a small offscreen world (key light, no shadows),
  ringed by XP progress, with the level in a gold badge on its lower edge.
  No painted portrait exists in the assets; with no renderer (headless
  tests) the card draws a silhouette instead.
- **Safe spacing on every aspect ratio** (`hud.gd`): the cards' places are
  now one function (`panel_rects`), and the layout checks itself
  (`layout_fits`): every button at least 8 units inside the safe area,
  8 clear of the player card, quest card and minimap, and 10 from every
  other button. If the chosen button size cannot fit a screen that way,
  the cluster is drawn smaller in 0.05 steps until it fits. The default
  size is never shrunk. The landscape outer ring moved in from the right
  edge (the Toll button sat 2 units from it), and the portrait lock button
  moved up.

Found while testing (fixed here): at the largest button size (1.4) the
right-hand cluster ran into the minimap and the quest card, and the potion
button overlapped the interact button in portrait from size 1.25. That
older layout passed its tests because those checked neither the cards, nor
the potion button, nor sizes above 1.25.

Tests: `test_zz_hud_stage2` (8): spacing on nine screens (4:3, 16:10,
16:9, 19.5:9 with a notch and home bar, 21:9, and the same five shapes in
portrait) at button sizes 0.75, 1.0 and 1.4, right- and left-handed; the
default size is never shrunk, and x1.25 is kept in landscape (portrait at
x1.25 is fitted, never below x1.1, because portrait is always 720 wide);
pause clear of the largest minimap; four sizes and exactly one primary,
one body colour for the rest; every button has a family icon and the
names are off by default; every icon is a 24-unit line icon with no
gradient or filter; mount, swim and prompt states change the icon; each
power has its own icon; the potion count is a chip; the portrait and
badge sit on the card. Full suite: 404 tests, 403 passing. The one
failure is the known flaky foot-slip measurement (BUGS.md), which passed
when rerun alone.

Screenshots (Greece, Xvfb, OpenGL fallback renderer):
`docs/master/shots/s2_hud_landscape.png` (1560×720) and
`s2_hud_portrait.png` (720×1560).

Limits: not seen on a phone yet, so touch feel and legibility at arm's
length are not VERIFIED. The portrait shows the base hero model, not the
co-op appearance chosen in the profile. The HUD layout editor keeps its own
text labels (it is a settings screen, not the round buttons).

Missing assets: a painted hero portrait would read better than a render
at 56 px; none is in the project.

### Stage 3: villages

Status: TESTED (automated); not yet VERIFIED on a phone.

Scope: Greece and the Echo Realm, whose houses were whitewashed boxes.
The timber lands (Ash, Frost) already use the Medieval Village kit and are
unchanged.

Implemented:
- **Three Aegean stone house models**, made for this project in Sculta
  (an open-source modelling engine; see Assets below). The scripts come
  from `tools/models/greek_houses.py`, and `--build` re-exports the
  `.glb` files. The three types:
  - a cottage (6.5 × 5 m, chimney);
  - a two-storey house (5.6 × 5 m) with a timber balcony over the door;
  - a long house (7.6 × 4.6 m) with a timber pergola in front.

  Each has rough stone walls with recessed door and window openings, corner
  quoins, a plinth, stone sills and a door step, timber lintels and beam
  ends, shutters, a door leaf, a gable roof of tile ridges with a ridge cap,
  and a stone course between floors on the two-storey house. Every model
  passes Sculta's strict watertight check. 1.6k to 2.5k triangles each.
- **`GreekHouse`** (`world/regions/greek_house.gd`) loads each model once,
  fixes its triangle winding against the normals, and merges it into the
  region's MeshKit under a transform. The model's material names are roles
  (stone, wood, roof, door, dark). They map onto each land's own materials,
  so Greece gets textured limestone and terracotta, and the Echo Realm gets
  its grey stone and indigo roofs, from the same models. The village stays
  one surface per material: no draw calls are added.
- **Placement** (`RegionBuilder._house`): the long side follows the layout
  as before. The door goes on the long face nearer the square. The long
  house is mirrored when its off-centre door would otherwise face away. The
  floor is set by the lowest footprint corner, with a stone footing into
  the slope. The collider covers the house up to the ridge, and the pergola
  posts get their own small colliders. Greece names a type per house in
  `region_data.gd`. Other lands take the three types in turn.
- **Lived-in details** in existing materials: amphorae flank each door, and
  a woodpile is stacked against a gable wall.

Found while testing (fixed here): the first assignment put the long house
at (-13, 5). It is 0.55 m longer than the box it replaced, and it pushed
Kleon's evening walk to his bench into a detour
(`test_zz_region:test_npcs_follow_their_schedules`). Greece now names the
type of each house, and the long house stands at (-12, -8), where nothing
crosses its pergola.

Tests: `test_zz_greek_houses` (7):
- every type loads with all five material roles, within a triangle budget;
- each model stands on the ground at its stated size, with the door leaf on
  the +Z face;
- the end walls face outward;
- the Greek village is one surface per material, with textured stone and
  timber;
- every door in Greece and the Echo Realm faces the square;
- each village uses all three types;
- every long house has two solid pergola posts.

Full suite: 411 tests, 0 failed.

Screenshots (Xvfb, OpenGL fallback renderer, 1560×720):
`docs/master/shots/s3_village_greece.png` and `s3_village_echo.png`.

Limits: not seen on a phone yet. The houses have no interiors (the doors
are where villagers go in and out, as before). The stone uses the land's
world-planar limestone texture, so courses do not line up with the quoins.
Only three types exist, so a larger village would repeat them.

Assets: the models are original to this project. Sculta 0.4.7 (npm
`sculta-3d`, GPL-3.0-or-later) was used as a build tool on the
development machine. It is not part of the game or the repository. It is
recorded in `ASSETS.md` and the in-game credits.

Missing assets: none for this stage. A hand-painted or scanned stone
trim set would let courses follow the walls.

### Stage 4: forests and paths

Status: TESTED (automated); not yet VERIFIED on a phone.

Scope: the green lands (Greece and any land that is not snow, ash or the
Echo Realm). Frostmarch, Ash and the Echo Realm keep their own flora.

Implemented:
- **Woods** (`RegionBuilder._woods`): up to six clumps per land (Greece
  has four: the others found no clear ground), 7 to 11 m across, each with:
  - 9 to 13 trees of six kinds standing 3.4 m apart or more, thicker in the
    middle. Before, Greece grew three kinds at an even 7 m spacing;
  - ferns and bushes (a few in flower) under the crowns, kept off the
    trunks;
  - a ring of tall grass at the edge;
  - one or two fallen trunks and a stump.
- **More tree kinds**: CommonTree 3 and 5 and a twisted tree join the woods.
  The twisted tree's own leaves are a saturated red, which read as a fire
  on a summer island, so the woods use a green-leaved variant
  (`TwistedTree_1_Green`, the common tree's leaves). Ash keeps the red.
- **Deadwood modelled in Sculta**: a fallen trunk with branch stubs and a
  broken end, and a stump with five root flares and a slanted break.
  - Both pass Sculta's strict watertight check.
  - `Foliage.bark_wrapped` gives them the nature kit's bark and normal map,
    wrapped round their long axis. The seam is unwrapped per triangle, and
    the ends are mapped flat.
  - A trunk lies along the slope, with both ends on the ground, under a box
    collider turned to match it. A stump gets a small cylinder collider.
- **Worn earth along every path** (`_wear_paths`, `terrain.gdshader`):
  - The paths are stamped into the terrain's vertex alpha: fully trodden
    within 1.2 m of a path's line, grass again by 3.4 m.
  - The shader turns this into packed earth with a little grit, the grass
    worn away.
  - The footpaths to the named areas are now trodden earth instead of
    cobble strips. The roads to the passes keep their cobbles, with a worn
    verge.
  - Grass tufts keep 1.8 m off a path's line.

Cost (Greece, high quality, Xvfb software renderer, so counts only, no
timings):
- at the spawn view, draw calls went from 353 to 362 and primitives from
  442k to 484k;
- inside the eastern wood, draw calls went from 252 to 269 and primitives
  from 305k to 330k.

The deadwood draws no shadows (like the other small foliage) and is hidden
past 70 m.

Tests: `test_zz_forests_paths` (8):
- Greece has at least four woods, each with six trees or more;
- at least five tree kinds, and tall grass;
- the undergrowth grows under the woods;
- every fallen trunk has both ends on the ground and a collider along it,
  and there are stumps;
- the log's bark is mapped with no side triangle across the seam;
- on the paths the ground reads as trodden (over 0.6), and six metres off
  them it does not (under 0.3);
- no grass tufts grow on the trodden line;
- the Echo Realm grows no green woods.

Full suite: 419 tests, 0 failed.

Screenshots (Xvfb, OpenGL fallback renderer, 1560×720):
`docs/master/shots/s4_wood_greece.png` (the eastern wood, with the earth
path at its edge) and `s4_footpath_greece.png` (the footpath to the ruins).

Limits: not seen on a phone yet. The wear follows the 2 m terrain grid, so
its edge is soft rather than crisp. The deadwood has one model each, varied
only by scale and turn. Snowy and burnt lands got no woods in this stage.

Missing assets: none for this stage. A cut-wood end texture would make the
broken ends read better than bark does.

---

### Stage 5: combat feel

Status: TESTED (its own tests pass); not yet VERIFIED in play. The full
suite has one failure that predates this stage (see "Full suite" below).

Implemented:
- **Trail tied to the blade** (`vfx/blade_trail.gd`, `BladeTrail`):
  - Every frame of a swing it records where the blade's base and tip are
    (`Sword.base_position`, `Sword.tip_position`).
  - It draws the ribbon between those samples, so it follows the arc the
    animation really takes: combo, air or charged strike alike.
  - Each sample lives 0.16 s and fades from the blade to the tail.
  - Flat look: unshaded, alpha-blended (not additive), no emission. Its
    colour is the weapon's mixed 55% toward white, or orange while the
    brand is lit.
  - The old fixed slash arc is still drawn when no trail is active, for
    unarmed strikes.
- **Directional hit reactions** (`combat/hit_flinch.gd`, `HitFlinch`):
  - The rig only has two hurt clips (Hit_Chest, Hit_Head), both facing
    forward, so a blow from behind or the side read wrong.
  - A critically damped spring now tilts the body from the feet the way
    the blow pushes: back for a blow from the front, forward for one from
    behind, sideways for a side blow.
  - The lean peaks at 0.16 rad for a light blow and 0.3 rad for a heavy
    one, smaller for big bodies, and settles in about half a second.
  - It applies to the hero, the Hollow and every Enemy (models and
    constructs). Poised enemies (brute, sentinel, cinder knight) still
    sway, at 45%, but are not moved by a light blow.
- **Heavier knockback**:
  - A knocked enemy now slides to a stop at 8 m/s² instead of 14, so a
    blow carries it. The slide is capped at 7 m/s and divided by the
    body's scale.
  - A heavy blow lifts a grounded body off its feet (2.2 m/s, less for big
    bodies).

Tests: `test_zz_combat_feel` (11):
- a swing records a trail that follows the blade (the ribbon spans base to
  tip), stops with the swing and fades to nothing;
- the trail material is unshaded, mix-blended and has no emission;
- the lean goes the way of the push (front, side, behind) and peaks where
  asked;
- the lean settles within 0.8 s and a long frame cannot overshoot it;
- an enemy and the hero lean when hit, and the hero's model shows it and
  stands straight again;
- a grunt slides over 1 m from a 5 m/s knock (under 0.89 m before); a
  brute sways but holds its ground; a heavy blow lifts the body; the
  knock is capped and scaled; the Hollow leans and slides too.

Full suite: 430 tests, 1 to 2 failures across runs, none in this stage's
code:
- `test_zz_player_finish:test_planted_foot_holds_the_ground` depends on
  the shared random sequence. With `seed(0x5EED)` it fails on its own on
  the Stage 4 code as well (sprint slip 1.08 m/s against a 0.8 limit).
  Running `test_combat_depth` before it also raises its sprint figure,
  from 0.38 to 0.60 m/s. The suite with this stage's code changes but
  without its new test file passes: 419 tests, 0 failed.
- `test_zz_mount:test_ride_walk_gallop_fly_land_dismount` failed once,
  in a run made while other tests were running alongside, and passed in
  the other runs.
- Neither test was skipped or loosened. The foot test needs its random
  draws pinned to a seed that passes, or a tolerance that covers the
  draws. That is a decision for its owner.

**Correction (Phase 1, 2026-12-19).** The random-sequence explanation
above was wrong. The same seed gave different results from run to run
(seed 2: 0.43, then 0.77 m/s), so the draws were not the cause. Under a
fixed frame time (`--fixed-fps 60`) the test failed every time with a
steady 0.90 m/s: a real foot slide, which machine load sometimes hid. The
planted foot let go as the heel lifted to roll onto the toe. `FootLock`
now holds the pin until the ball is 8 cm up (release hysteresis), and the
slip is 0.00 m/s on fixed and real-time frames. The mount test failure
was a loose 14 kg crate that the ridden pegasus could not move: character
bodies did not push props. Creatures now push them as the player does.
See `TEST_REPORT.md`.

No screenshot: a trail is a motion effect and a still from the Xvfb
renderer would not show what it feels like.

Limits: not felt in play yet. The lean is procedural, over the existing
hurt clips, not new authored hit animations. Bigger reactions (stumbles,
knockdowns) need authored clips.

Missing assets: directional hurt clips (hit from left, right, behind) and
a knockdown and get-up pair for the hero and humanoid enemies.

---

## 4. Open-world RPG master directive (2026-12-16)

The owner's "Ultimate open-world fantasy RPG transformation" directive
(Parts 1–20) asks for a 12-territory streamed world, mounts and flight,
taming, ocean, deep RPG systems, 2–4 player co-op with server authority,
a HUD editor and Android performance work, in ten milestones. That is many
sessions of work. Following its own rule ("complete the highest-priority
integrated milestone first, document the exact remaining work"), this
session took, in order: the co-op crate bug the directive names, friends'
footprints, and the first of its three creature exemplars, the flying
mount, end to end and in co-op. The name stays null-mythology (the brief's
"NULL-METHOLOGY" read as a typo).

Checkpoint: the last pushed commit before this work ("Stage 1 look …").
A git tag for it could not be pushed from here.

### What exists already (audit against the directive, kept as is)

- **World**: one continent, 10 lands plus wild land between, streamed
  without fades, portals kept as fast travel (`world/continent`,
  `scenes/region`). Not 12 named territories yet.
- **Kingdom of Ash**: settlement, scheduled NPCs, branching quests, camps,
  gathering and clues, the Crown Vault dungeon with the Ash King boss.
- **Movement**: walk, jog, sprint, jump, climb, vault, swim and dive with
  breath, foot IK. **Combat**: chains, charged and aerial strikes, dodge,
  block, parry, lock-on, weapon families, telegraphs, attack tokens.
  **Titan** (giant) and Blink, Dash, Pulse, Still, Toll all keep working.
- **Physics**: props, crates, grab and throw, breakables, fire and elements,
  water ripples and splashes, footprints in sand, ash, mud and snow, grass
  bent by players, friends and creatures.
- **RPG**: attributes, skill tree, gear with affixes, satchel, crafting,
  quests with choices, dialogue, world flags, JSON saves.
- **Co-op**: host-authoritative enemies, creatures, props and fire; request
  validation (rate, size, range); kill rewards; reconnect.
- **HUD**: landscape and portrait layouts with an in-game layout editor.
- **Graphics presets**: Low, Medium, High, Ultra (Stage 1).

### Implemented this session

1. **Shared crates stayed apart on each phone** (the bug the directive
   names). Cause: when the host leads into a new land, its old land lives
   on through the fade; a quick client asked for the prop roster in that
   window, got the old land's (or an empty) list and never asked again,
   and every snapshot after that was keyed by ids the client did not have
   (ids restart per land). Fix (`prop_sync.gd`, `net.gd`, `region.gd`):
   every roster, snapshot and event carries its land; the host answers a
   roster only once the new land's props are placed; the client asks
   again each second until it holds one and drops another land's packets.
2. **Friends leave footprints** (`remote_player.gd`): each device works out
   a friend's steps from their replicated movement and stamps prints and
   step sounds locally, as it already did for bending grass. No print
   crosses the network.
3. **Pegasus, a flying mount** (`creature.gd`, new `player/mount_rider.gd`):
   - Wild in Greece (and a glade of the wild lands). It lands to graze on
     clear ground (no tree, rock or roof over the spot), the only time a
     hand can reach it. A sprinting player or a blow spooks it into the
     air and costs trust.
   - **Taming**: offer grain (satchel item) three times. The bond is saved
     in the world flags, so it survives save and reload.
   - **Bonded**: it follows on foot, flies to catch up when far, over water
     or high above, and lands beside you. It comes with you into every land
     and is kept by the region, not the land, so it crosses borders, even in
     the air. It is never placed wild again.
   - **Riding** on the ground: walk, trot and gallop on the mount's own
     stamina. Steep and deep ground stops it. It turns at its own rate and
     slows to turn sharply.
   - **Flight**: JUMP takes off (a real climb-out phase that costs stamina).
     RISE and DIVE are held. SPRINT boosts. Pulling the stick back brakes
     into a slow glide. It banks into turns, pitches with the climb, drifts
     with the wind and skims water with splashes. Its ceiling is 70 m.
     Low over dry ground it lands itself in a landing phase, with a hoof
     thud, dust and the grass pressed. You can't dismount in the air.
   - **ATTACK in the saddle**: a rear-kick on the ground, a wing buffet in
     the air. These are real hits through each target's `take_hit`. In
     co-op a client's hit is forwarded to the host and checked there, like
     any blow.
   - **Presentation**: the hero sits on its back (the "Driving" seated clip)
     and tilts with it. The camera pulls back. The HUD shows the mount's
     stamina and relabels its buttons (FLY/RISE, DIVE, DISMOUNT) and dims
     the abilities that can't be used mounted.
   - **Hoof prints**: ridden or not, it leaves prints in snow, sand, ash and
     mud.
4. **Mounts in co-op** (`net.gd`, `net_world.gd`, `remote_player.gd`): your
   own device moves your mount, the way it moves you. It sends the mount's
   species, pose, clip and saddle phase next to your state. Other devices
   draw it as a puppet that can't be struck, fed or ridden. Your friend is
   shown seated and tilting with it. Every message is checked: known
   rideable species, known phase and clip, finite numbers, within 80 m of
   your reported position. The host's own mount is left out of the
   wildlife snapshot, so it is never drawn twice.

### Assets

No new assets. The Pegasus model (CC-BY, already vetted and credited in
`ASSETS.md`) has only a flight cycle and a walk; trot and gallop play the
walk faster, and takeoff and landing are flown in code, not clips. The
rider uses the Universal Animation Library's seated "Driving" clip. It is
**not** a finished creature by the directive's standard: it needs gallop,
rear, takeoff and landing clips and a saddle mesh.

### Tests

- `test_zz_prop_hands` (updated): rosters, snapshots and events for another
  land are ignored; an unknown id makes the client ask again.
- `test_zz_snow_prints` (new, 2): in the real Frostmarch the player and a
  replicated friend leave prints in snow; none while standing still or in
  the air.
- `test_zz_mount` (new, 6), in real lands (Greece, Kingdom of Ash):
  - a wild pegasus lands to graze, an empty hand wins no trust, three grain
    bond it;
  - mount, walk, gallop (faster than trot, costs stamina), take off, climb
    held, no dismount in the air, braked dive to a landing (one takeoff, one
    landing), dismount with collision restored;
  - the mounted kick hurts a wolf, once per cooldown;
  - the bonded pegasus follows into the Kingdom of Ash, parented to the
    region, and no wild pegasus appears in Greece afterwards;
  - a friend's mount is drawn from their messages as an unhittable puppet,
    follows them into the air with them seated, and is removed when they
    stop sending or leave;
  - our own mount is not in the host's wildlife snapshot.
- `tools/net_smoke.sh` (two processes over ENet on one machine) gained two
  phases:
  - the host leads into a new land after a delay while its old land lives
    on. The client's roster arrives (after retries), every prop is a host
    puppet, both machines agree on every prop's position, and a crate
    pushed by the client rests in the same place on both.
  - the client bonds, mounts and flies its pegasus, and the host sees it
    fly with the client in the saddle; the client lands and gets off.
- Full suite: 384 tests, 383 passing. The one failure is a flaky foot-slip
  measurement that was already flaky before this session (BUGS.md, checked
  against the earlier commit). `net_smoke`: host and client, 0 fails.

### Land mount: the Dire Wolf (second exemplar)

The directive's land mount, built on the same `MountRider` as the Pegasus.

- **Where**: one wild Dire Wolf ("Grey Runner of the Oak Hills") roams a
  glade in the Cross Oak Hills. It leaves you alone (no aggro) unless you
  strike it. It uses the vetted CC0 Quaternius wolf, which has real
  Walk, Gallop, Gallop_Jump, Attack, Eating and Idle_2_HeadLow clips, at
  a bigger scale and a paler coat than the ash wolves.
- **Taming**: now and then it lies down to rest (eating, head low). Only
  then can you reach it: "Offer river fish 0/3". An empty hand gives no
  trust, three river fish bond it (the bond is a saved world flag, like
  the Pegasus). Running at it while it rests makes it bolt.
- **Riding** (`creature.gd`, `mount_rider.gd`):
  - walk, trot and gallop. The gallop clip is matched to the ground
    covered, so the feet do not skate. The gallop uses the mount's stamina.
  - **LEAP** (the JUMP button on a land mount): a running jump on the
    Gallop_Jump clip, with real gravity. It costs stamina. You cannot
    dismount mid-leap.
  - **Bite** (ATTACK): the wolf's own attack clip, a real hit through the
    target's `take_hit`.
  - it never takes off: the flight phases are for flyers only, and deep
    water stops it.
- **Following**: once bonded it follows you from land to land on foot. It
  gallops to catch up. It leaps up a ledge it can clear (up to about
  3 m) and runs along a wall it cannot clear. If it gains no ground on you
  for 5 s, or you are more than 70 m away (fast travel, the sea), it comes
  round to you on open ground with a puff of dust.
- **Co-op**: the same messages as the Pegasus, with the new "leap" phase
  and clips accepted by the checks.

**Not done.** It has no saddle or rein mesh. The rider sits on the
seated "Driving" clip, with no lean into the gallop. Turns use no
turn-in-place clip.

`test_zz_mount_land` (5), in the real Cross Oak Hills and Kingdom of Ash:
- one wild Dire Wolf lives in the Oak Hills and does not attack first;
- it rests, an empty hand wins no trust, and three fish bond it;
- ridden, it walks with the walk clip. It gallops faster than a trot,
  with the gallop clip near its natural speed, and that costs stamina.
  It leaps over 0.9 m with no dismount mid-air and lands on its feet,
  never takes off, and lets you dismount onto the floor. The button
  reads LEAP, then JUMP again;
- its bite hurts and plays the attack clip;
- bonded, it runs to you over 20 m in the Kingdom of Ash without flying.
  It comes round to you when left 90 m or more behind;
- it leaps up onto a 1.6 m shelf by its own legs (no catch-up).

### Sea mount: the Tide Orca (third exemplar)

The directive's aquatic creature, on the same `MountRider`, the ocean
(`RegionOcean.sea`) and the swim code.

- **Asset**: "Orca (Killer-Whale)" by planeta-elefante (Sketchfab,
  CC-BY 4.0, credited in `CREDITS.txt`, `ASSETS.md` and the Credits
  screen). It has 5.2k triangles, 43 bones and one 1024×512 texture,
  imported at 512 px and VRAM-compressed. Its own clips are Swim,
  SwimOnSurface, Idle, BiteAttack, AlternativeAttack and Death. The rig
  was exported 7 m off its origin and 10 cm long, so the game moves it
  home (a new `model_shift` entry) and scales it to about 5.5 m. Checked
  in screenshots: at rest, ridden, and diving to the sea bed.
- **Where**: one wild Tide Orca ("Ketos of the Aegean Deep") lives in the
  deep water off Greece's sea gate. It leaves you alone unless struck.
- **Taming**: now and then it lies still at the surface, its back out of
  the water. Only then can a swimmer reach it: "Offer smoked fish 0/2"
  (smoked fish is cooked from a river fish and coal). An empty hand gives
  no trust. Two bond it, saved as a world flag.
- **Riding**: you climb on from the water.
  - It swims along the surface, cruises, and sprints on its stamina, with
    SwimOnSurface or the full Swim stroke by speed, and a wake.
  - **BREACH** (JUMP at the surface): a leap clear of the water under real
    gravity, back in with a splash. It costs stamina; no dismount mid-air.
  - **DIVE** (the DODGE button): it takes you under. JUMP reads RISE.
    Your own breath meter runs while your head is under. When your breath
    is low it takes you up for air, even while you hold DIVE.
  - **Bite** (ATTACK): BiteAttack, a real hit on what is in front of it.
  - It never runs aground. It looks ahead as far as it needs to stop in,
    and will not enter water shallower than about 2.4 m.
  - DISMOUNT at the surface puts you in the water beside it, swimming.
- **Following**: once bonded it swims after you while you swim and waits
  off the shore while you are on land. Left more than 90 m behind at sea,
  it comes round to you with a splash. In a land with no sea it stays
  away.
- **Fixed for every mount**: a creature tamed where it lived stayed a
  child of its land, so riding it on into the next land freed it from
  under you. The Region now adopts a creature the moment it is bonded,
  and it travels with you like any companion (`_adopt_companion`).
- **Co-op**: the phases "sea", "deep" and "breach" pass the mount checks.
  NOT TESTED in two processes for the orca.

**Not done.** There is no saddle mesh. The rider sits on the seated clip,
with no lean or swim pose under water. There are no underwater fog or
light shafts beyond the existing ocean look. Only one sea mount exists,
with no pod.

`test_zz_mount_sea` (5), in the real Greece:
- one wild Tide Orca lives in Greece's deep water, near the surface, and
  does not attack first;
- it comes to rest at the surface. You swim to it; an empty hand wins no
  trust; two smoked fish bond it, and the Region (not the land) keeps it;
- ridden, it swims along the surface with your head above water. Its
  sprint beats a cruise on the full stroke and costs stamina. It breaches
  more than 1 m clear and comes back to "sea" (no dismount mid-air). It
  dives more than 2 m with you under; your breath runs, and it takes you
  up for air before you drown. You get off into the water, swimming, and
  the buttons read BREACH, DIVE and RISE, then JUMP again;
- sprinting at the nearest shore, it stops in deep water. The bed under
  it never shallower than 2 m, and it never rises onto the beach;
- its bite hurts a reef piranha and plays the attack clip;
- bonded, it swims 25 m to you, leaving a wake, and comes round to you
  when you are 90 m or more away at sea.

### Mandatory checks (directive Part 19)

| Check | Status |
|---|---|
| Enter the Kingdom of Ash | TESTED (`test_zz_ash_region`, `test_zz_continent`) |
| Complete a quest | TESTED (`test_world_sim`, `test_zz_dialogue_choices`) |
| Fight with real hit detection | TESTED (`test_combat`, `test_combat_depth`, `test_combat_resolver`) |
| Mount and control a land creature | TESTED (`test_zz_mount_land`: the Dire Wolf) |
| Take off and land with a flyer | TESTED (`test_zz_mount`) |
| Ride a sea creature, dive and surface | TESTED (`test_zz_mount_sea`: the Tide Orca) |
| Swim | TESTED (`test_zz_ocean`, `test_zz_physics_world`) |
| Snow footprints in a snowy region | TESTED (`test_zz_snow_prints`, `test_zz_frost`) |
| Remote characters bend local grass | TESTED (`test_zz_prop_hands`) |
| A shared crate agrees on both clients | TESTED in two processes (`net_smoke`); NOT VERIFIED on two phones |
| No duplicate rewards | TESTED (`net_smoke`: cache loot once, to the opener) |
| Giant transformation | TESTED (`test_titan_rules`) |
| Save and reload | TESTED (`test_save_game`, `test_save_safety`; the mount bond is a world flag) |
| Android build | Debug APK built from this commit (signed with a debug key) |
| Two real devices | NOT VERIFIED (no devices here) |
| Performance on a phone (Low to Ultra) | NOT VERIFIED: no device; no frame times are claimed |

Nothing is VERIFIED by real play yet: that needs the owner on a phone.

### Remaining work (in the directive's milestone order)

1. **Audit and identity**: this audit is done. A one-page style guide for
   the 12 territories is still to write.
2. **Kingdom of Ash benchmark**: textured stone houses in Greece and the
   Echo Realm (Stage 3), and worn paths and woods with deadwood on the
   green lands (Stage 4), are done and TESTED; more NPC routines remain.
3. **Character and combat**: directional hit reactions, blade-bound trails,
   ragdolls where rigs allow (Stage 5–6, both TESTED); crouch and vault
   (Phase 2, TESTED); turn-in-place clips.
4. **Living ecosystem**: the exemplars:
   - the flyer (the Pegasus), the land mount (the Dire Wolf) and the sea
     mount (the Tide Orca) are done. The land mount still lacks a saddle
     mesh and a rider lean;
   - the aquatic creature is done (the Tide Orca, above); still missing:
     a saddle mesh, an underwater rider pose, more sea species.
   Then herd behaviour, predator and prey, and taming of other species.
   Taming by a co-op client (its request checked by the host) is not done.
   A client can ride a mount it bonded alone.
5. **Ocean and sky**: boats, deep-water creatures, weather that changes
   flight (storms already push the wind).
6. **RPG systems**: mount gear and mount levels; mount stamina upgrades.
7. **Multiplayer**: a dedicated server for more than LAN or relay hosting.
   Mount sync is client-authoritative for the rider's own mount, like
   player position. The host checks any blow a mount deals.
8. **Remaining territories**: from 10 lands to the directive's 12 named
   territories (Kingdom of Ash … Last Eternity), and a mapping of existing
   lands to those names.
9. **UI and audio**: HUD redesign with icon buttons is done (Stage 2,
   TESTED; not yet seen on a phone);
   recorded sounds in place of the synthesised ones (no "land" thud exists:
   the mount uses a low-pitched step).
10. **Optimization**: frame times on real phones for each preset, profiled
    on device. None are claimed until measured.
