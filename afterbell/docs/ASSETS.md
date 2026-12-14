# Art direction and asset requirements

## Direction

* **Setting:** Port Calder, a windswept late-autumn harbour town, and Wexmoor
  Academy, an old red-brick boarding school on its hill.
* **View:** top-down three-quarter. Building fronts face south; roofs are
  foreshortened to 60% of footprint depth so the ground stays readable.
* **Look:** soft flat illustration with coloured outlines (tinted, never pure
  black), drawn supersampled ×4 and downsampled. Not pixel art: mobile screens
  scale by fractional factors, and smooth art survives that.
* **Palette:** one curated palette (`tools/artgen/common.py:PAL`). Warm brick
  and mustard against slate and teal; autumn greens and oranges. New art must
  use it.
* **Characters:** chibi proportions (big head, readable faces at phone size),
  64×96 frames, feet at (32, 92).
* **Originality checklist:** no names, logos, uniforms, characters, map
  layouts, music or dialogue from any existing game. The inspiration informs
  *systems* (schedules, cliques, classes as mini-games), never content.

## Pipeline

`python3 tools/artgen/build.py` regenerates everything in
`game/assets/generated/` deterministically (seeded). Each family writes a JSON
layout the game reads; nothing in game code hard-codes art dimensions.

| Family | Output | Layout file |
|---|---|---|
| Characters | `character/{shoes,legs,torso,body,face,hair_*}.png`, 8 cols × 15 rows of 64×96 | `character_layout.json` (anims, fps, rows per direction, feet) |
| Terrain | `terrain/grass.png` (4×4 seamless), overlays (16 corner masks × phases), `decals.png` | `terrain_layout.json` |
| Props & buildings | `props/*.png`, anchored at ground contact | `props_layout.json` (size, origin) |
| UI icons | `ui/icon_*.png` (white, tinted in game) | none |

**Replacing generated art with hand-made art:** keep the file name, frame
grid and anchor, or update the layout JSON. The game picks it up with no code
change. A hand-painted file should be added to `PROTECTED` in `build.py`
(Stage 7) so regeneration never overwrites it.

## Requirements by stage

| Stage | Asset | Source | Status |
|---|---|---|---|
| 1 | Player paper-doll (6 hair styles, 5 anims × 3 dirs) | generated | Done |
| 1 | Campus terrain (grass, path, asphalt, dirt, track, wood floor) | generated | Done |
| 1 | 20 props, 3 buildings, 9 HUD icons | generated | Done |
| 2 | Interior tiles (lino, carpet, tiles, lockers, desks, blackboards), 12 interior rooms | generated + artist | To do |
| 2 | Town: 15 building types, street furniture, cars (static), water (animated) | generated + artist | To do |
| 2 | Day/night light textures, rain/leaf particles | generated | To do |
| 3 | Clothing variants (uniform blazer, hoodie, sports kit, jacket), accessories (glasses, caps, bags) as new layers | generated + artist | To do |
| 3 | Facial expressions (happy, angry, sad, surprised, smug) as face-sheet rows | artist | To do |
| 3 | Dialogue portraits (bust, 4 expressions) for ~40 named characters | **artist** | To do |
| 4 | Combat animations: light ×3, heavy, block, dodge, grapple, hit, knockdown, get-up | **artist/animator** | To do |
| 4 | Class mini-game art (6 sets), item icons (~150) | generated + artist | To do |
| 5 | Story set pieces, collectible art, achievement badges | artist | To do |
| 7 | Music: 12–15 original tracks (campus day/night, town, classes, combat, menus); ambience loops; ~250 SFX; voice barks | **composer / sound designer** or licensed with proof | To do |
| 7 | Font: an OFL-licensed display + text face (currently Godot default) | licensed (OFL) | To do |

Audio formats: OGG Vorbis for music and ambience, WAV → OGG for SFX. Textures:
PNG source, imported with VRAM compression (ETC2/ASTC) on mobile.
