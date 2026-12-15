# AFTERBELL master plan: audit and implementation plan

Date: 2026-12-15. Audit of `afterbell/game` at commit 93c11b6 (version 0.6.0),
against the "Complete Godot game architecture and implementation master plan".

## 1. Technical condition

- **Engine:** Godot 4.7 stable, Mobile renderer, typed GDScript. Android
  export works, is release-signed (the 0.6.0 APK, 74 MB), and installs over
  earlier builds.
- **Size:** 151 scripts, about 20,000 lines outside tests. The largest
  scripts are `scenes/region/region.gd` (1,416 lines),
  `world/dimension_builder.gd` (1,078) and `scenes/chapter/chapter.gd` (922).
- **Tests:** 227 unit and scene tests, 0 failing. Run them with
  `tools/run_tests.sh`. A screenshot runner covers every scene.
- **Assets:** 49 MB. There is one rigged, animated humanoid kit (body, hair,
  ranger outfit, an animation library), nature kit trees, bushes and grass,
  and PBR ground and stone textures. Architecture is procedural: it is
  built from primitives with tiling materials. No sculpted buildings,
  creatures or armour meshes exist.
- **Story:** 12 mythological chapters: Academy, Mesopotamia, Greece, Egypt,
  Norse, Persia, Celtic, Japan, China, Maya, Slavic and the First Gate. Each
  has its own art style and play rules (0.6.0).

## 2. What exists, mapped to the master plan

| Plan section | State | Where | Gap |
|---|---|---|---|
| 4 Open world | **Partial.** Two open regions (the Aegean Isles, the Echo Realm) with areas, a settlement, waystones, a day/night clock, weather, persistent world events and a region map. Chapters 2 to 12 are linear arena levels. | `scenes/region`, `world/regions`, `world/sim` | Only two regions. No threaded region streaming, minimap, dungeons, caves or underground. Chapters are not open regions. |
| 5 Player controller | **Strong.** Walk, jog, sprint, jump with coyote time and buffering, dodge roll, blink, landing weight, death and revive, stride-fitted feet. Third-person camera with collision, lock-on, shake and a near-camera fade. | `player/`, `camera/` | Climbing and swimming exist only as animations: there is no climb surface or water volume logic. Camera distance is a setting. No cinematic camera tracks. |
| 6 Combat | **Strong.** Light, heavy and charged attacks, air attacks, per-weapon-family combos, guard and parry, stagger, finishers, crits, status effects, 11 powers, lock-on. Enemies guard and counter. | `player/player_combat.gd`, `combat/`, `abilities/` | Hit detection is arc and reach checks, not animation-driven hitboxes. That is reliable on mobile, but less exact. |
| 7 RPG progression | **Strong.** XP and levels, a skill tree, attributes, 7 gear slots, 6 rarities with affixes, salvage and tempering, 8 blades. | `rpg/`, `campaign/` | Attributes are Strength, Agility, Vitality, Intelligence and Dimension; the plan's Endurance is not there. No consumables, no crafting recipes beyond tempering, no character customisation screen. |
| 8 Quests and dialogue | **Partial.** 8 quests in the open regions with objectives, rewards and saved progress. NPCs have schedules and lines. A quest journal exists. | `quests/`, `world/npc.gd` | No dialogue choices, no branching or decisions, no investigation or puzzle quests, no secret passages. |
| 9 Twelve chapters | **Built, linear.** 12 chapters, each with a boss, enemies, lore, rewards and an art style. | `campaign/chapter_data.gd`, `world/dimension_builder.gd` | The plan names 12 different realms (Kingdom of Ash and so on): see decision D1. Chapters share one level grammar (arenas joined by paths). |
| 10 Giant transformation | **One form.** The Stone Titan has a rise, scale, stability, a timer, punch combos, stomp, a thrown boulder, armour plating, footfalls and its own HUD. | `titans/` | 5 more forms are listed but not built. The Titan is the player rig scaled up and plated, not a separate model. |
| 11 Enemy AI and bosses | **Partial.** Enemies chase, attack, guard and counter, with tokens to coordinate attacks and telegraphs. Bosses have patterns and phases. Hollows return home. | `enemies/`, `combat/combat_director.gd` | No patrol, investigate or retreat states, no navigation mesh agents (steering only), no difficulty levels. |
| 12 Art direction | **Mixed.** The Aegean region and the chapters meet a slice standard. 0.6.0 adds 12 full-screen styles. | `world/`, `shaders/` | Architecture is primitive-based. The plan's "consistent art bible" and "avoid excessive glassmorphism" conflict with the 12-style request: see decision D2. |
| 13 Android | **Partial.** Quality presets, character LOD, visibility ranges, MultiMesh foliage, draw calls ≤ 300 in chapter fights, touch controls with a layout editor. | `autoload/settings.gd`, `docs/PERFORMANCE.md` | The 0.6.0 style shader has not been measured on a device. No occlusion culling, no baked lighting, no pooling for VFX. |
| 14 Multiplayer, 15 Admin | **Dropped by the owner** in the Ascension directive ("I don't want this"). An architecture note exists in `docs/MULTIPLAYER.md`. | — | See decision D3. |
| 16 Audio and cinematics | **Partial.** Synthesised SFX, region ambience, music, footsteps, impacts, chapter cards, dialogue boxes. | `audio/` | No adaptive combat music, no voiced lines, no cinematic sequences. |
| 17 UI | **Good.** Title, chapter select, HUD, loadout (skills, powers, blades, gear), journal, quests, Titans and map tabs, bestiary, settings, pause, cheats. | `ui/` | No minimap, no save-slot screen, no character creator. |
| 18 Save | **Good.** Versioned saves (v2 with a v1 migration), validation, a backup, recovery from corrupt files, and tests for each. | `autoload/campaign.gd`, `autoload/game_state.gd` | No multiple slots. Region state saving is limited to world events and flags. |

