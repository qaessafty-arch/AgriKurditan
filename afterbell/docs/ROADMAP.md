# AFTERBELL: roadmap and acceptance criteria

## 3D milestones (spec v3.0, current plan)

The 2D stage table further down is historical (see D15). The 3D plan follows
the spec's milestones; acceptance criteria are tests or recorded checks, never
"the UI exists".

| Milestone | Scope | Acceptance criteria | Status |
|---|---|---|---|
| 0 | Inspection and planning | Architecture, rendering, pipeline, performance, multiplayer, risk docs written | Done |
| 1 | Vertical slice: courtyard, one animated character, Blink, one portal, landscape + portrait controls | 23 headless tests pass incl. full loop; screenshots in both orientations; APK builds; **runs at a steady frame rate on a real mid-range phone** | Done except the device criterion (pending owner test) |
| 2 | Combat core: melee, lock-on, hit reactions, one enemy type, power cooldowns | Combat tests (hit detection, i-frames on dodge, damage), enemy AI states; feels good on a real phone | Done except the device feel check (build 0.2.0, 21 new tests) |
| 2.5 | UI foundation (directive phase 1): theme registry, title screen with Continue/New Game, save and resume, accessibility settings, components | 66 headless tests pass; title screen rendered in both states; resumed game restores world | Done in build 0.2.0+ (phone check pending). Remaining UI: inventory, map, journal, dialogue, chapter cards, localisation |
| 3 | Academy expansion: interiors, more courtyards streamed as modules | Load/unload without hitches; memory stays in budget | Not started |
| 4 | NPCs and schedules: students and staff with daily routines | Schedule tests; NPC LOD tiers | Not started |
| 5 | Missions and progression: quests, XP, power unlocks, saves | Save/load round-trip tests; mission state machine tests | Campaign version done: 12 chapters, XP and levels, skill tree, power and blade unlocks, campaign save, chapter select (see CHAPTERS.md). Side quests not started |
| 6 | More dimensions and portals | Portal network tests; per-dimension budgets | All 12 dimensions playable (11 generated); headless test plays a chapter end to end. Per-dimension device budgets not yet measured |
| 7 | Multiplayer (Nakama, authoritative) | Server-side validation tests; client never authoritative for position, combat or rewards | Not started |
| 8 | Polish: audio, VFX, accessibility, localisation | Device matrix pass | In progress: synthesised SFX, ambience and music, slash and power VFX. Device pass and localisation not started |
| 9 | Release | Store submission **and approval** (not claimed before it happens) | Not started |

---

A stage is **done** only when every acceptance criterion passes, verified by
an automated test, a recorded manual check, or both. "The UI exists" never
counts. Status as of 2026-12-14.

| Stage | Status |
|---|---|
| 1 Foundation | **Done** (desktop and headless verified; real-device check pending, see below) |
| 2 World | Not started |
| 3 Characters | Not started |
| 4 Gameplay | Not started |
| 5 Story | Not started |
| 6 Multiplayer | Not started |
| 7 Polish | Not started |
| 8 Release | Not started |

---

## Stage 1: Foundation

**Scope:** project setup, rendering, camera, player movement, collision,
mobile controls, basic environment, HUD.

| # | Criterion | How verified | Result |
|---|---|---|---|
| 1.1 | Project opens and runs in Godot 4.7, Compatibility renderer, landscape, 1280×720 base with `expand` aspect | headless run + screenshots at 20:9, 16:9, 4:3 | Pass |
| 1.2 | Player walks (150 px/s), runs (265), sneaks (78), with acceleration and friction; diagonals not faster | `test_player_movement` (8 tests) | Pass |
| 1.3 | Stamina drains while running, exhausts, recovers past a threshold; HUD bar reflects it | `test_stamina`, `test_player_movement` | Pass |
| 1.4 | Player cannot pass walls, props or buildings; slides along walls; no tunnelling at run speed | `test_collision` (5 tests) | Pass |
| 1.5 | Camera follows with smoothing and look-ahead, clamped to world bounds | screenshots; code review | Pass |
| 1.6 | Virtual joystick (floating/fixed) drives movement with analogue strength; multitouch: move and hold RUN at once | `test_touch_controls` (5 tests) | Pass |
| 1.7 | Contextual action button shows the right verb (OPEN/CLOSE/READ/SIT/STAND) and is disabled when nothing is in reach | `test_interaction` + screenshots | Pass |
| 1.8 | Gate opens/closes, blocks when closed, refuses to close on an occupant; bench sitting with seat occupancy; notice board shows text | `test_interaction` (4 tests) | Pass |
| 1.9 | Campus built entirely from data; map file validated (no unknown objects, spawns clear of buildings) | `test_map_data`, `test_world` | Pass |
| 1.10 | HUD: portrait, health, stamina, objective (top-left); day, clock, money, minimap (top-right); safe-area aware | screenshots | Pass |
| 1.11 | Pause menu pauses the world and clock; settings persist and survive a corrupt file | `test_world`, `test_settings` | Pass |
| 1.12 | Controls repositionable and resizable; positions saved | `test_touch_controls:test_layout_offset_moves_control` + manual | Pass |
| 1.13 | All UI text externalised; English and Spanish selectable | screenshot (es) | Pass |
| 1.14 | Runs at 60 FPS on a mid-range Android phone | **Not verified.** No device or Android SDK in the build environment | **Open** |

