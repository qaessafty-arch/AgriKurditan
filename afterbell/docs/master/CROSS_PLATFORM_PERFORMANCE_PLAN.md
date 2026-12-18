# Cross-Platform Performance Plan — AFTERBELL 0.9.0

Rule from the brief: do not claim a performance gain without a measurement.
This document contains **no measured numbers**. The container has 4 CPUs, 15 GB
RAM, and no GPU. No phone is attached. Every target below is a plan until
measured on hardware.

## 1. Platforms

| Platform | Status |
|---|---|
| Android (APK) | Export preset exists. Built before (0.4.0 path). Current 0.9.0 APK not verified here. |
| PC (Windows/Linux) | No export preset. Not built. Renderer is mobile. |

## 2. Quality profiles (to build)

Six profiles as in the brief: PC Ultra, PC High, PC Medium, Android High,
Android Balanced, Android Low. None exist. Each profile sets: renderer,
shadow resolution and softness, `scaling_3d/scale`, fog density, particle
budget, draw distance, and character LOD.

Character LOD exists (`M-E` milestone, verified by earlier tests). Reuse it.

## 3. What to measure

| Metric | Tool | Where |
|---|---|---|
| Frame time (CPU, GPU) | Godot Performance monitor, `Engine.get_frames_per_second` | Android device + Linux desktop |
| Draw calls, primitives | Performance monitor | Ash coast, village, dungeon |
| Memory | `OS.get_static_memory_usage` and Android Studio profiler | Long session (30 min) |
| Thermal | Device temperature over 20 min | Android only |
| Network traffic | Net autoload counters | Co-op, 2 and 4 players |
| Load times | `SceneLoader` timing | Region transitions |

Record results in `docs/master/perf/` with device model, OS, build hash, and
quality profile. One table per profile.

## 4. Known cost risks (unmeasured)

1. Sea mesh: 200×200 subdivided plane (`region_builder.gd` `_sea()`), vertex
   shader for swell. Cost on Android unknown.
2. Underwater fog and tint overlay (`region_ocean.gd`). Cheap, but untested.
3. Rain and wetness across regions.
4. Living village: villagers and hollows (`test_hollows_make_them_run`).
5. Resource leaks at test exit (see audit): may grow memory on long sessions.

## 5. Mobile-specific rules

- Keep dynamic lights to the player and a few named sources.
- Avoid per-frame `Resource` allocation in shaders and scripts.
- Use `VisibleOnScreenNotifier3D` or region manager culling for distant NPCs.
- Thermal: if device temperature rises, step down one profile (manual at first;
  automatic only after measurements exist).

## 6. Multiplayer budget

Current design sends host-authoritative state (`net/net.gd`). Measure the
bytes per second per player at 2 and 4 players before setting any rate limit.
Do not synchronize particles or cosmetic animation.

## 7. Next measurable step

1. Export a debug Android APK with the 0.9.0 build.
2. Install on one mid-range device. Record frame time on the Ash coast with
   the swim and dive sequence (the screenshot route used earlier).
3. Write the numbers into `docs/master/perf/`.
