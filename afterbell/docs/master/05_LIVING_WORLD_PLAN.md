# The Living World: plan and tracker

The owner's "Living World Transformation" directive (December 2026) replaces
the six-gate list in `04_PRODUCTION_MILESTONES.md` as the main plan. The
gates are not dropped: each one is folded into a stage below. Statuses are
NOT STARTED, IN PROGRESS or VERIFIED. VERIFIED means tested in the running
game, with screenshots and numbers, never "the script exists".

## Owner decisions in this directive

- **One world, twelve territories.** The twelve chapters become territories of
  one connected world: Kingdom of Ash, Whispering Forest, Sunken Empire,
  Frozen Thrones, Realm of Giants, Serpent Dominion, Celestial Kingdom,
  Underworld, Blood Moon, Forgotten Gods, Fractured Dimensions and Last
  Eternity. This answers the open "chapter list" question in 04: the new
  titles replace the D1 myth chapters. Myth material can live on inside
  territories (Echo Realm sea and Aegean set pieces).
- **The first three playable experiences:**
  1. Wilderness: ride a beast through forest, meet predators, find ruins,
     fight a territorial giant.
  2. Sky: tame a flyer, take off, fly over floating islands, fight in the air.
  3. Ocean: dive the deep, find an underwater civilization, meet the
     Leviathan.
- **No scattered downloads.** Every asset is checked for licence, rigging,
  animation, art consistency and mobile cost, and recorded in
  `docs/ASSETS.md`.

## What the project has today (audit, 0.9.0 plus the P1 work in progress)

| Directive area | Today | Gap |
|---|---|---|
| World | 3 separate island regions (Ash 160 m, Aegean 160 m, Echo 150 m) and 11 chapter arenas, linked by waystone portals with a loading fade | No continuous world; no streaming cells |
| Territories | Ash is the quality bar (village, keep, vault dungeon, Ash King boss, 6 quests) | 11 territories to build |
| Creatures | Enemies with patrol, investigate, chase and retreat AI; bosses with phases; a Titan transformation. Since 2026-12-16: three wildlife species (land wolf, flying eagle, aquatic piranha) plus a winter variant of the wolf, see P3 | Mounts, taming, more species, creature co-op not yet tested between two processes |
| Riding / flight | None | All of it |
| Ocean | Being rebuilt (P1, below): swell, swimming anywhere, diving, breath, underwater view, splashes | Coast content, sea life, underwater civilization, Leviathan |
| Physics reactions | Foliage sways in wind and bends around bodies and blasts; pushable, breakable, floating props with debris; footprints on sand, ash, mud and snow; splashes and swim wakes (P1, P2); host-authoritative props in co-op; creatures print, splash, wake, bend grass and kick up snow (P3) | Creature weight on props, stone and wall destruction |
| Weather | Day and night, clear, cloudy and rain, height fog, wetness; snow cover, snowfall and snowstorms in the Frostmarch (P3) | Sandstorm, other territories' climates, snow that builds and melts over time |
| RPG | Levels, XP, skill tree, gear and rarity, satchel, crafting, quests with choices | Weapon categories (old gate 5), attributes, creature progression |
| Multiplayer | Peer-to-peer ENet co-op for 2 to 4 players, with host-authoritative hits and rewards (M3) | Mount sync, creature sync, invitations, reconnection |
| Audio | All synthesized: ambience per region, combat music, weather, ocean | Per-territory adaptive music, footsteps by surface |
| Android | Mobile renderer, LOD on characters, 91 MB APK | No device numbers for the new systems yet |

### Asset sourcing (constraint)

At the audit this build machine could reach package registries and GitHub
but not Sketchfab, Fab, Poly Haven, OpenGameArt or Kenney. Since then
OpenGameArt and some mirrors of Quaternius kits have been reachable, and
the creatures and pines came from there (P3; each checked and recorded in
`docs/ASSETS.md`). The project's own CC0 assets (Quaternius characters,
nature and village kits, ambientCG materials) stay in use, and new pieces
must match them. Props and structures are still built in code where that
keeps one style and a small mobile cost. Where a hand-made model would
clearly be better (a riggable dragon, a whale), it is listed as a
**production dependency** with what it needs: licence, poly budget and rig,
and never faked.

## Stages