**Verdict.** The project is a working game with strong movement, combat and
progression, and a saved open region. It does not need rebuilding. The gaps
are content breadth (one real region, linear chapters), adventure depth
(choices, puzzles, dungeons, secrets) and AI breadth.

Reuse all of: the controller, camera, combat, abilities, Titan, RPG data,
save system, UI kit, region builder and the test harness.

Rebuild or extend:
- region streaming and a world map with fast travel
- enemy AI states (patrol, investigate, retreat) on a navigation mesh
- dialogue choices and quest branching
- dungeons and interiors
- climbing and swimming volumes

The plan's folder layout is a logical grouping. Files move only when a
system is extended, not in a big rename.

## 3. Plan

Each stage ends with: tests green, screenshots reviewed, an APK, an update
to `PROGRESS.md`, and a report of what is still missing.

**M1: Foundation gaps** (no visual change)
1. `RegionManager` with threaded loading (`ResourceLoader.load_threaded_request`
   for scene parts, deferred procedural build) and a loading screen.
2. Enemy AI states on a baked `NavigationRegion3D`: patrol, detect,
   investigate the last seen spot, pursue, attack, retreat at low health,
   and regroup through the combat director. Add Easy, Normal and Hard
   difficulty settings.
3. Dialogue choices: dialogue nodes with options, conditions and effects
   (flags, quest start, reputation). The quest model gains branches and
   failure states.
4. A cinematic camera track used by boss intros.

**M2: The first-playable region, built to the plan's list** (see D1 for the
name and setting)
- One large region (about 400 × 400 m) with a village of 6 to 8 NPCs, each
  with a schedule and a choice-bearing conversation.
- One dungeon: an interior scene with doors, a lever or plate puzzle, a
  secret passage, traps and a boss room.
- Three enemy types with the new AI, and one major multi-phase boss with
  an environment mechanic.
- One main quest and three side quests: an investigation, a treasure hunt
  with a map, and a choice with consequences.
- Three weapon types and one unlockable magic ability (existing systems).
- Consumables (potions, food buffs) and simple crafting recipes on top of
  salvage.
- Minimap, location discovery and fast travel.
- Climb surfaces (marked ledges and ivy) and swim volumes.
- Save and reload of all of the above, with tests. The loop to check: leave
  the region, come back, and see it changed.

**M3: Advanced systems**
- A second Titan form with its own move set and an environment interaction
  (break marked walls, lift gates).
- World events and crafting depth.

