# Quality transformation: final report

Date: 2026-12-15. Branch `claude/brave-allen-kji988`, draft PR #4.

This report covers the "complete 3D game quality transformation" directive
and the vertical-slice directive that followed it:
- one polished environment
- one finished player
- one high-quality enemy
- one complete combat encounter
- one giant transformation
- one complete region with NPCs and quests
- that standard carried to the 12 chapters

It sums up the work and is honest about what is still missing. The full
detail of each milestone, with its tests, measurements and limits, is in
[`PROGRESS.md`](PROGRESS.md). The baseline audit is
[`01_AUDIT.md`](01_AUDIT.md) and the slice plan is
[`02_SLICE_PLAN.md`](02_SLICE_PLAN.md).

## The slice standard: where each piece stands

| Piece | State | Done in | Still missing |
|---|---|---|---|
| **Environment**: the Aegean Isles region | Kit trees, grass and flowers with wind; houses with doors, shutters, trim and props; cobbled paths; shore and sand band; wet ground and puddles in rain; a depth-aware sea; distant snowy ridges; height fog; moonlit nights | A, B, F | House interiors; a path that blends into the plaza at its ends; rain splashes; storms |
| **Region with NPCs and quests** | Quests and dialogue (earlier stages). Villagers keep a daily schedule on a baked navmesh: they work, kneel, sit on benches, talk in pairs, go home at night, greet the player, shelter from rain and flee hollows | G | Interiors (villagers vanish at the door); spoken lines (barks are text); RVO avoidance |
| **Player** | One merged mesh with LODs; feet that hold the ground (jog slide 1.53 → 0.19 m/s); a death fall and a getting-up on revive; heavy landings; hidden when the camera is inside the body | E, G, I | Foot IK on slopes; hit-direction and knock-down reactions |
| **Enemy**: hollows | A readable skin; orange wind-up telegraphs and attack cones; guard, block and guard break; LOD | C, D, E | A block animation (it uses a braced idle); casters with no ground marker |
| **Combat encounter**: the olive grove incursion | Waves, telegraphs, guard play and the Titan, at 282 draws (was 434) | C, D, E, G | No aftermath scene; cones overlap when surrounded |
| **Giant transformation**: the Stone Titan | A body of 24 PBR rocks on 17 bones, baked into one skinned mesh; molten seams; heavy footfalls with dust, shake and a low thud | H | No Titan-specific animation (player clips at 3.2×); rocks can clip at extreme poses |
| **12 chapters** | Batched, swaying trees; seeded ground cover in ten worlds; faceted, flickering crystals (chapters and the Echo realm); slate roofs and tiles; every chapter's fight within the 300-draw budget | J | The library chapter (12) is bare; set pieces are still primitives; no vines or cypress; no interiors |

## Measured cost

All figures are draw calls from the CI software Vulkan device at mid
quality: counts, not timings.

| View | Baseline | Now | Budget |
|---|---|---|---|
| Olive grove incursion, 9 hollows (1280×720) | 434 | 282 | 300 |
| Aegean village by day (1280×720) | 277 | 261 | 300 |
| Echo field with hollows (1280×720) | 320 | 233 after E; the crystal clusters (J) added 1 draw in a 960×540 check | 300 |
| Stone Titan on the shore (1280×720) | 282 (box plates) | 261 | 300 |
| Worst chapter fight: Maya, ch 10 (960×540) | 338 | 293 | 300 |

The large win was milestone E: each character went from 13 skinned
meshes to one merged mesh with LODs. Since then, new detail (villagers'
torches, Titan rocks, ground cover) has been paid for by batching. The
Titan's rocks are baked into one mesh, and chapter trees are drawn as
MultiMeshes.

## Tests

- The suite went from 170 tests (after A) to **217**, with **0 failed**
  and no script errors on the final run.
- Every milestone added a test file:

| Milestone | Test file | Tests |
|---|---|---|
| A | `test_foliage.gd` | 6 |
| B | `test_region_dressing.gd` | 6 |
| C | `test_enemy_readability.gd` | 4 |
| D | `test_enemy_guard.gd` | 7 |
| E | `test_character_lod.gd` | 5 |
| F | `test_zz_weather_world.gd` | 5 |
| G | `test_zz_village_life.gd` | 10 |
| H | `test_zz_titan_body.gd` | 2 |
| I | `test_zz_player_finish.gd` | 4 |
| J | `test_zz_chapter_dressing.gd` | 4 |

- The run also prints 39–44 "Lambda capture at index 0 was freed"
  errors. They were there before this work, come from the test harness
  freeing scenes with live tween callbacks, and do not fail tests.
- Measurements that tests make on purpose:
  - **Foot slide** is measured on a flat test floor: the fitted rate
    against the clip at its own pace, same method, same ground.
  - **Navmesh paths** never cut through a house.
  - **The Titan's fist rock** follows the hand bone.
  - **Ground cover** never sits on a fighting floor or in a path.

## Assets used

All are on disk in the repository, and all are CC0:
- **Quaternius** Universal Base Characters and the Universal Animation
  Library: players, villagers, hollows and clips.
- **Quaternius** nature kit: trees, bushes, ferns, flowers, grass, rocks
  and pebbles. It is now also used for the Titan's body.
- **ambientCG** PBR sets: rock, limestone, plaster, brick, cobble, slate,
  wood and grass.

No paid or unlicensed assets were added. Shaders written in this work:
- `foliage`: wind
- `terrain`: the ground blend
- `sea`: depth-aware water
- `horizon`: distant ridges
- `hollow_skin`: the hollows' readable skin
- `crystal`: faceted glow

## What was not done

These items are open, and none is claimed as done:
1. **Interiors**: the tavern from the references, house interiors and
   chapter interiors. The kits have no interior meshes, candles or
   furniture, and boxes would not meet the reference.
2. **Animation gaps**:
   - no foot IK
   - no Titan animation set
   - no block, stagger or knock-down clips
   - no prayer clip
3. **The library chapter** (12) and the **procedural set pieces** in all
   chapters (ziggurats, pagodas, torii) are primitives with tiling
   textures. They need modelled assets.
4. **Weather**: no storms or lightning, no rain splashes, and characters
   don't get wet.
5. **Voices**: villagers' barks are text only.
6. **Online, multiplayer and admin** (Ascension stages 7–11) were
   dropped at the owner's request and are not part of this work.
7. **No APK** has been built from the quality milestones (A–J), so none
   of this work has been run on the phone yet. A build uses the release
   keystore from earlier; its password is not stored in any file.

## Suggested next steps

In order of payoff for the effort:
1. Build and install an APK of this branch, and check the frame rate on
   the phone. The CI renderer gives counts only.
2. Dress the library chapter (shelves, lecterns, floating pages). It is
   the one chapter that still reads as unfinished.
3. Add two-bone foot IK for the player and villagers on slopes.
4. Source or author a Titan animation set: a heavy walk, a slam and a
   roar.
5. Add storms: lightning flashes with the existing `lightning.wav` and
   rain splashes.
