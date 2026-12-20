---
name: world-building
description: Workflow for terrain, regions, settlements, architecture, vegetation and streaming in afterbell/game (Rojan map and story lands), with placement tests, performance cost and cultural rules. Use for world stages such as ROJAN_SLICE S1–S5.
---
# World building

## Workflow
1. Read `afterbell/docs/ROJAN.md` and `afterbell/docs/ROJAN_SLICE.md` (stage table §3, progress §5).
2. Locate the builder: `world/rojan/rojan_terrain.gd` (height), `rojan_chunks.gd`
   (streaming, 256 m chunks, LOD rings), `rojan_scatter.gd`, `rojan_grass.gd`,
   `rojan_river.gd`, `rojan_house.gd`, `rojan_kit.gd`, `rojan_settlements.gd`.
3. Design with seeds: same input, same world on every machine (co-op relies on it).
4. Build in code from the kit and licensed assets; place on `RojanTerrain.height()`;
   keep roads, river and places clear.
5. Tests (pattern: `test_zz_rojan_settlements.gd`, `_interiors`, `_stairs`):
   on the ground, not in water or roads, solid colliders, walkable doorways and
   stairs, triangle budget.
6. Measure: triangles and draw calls in a typical view on medium and ultra.
7. Update the stage's progress line in the PR text (the owner updates
   `ROJAN_SLICE.md` or approves the edit).

## Checklist
- [ ] Seeded and deterministic
- [ ] Physics-ray tests for walkable parts
- [ ] Cost measured or NOT RUN
- [ ] Assets licensed (`afterbell/.claude/rules/assets.md`)
- [ ] Cultural: fictional/generic places, sources recorded, no real site claimed
- [ ] The rest of the map untouched and its tests still pass

## Constraints
No deleting places or content; no new streaming system beside `rojan_chunks.gd`;
main thread not blocked (B9).

## Done when
The stage's listed content exists, its tests pass (or NOT RUN with reason), cost is
reported, and the result is described as TESTED, not VERIFIED.