| # | Stage | Status | Notes |
|---|---|---|---|
| 1 | Audit | VERIFIED | The table above |
| 2 | Continuous world foundation: world map of the 12 territories, streaming cells, one save | NOT STARTED | Plan: one world grid; each territory is a cell group loaded in a background thread as the player nears it, with neighbours kept warm; the portals become the borders between territories |
| 3 | Kingdom of Ash to the bar | VERIFIED (0.9.0) | Reopened only for coast content |
| 4 | Creature framework and land riding (wilderness experience) | IN PROGRESS | P3 below: one framework, three species. Riding not started |
| 5 | Flying mounts and sky islands (sky experience) | NOT STARTED | |
| 6 | Ocean and underwater world | IN PROGRESS | P1 work below |
| 7 | Aquatic creatures, sea mount, Leviathan (ocean experience) | NOT STARTED | |
| 8 | Physics and environment reactions | IN PROGRESS | P2 and P3 below: grass bending, props, debris, footprints, wakes, shared props in co-op, creature reactions, snow and ice |
| 9 | Remaining territories | IN PROGRESS | The Frostmarch (snow territory) is the first, P3 below |
| 10 | Weapons, combat and RPG | NOT STARTED | Old gate 5 |
| 11 | Online multiplayer extension | IN PROGRESS | Co-op exists (M3); mounts and creatures to sync |
| 12 | Audio, polish, optimization, release | IN PROGRESS | Old gate 6 |

## Stage 6 / P1: ocean, first slice

### Audit (before)

- The sea was a flat plane with depth colour and a foam band. There were no
  vertex waves and no underside, and Ash's palette made it near black. The
  "before" screenshot reads as brown mud.
- The sea was not water to the player. They walked on the seabed and, past
  the map's edge, fell to a kill plane ("The sea throws you back").
- There was nothing on the coast or underwater.

### Implemented

- `shaders/sea.gdshader`:
  - a three-wave swell that flattens in the shallows;
  - colour in three depth bands;
  - wave lines that roll in and break into foam;
  - a sky-tinted Fresnel sheen;
  - rain darkens and roughens the water and raises the swell;
  - a lit underside seen from below.
- `world/ocean/sea_waves.gd`: the same swell computed on the CPU, using a
  shared `sea_time` global, so a swimmer bobs with the drawn waves.
- `scenes/region/region_ocean.gd`:
  - one sea-wide water volume, so the player swims anywhere off the beach;
  - a current that turns swimmers back far out;
  - an underwater view (fog, screen tint, low-passed sound, underwater
    ambience);
  - splashes, rings and bubbles, sized by the body that makes them;
  - surf that gets louder near the shore.
- `player/player_traversal.gd`:
  - DODGE dives;
  - underwater, the stick swims where the camera looks and JUMP kicks up;
  - 30 s of breath, then drowning damage; breath refills at the surface.
- HUD: DODGE becomes DIVE and JUMP becomes RISE while swimming; a bubble
  breath meter.
- A seabed collider under the whole sea.
- Sounds, synthesized in `tools/audiogen/build_ocean.py`: splash, underwater
  ambience, shore surf.

### Verification

- `tests/unit/test_zz_ocean.gd` covers six cases: dive and breath, drowning
  and refill, kick back to the surface, the current, the swell's bounds,
  and the region sea being swimmable.
- Full suite: 303 tests. One old test failed because DODGE now dives
  ("no dodge in water"); it was updated to check that a dive starts and no
  dodge does. The ocean, traversal, Ash and HUD filters all pass after the
  fix.
- Screenshots, with Ash's sea palette changed from near black to dark
  slate-teal:
  - `shots/p1_before.png`: the old brown sea;
  - `shots/p1_coast.png`: turquoise shallows and foam;
  - `shots/p1_swim.png`: swimming, with DIVE on the HUD;
  - `shots/p1_under.png`: 4 m down, with the fog, tint and lit underside,
    and RISE on the HUD.
- Performance: the sea mesh is now 200×200 quads (about 40k vertices),
  with one height-map read per vertex. There are no screen or depth reads.
  This has not been measured on a device.

### Not done yet in this slice (honest list)

- No coast set pieces yet: no wrecks, dock, sea cave, kelp, fish or
  underwater ruins.
- No sea creatures and no underwater combat. Weapons are off while swimming.
- No boats, the Leviathan or the underwater civilization. These are stage 7.
- Not measured on a phone.

## Stage 8 / P2: physics-driven world, first slice

The owner asked for this section first: water splashes when characters enter;
creatures make waves when swimming; grass bends and reacts; trees and plants
respond to wind; objects can be pushed or broken; mud and snow respond to
footsteps; large creatures affect nearby objects; explosions and heavy
attacks cause reactions in the environment.

### Audit (before)

