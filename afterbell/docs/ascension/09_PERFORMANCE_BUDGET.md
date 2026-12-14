# 9. Performance budget

Replaces [`../PERFORMANCE.md`](../PERFORMANCE.md), which still describes the
old 2D Compatibility-renderer slice. **Every number below is a target, not a
measurement.** Nothing has been profiled on a phone yet; the first task of
Stage 1 tooling is an on-device profiling build.

## 9.1 Target devices

| Tier | Example class | Target |
|---|---|---|
| Low | 4 GB RAM, Mali-G52 / Adreno 610 class | 30 fps, render scale 0.7, reduced VFX, short draw distance |
| Mid | 6 GB RAM, Adreno 640-660 class | 30 fps locked at native-ish scale, full VFX |
| High | 8 GB+, Adreno 730+ | 60 fps option |

Renderer: Godot Mobile (Vulkan). Physics: Jolt at 60 Hz (could drop to 30 Hz
on low tier if profiling shows physics cost).

## 9.2 Frame budget (30 fps = 33.3 ms; 60 fps = 16.6 ms)

| Area | 30 fps budget | Notes |
|---|---|---|
| Rendering (CPU submit) | 8 ms | Draw calls are the usual mobile limit |
| GPU | 25 ms | Measured with GPU timestamps on device |
| Scripts (GDScript) | 5 ms | Enemy AI ticks staggered; no per-frame allocations in hot loops |
| Physics | 3 ms | |
| Animation | 2 ms | AnimationTree only for on-screen characters |
| Audio | 1 ms | |
| Headroom | rest | GC spikes, streaming |

## 9.3 Scene budgets

| Item | Low | Mid | High |
|---|---|---|---|
| Draw calls in view | 150 | 300 | 500 |
| Triangles in view | 150k | 400k | 800k |
| Active enemies | 8 | 12 | 16 |
| Lights with shadows | 1 (sun) | 1 | 1 + 2 omni |
| Particles alive | 500 | 1,500 | 3,000 |
| Texture memory | 300 MB | 600 MB | 900 MB |
| Total RAM | 1.2 GB | 2 GB | 3 GB |

## 9.4 Open-world streaming

- Regions split into cells (~64 m). Load radius 2 cells, unload at 3.
- Background loading with `ResourceLoader.load_threaded_request`; never load
  on the main thread during play.
- LODs: 3 levels for buildings and Titans, impostors beyond 200 m.
- Shared materials and MultiMesh for vegetation and props.

## 9.5 Titans

A Titan replaces the player's model, it doesn't add one. Budget per Titan:
40k triangles, 2 materials, its VFX counted inside the particle budget.
Destruction uses pre-fractured pieces with a cap of 40 active debris bodies
that sleep or despawn after 6 s.

## 9.6 Network (Stage 7+)

| Item | Budget |
|---|---|
| Client upload | ≤ 8 KB/s |
| Client download in a 4-player match | ≤ 30 KB/s |
| Snapshot rate | 15-20 Hz |
| Playable latency | ≤ 150 ms RTT |
| Hub instance | ≤ 32 players |

## 9.7 Build size

Current APK: 74.2 MB (measured). Target for the full game: ≤ 150 MB base
APK plus downloadable region packs (Play Asset Delivery) if it grows past
that.

## 9.8 Measurement plan

1. A `--perf` overlay build: fps, frame ms, draw calls, objects, memory
   (Godot `Performance` monitors), written to a CSV on the device.
2. A scripted camera flythrough per region, run on one low and one mid
   phone, before and after each stage.
3. A stage cannot be called done if it regresses mid-tier below 30 fps.
