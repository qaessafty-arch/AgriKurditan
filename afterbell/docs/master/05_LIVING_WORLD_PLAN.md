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
| Creatures | Enemies with patrol, investigate, chase and retreat AI; bosses with phases; a Titan transformation | No wildlife, mounts, taming, flyers or sea life |
| Riding / flight | None | All of it |
| Ocean | Being rebuilt (P1, below): swell, swimming anywhere, diving, breath, underwater view, splashes | Coast content, sea life, underwater civilization, Leviathan |
| Physics reactions | Foliage sways in wind and bends around bodies and blasts; pushable, breakable, floating props with debris; footprints on sand, ash and mud; splashes and swim wakes (P1, P2) | Snow (no snow territory yet), creature waves and creature weight (no creatures yet), co-op sync of props |
| Weather | Day and night, clear, cloudy and rain, height fog, wetness | Storms, snow, sandstorm, per-territory climate |
| RPG | Levels, XP, skill tree, gear and rarity, satchel, crafting, quests with choices | Weapon categories (old gate 5), attributes, creature progression |
| Multiplayer | Peer-to-peer ENet co-op for 2 to 4 players, with host-authoritative hits and rewards (M3) | Mount sync, creature sync, invitations, reconnection |
| Audio | All synthesized: ambience per region, combat music, weather, ocean | Per-territory adaptive music, footsteps by surface |
| Android | Mobile renderer, LOD on characters, 91 MB APK | No device numbers for the new systems yet |

### Asset sourcing (constraint)

This build machine can reach package registries and GitHub, but not
Sketchfab, Fab, Poly Haven, OpenGameArt or Kenney: the network proxy refuses
those hosts. The project's own CC0 assets (Quaternius characters and village
kit, ambientCG materials, see `docs/ASSETS.md`) stay in use. New creatures
and props are built in code (procedural meshes and rigs), which keeps one
consistent art style and a small mobile cost. Where a hand-made model would
clearly be better (a riggable dragon, a whale), it is listed as a
**production dependency** with what it needs: licence, poly budget and rig,
and never faked.

## Stages

| # | Stage | Status | Notes |
|---|---|---|---|
| 1 | Audit | VERIFIED | The table above |
| 2 | Continuous world foundation: world map of the 12 territories, streaming cells, one save | NOT STARTED | Plan: one world grid; each territory is a cell group loaded in a background thread as the player nears it, with neighbours kept warm; the portals become the borders between territories |
| 3 | Kingdom of Ash to the bar | VERIFIED (0.9.0) | Reopened only for coast content |
| 4 | Creature framework and land riding (wilderness experience) | NOT STARTED | Next after P1 |
| 5 | Flying mounts and sky islands (sky experience) | NOT STARTED | |
| 6 | Ocean and underwater world | IN PROGRESS | P1 work below |
| 7 | Aquatic creatures, sea mount, Leviathan (ocean experience) | NOT STARTED | |
| 8 | Physics and environment reactions | IN PROGRESS | P2 below: grass bending, props, debris, footprints, wakes. Creature parts wait on stage 4 |
| 9 | Remaining territories | NOT STARTED | |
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

- Snow: footprints support it, but no territory has snow yet.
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

## Handover

The owner will carry out the Living World stages (2 to 12) in another
session. This file is the starting point: the audit table above, the
stages, and the honest P1 status.
