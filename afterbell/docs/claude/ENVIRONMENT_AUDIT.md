# Environment audit: Rojan forests, vegetation and world quality

Date: 2026-12-20. Scope: the owner's "AAA environment, forests, vegetation
and world quality upgrade" brief, phase one (audit before any change).
Read-only: nothing in the game was changed for this audit.

Evidence base: code on `main` after S7 (merge `cd568df`). Test results are from `docs/TEST_REPORT.md`
(S5 and S6, 2026-12-20) and the S7 runs. Numbers from this container are
from a software renderer (llvmpipe), not from a phone or a PC.

Status words: **WORKING** (code plus passing tests plus a recorded visual
check), **PARTIAL** (exists and is tested, but short of the brief),
**BROKEN**, **MISSING**, **UNKNOWN** (cannot be judged here).
None of this is VERIFIED: no person has played these parts on a device.

## 1. What the map is made of

| Area | Status | Evidence | Gap against the brief |
|---|---|---|---|
| Terrain shape | WORKING | `world/rojan/rojan_terrain.gd` (470 lines): a 4096 m square; a Zagros-like range from ridged noise, valley, river, walling peaks, levelled places, roads. Tests `test_zz_rojan.gd` | One 4 x 4 km map. Mountain silhouettes come from noise only (no erosion, no cliffs as geometry, no rock strata shapes) |
| Terrain streaming and LOD | WORKING | `rojan_chunks.gd`: 16 x 16 chunks of 256 m, vertex spacing 4/8/16/32 m by ring, meshes on worker threads, skirts, one collision height map. Tests in `test_zz_rojan.gd` | None for this brief |
| Ground material | PARTIAL | `rojan_terrain.gdshader` (147 lines): seven Poly Haven layers (meadow, dry, high, bare, cliff, snow, road) by height, slope and road mask; far reads at a quarter scale with a macro tint; season dryness and dormancy | No wet/dark soil under trees, no forest floor (leaf litter, needles, moss), no flower or meadow colour fields, no rock-and-grass transitions beyond the slope blend |
| Close grass | PARTIAL | `rojan_grass.gd`: blades built in code, one MultiMesh per 12 m cell, 30 m radius, wind in the shader, spring flower tips, seasonal dryness. Tests `test_zz_rojan_grass.gd` | Only 30 m of grass; past that the ground texture carries it. No tall-grass meadow, no grass by the water |
| Scatter (rocks, shrubs, herbs, scanned grass) | WORKING | `rojan_scatter.gd`: Poly Haven scans with baked LODs (`tools/bake_rojan_lods.gd`), 64 m cells, one MultiMesh per cell and model, visibility ranges per kind, solid boulders near the player | 6 plant assets only (`assets/rojan/plants`): one grass, three shrubs, a dead trunk, a stump. No ferns, flowers, saplings, reeds or forest understorey |
| Trees | PARTIAL | `rojan_trees.gd` (S5): oaks on the valley sides below 520 m and poplars by the river, built in code (about 300–450 triangles), 3 variants a kind, 256 m cells to 620 m, seasonal leaves, wind sway. 4 tests in `test_zz_rojan_trees.gd` | Two species only. **Open woodland, not forest**: at most 70 oaks per 65,536 m² cell (one per 940 m² before the noise thins it). No dense stands, no canopy, no understorey. No trees past 620 m (bare far slopes). No far LOD or impostors: a tree is drawn in full or not at all. Low-poly code models, not the photo-real look of the references |
| River and lake | WORKING | `rojan_river.gd`: carved bed, level water ribbon in 256 m pieces, a lake, cascades drawn wet. Tests in `test_zz_rojan.gd` | No reeds or lush banks |
| Sky, sun, fog | WORKING | `scenes/rojan/rojan.gd` `_make_sky`, `_apply_time`: Poly Haven HDR sky, filmic tonemap, exponential fog with aerial perspective and height fog, sun shadows (2 splits, 60–220 m by preset), time of day | No volumetric fog, no light shafts under trees (Mobile renderer limit, see §3) |
| Weather and seasons | WORKING | `world/weather.gd`, `world/sim/season.gd`, `world_clock.gd`: rain, snow, storm, seasons driving grass, leaves and snow line. Tests in `test_zz_rojan*.gd` | None for this brief |
| Ambience | PARTIAL | `rojan_ambience.gd` (S6): birds, stream, insects, wind. 3 tests in `test_zz_rojan_life.gd` | No forest-specific sound (leaves rustling, woodpecker); no rain sound |
| Settlements and props | WORKING | `rojan_settlements.gd`, `rojan_house.gd`, `rojan_citadel.gd`: villages, hamlets, bases, citadel. Many tests | Not in this brief's scope, except the village-to-countryside transition |

## 2. Biomes the brief asks for

| Biome | Status | Notes |
|---|---|---|
| Dense forest (references 1–2: redwoods, ferns) | MISSING | Nothing dense exists. Redwoods and fern forests are not Zagros vegetation. For a Kurdish-inspired map the fitting dense forest is a closed oak stand (Zagros oak forest) in valleys and on north slopes, with walnut, wild pear and maple. Whether to follow the references literally is the owner's call (D-question below) |
| Meadow with flowers (reference 3) | PARTIAL | Close grass has spring flower tips; no flower fields, no tall grass |
| Zagros mountains (references 4–6) | PARTIAL | Terrain shape and snow exist; slopes are bare past 620 m and between oak patches |
| Rural areas, villages with trees (reference 6) | PARTIAL | Villages exist; poplars grow by the river only, not in or around villages; no orchards or walnut trees |
| Transitions (meadow to wood, village to field) | MISSING | Trees end where the noise says; no edge shrubs, no fields or terraces |

