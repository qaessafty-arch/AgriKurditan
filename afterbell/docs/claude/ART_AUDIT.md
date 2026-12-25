# 3D art audit (first step of the 3D brief, 2026-12-23)

No asset was changed for the audit; the fields were improved right after it
(`fields_after.jpg`), as already agreed. Pictures: `docs/quality/audit_art/`, fifteen fixed views,
repeatable with `tools/look_tour.sh OUT --quality=high`. Judged by eye from
those pictures and by counting the files. **NOT RUN:** Samsung S25 Ultra, any
Windows PC. Nobody has reviewed the culture side yet.

## 1. Where the picture stands

A coherent, natural indie look. The mountains, sky, grass near the player and
photographed props are strong. It is **not** at the level of the reference
pictures: people and houses hold it back most.

| Area | Grade | What is seen |
|---|---|---|
| Faces and headwear | B | Believable at 2 m; skin plain and matte, eyes dull, no eyelash or beard detail up close |
| Clothes | B | Right silhouettes, but smooth inflated cloth: almost no folds, seams, pockets or wear |
| Villagers | B | Same cloth problem; sashes and robes read as single shapes. No women's long dress |
| Player's rifle | A | Good metal and wood |
| Other guns | A/B | Two scans, five made for the game; fine at game distance |
| Movement | B | Feet hold, sidestep, prone, throw. 43 general clips: no real rifle-walk, reload per gun, or wounded clip. Rifle stance hunches |
| Houses outside | C | Flat boxes with one repeated plaster; no bevel, stain, crack or uneven edge; shutters look stuck on |
| Rooms | C | Nearly empty; wall stone oversized; flat rug; gravel for a floor |
| Terrain, mountains | A | Convincing at distance; some soft blotches at middle distance |
| Meadow grass | A | Good near; pattern repeats from above |
| Woods | B | Good trunks; leaf cards in hard clumps; steep wood floors nearly bare |
| Fields | C, now B | Were flat sheets. Since the audit: photographed soil, furrows, real rows of plants near the player. Low preset still a sheet |
| Horse | B | Good shape and motion; coat too smooth and glossy, no veins or hair direction |
| Eagle | B | Good feathers; ruffled neck and legs look like separate cards |
| Off-roader | B | Convincing form; paint too clean, no dirt, interior sparse |
| Deer, hare | C | Low-poly (2,600 to 4,900 triangles), stylised beside scans |
| Village set in story mode | A for its mode | Stylised kit, right for story; must not be used in Rojan |
| Tents, base | B | Cloth has no sag or wrinkle |
| Water, rain, snow | Not judged | Not photographed this time |
| Day light | A | Natural |
| Night | C | Walls and ground nearly black; hardly any lit window |

Grades: **A** keep, **B** improve, **C** replace.
**D, missing and wanted:** sheep and goats, women's long dress, pickup and
transport vehicle, furnished rooms, birds in the sky, rifle animation set.

## 2. Weakest or heaviest

| Asset | Why |
|---|---|
| Houses | Largest thing in most views and the plainest |
| Clothes | On every person |
| `modular_electricity_poles` 200,610 triangles, `shrub_01` 156,012, `dead_tree_trunk` 101,802, `namaqualand_boulder_02` 97,964 | Source scans. The game draws baked lighter copies; the full files still fill the package |
| `assets/rojan` 256 MB, structures 71 MB, props 48 MB | Imported size on disk, the package's biggest part |
| `environment/towers` 73,472 triangles, 19 MB | Story mode |

Cost of the views, high preset, 1280 x 720. Counts are real; no speed was
measured.

| View | Draws | Triangles |
|---|---|---|
| Street with people | 592 | 2.17 M |
| Village from outside | 529 | 1.80 M |
| Wood | 409 | **2.52 M** |
| Night street | 553 | 1.72 M |
| Fight at the base | 432 | 1.71 M |
| Mountains | 359 | 1.10 M |

The high limit on Windows is 1,500 draws and 3 M triangles: met, with little room
left in the woods. Phones use medium (limit 300 and 0.5 M), not counted here.

## 3. Recommended replacements

| Now | Then | How |
|---|---|---|
| Smooth clothes | Same patterns, with folds, seams and pockets baked from a detailed version | Simulated and baked with our own Blender scripts: free, one style, same skeleton |
| Plain houses | Same plans and regions; bevelled edges, worn corners, stains, real window depth, lintels, roof edges | Extend `rojan_house.gd` and its materials |
| Bare rooms | Few honest things: mattress seats, cushions, stove, shelves, vessels | Poly Haven where it exists, else made; each needs a source row |
| Deer, hare | Better-made animals in one style with the horse | Our own scripts; no free realistic ones were found |
| Extra vehicles | Pickup from the off-roader's own parts | `build_offroader.py` |

