# Mobile performance plan

## Targets

| Tier | Example devices | Target | Quality preset |
|---|---|---|---|
| Low | 3 GB RAM, Mali-G52 class | 30 FPS stable, < 350 MB | low |
| Mid | 6 GB RAM, Adreno 6xx / Mali-G7x | **60 FPS stable**, < 450 MB | medium |
| High | flagship phones, iPads | 60 FPS (120 where supported), < 600 MB | high |

Frame budget at 60 FPS (16.6 ms): rendering ≤ 6 ms, gameplay + physics ≤ 4 ms,
NPC AI ≤ 2 ms, UI ≤ 1 ms, headroom ≥ 3 ms.

## Decisions already in place (Stage 1)

* **Compatibility renderer (OpenGL ES 3)** on all platforms: widest Android
  support and the cheapest path for 2D.
* **TileMapLayer ground**: a 56×42 campus is about 2,350 base tiles plus
  overlays, batched by quadrant. Overlay atlases are small (16 masks × ≤4
  phases).
* **No second viewport for the minimap**: a 1-pixel-per-cell image drawn as
  one texture region.
* **Decal density** follows the quality preset (0 / 7% / 12%).
* **VRAM compression** (ETC2/ASTC) enabled for imports.
* Physics at 60 Hz with simple shapes (capsule player, rect/circle
  footprints); static bodies only for scenery.
* UI widgets draw with primitives (`_draw`) rather than large textures.

## Planned work

* **Texture atlases:** pack props and building sprites into 2048² atlases
  per area (Stage 2) to cut texture binds. Keep character layer sheets as they
  are, since they are shared by every character.
* **Area streaming:** only the current area and its neighbours are
  instantiated; interiors are loaded on demand.
* **Object pooling:** projectiles, particles, hit effects, floating text and
  NPC nodes beyond the active tier.
* **NPC LOD:** full (on screen ±1 screen: physics, animation, perception at
  10 Hz), coarse (same area: position along route at 2 Hz, no animation),
  abstract (elsewhere: schedule lookup only on demand).
* **Animation:** the rig updates sprite frames only on frame change; off-screen
  rigs stop processing through `VisibleOnScreenEnabler2D`.
* **Battery:** cap at 30 FPS in menus and while paused; `keep_screen_on` only
  in gameplay; avoid per-frame allocations in hot paths.
* **Resolution scale** setting (0.5–1.0) is persisted; it will drive a
  SubViewport-based render scale in Stage 7 if fill rate becomes the
  bottleneck on low-end GPUs.

## Measurement

* In-game debug overlay (Stage 2): FPS, frame-time graph, draw calls, node
  and NPC counts per LOD tier, memory.
* Automated soak test: the bot walks a scripted route for 10 minutes;
  frame-time percentiles are recorded per build.
* Device matrix before each release: one low, two mid, one high Android
  phone, one Android tablet, one iPhone, one iPad.

## 3D scene counts per quality preset (2026-12-16)

> The sections above were written for the 2D prototype. The 3D game uses
> the **Mobile renderer** (Vulkan), not Compatibility.

**What these numbers are and are not.** They come from `tools/profile.sh`,
which loads each region with `--quality=low|medium|high` at 11:00 in clear
weather, waits 90 frames and reads Godot's own counters. The renderer is
lavapipe (software Vulkan) under Xvfb on a Linux container. **No frame times
are given**: a CPU rasteriser says nothing about a phone GPU. Draw calls,
primitives, objects and memory depend on the scene, not the GPU, so they
are the useful part. **Nothing here was measured on Android.**

| Region | Quality | Draw calls | Primitives | Objects | Nodes | Static MB | Video MB | Creatures |
|---|---|---|---|---|---|---|---|---|
| ash | low | 294 | 463,558 | 428 | 1,052 | 141.7 | 174.9 | 6 |
| ash | medium | 450 | 985,914 | 597 | 1,068 | 142.2 | 184.4 | 6 |
| ash | high | 469 | 1,001,389 | 616 | 1,076 | 142.9 | 188.5 | 6 |
| greece | low | 237 | 206,512 | 369 | 631 | 130.5 | 139.7 | 6 |
| greece | medium | 330 | 376,889 | 466 | 675 | 131.2 | 149.2 | 6 |
| greece | high | 344 | 362,878 | 480 | 693 | 131.9 | 153.3 | 6 |
| echo | low | 199 | 190,929 | 356 | 707 | 134.2 | 142.3 | 6 |
| echo | medium | 284 | 340,781 | 443 | 731 | 134.8 | 151.8 | 6 |
| echo | high | 276 | 316,242 | 435 | 734 | 135.3 | 155.9 | 6 |
| frost | low | 201 | 279,017 | 356 | 616 | 130.9 | 150.7 | 4 |
| frost | medium | 289 | 813,864 | 450 | 655 | 131.6 | 160.3 | 4 |
| frost | high | 285 | 789,624 | 446 | 666 | 131.9 | 164.5 | 4 |

The camera is fixed per region, so medium and high can differ by what
happens to be in view (echo and greece draw slightly less on high).

What the table shows:

- **Low roughly halves the work.** Draw calls drop 30–37% and primitives
  45–66% from medium, mostly from the lower vegetation density.
- **The Frostmarch snow overlay is expensive.** On medium it nearly triples
  the primitives (279k → 814k), because every built surface and rock is
  drawn a second time. On low the overlay is now switched off.
- **Ash is the heaviest region** (≈1 M primitives on medium/high). It is
  the first one to profile on a real phone.
- Memory stays at 130–143 MB static and 140–189 MB video in every case.
  That is under the low-tier target of 350 MB, but phone drivers report
  memory differently.

What the presets change (`Settings.quality_value(low, medium, high)`):

| System | Low | Medium | High |
|---|---|---|---|
| Vegetation, rocks, grass density | ×0.5 | ×1.0 | ×1.5 |
| Bodies that bend grass (`Reactions.body_slots`) | 1 (nearest) | 4 | 4 |
| Snow overlay pass on built surfaces and props (`RegionBuilder.snow_detail`) | off | on | on |
| Snowfall particles | 400 | 800 | 1,400 |
| Wildlife sleep / hide distance (85 m / 140 m) | ×0.7 | ×1.0 | ×1.2 |

On low the ground, pines and grass still turn white through the terrain and
foliage shaders; only the second pass on roofs, walls and props is dropped.
Tested in `test_zz_quality` (3 tests).

**Still needed from a real phone** (TASK 7): frame times per region and
preset on one low and one mid Android device, GPU memory, thermal
throttling over 10 minutes, and whether the eagle (≈28,800 vertices) is
worth a lighter mesh. Run `tools/profile.sh` for the counts; the frame
times have to come from the device (Godot's remote profiler or
`adb shell dumpsys gfxinfo`).