- Already working: wind sway on all foliage, one-shot breakable urns and
  crystals, sea splashes, rings and bubbles for the player (P1).
- Missing: grass reacting to bodies or impacts, loose physics props,
  debris, footprints, wakes, splashes in water other than the sea, and any
  environmental effect from blasts. Regions played no footsteps at all.

### What was built

- `world/physics/world_reactions.gd`, autoload `Reactions`:
  - Plants bend away from bodies (the player and enemies; co-op peers'
    avatars do not yet) and are flattened by blasts, then spring back. The
    foliage shader reads up to 4 bodies near the camera and 4 blasts from
    10 global uniforms (`bend_p0..7`, `bend_s0..1` in `project.godot`).
    Each kind has its own `bend` amount: grass 0.5 m at the tip, trees
    0.1 to 0.3 m, rocks none.
  - `blast(pos, radius, force)`: flattens plants and throws props.
    Hooked into Pulse, the heavy plunge, heavy blade hits, enemy slams, boss
    phase roars and volleys, the Ash King, the Titan's rise, slam and
    boulder, the colossus and Titan walls. Magic effects such as blink and
    time-stop are left out on purpose.
  - `footfall(pos, weight)`: a giant's step parts the grass and makes
    props within 6 m hop. The Titan form uses it today; it is the hook for
    the large creatures of stage 4.
  - `step(...)`: footprints where the scene says the ground is soft.
- `world/physics/physics_prop.gd` (`PhysicsProp`): rigid crates (the CC0
  Quaternius village-kit crate) and barrels (built in code). The player
  pushes them by walking into them (a Titan shoves hard). Hits knock them
  away and break them into six wooden splinters. Splinters are real bodies
  that tumble and fade after about 4 s, with at most 32 alive. Props float
  and bob in water and splash when they land in it. Lock-on and soft aim
  ignore props. Props drop nothing, so they are scenery and need no
  host authority.
- `world/physics/footprints.gd` (`Footprints`): one MultiMesh (one draw
  call) holding the last 96 boot prints. They are laid on the ground's
  normal, tinted per surface, fade out, and wash away three times faster
  in rain. No decals are used, so they work on every renderer.
- `RegionBuilder.ground_kind()`: sand on beaches (the same weight the
  terrain shader uses), ash in the burned lands, mud on earth in rain.
  Paths, floors, rock slopes and water give no prints. The academy is
  stone and leaves none.
- Footsteps moved into the Player, so regions now have step sounds too
  (before, only the academy and chapters had them).
- `world/physics/water_fx.gd` (`WaterFx`): the sea's splash and ring, now
  shared, plus a wake: a ring left behind and spray at the front for each
  0.8 m swum at the surface. Still water (cisterns) now splashes too. A
  Titan's splash is three times bigger.
- Regions place 3 or 4 stacks of crates and barrels at the edge of the
  village and up to 3 barrels on the beaches, rejecting spots on paths,
  slopes or inside buildings. The Ash region test seed gives 14 props.
- Fix found on the way: the player's turn used `Vector3.slerp`, which
  logged engine errors when nearly reversing; it now turns about the up
  axis.

### Evidence

- `tests/unit/test_zz_physics_world.gd`, 11 tests: shader globals are fed
  and blasts decay; grass bends more than trees; the player pushes a crate
  over 0.6 m; hits shove and break a crate into splinters that fly and
  clear; a blast throws near props harder than far ones and does not add
  to a hit's push; a footfall makes near crates hop; a barrel splashes and
  floats; lock-on and soft aim skip props; prints appear on sand only, one
  per step; the Ash region knows its sand, ash and mud and places props on
  the ground; swimming leaves a wake.
- Full suite: 314 tests, 0 failed (303 before this slice, plus 11).
- Screenshots (Vulkan, 1280×720, Aegean Isles). The grass patch in the
  first two is added for the shot, using the island's own grass tufts at
  their usual size:
  - `shots/p2_grass.png` and `shots/p2_blast.png`: the same frame before
    and after a blast at the patch centre, which lies flattened outward in
    a ring;
  - `shots/p2_props.png`: a crate stack and a barrel, and a crate smashed
    in front of the player, with splinters and dust;
  - `shots/p2_prints.png`: a left-right trail of prints along the beach.
- Testing note: a script error inside a test ends that test without
  failing it in `tests/run_tests.gd`. One of the new tests hit this
  (reading a shader global back from the headless renderer returns
  nothing) and was rewritten to read `Reactions.written`. The runner
  itself is unchanged; it should count script errors as failures.