Downloaded packs are not the main road: earlier searches found no realistic free
people, soldiers, animals or vehicles, and mixed packs would break the one look.

## 4. Keep

Terrain, streaming, relief shading, grass, trees' trunks, weather and seasons,
Poly Haven scans, guns, the shared 65-bone skeleton, foot lock, rifle hold,
ragdoll, horse, eagle and vehicle handling, quality presets, network sync and
saves. Renderers stay: Mobile on phones, Forward+ on Windows. Nothing seen here
calls for changing them.

## 5. Risks

- **Phone speed is unknown.** Every richer asset may cost it. Each one ships with
  lighter copies, and medium stays under its limit.
- **Culture.** Clothing, room furniture and house detail need sources and a
  reviewer. Without one the work stays marked unreviewed.
- **Package size.** Already large; new textures at 1k, shared where possible.
- **Skeleton.** New clothes must follow it, or every animation breaks.
- **Co-op and saves.** Only looks change; positions, sizes and collisions stay.
- **"AAA" is not promised.** Studios sculpt and capture this by hand. Scripts and
  free scans can get clearly closer.

## 6. Quality standard for every asset

Source and licence on record; real scale; no holes or stretched texture; base
colour, normal and roughness; three lighter copies; solid shape where walked
into; within budget (person 25,000 triangles and 2 draws, house 8,000, prop
5,000, vehicle 45,000, animal 25,000); seen beside its neighbours in day and
night before it is kept; no copy of the reference pictures.

## 7. Order of work

1. People: clothes, skin, eyes, then a rifle animation set.
2. Houses, then rooms, then wood floors.
3. Horse coat, vehicle dirt, pickup, deer; sheep and goats.
4. Night and lit windows, haze, final check.

**First batch: built 2026-12-23** (`tools/assets/people_folds.py`,
`build_heads.py`). Creases, seams, thread, pockets and buttons are drawn at about
a millimetre a texel and shade the cloth; hair is single hairs; eyes are brown,
not black; an undershirt closes the torn collar. Same skeleton, same two draws,
same texture sizes; about 300 triangles more a person (fighters 21,700 to 23,100,
limit 25,000). All people share the cloth, so all have it. Picture:
`docs/quality/audit_art/fighter_before_after.jpg`. Still weak: boots (plain, no
visible sole), headscarf's soft pattern, hands. Phone: NOT RUN. Clothing: NOT
REVIEWED.

**Second batch: built 2026-12-24.** Those three, and a fault found on the way:
the clips carried everyone's hips low, so boots stood 1 to 4 cm in the ground
(`player/footing.gd` raises them once, on loading). Picture:
`docs/quality/art/boots_and_scarf.jpg`. The scarves' patterns are plain woven
nets, not a named regional pattern: NOT REVIEWED.

**Third batch: built 2026-12-24.** Houses and rooms
(`house_wall.gdshader`, `rojan_surfaces.gd`, `rojan_builder.gd`). Pictures:
`docs/quality/art/houses_before_after.jpg`, `room.jpg`. Rooms use plain things
in the rugs' own colours and no region's pattern: NOT REVIEWED.

**Fourth batch: built 2026-12-24.** Red deer, and flocks of sheep and goats at five
hamlets (`herd_body.gd`, `rojan_flocks.gd`, `tools/assets/build_herd.py`). They
use the horse's step, so hooves stand still on the ground. 8,500 to 9,752
triangles, one draw each. Picture: `docs/quality/art/animals.jpg`. Phone, medium,
beside the heaviest flock: 224 draws and 491,772 triangles (container count at
640x360, not a phone). The hare and wolf are unchanged. Which breeds are kept in
which region is NOT REVIEWED.

**Fifth batch: built 2026-12-24.** A pickup from the off-roader's own parts
(`build_offroader.py OUT pickup`), and dust in runs and drops on both vehicles.
Picture: `docs/quality/art/pickup.jpg`.

**First batch, as planned:** one Peshmerga fighter. Baked folds, seams and pockets on
jacket, trousers and sash; skin with pores and a little shine; living eyes. Same
skeleton, same triangle limit. Before and after: close, full, in a fight, night.
If it is clearly better, the method goes to every person; if not, it is dropped.

## Needs the owner

1. Go ahead with the first batch.
2. A reviewer for clothing and rooms, or word that work continues marked
   unreviewed.
