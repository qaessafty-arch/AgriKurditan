# Realism upgrade: audit, proposal and the first slice

Date: 2026-12-23. Brief: the owner's "Godot 4.7 AAA Realism Transformation".
It asks for an audit first, then one finished section, and nothing wider until
the owner has seen it. Code before the change: `3b27ddb`. Pictures and numbers:
`tools/env_benchmark.sh`, software Vulkan in the cloud container. No phone and
no Windows PC was used.

Paths are under `afterbell/game/`.

## 1. What was wrong, and where

| Weakness in the brief | What the pictures showed | Where it came from |
|---|---|---|
| Grass thin, all alike, brown | Past a few metres each blade was thinner than a pixel: dark specks on bare ground. One blade shape, no species | `world/rojan/rojan_grass.gd`, `rojan_meadow.gd`: triangles without a texture, 70 a clump |
| Tree crowns too simple | Leaves were drawn by a script; at 10 m they melted into flat patches, half yellow-green, half black | `assets/rojan/leaves/leaf_spray.png`, `rojan_leaves.gd`; contact shade too strong in `core/advanced_graphics.gd` |
| Empty forest floor | Red-brown ground with a few blades | `rojan_grass.gd` thins the turf under trees and put nothing in its place; `rojan_scatter.gd` had no small wood |
| Ground reads as one material | Orange slopes with straight stripes running downhill | `rojan_terrain.gdshader`: a red photo at 70% strength, projected from above on steep ground |
| Lighting without depth | Shade under trees nearly black, far ridges as sharp as near ones | `rojan_light.gd` |
| No visual storytelling | Paths, streams, stands, glades, fallen trunks, villages and wildlife exist; the grass and floor hid the change from wood to meadow | `rojan_forest.gd`, `rojan_trails.gd` (kept) |

## 2. Which renderer

The brief says the project is on Mobile. That was true until 2026-12-22: the
owner then approved Forward+ for Windows (F37). Phones stay on Mobile.

| | Mobile (phones) | Forward+ (Windows) | Compatibility |
|---|---|---|---|
| Contact shade, bounced light | no | yes, by preset | not needed |
| Volumetric fog, soft sun | no | tried, looked worse, left out (F37) | no |
| This change needs it | no: the same materials on both | no | not tested; not used by the game |

No renderer change is proposed. What looked wrong was textures and materials.

The brief's profiles are the presets the game already has:
PC CINEMATIC = ultra on Forward+ (high is the usual PC setting), ANDROID HIGH =
medium on a phone, ANDROID PERFORMANCE = low on a phone.

## 3. Art direction

A spring valley in the Zagros style: grey-buff limestone, green turf that
turns to straw in summer, oak-type woods with a shaded floor, flowers in
drifts. Not a fantasy forest: no glow, no neon, nothing larger than life.
Which plants belong in which region is **not reviewed** by anyone who knows
the flora. Ferns above all need that check: they are kept to damp hollows.

## 4. The slice

The wood by the Old Village (-1418, -580), the meadow beside it
(-1312, -440) and the edge between them.

| Part | What was done |
|---|---|
| Grass | Tufts of photographed blades on three crossed cards (12 triangles, 6 on phones, was 70). Turf, tall and seeding grass, herbs, and flowers in spring, in drifts. Reaches 45 m, was 30 (phones 30, was 22) |
| Trees | Same places, species and shapes. New leaf texture from a photographed tree; light passes through the crown |
| Forest floor | Ferns, shade plants, seedlings, fallen leaves and fallen branches. **Only in the slice's stands** (`RojanForest.in_slice`) |
| Roots, moss, logs (second pass) | Every nearby tree has roots. In the slice's woods only: moss on trunks, stones and dead wood (`rojan_moss.gd`), and fallen trunks in the glades |
| Ground | Slopes are limestone, broken by turf, no stripes; litter less red |
| Light | Shade lifted with sky blue; a little more haze with distance |

**Wider than the slice:** the grass, leaf, ground and light materials are
shared by the whole map, so those four changed everywhere on Rojan. Keeping two
versions would have meant two looks side by side and double the materials. The
new objects are in the slice only. Story mode's land is unchanged, but its
contact shade on Windows is softer.

Found by the benchmark and mended: the textures of five guns from the day
before and of the new branch were imported uncompressed. A test now checks all.

## 5. Numbers

See `docs/PERFORMANCE_REPORT.md`, "Realism slice".

## 6. What is still weak

- Bare earth between plants in the wood is plain close up.
- Fern and grass cards show as cards from straight above.
- Whether these woods carry moss at all is not reviewed.
- Roots show only on the trees near the player, and not on the low preset.
- The fields' crops still use the old thin blades.
- Pop-in and flicker were looked for in still pictures and an eight-metre walk
  only, not in moving play.

## 7. Proposed next, for the owner to decide

1. Try the slice on the phone and on a Windows PC.
2. If it runs well: the forest floor in the other woods, region by region, with
   each region's plants checked by someone who knows them.
3. Crops in the same photographed style.
4. The gameplay side: `GAMEPLAY_AUDIT.md`.