Stage 1 is functionally complete. 1.14 moves to Stage 8 device testing,
together with a first Android test build as soon as an SDK is available.

---

## Stage 2: World

**Plan.** Add an area system (several maps linked by door/edge markers,
loaded on demand, short fade only when changing buildings), interiors for main
hall (hallways, 4 classrooms, library, cafeteria, principal's office), gym and
dorm, and the first town district (residential street, shops, park, bus
stop, alley). Day/night: a `CanvasModulate` driven by `GameClock` plus
lamp-post lights after dusk; weather (rain, wind) as pooled particle layers.
Full-screen world map with pan/zoom, discovered locations and markers.
Navigation grid baked from map data for NPCs.

| # | Criterion |
|---|---|
| 2.1 | Campus ↔ town ↔ interiors reachable; state (gate open, time) preserved across transitions; transition under 300 ms on mid-range devices |
| 2.2 | Every enterable building has an interior map; doors work both ways; player never spawns inside collision (test over every door) |
| 2.3 | Day/night tint follows the clock; lamps light at dusk; three weather states |
| 2.4 | World map: pan, pinch-zoom, player marker, discovered-only labels, discovery persists in save |
| 2.5 | Navigation grid: path exists between every pair of named locations (automated) |
| 2.6 | Memory budget: campus + one adjacent area loaded < 250 MB on device |

## Stage 3: Characters

NPC architecture (rig + brain), data-driven daily schedules (arrive, class,
lunch, after school, evening, night), A* navigation with local avoidance,
simulation LOD tiers, dialogue system (JSON trees with conditions and effects,
portrait, typewriter text, choices), social groups (five original cliques
with leaders, turf, rivalries), per-NPC relationships and memory, player
customisation screen (the paper-doll rig already supports it).

Acceptance: 40+ named NPCs follow schedules across a simulated week without
getting stuck (automated soak test); 150 NPCs simulated with < 2 ms/frame
for AI on a mid-range device; dialogue choices change relationship values and
are remembered across saves.

## Stage 4: Gameplay

Combat (light/heavy, block, dodge, grapple, counter, stun, knockback, escape;
data-defined frame windows; NPC fighting styles), mission system (JSON graphs,
editor-friendly), six class mini-games (maths, science, language, geography,
PE, art), attendance and grades with consequences, inventory, shops and
currency, reputation per group and per person, save system (slots,
versioning, checksums, backup rotation, never overwriting a valid save with a
failed write).

## Stage 5: Story

An original main storyline (5 chapters), side, character, group and hidden
missions, random encounters, collectibles, achievements, world consequences.

## Stage 6: Multiplayer

See `MULTIPLAYER.md`. Accounts, friends, parties, lobbies, matchmaking,
server-authoritative modes (Free Roam, 1v1 Arena, Team Challenges, Schoolyard
Competition, Hide and Seek, Time Trials, Co-op), chat with moderation,
reporting, blocking, reconnection.

## Stage 7: Polish

Hand-made art replacing generated placeholders where needed, original music
and SFX, VFX, animation refinement, accessibility pass, performance tuning to
the budgets in `PERFORMANCE.md`.

## Stage 8: Release

Android APK/AAB and iOS Xcode project from CI, signing via CI secrets (never
in the repo), device matrix testing, crash reporting, save migration tests,
network chaos tests, store listings. A store release is only reported once
the stores have approved it.
