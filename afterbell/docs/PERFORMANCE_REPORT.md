# NULL-METHOLOGY: performance report

Phase 1, 2026-12-19. The targets and the method are in `PERFORMANCE.md`.
This report holds the measurements taken now, and what is still missing.

## What was measured, and how

`tools/profile.sh` loads each region at each quality preset (Ultra is now
included), at 11:00 in clear weather. It waits 90 frames and reads Godot's
own counters. The renderer is the Mobile renderer on lavapipe (software
Vulkan) under Xvfb in a Linux container.

**No frame times are given.** A CPU rasteriser says nothing about a phone
GPU. Draw calls, primitives, objects, nodes and memory depend on the scene,
not the GPU, so they are the part that carries over. **Nothing here was
measured on a phone or a Windows PC.**

## Scene cost per region and preset (Phase 1 code)

| Region | Quality | Draw calls | Primitives | Objects | Nodes | Static MB | Video MB | Creatures |
|---|---|---|---|---|---|---|---|---|
| ash | low | 293 | 480,615 | 367 | 1,210 | 138.4 | 150.7 | 9 |
| ash | medium | 498 | 1,046,067 | 572 | 1,200 | 139.2 | 151.5 | 9 |
| ash | high | 511 | 1,036,581 | 585 | 1,216 | 139.9 | 155.5 | 9 |
| ash | ultra | 565 | 1,173,144 | 639 | 1,224 | 140.4 | 164.6 | 9 |
| greece | low | 228 | 268,062 | 298 | 822 | 129.0 | 127.2 | 9 |
| greece | medium | 328 | 462,498 | 398 | 877 | 130.2 | 128.0 | 9 |
| greece | high | 348 | 477,613 | 420 | 902 | 131.4 | 132.1 | 9 |
| greece | ultra | 414 | 613,536 | 484 | 904 | 131.8 | 141.1 | 9 |
| echo | low | 164 | 199,291 | 269 | 829 | 131.5 | 124.0 | 8 |
| echo | medium | 249 | 361,274 | 354 | 850 | 132.4 | 124.8 | 8 |
| echo | high | 228 | 340,240 | 333 | 837 | 132.9 | 128.9 | 8 |
| echo | ultra | 274 | 426,330 | 379 | 853 | 133.4 | 137.9 | 8 |
| frost | low | 169 | 271,610 | 272 | 733 | 126.2 | 123.7 | 6 |
| frost | medium | 258 | 783,999 | 361 | 770 | 126.8 | 124.6 | 6 |
| frost | high | 260 | 769,347 | 363 | 764 | 126.9 | 128.9 | 6 |
| frost | ultra | 311 | 989,354 | 414 | 767 | 127.2 | 137.9 | 6 |

The camera is fixed per region, so presets can differ by what happens to
be in view (echo draws slightly less on high than on medium).

## Against the earlier measurement (2026-12-16, before Stages 1 to 5)

Medium preset, the default:

| Region | Draw calls | Primitives | Nodes | Video MB |
|---|---|---|---|---|
| ash | 450 → 498 (+11%) | 986k → 1,046k (+6%) | 1,068 → 1,200 | 184.4 → 151.5 |
| greece | 330 → 328 (0%) | 377k → 462k (+23%) | 675 → 877 | 149.2 → 128.0 |
| echo | 284 → 249 (−12%) | 341k → 361k (+6%) | 731 → 850 | 151.8 → 124.8 |
| frost | 289 → 258 (−11%) | 814k → 784k (−4%) | 655 → 770 | 160.3 → 124.6 |

What this shows:

- **The new villages and woods cost primitives, not draw calls.** Greece
  rose 23% in primitives, mostly from the Sculta stone houses (Stage 3).
  Its draw calls held steady.
- **Node counts rose 12 to 30%** with the deadwood, houses and woods
  (Stages 3 and 4). Nodes cost CPU time on a phone even when off screen;
  this is the figure to watch as Rojan's villages are added.
- **Video memory is lower** in every region (by 20 to 36 MB). The cause
  was not isolated here; the creature counts also changed (from 6 to 9 in
  ash), so the scenes are not identical.
- **Ultra over high** adds 10 to 20% draw calls, 13 to 28% primitives and
  about 9 MB of video memory (4× MSAA). Ultra is meant for PCs and
  flagship phones.
- **Memory** stays at 126 to 140 MB static and 124 to 165 MB video in
  every case, under the low-tier target of 350 MB. Phone drivers report
  memory differently, so this needs checking on a device.
- **Ash on medium and above draws over a million primitives**, the most
  of any region. It stays the first region to profile on a real phone.

## Build size

Both export presets build a `.pck` headless (no export templates are
installed here, so no APK or EXE):

| Preset | Pack size | Textures |
|---|---|---|
| Android | 109.7 MB | 338 ETC2 |
| Windows Desktop | 109.7 MB | 338 S3TC/BPTC |

The two packs are the same size because both texture formats use the same
number of bytes per block. A finished APK or EXE also carries the engine
itself; its size was not measured here.

## Test timing (a CPU figure, not a frame time)

The full suite takes about 110 s on a fixed frame time and about 420 s on
the wall clock in this container. This shows the container is slow, not
how the game runs.

## Still needed from real hardware

- Frame times per region and preset on one low and one mid Android phone
  (Godot's remote profiler, or `adb shell dumpsys gfxinfo`).
- GPU memory and thermal throttling over a 10-minute session.
- The same on a Windows PC with a mid-range GPU, including Ultra.
- Whether the eagle (about 28,800 vertices) needs a lighter mesh.
- Load time from the title screen into Ash, on a phone.