### Not done yet in this slice (honest list)

- Snow: footprints support it, but no territory has snow yet (done in P3).
- Creatures making waves, and large creatures moving objects, wait for the
  creature framework (stage 4). The hooks (`WaterFx.wake`,
  `Reactions.footfall`) are in and used by the player and the Titan.
- Props are not synced in co-op: each device simulates its own. They
  affect no rewards, so this is cosmetic, but peers can see crates in
  different places.
- Co-op peers' avatars do not bend grass yet.
- No stone or wall destruction beyond the existing Titan walls.
- Not measured on a phone. The cost to watch is the foliage vertex shader:
  8 sources per vertex, skipped entirely when nothing is near.

## Stage 8 / P3: shared props, the first creatures, the snow territory

Owner's priority list for this slice: fix shared multiplayer physics; build
the first real creatures (three, with genuinely different movement,
attacks, reactions and animation, rather than many); connect them to water
and vegetation; add the snow territory; then multiplayer grass and
performance. Status words follow the rule at the top of this file:
nothing here is VERIFIED, because none of it has been played on a phone or
between two real devices. "Tested" below means automated tests in the
running engine, plus screenshots where stated.

### Shared props in co-op (`world/physics/prop_sync.gd`)

- The host owns every crate, barrel, box and cache. Clients draw puppets
  moved by snapshots (10 Hz deltas, a keyframe every 2 s) and send only
  requests: use, drop, throw, push and hit, rate-limited and range-checked
  on the host.
- Carry (box) and drag (crate, barrel), throw, and the loot cache: opened
  once, recorded in the campaign so it stays open, and its loot goes only
  to the player who opened it.
- Tested: `test_zz_prop_hands` (6 tests), and `tools/net_smoke.sh`, which
  runs a host and a client as two processes over ENet on loopback. All 19
  props matched to within 5 cm; push, carry, throw, cache loot once and
  leaving mid-carry all checked. Loopback on one machine is not two
  phones: no latency, loss or mobile network was involved.

### The first creatures (`creatures/creature.gd`)

| Species | Movement | Attack | Reactions | Model |
|---|---|---|---|---|
| Ash Wolf (land) | walks, gallops, turns | lunging bite | paw prints, parts grass, splashes and wakes when wading, refuses deep water | Quaternius *Ultimate Animated Animals* wolf, 12 clips |
| Storm Eagle (air) | orbits at altitude, banks and pitches | dives on its prey, strikes, climbs away | its downdraft flattens grass, ruffles the sea and lifts snow | Quaternius *Animal Pack Vol.2* eagle |
| Reef Piranha (water) | swims inside its water body only | chases swimmers, bites, leaps clear | wakes, splashes on re-entry | Quaternius *Animal Pack Vol.2* piranha |
| Frost Wolf | the Ash Wolf's body and clips, pale coat, a little tougher | as the Ash Wolf | as the Ash Wolf, plus slowed by snow, slides on ice, throws up powder at a gallop | same model, re-tinted: **a variant, not a fourth animal** |

- Each dies its own way: the wolf plays its death clip, the eagle tumbles,
  the fish rolls belly-up and floats. Far creatures sleep (85 m) and hide
  (140 m).
- In co-op the host runs the creatures. Clients see snapshots, and their
  hits go through the host with range and rate checks.
- Tested: `test_zz_creatures` (8 tests), and the two-process net smoke
  test (`tools/net_smoke.sh`, host and client over ENet on loopback). The
  client places no wildlife of its own. All six of the host's creatures
  arrive as puppets within 1.5 m of the host's positions. The client's
  blows kill a wolf on the host (4 blows), and the XP reward reaches the
  client. This ran clean twice in a row. The eagle's mesh is about
  28,800 vertices; its cost on a phone has not been measured.

### The snow territory: the Frostmarch

`world/regions/region_frost.gd` (data), `world/regions/frost_kit.gd`
(structures), reached by a new waystone in the Kingdom of Ash (south of the
village) and back.

- **Snow terrain and material.** A global `snow_cover`
  (`Weather.set_snow`, set by every region on load, so leaving clears it)
  drives the terrain shader. Flat ground above the tide line turns white
  in drifts, steep rock stays bare and dark, and the shingle at the water
  stays wet. The foliage shader lays snow on what faces the sky.
  `shaders/snow_cover.gdshader` is a second pass on the region's built
  materials and on rocks. It whitens roofs, ledges, wall tops and boulder
  tops, and leaves walls, fire and crystal bare.
