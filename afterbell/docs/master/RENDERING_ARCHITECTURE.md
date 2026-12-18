# Rendering Architecture — AFTERBELL 0.9.0

Companion to `CINEMATIC_REALISM_AUDIT.md`. Describes the rendering setup as it
is, and the target design. Nothing in the target design is implemented yet.

## 1. Current state (verified)

- `renderer/rendering_method = "mobile"` for all platforms.
- `rendering_device/fallback_to_opengl3 = true`.
- ETC2/ASTC texture import on. Scaling 0.8. Directional shadow 2048. MSAA 3D 1.
- 12 custom spatial shaders cover water, sky, foliage, terrain, portals, and
  the art-style post pass (`art_style.gdshader`).
- Global shader uniforms: `wetness` (rain) and `sea_time` (waves), declared in
  `project.godot`.

## 2. Target design

Two rendering paths, one shader library.

| Tier | Renderer | Shadows | Notes |
|---|---|---|---|
| PC Ultra / High | Forward+ | directional 4096, positional soft | Reflection probes, SSR, SDFGI where supported |
| PC Medium | Forward+ | directional 2048 | No SDFGI, SSR on low |
| Android High | Mobile | directional 2048 | Baked lightmaps for static geometry |
| Android Balanced | Mobile | directional 1024 | Fewer dynamic lights |
| Android Low | Mobile | baked only | Scaling 0.67, no post fog |

Rules:
- The Godot 4.7 renderer is chosen per export preset. Verify that each
  preset's renderer setting is written in the export config before shipping.
- Do not use Forward+-only features in shared shaders. Guard any such feature
  behind a uniform the renderer sets, or keep it in a PC-only shader variant.
- Use `Environment` resources per tier rather than runtime branching.

## 3. Material standard

- PBR `StandardMaterial3D` or shader materials with roughness and metallic
  maps. Avoid plastic: keep roughness out of 0.0 and 1.0 except for metal
  highlights.
- Terrain: `terrain.gdshader` blends by height and slope. Keep it under a fixed
  texture count for Android.
- Wet surfaces: `wetness` lowers roughness and darkens albedo. Existing and
  correct in principle (verified by `test_built_materials_darken_and_recover`).

## 4. Lighting and atmosphere

- Keep bloom low. The brief warns against excessive bloom; current post pass
  should be checked on device before changing it.
- Height fog gathers at dawn and in rain (verified in `test_height_fog_gathers_at_dawn_and_in_rain`).
- Baked lighting for static environments (Android). Dynamic light only for
  the player's torch, portals and boss arenas.

## 5. Not yet built

- Reflection probes (PC only).
- Lightmap baking pipeline (none exists).
- Per-tier `Environment` resources (none exist).
- Dynamic resolution scaling (none exists; `scaling_3d/scale` is fixed at 0.8).

## 6. Verification required

Any renderer change must be checked on:
1. Desktop with Forward+ (`--rendering-method forward_plus`), screenshot with
   `tools/screenshot.sh`.
2. An Android device, frame time from the in-game profiler.
Neither is available in this container. Until then the target design is a plan.