**M4: Chapters to region form**
- Convert chapters one at a time into open regions built with the M2 kit,
  each with its own architecture set, enemies, boss and quests.

**M5 and M6:** multiplayer and admin only if D3 says so. Then Android
profiling on a device, optimisation and release preparation.

## 4. Decisions for the owner

- **D1, the chapter list.** The master plan names 12 new realms. The game
  has 12 mythological chapters that the owner asked for earlier. Choose one:
  1. Keep the mythology and map the plan's themes onto it.
  2. Replace the chapters with the plan's list.
  3. Build the Kingdom of Ash as a new prologue region.
- **D2, the art direction.** The plan asks for one consistent art bible and
  warns against excessive glassmorphism. 0.6.0 gives every chapter a
  different full-screen style. Choose one:
  1. Keep the 12 styles.
  2. Make them subtle grades over one art bible.
  3. Turn them off by default as an option.
- **D3, multiplayer and admin.** These were dropped earlier. The plan asks
  for multiplayer-ready boundaries and an owner-only admin system. Choose
  one:
  1. Keep them out.
  2. Add only the boundaries (an authority split in code, no server).
  3. Build them.
- **Devices.** The plan asks for tests on a Galaxy S25 Ultra and lower-tier
  phones. Nothing here can run on a device. A connected computer with the
  phone on USB, or reports from the owner, are needed.

## 5. Owner decisions (2026-12-15)

- **D1:** keep the 12 mythological chapters. The Kingdom of Ash becomes
  the first-playable open region, a prologue before them. The plan's themes
  feed into the myth chapters.
- **D2:** one art bible by default, with a light chapter grade. The 12 bold
  styles stay as the "Bold chapter styles" setting, off by default. The
  per-chapter play rules stay on.
- **D3:** multiplayer as code boundaries only. Rewards, XP and loot go
  through one authority seam a server could own later. No server, accounts
  or admin.

## 6. M1 progress

| Item | State | Where |
|---|---|---|
| 2. Enemy AI states and difficulty | Done. Patrol, sight cone with line-of-sight check, hearing, alert of nearby allies, search of the last seen spot, give-up and return home, retreat at low health, leash. Easy/Normal/Hard scale health, damage, wind-up and attack tokens. Movement steers directly; no baked `NavigationRegion3D` yet (camps sit on open ground). | `enemies/enemy_senses.gd`, `enemies/enemy.gd`, `combat/difficulty.gd`, `tests/unit/test_zz_enemy_ai.gd` |
| 3. Dialogue choices and quest branches | Done. A dialogue line can carry options; each option has reply lines and effects (set or clear a flag, start a quest, decide a quest branch, fail a quest). Quests gain a "choose" step (an option leads to a step, completion or failure), outcomes that change rewards, and a failed state. All of it is saved. Live in play: Kleon's blade (Greece, "take" or "refuse") and the Hollow Hound's bell (Echo, "rest" or "keep"). Reputation is not a separate number; flags carry it for now. | `ui/hud/dialogue_box.gd`, `quests/quest_log.gd`, `quests/dialogue_effects.gd`, `quests/quest_db.gd`, `scenes/region/region.gd`, `tests/unit/test_zz_dialogue_choices.gd` |
| 1. Threaded loading | Done as a scene loader. Every scene change goes through it: a loading screen, the scene and its sub-resources loaded on worker threads with a progress bar, then the swap; a failed load falls back to a plain change. The procedural build still runs on the main thread inside the new scene's `_ready`; the loading screen covers it, but splitting the build across frames is left for M2, when the Kingdom of Ash region is built. | `autoload/scene_loader.gd`, `tests/unit/test_zz_loader_cinematic.gd` |
| 4. Boss intro camera track | Done. Two shots (past the player onto the boss, then a slow push-in sized to the boss) with letterbox bars. The HUD hides everything except the dialogue, the boss keeps its idle animation while held, and closing the dialogue ends the track early. Used by every chapter boss. The region minibosses have no intro dialogue yet, so they don't use it. | `camera/cinematic_camera.gd`, `ui/hud/hud.gd` (`set_cinematic`), `enemies/enemy.gd` (`hold`), `scenes/chapter/chapter.gd` |
