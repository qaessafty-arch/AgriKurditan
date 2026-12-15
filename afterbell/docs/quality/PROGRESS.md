# Quality transformation: progress

Each milestone lists what changed, how it was tested and measured, and what
is still open. Screenshots: `before/` is the baseline from the audit,
`after/` is the same view after the milestone. Draw calls and triangles come
from `tools/screenshot.sh ... --perf` at 1280×720 on the CI software Vulkan
device (counts, not timings).

## Milestone A: region vegetation and wind (audit E1, V1)

**Changed**
- `world/foliage.gd` (new): loads kit meshes from `assets/nature/` and swaps
  their materials for the wind shader. It scatters each kind as MultiMeshes in
  cells centred on the origin, with a per-instance tint in custom data so
  tinted variants share one draw. The kit's bush uses the red autumn leaves
  of the twisted tree, so `TEXTURE_SWAP` gives it the green leaves instead.
- `shaders/foliage.gdshader` (new): sway weighted by height squared, so trunks
  stay planted, plus gusts and a fast leaf flutter. Alpha scissor and back
  lighting. The world-space offset is converted to local space so scaled,
  rotated instances bend the same way.
- `world/regions/region_builder.gd`: the primitive cone and diamond olives
  are gone.
  - `_vegetation()` places trees (each with a trunk collider), the olive
    grove, bushes and ferns, rocks (colliders on the large ones), flowers and
    grass. It uses its own random stream, so the rest of the layout does not
    move.
  - It keeps off the village, every named area except the grove, the
    beaches and the sea.
  - Density follows the quality setting.
  - The Echo Realm gets bare dead trees and pale grass, with no flowers or
    green trees.
- `scenes/region/region.gd`: wind follows the weather (clear 0.8, cloudy
  1.3, rain 2.2).

**Tests**: `tests/unit/test_foliage.gd` has 6 tests:
- counts per kind
- grass has no shadows and fades out
- nothing is placed in the village, the areas or the sea
- one trunk collider per tree
- the Echo palette
- the same seed gives the same layout
- `set_wind` reaches the materials, and rocks keep their own material

Full suite: 170 tests, 0 failed.

**Measured**

| View | Before | After | Mid budget |
|---|---|---|---|
| Aegean village, day | 277 draws / 251k tris | 304 / 306k | 300 / 400k |
| Olive grove with camp | 302 / 309k | 297 / 298k | |
| Echo field | 320 / 334k | 314 / 329k | |

- A first version with five tree kinds and 24 m cells cost 392 draws in
  the village. Two changes brought it down: one MultiMesh per kind across
  the island, with grass alone in 40 m cells that fade out at 40 m, and the
  per-instance tint.
- The village is still **4 draws over** the mid budget. Trees cast shadows
  in two splits, which is most of the cost.

**Screenshots**: `after/region_day.jpg`, `after/region_grove.jpg`,
`after/echo_field.jpg`. The Echo shot catches the player mid-fight with the
camp next to that spot, as the baseline did.

**Not done or known limits**
- The kit's leaf vertex colours are not used. With MultiMesh, `COLOR` in
  the shader did not carry them, and the leaves went black, so the
  per-instance tint does the variation instead.
- Wind is a vertex sway only. There is no grass bending around the player.
- Leaves are alpha-scissored, with no alpha-to-coverage, so edges shimmer a
  little at a distance.
