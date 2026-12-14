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
