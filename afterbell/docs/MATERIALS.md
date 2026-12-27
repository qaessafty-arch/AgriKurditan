# Materials: the standard, and what the map is made of

Owner's brief 6 of 2026-12-27. Made with `tests/tools/material_audit.tscn`
(headless; `-- --all` lists every material), which walks the running map.

## What was found, and what was done

| | Before | After |
|---|---|---|
| Materials on screen | 336 | 352 (lamps, tea and roadside plants are new) |
| Flat colour, no picture (built-in material) | 45 | 30 |
| No normal map | 108 | 96 |
| No roughness map | 109 | 97 |
| Textures in use | 314, 231 MB uncompressed-side count | 317, 213 MB, the new assets included |

Faults mended:

- **Three pictures had no mipmaps** and shimmered far off: the walls' wear, the leaves, and the new lamp's.
- **Wolves were 40% metal.** Their file says so; the game now overrules it.
- **Rugs were plain print.** The wool's threads lie over them now, and they have mipmaps.
- **The stopped car of the second mission was an old flat-coloured shape.** It is the pickup now.
- **The tea on every rug was four crude pots.** Tray, teapot, glasses with tea, saucers and sugar are turned
  smooth, in steel, glaze and glass (`world/rojan/tea_set.gd`), one shared mesh.
- **The backpack's straps and small parts, and nearly the tray, were built inside out**, so they were lit from behind and black
  on the chest. Turned round, with a test that no thing made in code faces the wrong way; the straps' cloth is lighter.

Left as they are, on purpose: drawn rugs and dyed cloth without a photo; dust, tracks and flames
(they are not surfaces); vehicle glass; far copies of trees and houses (colour in the corners, seen beyond 60 m or so).
Left, and not good enough: the wolf (a simple model: a better free one has not been found) and the
hanging washing seen close.

## The standard

One of each kind to hold the next ones against:

| | File | Colour | Relief | Roughness | Wear | Rain | Far off |
|---|---|---|---|---|---|---|---|
| Character | the player's fighter (`real_men.gd`) | photographed cloth times dye | baked normal | map | in the atlas | darkens, shines | fewer bones and triangles |
| Building | `house_wall.gdshader` | 1k stone, plaster, block, by house tint | 1k normal | map | streaks, damp foot, chips by house | darkens, shines | plain far copy |
| Vehicle | `vehicle.gdshader` | paint per panel group | modelled | by kind: paint, rubber, glass, steel, cloth | dust, mud, snow where it gathers | film, beads, runs | no beads beyond 14 m |
| Ground | `rojan_terrain.gdshader` | nine scans, mixed by slope, height, road and place | each scan's normal | each scan's | large-scale breakup, dryness | darkens, puddles | mean colours |

## Numbers for a new surface

- Colour map: 1k for props and buildings, 2k only for a hand-held gun, a face or a clothes atlas;
  3k at most, for one shared atlas. Compressed for graphics cards, with mipmaps, always
  (`tests/unit/test_zz_materials.gd` checks every texture in the Rojan folders).
- Colour between 0.02 and 0.9 in linear light; nothing pure black or white.
- Metal is 0 or 1; between only where paint is worn, by a map.
- Roughness never one number over a large thing: a map, or grain in the shader.
- A small thing seen by the dozen: at most 4,500 triangles, shared material, a range beyond which it is not drawn.

## Taking it back

Its own commit; nothing in saves or co-op.
