# Rendering pipeline: audit, plan, stages

The owner's brief "AAA Visual Quality & Environment Consistency" (2027-01-02), and the four that follow it
(world, characters, architecture, combat). Numbers and pictures are from the cloud container (software
renderer). **No phone and no PC with a graphics card was used.**

## 1. What there is

| Part | Where | State |
|---|---|---|
| Renderer | `project.godot`: Mobile; `.windows` Forward+ | As approved. Nobody changes it |
| Environment and sun | one `WorldEnvironment` and one `DirectionalLight3D` in `scenes/rojan/rojan.gd`; the first screen, the portrait and the 3D map each have their own, in their own viewport | No duplicates in one world |
| Light by hour and weather | `rojan_light.gd` (numbers), `rojan_look.gd` (puts them on), `world/grades/*.tres` (colour per place) | Works |
| Windows extras | `core/advanced_graphics.gd`: SSAO, SSIL (ultra), shadow atlas; `rojan_look.gd`: SSR in rain | Works; off on Mobile, which has none of them |
| Presets | low, medium (phone / PC), high, ultra: `docs/GRAPHICS_PRESETS.md` | Works |
| Land | `rojan_terrain.gdshaderinc`, phone build by `#define PHONE` (B44: 34 reads a pixel at most) | Works |
| Rock | `rojan_crag*`; on every mountain in #93, open | Left to #93 |
| Plants, trees | `rojan_grass.gd`, `rojan_tussock.gd`, `rojan_leaves.gd`, `rojan_forest.gd` | Works |
| Shaders | 18 files and 9 written in scripts | All compile on both renderers |

## 2. Faults seen, and their cause

Eight places, same cameras, phone medium and PC high.

| Seen | Cause |
|---|---|
| Sunlit grass on a slope that lies in a mountain's shadow | The ground read the baked shadow, the grass did not |
| Mountains' shadows stand still while the sun moves | Baked for one sun (F107); the sun goes round 116 degrees a day |
| Stones and boulders black | Darkened on purpose for the painted look (F63), and the far copies darkened in sRGB, which makes 0.46 into 0.18 |
| Shade, soil and clay purple | The ambient light was the dusk's blue all day |
| Phone: hillsides are smooth green shapes | The scrub and worn places (F107) were left out for phones |
| Roads and squares orange | The photo's red earth, 80% of it kept |
| Paving like loose planks | A cliff photo on thin boxes, laid on a height that is not the drawn ground's |
| PC: shadow edges jagged | The phone's filter quality on every preset |
| First frames after something comes into sight are dark | It is drawn without the sun until its own shader is ready. Seen in pictures taken at once; the picture tool waits now. Not fixed in the game |

## 3. Stages

Each is rendering only: no gameplay, physics, camera, net, save or node changes; each can be reverted alone.

1. **Light and ground (this one, F145).** All of the table above except the last row.
2. **Rock:** #93 (another session's), then a check that both go together.
3. **Plants:** cards that read as cut-outs on slopes, flowers as bright dashes, grass the ground's own colour.
4. **Water:** lake and river from a distance are one flat blue; shore and depth.
5. **What is first seen without sun** for some frames (last row above).
6. **Measure on the owner's phone** (pause menu, performance test) before anything that costs more.

## 4. The four other briefs: what exists, what is missing

| Brief | Already there | Really missing |
|---|---|---|
| World | 6 x 6 km land, seasons, rain, snow, prints, regions, 27 settlements, cliffs (#90, #93) | Waterfalls, species mix per region checked by someone who knows them, moving cloud, surf on the shore |
| Characters | Rojan's people (Rocketbox), History: clothes of 1609, 1831, 1931 and 1966 (`period_dress.gd` and its siblings in #89, #98) | Women's long dress, turning on the spot, cloth that moves, a historian's reading |
| Architecture | Citadel, houses with rooms, mill hamlet, towns; History: Dimdim fortress, huts, Rawanduz, Barzan, Handren (#89, #98) | Workshops in use, more kinds of stone per region |
| Combat | Guns, grenades, cover, search, retreat, hearing; host decides damage. History: sabre, shield, block, rifle fights (#89, #98) | Each to be looked for in play: dodge, stamina and blocking exist too |

#89 and #98 change 238 and 269 files. Building on characters, fortresses or sword fights before they are
merged would be the same work twice, and would conflict. They come first.

Kept from the documents: no invented history; real people never speak; licensed assets only; the host decides.

## 5. Stage 1, final audit

**New:** `shaders/mountain_sun.gdshaderinc`, `world/rojan/ridge_shade.gd`, `assets/rojan/relief/sun_hours.png`,
`tools/assets/build_sun_hours.py`, `tests/unit/test_zz_sun_hours.gd`, this file.

**Changed:** `project.godot` (two global shader values only), `core/advanced_graphics.gd`; in `world/rojan/`: `rojan_look.gd`,
`rojan_light.gd`, `rojan_lite.gd`, `rojan_paths.gd`, `rojan_surfaces.gd`, `rojan_leaves.gd`, `rojan_grass.gd`, `rojan_tussock.gd`,
`rojan_terrain.gdshaderinc`, `rojan_crag.gdshaderinc`, `house_wall.gdshader`; `relief.png` baked again for the opened river (F144).
Scenes: none. Nothing removed.

| Value | Before | After |
|---|---|---|
| Mountains' shadow | one picture, for one sun | the hour each spot gains and loses the sun, 768 x 768, one read |
| Shade by day (ambient) | 0.46, 0.52, 0.70 | 0.56, 0.58, 0.61 |
| Shade at dusk | 0.46, 0.52, 0.70 | 0.49, 0.53, 0.65 |
| Painted stones, share of their light | 0.46 | 1.0 |
| Reads of a shadow's edge, Windows low / medium / high / ultra | 1st step for all | 1st / 2nd / 3rd / 4th step |
| Ridges in the sun's shadow map | none | 65 x 65 points, 8,192 triangles, one draw, not on low |

**Cost**, same views, old and new (counts are exact; the container's own times are too uneven to compare):

| View | Phone medium: draws | triangles | Windows high: draws | triangles |
|---|---|---|---|---|
| forest | 163 > 164 | 487k > 495k | 809 > 811 | 1732k > 1749k |
| valley | 206 > 207 | 348k > 360k | 739 > 742 | 1638k > 1658k |
| town | 277 > 278 | 522k > 548k | 1213 > 1215 | 2894k > 2929k |
| village | 191 > 192 | 388k > 400k | 844 > 845 | 1863k > 1884k |

The phone's town is over the plan's 500,000 triangles, as it was before (522,000). GPU time on a phone or a graphics card: **NOT RUN**.

**Limits.**
- The ridges have a point every 96 m and start 160 m from the eye. Somebody on the very edge of a mountain's shadow can be lit a few
  metres sooner or later than the ground under them.
- On low the sun casts no shadow: people and cars there stay lit in a mountain's shade.
- The shadow belongs to Rojan's own land. The History lands and any other seed have none, as before.
- What comes into sight for the first time is still drawn without sun for some frames (section 2, last row).

**To look at in the editor or the game** (a person, on a real screen): the Old Village's square at 7:00, 12:00 and 18:30; a car driven
from sun into a mountain's shade; the citadel's ramp from below; stones beside a road at 5, 50 and 200 m; Windows high against low:
a tree's shadow on a wall.

**To undo:** revert the commit "One light for everything ... (F145)". Nothing in saves or the network knows of it.
