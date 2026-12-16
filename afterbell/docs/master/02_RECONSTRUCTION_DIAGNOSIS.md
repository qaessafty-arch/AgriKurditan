# Kingdom of Ash: why it looked primitive

Owner verdict (on the Android build, v0.7.0 / M2.4): **not accepted**. The village reads
as an early low-poly prototype. This is the measured cause of each problem, taken
from the code and from a 1600x720 capture of the running region
(`region.tscn --region=ash --hour=11`).

| Problem seen on the phone | Actual source |
|---|---|
| Houses are blue-grey boxes | `RegionBuilder._house()` builds every house from `MeshKit.block` + `gable_roof`: one plaster box, a prism roof, flat dark quads for windows and the door. No modelled frame, trim, roof tiles, shutters, chimneys or vines. The same 6.5x3.2x5 m box is reused for all five houses. |
| Everything is grey-purple and murky | The `ash` style in `DimensionStyles` uses an overcast dusk sky (`zenith 3a2a28`, `horizon d07a42`, cloud cover 0.55), a warm-grey ambient at 1.15 energy and saturation 0.92. With the "Cloudy" weather the sun is dimmed further, so midday renders as dusk with almost no shadow contrast. |
| The ground is flat brown-green | Terrain is a single tinted grass material with no path network, no edge planting and no height accents near the village; the scatter list for `ash` is pebbles, two rocks and wispy grass. |
| The background is empty | The horizon is the keep (grey boxes) and a ring of bare `DeadTree_2` instances. There are no mountains, distant structures or living trees, so there is no depth. |
| Black lamp poles | Street lamps are `MeshKit` cylinders in the `metal` material with an emissive ball. |
| The character looks plain | The player is the Quaternius Universal Base Character (female) with the Ranger outfit (CC0). The model is sound, but it is the darkest outfit texture, it has no weapon on the back, and it is lit by the flat ambient. |
| The HUD feels unfinished | Nine round buttons are placed on a loose grid with different sizes and gaps. Three full-width status bars plus a separate date chip fill the top-left, and the quest text floats with no panel. |

## What is real vs placeholder (before)

| Asset | Source | Status |
|---|---|---|
| Player body, hair, ranger outfit, animation library | Quaternius UBC / Outfits / UAL, CC0 | Real, imported glTF |
| Trees, bushes, grass, rocks, ferns, flowers | Quaternius Stylized Nature MegaKit (free), CC0 | Real, imported glTF |
| Ground/stone/wood/plaster textures | ambientCG, CC0 (see `assets/materials/*/SOURCE.txt`) | Real PBR textures |
| Houses, keep, fountain, braziers, lamps, benches, barrows | `MeshKit` procedural boxes and cylinders | **Placeholder geometry** |
| Villagers and enemies | UBC body recoloured | Real model, low variety |

## What changed (reconstruction pass 1)

### Environment and light
- **Houses** are rebuilt from the Quaternius Medieval Village MegaKit (CC0): half-timber plaster
  and uneven-brick walls, arched doors with real door leaves, framed windows with shutters,
  round-tile roofs with brick gables, chimneys and vines, on the kit's 2 m grid
  (`world/regions/village_house.gd`, `world/module_kit.gd`). Seven houses and a watch tower.
  All houses are merged into **one mesh with one surface per material**.
- **Village dressing** placed by intent (`world/regions/village_dressing.gd`): a covered well
  in the square, two market stalls with striped canopies, wagons, crates and fences at the
  doors, lantern posts with lit glass and a light each, bunting across the street.
- **Fire bowls** are stone pedestals with an iron bowl and sunken coals (were glowing discs).
- **Vegetation**: autumn trees with brown bark around the village; dead, tinted trees only in
  the burned areas (ember fields, charred wood, keep, vault); flowering bushes.
- **Light**: low golden afternoon sun, cool blue zenith, warm horizon fog, ambient colour that
  follows the time of day (the old fixed moon-blue ambient tinted every shadow blue, in all
  regions). Day 1 is always clear.

### Character and camera
- The hero wears a new crimson colourway of the ranger outfit
  (`T_Ranger_Hero_BaseColor.png`, recoloured from the CC0 forest texture). The old "shadow"
  outfit read as a black silhouette.
- Combat camera: with a living enemy within 14 m (or a lock-on) the camera eases back 22 % and
  widens 5 degrees; it returns when the fight ends. Collision, smooth follow and per-orientation
  framing were already in place.

### HUD (mobile)
- Buttons: dark glass discs with an accent rim and drop shadow; STRIKE is the filled primary
  button; pressed buttons sink.
- Landscape layout on two rings around STRIKE: the inner ring holds jump, dodge, blink and the
  main power; the outer ring holds the context buttons.
- Context-sensitive: GUARD and LOCK appear only in combat (living enemy within 22 m, a boss, or
  the layout editor); TALK appears only next to someone to talk to.
- Player card: level medallion ringed by XP progress, rounded health/stamina/energy bars.
- Quest card with a gold edge; day, clock and weather moved small under the minimap.
- Quest "!" markers fade out when the camera is right behind their villager.

## Replaced assets

| Was | Now | Source |
|---|---|---|
| MeshKit box houses | Modular timber-frame houses and tower | Quaternius Medieval Village MegaKit, CC0 |
| Fountain pillar | Covered well (kit roof + posts, winch, bucket) | Kit + procedural |
| Glowing-disc braziers | Stone pedestal fire bowls | Procedural |
| Black lamp poles | Lantern posts with lit glass | Kit trim materials + procedural |
| Dead trees everywhere | Autumn trees; dead trees in burned areas only | Quaternius Stylized Nature, CC0 |
| "Shadow" hero outfit | Crimson hero outfit | Recoloured CC0 texture |

## Still placeholder or missing (honest list)

- **The keep, barrows and shrines** are still MeshKit boxes. Next pass: the kit's brick and
  rock pieces.
- **Villager variety**: one body, three outfit colourways. Needs more CC0 outfits (Quaternius
  Modular Outfits has more sets; not yet imported).
- **Armour and weapon on the back**: the hero has no plate armour pieces and the sword is not
  shown on the back when sheathed. No suitable CC0 armour set is in the project; acquiring one
  (Quaternius Modular Fantasy Characters or similar, CC0) is the next asset task.
- **Portrait HUD** keeps its earlier hand-placed layout (passes the fit tests); only the button
  style and context visibility changed there.
- Shops, secrets and timed events (directive phase 8) are not built in this pass.

## Measurements

Same viewpoints, 1600x720, software Vulkan (counts are meaningful, timings are not; no device
frame time was measured here).

| | Draw calls | Primitives | Video memory |
|---|---|---|---|
| Before (spawn / street) | 335 / 282 | 544k / 508k | 100 MB |
| After, first build | 521 / 521 | 804k / 836k | 200 MB |
| After, textures compressed + houses merged | 453 / 406 | 945k / 898k | 128 MB |

The village textures were first imported uncompressed and without mipmaps; they now use VRAM
compression (ETC2/ASTC on Android) with mipmaps. Merging the houses trades culling for draws,
following the project's mobile rule (draws over vertices). The largest single cost is still the
characters (~340k triangles for the merged villager, enemy and hero meshes), unchanged by this
pass.

Tests: full suite green (see the commit message for the count).
