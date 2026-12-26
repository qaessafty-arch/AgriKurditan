# Visual quality audit (2026-12-26)

Phase A of the owner's "Cinematic graphics and character overhaul", with the
questions of the "Quality upgrade" document answered in section 2. Characters:
`CHARACTER_QUALITY_AUDIT.md`. Order of work: `GRAPHICS_ROADMAP.md`. Older audits
that still hold: `claude/ART_AUDIT.md`, `claude/ENVIRONMENT_AUDIT.md`,
`claude/REALISM_AUDIT.md`, `claude/UI_AUDIT.md`.

Pictures: `quality/overhaul/world_0_medium.jpg`, nine fixed views on the medium
preset, taken in the cloud container by a processor without a graphics card.
They show the look, never the speed.

## 1. Baseline

| | |
|---|---|
| Engine | Godot 4.7, Jolt |
| Renderer | Phones: Mobile. Windows: Forward+, with a "standard" switch back |
| Code | commit 1517ead (0.15.0 with the Zagros slice, truck, hare, encrypted servers) |
| Automated tests | 933 run, 0 failed, on this branch before the Zagros slice was merged into it; the first full run after that was on 2026-12-26 with this overhaul: 1,005 run, 1 failed (a test that remembered another test's server; the test is corrected) |
| Two-process co-op checks, clan and world servers, scripted playthrough | 0 failures |
| Import | 0 errors |
| Draws and triangles | Phone medium 108 to 221 draws, 291,000 to 424,000 triangles in six views (2026-12-23, `PERFORMANCE_REPORT.md`; limit 300 and 500,000). Windows high up to 709 draws and 1.7 M (limit 1,500 and 3 M) |
| Frames a second on a phone or PC | **NOT RUN.** The owner's S25 Ultra round of 2026-12-24 was lost by that build |
| Assets | 564 MB, 40 models; licences in each folder and in `ASSETS.md` |

## 2. The five questions

1. **What makes it look like a prototype?** People first: a barrel body on heelless
   boots, one olive from neck to ankle, a squat stance. Then empty ground
   between places, and trees set out evenly like dots.
2. **What prevents a cinematic picture?** Light without depth: far ridges nearly
   as crisp as near ones, no bright-to-dark sweep through the valley, shade
   under trees and eaves too alike. And nothing in the foreground to frame it.
3. **What makes play weak or repetitive?** Not judged from pictures. Known and
   recorded: one short clip for each action, no rifle walk, long empty walks
   (the elder is 1.7 km from the start), and nobody has reported on how fights
   feel (`claude/GAMEPLAY_AUDIT.md`).
4. **Fix, replace or keep?** Fix: people, light, planting, village ground. Replace:
   nothing working. Keep: terrain, streaming, weather, seasons, guns, animals,
   vehicles, network, saves, presets.
5. **Best gain within Godot?** Everything in the list below can be done in Godot
   4.7 with the assets here. An engine change would fix none of it.

## 3. Findings, by what the player sees

Severity is how much it hurts the picture. Cost is for a phone.

| # | Severity | What is seen | Where | Proposed | Cost |
|---|---|---|---|---|---|
| V1 | High | People, see the character audit | `tools/assets/build_people.py`, `player/` | Phase C | None |
| V2 | High | Hillside trees stand alone at even distances | `world/rojan/rojan_trees.gd` (open woodland) | Groups with young trees and bushes round old ones, gaps between; same number of trees | None |
| V3 | High | Steep wood floor is bare cracked earth | `rojan_terrain.gdshader`, `rojan_forest.gd`, `rojan_scatter.gd` | Litter, stones and roots on slopes too | Low, but **the owner's gate holds**: no wider forest floor before a phone report |
| V4 | High | Weak depth: near and far alike | `rojan_light.gd`, `scenes/rojan/rojan.gd` `_apply_time` | Haze by distance and height, warmer sun against cooler shade, one agreed look for each hour | None on phones |
| V5 | Medium | Grass is one tuft repeated on flat ground | `rojan_grass.gd` | Drifts: tall, short and trodden patches; paths worn between places | None |
| V6 | Medium | Village yard is empty between plain walls | `rojan_village.gd`, `rojan_daily.gd` | Trodden ground at doors and walls, wood stacks, troughs, tools, shade trees | Low |
| V7 | Medium | Mountains blotchy at middle distance | `rojan_terrain.gdshader` macro tint | Rock layers along the slope in place of round spots | None |
| V8 | Medium | Rooms: large empty walls, a flat rug, little light from the door | `rojan_house.gd`, `rojan_wares.gd` | Light from openings, things against the walls | Low |
| V9 | Low | Wheat looks like yellow sticks | `rojan_fields.gd` | Photographed ears as for the grass | None |
| V10 | Low | Night is blue and even; few lit windows | `rojan_light.gd`, `rojan_house.gd` | More lit homes, a little less blue | None |

Not a fault: the raised leg in some of the pictures. The picture tool stopped the
player's physics while they were being set down, which held the falling pose. In
play the physics never stops. The tool is corrected.

## 4. Limits that bound the work

- **Phones** (Mobile renderer): no screen-space contact shade or reflections, no
  volumetric fog, no bounced light. Depth must come from haze, sun, painted
  shade and planting. The brief's IK, reflections and heavy effects stay on
  Windows or are left out.
- **Medium on a phone is close to its triangle limit** (424,000 of 500,000 in the
  wood). New detail there must replace something.
- **No sculptor and no scanner.** Models come from our own scripts and free scans.
  They can get clearly better, not to the level of the video's pictures.
- **Speed cannot be judged here.** Only the owner's phone can.

## 5. The owner's video

Nine pictures from a gallery (mountains, a forest valley, and people in detailed
outdoor and military clothing; one soldier under the flag of Kurdistan). They look
like shots from other games and AI pictures. Used only for mood: low sun, layers
of haze, clothing in several distinct materials, a figure standing out from the
ground. No model, outfit or face is copied from them.
