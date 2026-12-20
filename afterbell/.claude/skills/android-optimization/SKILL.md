---
name: android-optimization
description: Measure-first workflow for frame time, draw calls, memory, load time and package size on Android (and Windows parity) in afterbell/game. Use for /optimize and any performance or export-size task.
---
# Android optimisation

## Workflow
1. **Pick the scene and preset** (Rojan meadow, village, story land; low/medium/high).
2. **Measure** with `afterbell/tools/profile.sh` or the profiler: frame ms, draw calls,
   triangles, nodes, VRAM, load time. Note machine (container, PC, device model).
   No Godot: stop, report NOT RUN, and give only a static analysis.
3. **Find the top cost** from the numbers, not guesses (`afterbell/docs/PERFORMANCE_REPORT.md`
   has earlier tables).
4. **Change one thing**: batching (MultiMesh), LODs, draw distance by preset, texture
   size/compression, threaded build, fewer per-frame calls (`RojanTerrain.height()`
   costs about 9.5 µs).
5. **Measure again**, same scene and preset. Keep only changes that help.
6. **Check visuals** on low and ultra; check both orientations on touch.
7. **Package size**: list the biggest folders (`du -sh afterbell/game/assets/*`);
   propose an Android texture set rather than deleting assets.

## Budgets
`afterbell/.claude/rules/performance.md` (planning numbers until device data exists).

## Constraints
No asset deletion; no renderer change; no quality loss on PC without saying so;
device numbers only from a real device.

## Done when
Before/after table with machine and preset, change kept or reverted, visual check
noted, device test listed as NOT RUN if not done.