## 3. Engine and budget facts that bound the work

- Renderer: Mobile (Godot 4.7). Volumetric fog, SDFGI and SSIL are not
  available on Mobile; screen-space effects are limited. Light shafts and
  volumetric god rays must be faked (cards or fog tint), or use Forward+
  on PC only, which is an engine/renderer decision for the owner.
- Budget (`.claude/rules/performance.md`): Android medium 300 draw calls
  and 500k triangles in view. **Medium is already over 300 in every
  measured view** (village 567, citadel 473, start 982 after S7). Denser
  vegetation must come with cost cuts elsewhere or a higher budget.
- Quality presets: four (`Settings` low, medium, high, ultra) with
  `quality_value()`; every vegetation builder already scales density and
  reach by preset. The brief's three profiles (PC Cinematic, Android
  High, Android Performance) would map onto these; a renamed or fifth
  preset is a design change for the owner.
- Assets: Poly Haven (CC0) is the source so far (`docs/ASSETS.md`). Its
  tree scans are 150k to 17M triangles: unusable as placed trees on a
  phone without heavy decimation and impostors. No paid assets without
  approval (brief and rules).
- Determinism: every builder seeds per cell; co-op depends on this.

## 4. Tests and checks behind this audit

| Check | Result |
|---|---|
| Static inspection | Done (files above) |
| Automated tests | Latest full suite: S7, 591 tests, 0 failed (`docs/TEST_REPORT.md`, S7 section). Nothing was re-run for this audit: it changes no code |
| Visual check | Screenshots from S5–S7 in this container only (llvmpipe) |
| Android device | NOT RUN: no device here |
| Windows PC | NOT RUN: no PC here |
| Galaxy S25 Ultra | NOT RUN: never claim it without a real test |

## 5. Proposed vertical slice (for approval, nothing built yet)

One area near the start (the valley north of the Peshmerga base), built
before anything else is populated:

1. **A closed oak forest** of about 400 x 400 m: two or three more
   species (walnut, wild pear, maple), crowns that touch, saplings, a
   shrub layer, a forest-floor ground layer (leaf litter) in the shader,
   and a far impostor (one card per tree) so stands are seen from a
   kilometre.
2. **A tall-grass meadow** beside it with flower patches (a grass card
   layer from 30 m to about 120 m, and colour fields in the ground).
3. **The edge between them**: shrubs and young trees where the forest
   ends.
4. **Light**: darker, cooler ground under the canopy (a shade term in the
   ground shader from the tree map), no new renderer features.
5. **Measurement**: draw calls, triangles and load before and after, on
   all four presets, from fixed camera positions in a repeatable test
   scene; screenshots for comparison.

Decisions this needs from the owner before building:

- Follow the references literally (redwood and fern forests) or keep
  Zagros-fitting species (oak, walnut, pear, maple, poplar)? Recommended:
  Zagros species, for the Kurdish setting.
- Accept that dense forest costs draw calls on medium, already over
  budget, or first lower the budget's other users (soldiers, scatter)?
- Keep the four presets, or rename them to the brief's three profiles?
- Code-built trees (as S5) or decimated Poly Haven scans with impostors?
  Recommended: code-built trunks and limbs with photo leaf textures from
  Poly Haven, to stay under the triangle budget.

## 6. Slice progress (2026-12-20)

Built on `claude/kind-hamilton-vx3g1w-forest` after the owner chose Zagros
species and the four presets (F11); trees stay code-built and the cost is
scaled by preset (F12). **TESTED, not VERIFIED.**

Done: the closed stand (oak, maple, walnut, wild pear, saplings, bushes)
with a ragged edge, trunks at least 5 m apart; far crowns out to 1.1 km on
medium; leaf litter and canopy shade on the ground; the tall-grass meadow
flowering in spring; measurements on all four presets
(`docs/PERFORMANCE_REPORT.md`, "Forest slice").

Not done or short of the brief:
- The look is stylised: code-built trees with drawn leaf cards. Up close
  the stand reads as a wood; from the meadow its far crowns read as many
  small round trees, not one canopy.
- Flowers are coloured tips on the tall grass, few and small; no modelled
  lupines.
- Short grass under the canopy: fixed after the spread (one clump in five
  kept in the deep stand, `RojanGrass._spot_ok`; test
  `test_short_grass_thins_under_the_closed_stand`).
- Medium stays over its draw call and primitive budgets (as before).
- No new sound for the forest; no light shafts (Mobile renderer).
- One stand and one meadow; the rest of the map is unchanged. (Since
  done: see "Spread" below.)

Spread (owner: "spread the forest across the rest of the map"; branch
`claude/kind-hamilton-vx3g1w-forest-spread`): `RojanForest.plan()` puts
38 stands and 7 meadows over the map from its seed, about 28% of it,
on valley sides in the oak belt, clear of the river, roads and places.
Far forest cells became one batch each, so the views measured cost
about the same as with one stand; past the far crowns' reach the ground
under a stand takes the canopy's colour. **TESTED, not VERIFIED.** The points
above about the look, the flowers, the grass under the canopy, the budget
and sound still stand.

