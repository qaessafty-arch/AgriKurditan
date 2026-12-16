# AFTERBELL: architecture

## 1. Starting point (audit, 2026-12-14)

The repository `AgriKurditan` contained two unrelated web projects and no game
code:

| Path | What it is | Touched? |
|---|---|---|
| `index.html`, `backend.py`, `requirements.txt` | AgriKurdistan crop exchange (FastAPI + static dashboard) | No |
| `architecture-3d/` | Next.js / React Three Fiber architecture platform | No |
| `afterbell/` | **New.** This game | Created |

Nothing in the existing projects is reusable for a Godot game, so the game
lives in its own top-level folder and shares no code, build or tooling with
them. **Recommendation:** move `afterbell/` to its own repository before
Stage 6, because CI, store builds and the multiplayer backend should not share
a history with unrelated products. The layout makes that a plain `git subtree
split`.

Tooling found in the environment: no Godot install. Godot **4.7 stable**
(official Linux build) was installed for development and tests. Python 3.13
with Pillow and NumPy powers the art generator. Xvfb plus Mesa runs the game
under a virtual display for screenshots. No Android SDK, export templates or
macOS/Xcode were present (they are Stage 8 work; see `ROADMAP.md`).

## 2. Layout

```
afterbell/
  docs/                 plans, decisions, test report, bug list
  tools/
    artgen/             Python generator for every PNG in game/assets/generated
    run_tests.sh        headless test suite
    screenshot.sh       render a screenshot under Xvfb
  game/                 the Godot project (open game/project.godot)
    autoload/           singletons: Events, Settings, Assets, GameClock, GameState
    core/               engine-agnostic logic: input actions, MapData, WorldBuilder
    actors/             CharacterRig + CharacterAppearance (shared), Player
    components/         reusable gameplay parts: Interactable, InteractionDetector, Stamina
    world/              props, buildings, gate, camera, tutorial
    ui/                 theme, HUD widgets, menus
    scenes/             entry scenes: title, world
    data/               maps, props, buildings, i18n (all JSON/CSV, no code)
    assets/generated/   generated art + layout JSON (do not edit by hand)
    tests/              test framework, unit/integration tests, screenshot runner
  server/               Nakama backend (Stage 6; empty now)
```

## 3. Principles

1. **Data drives content.** Maps are ASCII terrain plus object lists
   (`data/maps/*.json`). Building geometry (`data/buildings.json`) is read by
   both the art generator and the game, so art and collision cannot drift.
   Prop footprints and interactions are data (`data/props.json`). Adding a
   level, prop or building needs no new code.
2. **Systems never reference UI.** Gameplay emits signals on the `Events` bus;
   the HUD listens. A phone HUD, a tablet HUD and a test harness can all
   consume the same systems.
3. **One input path.** Keyboard, gamepad and touch all end up as `InputMap`
   actions. The virtual joystick writes analogue strengths into `move_*`;
   tap buttons push `InputEventAction`s through the viewport. The player never
   knows which device is in use.
4. **Pure logic is separated from nodes** (`MapData`, `Stamina`, `GameClock`,
   `Settings.validate`) so it is unit-tested without a scene.
5. **Single-player never depends on the network.** Multiplayer will be a
   separate scene tree and client module (`net/`), with its own authoritative
   server; the campaign code will not import it.
6. **No fake features.** A button exists only if it works. Stage 1 shows
   RUN, SNEAK and a contextual ACTION; attack and block appear when combat
   exists (Stage 4).

## 4. Runtime structure

```
Title (scenes/title)  --New game-->  World (scenes/world/world.gd)
                                       |- Ground (z -10)
                                       |    Grass, Decals, Dirt, Track, Asphalt, Path   (TileMapLayer)
                                       |- Entities (y-sorted)
                                       |    Building_*, Prop*, Gate, Player
                                       |- Bounds (StaticBody2D)
                                       |- Camera (CameraRig)
                                       |- HUD (CanvasLayer 10)
                                       |- Tutorial
                                       '- PauseMenu (CanvasLayer 30, only while paused)
```

Autoloads, in load order: `Events` (signal bus), `Settings` (validated,
persisted preferences; registers input actions; owns haptics and audio buses),
`Assets` (reads generated layout JSON and caches textures), `GameClock`
(day/time), `GameState` (wallet, objective, appearance, flags; serialisable).

