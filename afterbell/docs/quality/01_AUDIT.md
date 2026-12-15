# Quality transformation: Phase 1 audit

Date: 2026-12-15. This is a baseline for the "complete 3D game quality
transformation" directive. Every finding below was checked in the code or
seen in a screenshot taken today. The screenshots are in [`before/`](before/)
(downscaled). Severity: **S1** breaks the experience, **S2** looks clearly
unfinished, **S3** is polish.

## 1. Characters and animation

| # | Finding | Evidence | Sev |
|---|---|---|---|
| C1 | No T-poses seen. Player, villagers and hollows all play UAL clips, with the AnimationPlayer built in `CharacterModel`. | all `before/` shots | n/a |
| C2 | The Titan uses the player rig scaled ×3.2 with box plates, and reuses punch, land and spell clips at lower speed. It has no Titan model or animation set. | `titans/titan_controller.gd:140-146` | S2 |
| C3 | Hollows read as near-black silhouettes with an orange rim. Their faces and gear aren't readable at normal distance. | `before/region_grove.jpg` | S2 |
| C4 | Characters have no LODs. Each one is a full skinned mesh, which drives the incursion view to 434 draw calls and 522k triangles. | RELEASE_CHECKLIST, measured cost | S2 (perf) |
| C5 | Six enemy attack anims in total, so all archetypes share a small set. | `enemies/enemy.gd` | S3 |

## 2. Environment

| # | Finding | Evidence | Sev |
|---|---|---|---|
| E1 | **Open regions use placeholder trees** (cone and diamond primitives), although a CC0 nature kit (Quaternius: 5 trees, bushes, ferns, flowers, grass, rocks) is in `assets/nature/` and the chapter builder already uses it. | `before/region_grove.jpg`; nature assets used only in `dimension_builder.gd` and `academy_builder.gd` | **S1** |
| E2 | Houses are flat plaster boxes with a roof: no doors, windows, trim or props. | `before/region_day.jpg`, `region_night.jpg` | S2 |
| E3 | The ground is one grass texture tiled over the whole island. There is no ground cover, paths between areas or shoreline treatment. | `before/region_grove.jpg` | S2 |
| E4 | The chapter arenas repeat white columns and black block towers. The columns have no texture or detail. | `before/chapter3.jpg` | S2 |
| E5 | The Echo crystals are glowing cones. | `before/echo_field.jpg` | S2 |

## 3. Visual engineering

| # | Finding | Evidence | Sev |
|---|---|---|---|
| V1 | No wind. Nothing sways: no foliage shader, and the rain falls straight down. | no wind code (`grep`) | S2 |
| V2 | Rain is GPU particles only. Surfaces don't get wet or darker and there are no splashes. | `region.gd:_make_rain` | S3 |
| V3 | Fog is on through `Environment.fog_enabled` per style. There is no height fog and no volumetrics (they cost too much on mobile, by design). | `dimension_styles.gd:169` | S3 |
| V4 | Night is readable near lamps, but the ground away from them goes almost black and flat. | `before/region_night.jpg` | S3 |
| V5 | PBR sets (ambientCG) cover brick, stone, plaster, wood, grass and rock. Their tiling is uniform, with no macro variation. | `world/materials.gd` | S3 |

## 4. Mobile HUD

Mostly done in Ascension Stage 6: icons, opacity, labels, movable buttons,
button size, left-handed mode, cooldown rings, and a fit test at
0.85–1.3 text size.

| # | Finding | Evidence | Sev |
|---|---|---|---|
| H1 | The objective, clock and toasts sit on the 3D view with an outline only. They are hard to read over bright sky. | `before/region_day.jpg` | S3 |
| H2 | No per-button resize. Size is global (`ui/button_scale`). | Settings schema | S3 |

## 5. Camera

| # | Finding | Evidence | Sev |
|---|---|---|---|
| K1 | SpringArm collision exists. Lock-on exists. | `camera/camera_rig.gd` | n/a |
| K2 | In the portrait HUD shot a villager walked through the near camera plane and filled the bottom of the screen. Nothing fades characters close to the camera. | `before/portrait_hud.jpg` | S3 |

## 6. Combat

| # | Finding | Evidence | Sev |
|---|---|---|---|
| F1 | Heavy (charged) attacks exist (`CHARGE_MIN`, charged strike per weapon family). | `player/player_combat.gd:41,157` | n/a |
| F2 | **Enemies never block or parry.** There is no guard state in `Enemy.State`. | `enemies/enemy.gd:18` | S2 |
| F3 | Telegraphs exist (windup glow and sound). The windup glow tints the whole body orange, which reads as "on fire" more than "about to strike". | `before/incursion.jpg` | S3 |
| F4 | Weapon trails exist (`player/sword.gd`, `slash.gdshader`). | code | n/a |

## 7. Titans

One of six forms is playable (stone); the other five are data only. See C2
for the body.

## 8. Audio

Effects and ambience are synthesized in-repo; there are no music tracks.
Titan moves reuse pitched-down effects.

## 9. Performance

Measured scene cost (software renderer counts; no device profiling) is in
`../ascension/RELEASE_CHECKLIST.md`. Over the mid-tier budget: incursion
fights (C4).

## Plan: milestones

Each milestone ends with tests, before/after screenshots in `docs/quality/`
and a commit. The order puts the most visible defect first.

| Milestone | Scope | Findings |
|---|---|---|
| A | Region vegetation from the CC0 nature kit, with a wind sway shader | E1, V1 |
| B | Houses with doors, windows, trim and props; ground cover and paths | E2, E3 |
| C | Enemy readability: lighter hollow material and a weapon-only windup telegraph | C3, F3 |
| D | Enemy guard: some archetypes block frontal light hits and are broken by heavy hits | F2 |
| E | Character LOD and distance culling, measured against budget | C4 |
| F | Wet surfaces in rain, height fog and night ambient | V2, V3, V4 |
| G | HUD text backing and fading characters near the camera | H1, K2 |
| H | Chapter arena dressing (column textures, variation) and Echo crystals | E4, E5 |
| I | Final report: tests, measured performance, screenshots, limits | all |

Not in scope without new art (each needs a model or animation set made for
it; see the owner decisions in `../ascension/10_ROADMAP.md`): a real Titan
model (C2), a larger enemy animation set (C5), and music.