- **Footprints.** The ground reports `&"snow"` everywhere off the paths,
  so the existing snow prints appear for the player and for wolves. Ice
  and hard ground keep no prints.
- **Snowfall and wind.** Flakes fall around the camera, drifting with the
  wind (the same direction the trees lean). There are flurries in fair
  weather and a full storm when the weather would rain elsewhere: rain
  becomes snow there, with a pale flat sky, weaker sun and no wetness. The
  island is windier than the others. The flake count scales with the
  quality setting (400, 800 or 1,400).
- **Frozen water.** The lake is a slab of ice with its own collider and an
  ice shader: depth colour, cracks, trapped bubbles and blown snow. Players
  and wolves walk on it and slide: grip drops to 14% for the player.
  Nothing grows on it. The well's basin is iced over. No piranhas are
  placed in the cold sea.
- **Snow movement.** Deep snow off the paths slows every gait to 80%.
  Sprinting kicks up powder.
- **Creature interactions.** A pack of three Frost Wolves dens on the
  south-east slope. They print and are slowed in snow, slide on ice and
  throw powder at a gallop. The eagle's downdraft lifts snow when it flies
  low.
- **Place.** Rimehold, a hamlet of five timber houses with snow on the
  roofs, two fire baskets by the frozen well, two villagers with schedules
  and first talks, a ring of rune stones (camp) and cairns (night camp),
  two shrines, ice-fishing and coal gather spots.
- **Pines.** Three pine models (`Pine_1`, `Pine_3`, `Pine_5`) from the
  same CC0 Quaternius nature kit the project already uses. They match its
  materials and vertex budget, their import settings match the kit's, and
  they are recorded in `docs/ASSETS.md`.

Evidence:

- `tests/unit/test_zz_frost.gd`, 7 tests:
  - data consistency and the two-way waystones;
  - snow, ice or bare ground at chosen points, and no snow in Ash;
  - the region under snow: snowfall, rain turning to snow without
    wetness, flurries in fair weather, snow on houses and stone but not on
    fire, a pine forest with no flowers, and leaving clears the snow;
  - the player slowed to 80% in snow, still sliding on ice where hard
    ground stops them, and leaving prints in snow but not on ice;
  - the Frost Wolf: pale coat, slowed, prints, powder, sliding;
  - the Frostmarch's wildlife: three wolves at the den, one eagle, no fish;
  - the eagle's downdraft lifting snow.
- Screenshots (Xvfb + lavapipe Vulkan, 1280×720):
  - `shots/p6_frost_village.png`: Rimehold at 11:00;
  - `shots/p6_frost_lake.png`: the frozen lake, with the ice fisher at
    work;
  - `shots/p6_frost_storm.png`: the pine forest in a snowstorm.
- Fixed on the way: `Reactions.reset()` now also clears the footprint
  layer. Prints from one test had been counted in the next.

### Quality presets and scene counts (TASK 7, desktop part)

- `tools/profile.sh` loads ash, greece, echo and frost on each preset and
  reports draw calls, primitives, objects, nodes and memory. The renderer
  is software Vulkan, so the script gives **no frame times**. The table
  and what it shows are in `docs/PERFORMANCE.md`.
- The low preset now does the following:
  - one body bends grass instead of four;
  - the Frostmarch's snow overlay pass is off (on medium it nearly
    triples the primitives);
  - wildlife sleeps and hides at 0.7× distance;
  - it keeps the existing half density of vegetation and 400 snowflakes.
- Tested: `test_zz_quality` (3 tests).

### Not done yet (honest list)

- Nothing measured on Android: no frame times, GPU memory or thermal
  numbers from a phone. The counts per preset are known; whether low
  holds 30 FPS on a Mali-G52-class phone is not.
- The Frostmarch has no quest line of its own: only first talks, two enemy
  camps, world events and gathering.
- Snow does not build up or melt, and the ice never cracks or breaks.
- Co-op in the Frostmarch was not run in the two-process test (it runs in
  Ash).
- The Frost Wolf reuses the Ash Wolf's model. A real cold-climate species
  (an elk, a bear, a snow fox) would need a new licensed, rigged model.
- Grass bending under co-op peers is in (remote avatars bend grass) but is
  not tested between two processes.
- The two-device test (TASK 8) is substituted here by two processes on
  loopback. That covers props, creatures, saves and leaving, but not real
  Wi-Fi latency, packet loss or two different phones.

## Handover

The owner will carry out the Living World stages (2 to 12) in another
session. This file is the starting point: the audit table above, the
stages, and the honest P1 status.
