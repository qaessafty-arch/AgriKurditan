---
name: visual-quality
description: Workflow for lighting, sky, materials, shaders, post-processing, asset intake and screenshot review in afterbell/game under the Mobile renderer and quality presets. Use for look-and-feel tasks and asset vetting.
---
# Visual quality

## Context
Android: Mobile renderer, no SSAO, SSR, SDFGI, volumetric fog. Windows: Forward+ (F37,
`core/advanced_graphics.gd`); check both. (Before: Forward+ on PC
is an open owner decision). Global shader values: `wetness`, `snow_cover`,
`sea_time`, `bend_p*`, `bend_s*`. Rojan uses Poly Haven CC0 scans and a photo sky.
The owner dislikes glows, gradients and neon; prefers natural, solid colour.

## Workflow
1. Screenshot the current state (`afterbell/tools/screenshot.sh`, wrapped in
   `timeout`; it can hang on quit). No display/Godot: NOT RUN.
2. Name the problem in plain words (for example: "interiors read black", B10).
3. Fix with the cheapest tool: material values, light energy, fog/haze, a shader
   parameter, then new textures, last new geometry.
4. Scale with quality presets; check low and ultra.
5. Screenshot after, same camera; put both in the PR.
6. New assets: licence, triangles, texture size, compression, LOD
   (`afterbell/.claude/rules/assets.md`).

## Done when
Before/after evidence (or NOT RUN), cost noted, both presets checked, look marked
for the owner's review (TESTED, not VERIFIED).
