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
| Physics reactions | Foliage sways in wind; breakable urns and crystals; water entry splashes (P1) | Grass bending, footprints, pushable props, debris, creature waves |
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
| 8 | Physics and environment reactions | IN PROGRESS | Water splashes and rings done; the rest not started |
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

## Handover

The owner will carry out the Living World stages (2 to 12) in another
session. This file is the starting point: the audit table above, the
stages, and the honest P1 status.