### Ground rendering: dual grid

The terrain grid stores one terrain per 64 px cell. Overlay terrains (path,
asphalt, dirt, track) are drawn on a second grid offset by half a tile. Each
display tile looks at its four neighbouring cells and selects one of 16 shapes
(`MapData.corner_mask`). The generator renders those 16 shapes for every
texture phase, with curbs and soft edges. The result: maps are painted cell
by cell in a text file and get rounded, curbed transitions automatically,
using a few small atlases instead of a hand-authored transition tile set.

### Characters: paper doll

`CharacterRig` stacks six sprites (shoes, legs, torso, body, face, hair)
over a shadow. All layers share one frame grid (`character_layout.json`), so a
single frame index animates the stack. Layers except the face are drawn in
grey and tinted at runtime, so the same sheets serve the customisable player
and every NPC. Animations: idle, walk, run, sneak, sit × down/up/side (left is
mirrored).

### Interaction

`Interactable` areas live on physics layer 4. The player's
`InteractionDetector` scores overlapping interactables (priority, then
distance to a point in front of the player) each physics frame and publishes
the best prompt. The HUD's contextual button changes its icon and label (OPEN,
CLOSE, READ, SIT, STAND), and the keyboard prompt shows `[E] OPEN`. Implemented
kinds: `Gate` (refuses to close on someone in the opening), `ReadInteractable`,
`SeatInteractable` (seat occupancy, so two characters never share a seat).

### Physics layers

| Layer | Name | Used by |
|---|---|---|
| 1 | world | buildings, props, bounds |
| 2 | player | player body |
| 3 | npc | NPC bodies (Stage 3) |
| 4 | interactable | interaction areas |

## 5. Planned modules (later stages)

| Module | Stage | Shape |
|---|---|---|
| `world/area_loader` | 2 | streams areas (campus, town, interiors) by map id; door markers link areas |
| `core/nav` | 2–3 | navigation grid baked from MapData + footprints; A* via `AStarGrid2D` |
| `actors/npc` | 3 | NPC = CharacterRig + brain. Brain = schedule (data) → state machine (idle, travel, socialise, attend class, react, flee, fight) |
| `systems/simulation` | 3 | LOD tiers: full (on screen), coarse (same area, ticked at 2 Hz), abstract (other areas, schedule lookup only) |
| `systems/social` | 3 | per-NPC relationship + per-group standing + memory events |
| `systems/combat` | 4 | hitboxes/hurtboxes, frame data from JSON, stamina-gated actions |
| `systems/missions` | 4–5 | JSON mission graphs: steps, triggers, conditions, rewards, consequences |
| `systems/inventory` | 4 | item defs in JSON, stacks, equipment slots, shops |
| `systems/save` | 4 | versioned JSON saves, slots, checksums, backup rotation |
| `net/` | 6 | Nakama client wrapper; separate scenes; server-authoritative matches |

## The continent (0.10)

All realms are lands on one continent (`world/regions/continent.gd`): 160 m squares with the Kingdom of Ash in the middle, the Frostmarch to the north, the Echo Realm to the west and the Aegean Isles to the south. Each land keeps its own coordinates; `Continent.OFFSET` places it. Neighbours are joined by land passes (`Continent.PASSES`): `RegionBuilder._raw` raises a neck of land at `PASS_HEIGHT` with a road out to the border. At the border the height depends only on the distance from the road, so the two lands meet exactly (tested).

Only the land you stand in is loaded. The others are drawn as coarse terrain in their own colours (`RegionBuilder._far_lands`, `shaders/far_land.gdshader`), and the horizon's made-up islands are kept off them. `scenes/region/region_borders.gd` watches the border. Walk or swim over it and the next land loads behind a 0.6 s fade, with you at the same continent spot, facing and camera yaw, 4 m in so you don't cross straight back. A land whose chapter is not reached has a ward across its pass, and its border pushes you back. In co-op the host crosses (`Net.go_region(id, at)`) and clients arrive beside that point. The waystones stay as fast travel. The map tab has a Continent view (`ui/menus/continent_map.gd`). The minimap and the land map draw the passes and the other lands.

Not done: true streaming (the next land is loaded at the border, not before), and weather and sky blending across a border (each land's own sky and weather start when you arrive).
