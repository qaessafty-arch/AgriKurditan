# Performance budgets

Android is the floor; Windows must not be worse than Android on the same scene.

## Rules
- Measure first (`afterbell/tools/profile.sh`, the Godot profiler, or a test that
  counts draw calls, triangles, nodes or ms). Record before and after numbers in
  the PR. No "optimisation" without a measurement that shows the problem.
- Respect the quality presets: anything costly scales with
  `Settings.quality_at_least()` (D37). Default preset is medium; a first run
  picks the preset from the device instead (`DeviceProfile`, F14).
- Batch by material (MultiMesh for scatter and grass), LODs on import,
  VRAM-compressed textures, 1k textures on Rojan unless a hero asset needs more.
- Heavy building (terrain chunks, meshes) on worker threads or spread across
  frames; never block the main thread for more than one frame on purpose (B9 is
  the counter-example).
- No per-frame allocations in hot loops; reuse arrays and dictionaries.

## Working budgets (targets until measured on devices)
| Item | Android (medium) | Windows (high) |
|---|---|---|
| Frame | 33 ms (30 FPS) minimum, 60 FPS cap | 16.7 ms (60 FPS) |
| Draw calls in view | ≤ 300 | ≤ 1,500 |
| Triangles in view | ≤ 500k | ≤ 3M |
| Set pieces per land | ≤ 160k triangles (existing test) | same |
| Main-thread stall on load | ≤ 1 frame per step; whole load ≤ 5 s | ≤ 3 s |
| APK size | owner to set (S7); `assets/rojan` is 232 MB today | n/a |

The device profiles (`DeviceProfile`, F14) start low-end phones on low at
0.7 render scale and 30 FPS, flagships on high at 0.9; their container
numbers are in `docs/PERFORMANCE_REPORT.md` (2026-12-21).

These are planning numbers, not measured limits. Replace them with device
measurements in `docs/PERFORMANCE_REPORT.md` when they exist, and say which.
