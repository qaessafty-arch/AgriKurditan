# NULL-METHOLOGY: technical architecture

This file describes the architecture **as it is** (Godot 4.7, GDScript,
Mobile renderer, Jolt) and the changes **proposed** for the directive.
`docs/ARCHITECTURE.md` is the older, more detailed history and is kept as it is.

## 1. Runtime structure today

```
Autoloads (project.godot)
  Events        signal bus
  Settings      schema-validated settings, quality presets, HUD layout
  Screen        safe areas and aspect ratios
  GameState     academy-slice state and save
  Campaign      chapters, weapons, stats, quests, world state; main save
  SceneLoader   threaded scene changes
  Net           ENet co-op: sessions, join codes, RPCs, validation
  Reactions     world physics reactions (footprints, props)

Scenes
  title.tscn -> main.tscn (academy slice)
             -> chapter.tscn (story chapters, DimensionBuilder)
             -> region.tscn (the continent)
                 region.gd
                   RegionBuilder      terrain, houses, woods, paths, props
                   RegionStreamer     builds the next land in 5 ms steps
                   RegionBorders, RegionTravel, RegionOcean, RegionFeatures
                   Foliage            MultiMesh vegetation cells
                   WorldClock, Weather, Elements
                   NPC x n, Creature x n, Enemy x n, CombatDirector
                   NetWorld           per-region co-op sync
                   Player
                     PlayerCombat, PlayerTraversal, PlayerAnimator,
                     mount_rider, Sword, CharacterModel
                   HUD (ui/hud)
```

Data lives in GDScript constants: `region_data.gd` and `region_*.gd`,
`Enemy.KINDS`, `Creature.SPECIES`, `Arsenal`, `ItemDB`, `QuestDB`,
`ChapterData`. Most geometry is generated in code from kits
(`MeshKit`, `ModuleKit`) and glTF assets.

## 2. Principles kept

- One owner per concern: one world manager, one player controller, one
  save, one network layer. New features extend these; none get a twin.
- Data-driven definitions: a new region, enemy, weapon or quest is data
  first.
- Host authority for shared outcomes: enemies, props, fire, rewards.
- Every system has headless tests (`tools/run_tests.sh`).

## 3. Proposed changes (need approval)

### 3.1 Regions as data files
Move each region's dictionary into its own resource or script under
`world/regions/data/`, loaded by id. Split `region.gd` (2,342 lines) into:
- region lifecycle;
- NPC and quest hookup;
- travel;
- co-op glue.

This keeps the public `Region` API the same, so tests keep working.

### 3.2 Streaming cells
Today one 160 m land is one streaming unit. For highlands and a city,
add cells inside a land, so each land is streamed by cell. Keep
`RegionStreamer`'s step budget (5 ms) and its "one neighbour" memory rule
per cell ring.

### 3.3 Equipment
Generalise `Arsenal` and `WeaponFamily` into equipment definitions:
- slot;
- weight;
- durability (optional);
- presentation, meaning the scene, sockets and animation set;
- behaviour, one of melee family, firearm or utility.

Weapon data stays separate from presentation, as the directive asks.

Firearms then need:
- an aim state on the camera;
- a ray or projectile hit;
- recoil presentation;
- in co-op, a host-validated `request_shot` like the existing `request_hit`
  (rate, range, line of sight).

### 3.4 Vehicles
Use the rider interface of `mount_rider` (enter, exit, camera, co-op
sync) and add a `VehicleBody3D`-based car with wheel and suspension
settings as data. The host owns vehicles in co-op, as it owns props.

### 3.5 Localisation
- Add `TranslationServer` with CSV or PO files and route every
  user-facing string through `tr()`.
- Ship an Arabic-script font (for Sorani and Arabic) and a Latin one (for
  Kurmanji and English).
- Lay out HUD and menus for right-to-left text.
- Add a language setting to the `Settings` schema.

### 3.6 Co-op hardening
- Host-side validation of player movement: speed and teleport bounds,
  with a correction sent back.
- Shared mission state owned by the host.
- An optional relay or room-code service. That needs a server and a budget;
  the owner chose none so far (`docs/MULTIPLAYER.md`).

### 3.7 Saves
- Move `GameState` to the same atomic write and backup as `Campaign`.
- New data (factions, vehicles, customisation) arrives as save v3, with a
  v2 → v3 migration and tests.

## 4. Platforms

- Android: preset exists (arm64-v8a). A device run is required for every
  phase that changes rendering.
- Windows: add a Desktop preset. The Ultra preset already targets PC.
- Since 2026-12-22 Windows runs Forward+ and Android the Mobile renderer (F37). Before that:
  the Mobile renderer runs on both. Moving PC to Forward+ is possible but
  needs its own compatibility check; not proposed now.
