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

## The continent (0.10, grown in 0.11)

All realms are lands on one continent (`world/regions/continent.gd`): 160 m squares with the Kingdom of Ash in the middle. Each land keeps its own coordinates; `Continent.OFFSET` places it. Since 0.11 the realms are no longer side by side: a wild land lies between each realm and the next, so the continent has ten lands. Going north from Ash: the Greywood, the Whitepine Reach, then the Frostmarch. West: the Hushwood, the Fading Fen, then the Echo Realm. South: the Oak Hills, the Sunward Heath, then the Aegean Isles. Neighbours are joined by land passes (`Continent.PASSES`): `RegionBuilder._raw` raises a neck of land at `PASS_HEIGHT` with a road out to the border. At the border the height depends only on the distance from the road, so the two lands meet exactly (tested).

**Wild lands** (`world/regions/wild_lands.gd`, `wild_kit.gd`) are made from a short definition: name, flora (wood, pine, fen or heath), relief, tree count, palette, wolves, a mythic creature and its lair, and bandit camps. From a fixed seed the generator places a ruin, a glade, a den, the camps, standing stones with a shrine, gathering spots, urns and a cache, all kept 13 m off the roads. Roads join a waycamp in the middle to each pass. `RegionData.region(id)` returns a wild land's data like any realm's.

**Streaming** (0.11). The land you stand in is the only one in full; the others within two tiles are drawn as coarse terrain (`RegionBuilder._far_lands`, `shaders/far_land.gdshader`). As you near a border, `scenes/region/region_streamer.gd` builds the land beyond in slices, one step a frame. The steps are the height grid, terrain, structures, vegetation and so on. Its navmesh is baked on a worker thread, and its people's looks are merged on the worker pool (`CharacterModel.prewarm`). Walk over the border and `Region.switch_land` swaps the land in with no fade and no reload. The land's nodes live under `region.land`, and the origin shifts so the current land stays at (0,0). Its people are placed one a frame, and the late steps (ocean, borders, elements, snow, audio, camps, minimap, markers) run one a frame. The worst frame of a swap measured on the desktop test machine is ~36 ms (`test_zz_continent`; not measured on a phone). A land whose chapter is not reached has a ward across its pass, and its border pushes you back. In co-op, crossing still uses the old path: the host crosses (`Net.go_region(id, at)`) behind a 0.6 s fade, and clients arrive beside that point. The waystones stay as fast travel. The map tab has a Continent view (`ui/menus/continent_map.gd`).

Not done: weather and sky blending across a border (each land's sky and weather start when you arrive), streaming in co-op, and rivers in the wild lands.

## Fire and the elements (0.11)

`world/elements/elements.gd` (one per land, under `region.land`) is a 2 m grid over the land. Each cell holds kind (land, water, bare, lava), fuel, damp, heat, fire, scorch, melt, ice and lava crust. It steps four times a second:

- **Fire** grows on fuel and spreads to its 8 neighbours, faster downwind (`Weather` wind) and uphill. It burns out to scorched ground; trees are charred and grass is gone. Roads, sand, the village square, sea, ponds and steep rock do not burn. Camp hearths burn but are ringed with bare ground.
- **Water**: rain slows and puts out fire, and so does `Elements.douse_at`. Steam rises where water meets fire or lava. Swimming or being soaked puts out a burning player.
- **Heat and cold**: fire melts snow to mud around it; below freezing, wet hollows freeze to ice, and heat thaws them. The air temperature comes from the land and the hour.
- **Lava** (Ash's fissure, data `lava`) heats and lights what lies beside it and burns hard to wade in. Rain or water crusts it in steam; dry, it remelts in 25 s, and its glow follows.
- **Sources**: a burning blade's swing, Storm Call's lightning, and ember creatures' strikes.

The grid is drawn through an RGBA8 texture (scorch, melt, ice, crust) read by `shaders/terrain.gdshader` and `shaders/lava.gdshader`. Flames and smoke are billboard MultiMesh layers (`shaders/flame.gdshader`) with one light. `Region.ground_surface` reports ice, ash and mud for footsteps. The grid is built in slices across frames when a land is streamed in (~26–69 ms in total on the desktop test machine, depending on the land).

In co-op the host runs the grid. Every 0.5 s it sends the texture rows that changed and the burning cells (`Elements.net_delta`). A client draws what it is sent (`net_apply`): it chars the plants of cells burnt out, and steam rises where fires were put out. A client asks the host to light a fire (`Net.request_ignite`, range and rate checked); see MULTIPLAYER.md.

Not done: ponds' ice is not thawed by fire.

## The hero and the set pieces (0.12)

**Hero.** `CharacterModel` with `outfit = "huntress"` builds `assets/characters/hero/huntress.glb` (`_build_hero`): its skeleton is imported as Godot's humanoid `GeneralSkeleton` through `huntress_bonemap.tres`, and the library is `UAL1_Humanoid.glb`, the same 43 clips re-imported with `ual_bonemap.tres`. Code that names library bones (`hand_r`, `ball_l`, `spine_02`) goes through `CharacterModel.bone()`, which maps them for the hero. The player, mirror doubles and co-op friends use the hero; villagers and enemies keep the paper doll. `PlayerAnimator` fits the playback rate to the hero's own clip speeds (`HERO_CLIP_SPEED`) and adds `FootLock` (`player/foot_lock.gd`), a `SkeletonModifier3D` that pins a foot where it lands while the clip has it down and bends the leg with two-bone IK to keep it there, fading the correction out in the swing. It runs only while the player runs on the ground (`plant_feet`). Godot restores the animated pose after modifiers, so code that needs the drawn pose reads it on `Skeleton3D.skeleton_updated`. The sword turns through the hero's hand axes (`Sword.HERO_RIGHT_HAND`).

**Set pieces.** `world/regions/env_props.gd` places models from `assets/environment` as `Prop_<id>` nodes under the land: scaled to a height in metres, bottom-centred on the ground, with box colliders given as fractions of their bounds, and culled past 230 m. The Greek temple (with a ramp over its front steps), the Greek ruins' Doric columns and shrine, a ruined tower at each wild ruin and the Echo lighthouse replace block-built ones; `RegionBuilder._step_props` sets cliffs and a stone arch on each land's outskirts after the roads are laid, clear of roads, areas, ponds and the sea (`EnvProps.clear`). Their footprints go in `prop_spots`, which vegetation avoids.

