# null-mythology: transformation audit and plan

Brief: the owner's "Complete gameplay, graphics, physics & UI transformation"
(2026-12-16), with two reference shots: a dusty ruined arena with a monster
fight, and a sunlit forest path. This file is the audit the brief asks for
first, the staged plan, and the running report (implemented, remaining,
missing assets, limits, measurements, test results). Statuses follow the
project rule: VERIFIED only after real play; TESTED = automated tests pass.

## 1. Audit: what exists (keep), what is weak, what is missing

| Brief section | Exists now (file) | Gap against the brief and references |
|---|---|---|
| 1 Environment | Continent of 10 lands streamed without fades; PBR terrain (grass, rock, sand) with wetness, snow, scorch; day/night, weather, rain; fire and elements; Sketchfab set pieces (temple, ruins, towers, cliffs, lighthouse); depth fog; AgX tonemap and glow | Lighting is already layered (sun follows the clock, ambient mixes sky colour, height mist at dawn and in rain, cloud softens shadows), but the ground is one grass tone over whole hillsides with visible tiling and no bare earth, and midday has almost no aerial haze; houses are plain whitewashed boxes; no caves or castles; forests sparse next to the reference |
| 2 Movement | Acceleration, turning, sprint with stamina, coyote time, jump buffer, landing weight, slopes, climbing, swimming, speed-blended loco, stride fitting, **foot planting IK** (0.12) | No turn-in-place or stop clips (library has none); momentum OK |
| 3 Combat | Light chain, held charged strike, aerial strikes and plunge, dodge roll with i-frames and perfect dodge, block with chip and stamina, parry with stun, lock-on, weapon families, specials, hit numbers, hitstop (`Region.time_fx`), shake, hit sparks, slash trails, sounds, combo window, stamina costs, enemy telegraphs | Swings share a few library clips; the hero's own weapon trail is generic |
| 4 Physics | Collision layers, knockback, PhysicsProp crates and loose props, breakables, grab and throw, explosion pushes | No ragdolls (none of the rigs ship physical bones) |
| 5 Enemy AI | `enemy.gd`, `enemy_senses.gd` (sight, hearing), patrol, chase, ranges, attack patterns, dodges, stagger, retreat, group token director (`combat_director.gd`), bosses with phases | Good base; boss intros exist |
| 6 Camera | SpringArm collision, orbit, distance setting, recentre, combat framing, lock-on, shake, FOV kick, cinematic camera | Fine |
| 7 HUD | Two layouts (landscape/portrait), editable layout, vitals and XP bars, minimap, contextual interact, icon set | Round buttons carry text labels (SPRINT, STRIKE...), no portrait or level badge styling, mixed sizes; looks like debug controls next to the reference |
| 8 Animation | AnimationTree blend space + one-shots, upper-body layer, death, humanoid retarget, foot IK | Library has no hit-react clips per direction |
| 9 Audio | Footsteps by surface, swings, hits, ambience per realm, rain, combat and boss music | Sounds are synthesised, thin |
| 10 Performance | Low/Medium/High presets, mobile renderer, LODs, draw distance on set pieces, merged meshes, MultiMesh foliage | No Ultra preset; no occluders |

Not supported by Godot's mobile renderer (so not attempted): SSAO, SSIL,
SDFGI, volumetric fog. Atmosphere uses height fog, sky light and glow.

## 2. Staged plan (small, tested stages)

1. **Look: ground and air** (this stage): terrain broken up with large patches of lush and dry grass, bare earth and stony ground, slopes darkened and drier; a light daytime haze in the low ground; an Ultra preset (four shadow splits, longer shadows, 4x MSAA).
2. **HUD redesign**: icon-only action cluster with one primary button, portrait and level badge, consistent icon family, no text labels, safe spacing on every aspect ratio.
3. **Villages**: textured stone and timber houses instead of whitewashed boxes; inhabited details.
4. **Forests and paths**: denser undergrowth, worn earth along roads, fallen logs, more tree kinds.
5. **Combat feel**: per-swing trails tied to the blade, directional hit reactions, heavier enemy knockback.
6. **Physics deaths**: physical-bone ragdolls for the hero and humanoid enemies where the rig allows.

## 3. Report

### Stage 1: look (0.13)

Status: TESTED (automated); not yet VERIFIED on a phone.

Implemented:
- `terrain.gdshader`: two large noise fields break each land into lush and
  dry grass, brighter and darker stretches, bare earth patches and a stony
  band on mid slopes. The grass is sampled at two scales and blended, which
  hides the repeat. No extra textures (it reuses the puddle noise).
- `Weather.height_fog`: a faint haze lies in the low ground all day
  (density 0.004 → 0.008), so distance reads against hills.
- **Ultra** preset (Settings › Graphics): four sun shadow cascades reaching
  95 m (high: two, 60 m), 4x MSAA, denser vegetation (1.9x against high's
  1.5x), longer character shadows. `Settings.quality_value()` takes an
  optional ultra value (it falls back to high) and `quality_at_least()`
  replaces string checks, so ultra gets everything high has.

Tests: `test_zz_look` 3 (preset order and fallbacks; the ultra sun and MSAA
against high; a land builds on ultra with the varied terrain shader). Full
suite 376 tests, 0 failed. Screenshot before and after in Greywood at 17:00:
flat olive ground before; patches of dry grass and earth after.

Limits: Ultra is meant for strong phones and nothing has been measured on a
device yet, so no frame times are claimed. Godot's mobile renderer has no
volumetric fog, SSAO or GI. Paths are not yet worn into the ground (Stage 4).

Missing assets: none for this stage.
