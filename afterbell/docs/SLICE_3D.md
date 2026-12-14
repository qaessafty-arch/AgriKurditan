# AFTERBELL 3D: vertical slice status

Date: 2026-12-14. Engine: Godot 4.7 stable, GDScript, **Mobile renderer**.
Project: `afterbell/game/`. The 2D Stage 1 prototype is kept, unchanged, in
`afterbell/prototype-2d/`.

This is the "one excellent courtyard first" slice requested on 2026-12-14:
one 3D academy courtyard, one fully animated character, one teleport ability,
one portal, and working landscape and portrait controls. It is spec
milestones 0 and 1 (see the table at the end).

## What works, and how it was verified

| Feature | State | Verified by |
|---|---|---|
| Academy courtyard: red-brick gothic ranges, twin towers, white spire tower, west arcade, lawns, hedges, topiary, trees, lamps, benches, south wall and gate | Works | screenshots (landscape and portrait) |
| The Veil: the same courtyard as a ruined, violet reality with a chasm, glowing rift, floating rubble, crystals and motes | Works | screenshots; `test_zz_slice` |
| Third-person character (CC0 body, ranger outfit, hair), animation tree: idle/walk/jog/sprint blend, jump/fall/land, dodge roll, upper-body cast layer | Works | screenshots; `test_player` |
| Movement: camera-relative, acceleration, coyote time, jump buffer, sprint with stamina, dodge roll, kill-plane respawn at last safe ground | Works | `test_player` (6 tests) |
| Blink: 7.5 m teleport, 20 energy, 1.1 s cooldown, one air charge per jump; never passes walls, needs walkable ground and room for the body, falls back to the farthest safe point | Works | `test_blink_solver` (6), `test_player` |
| Portal: dormant ring, "Touch the ring" interaction, opening animation, traversal by walking through, live view of the other reality inside the ring (medium/high quality) | Works | `test_zz_slice`; screenshots |
| Reality switching: render layers, the inactive reality's physics removed, environment, sun, ambience and camera mask swapped, transition effect | Works | `test_zz_slice` |
| Objective loop: find ring, enter portal, collect 3 echo shards (2 need Blink across the chasm), return | Works | `test_zz_slice:test_full_slice_loop` |
| Touch HUD: floating joystick, camera drag anywhere, jump, dodge, blink (cooldown ring, dims without energy), contextual interact, sprint toggle, pause; vitals, objective, shards, toasts | Works | `test_hud_layout` (5); screenshots |
| Landscape primary, portrait fully supported: separate layouts, camera framing per orientation, touches released and input blocked for 0.35 s on rotation | Works on desktop/headless | `test_hud_layout`; portrait screenshot |
| Left-handed mirror, button scale, layout editing, settings and pause menu | Works | `test_hud_layout`; ported settings code |
| Keyboard, mouse (right-drag orbit) and gamepad | Mapped | not tested on a physical gamepad |
| Android build | **APK builds and verifies** (arm64-v8a, ETC2 textures, signature v2/v3) | `apksigner verify`, `aapt dump badging` |

**Tests: 44 passed, 0 failed** (`afterbell/tools/run_tests.sh`, ~48 s headless).

## Combat (milestone 2, build 0.2.0)

| Feature | State | Verified by |
|---|---|---|
| Three-hit chain: jab, cross, Veil palm strike (cleaves, big knockback), buffered input, chain window, resets after a pause | Works | `test_combat` |
| Soft aim (attacks turn toward the nearest enemy in front) and no hits through walls | Works | `test_combat`, `test_combat_resolver` |
| Lock-on: picks the enemy nearest the view direction, camera follows, released when the target dies or leaves | Works | `test_combat`, `test_combat_resolver` |
| Dodge roll: 0.32 s invulnerability; a "perfect dodge" (roll just before the blow) restores 15 energy with a short slow-motion | Works | `test_combat` |
| Veil Pulse power: 35 energy, 6 s cooldown, damages, knocks back and staggers everything within 3.6 m | Works | `test_combat` |
| Hollow enemy: sees, chases, circles while waiting its turn, telegraphs (orange glow + rising hiss), strikes, recovers; staggers when hit; dissolves on death; never walks into the chasm; returns home if led too far | Works | `test_combat` (6 Hollow tests) |
| At most two Hollows attack at once (attack tokens) | Works | `test_combat`, `test_combat_resolver` |
| Being downed: the Hollows reset, the player respawns at the Veil portal at full health | Works | `test_zz_slice` |
| Feedback: hit-stop, camera shake, impact particles and sound, haptics, enemy health bars, lock reticle, red flash when hurt | Works | screenshots; no device check yet |
| Encounter: 4 Hollows in the Veil, two guarding the arcade shard, two on the north lawns | Works | `test_zz_slice` |

Controls: STRIKE (touch), J / left mouse / gamepad X; PULSE, R / LB; LOCK,
Tab / middle mouse / R3. Interact moved to gamepad Y. Taps on a phone never
count as mouse clicks, so touching the screen never attacks by accident.

Bug fixed in this build: the 0.1.0 HUD treated health/stamina/energy as
0–100 when the game sends 0–1, so the bars emptied and Dodge/Blink looked
disabled after the first change. Now covered by `test_hud_layout`.

Combat is tuned by numbers in `player/player_combat.gd` (attack table),
`abilities/pulse.gd` and `enemies/hollow.gd`. **The tuning has not been
played on a phone yet.**

## Not verified yet, said plainly

* **No real phone has run this build.** FPS, heat, memory, touch feel,
  haptics and notch/safe-area behaviour on hardware are unmeasured. The 60 FPS
  mid-range target in `PERFORMANCE.md` is a target, not a result.
* The APK is a **test build signed with a throwaway debug key** generated in
  the build container. It is not a store build. A later build signed with a
  different key will need the old one uninstalled first.
* **iOS**: not built. Needs a Mac with Xcode and an Apple developer account.
* No save/load of slice progress yet (`GameState.to_dict()` exists, unused).
* Audio is synthesised placeholder sound (`tools/audiogen`), not final.
* Multiplayer: not started (plan in `MULTIPLAYER.md`). Nothing online is
  simulated anywhere in the game.

## How the two realities work

Both are built by `AcademyBuilder` at the same coordinates. `DimensionManager`
puts each on its own render layer (academy 1, Veil 2; player and VFX on the
shared layer 20; each portal surface on its own layer) and sets the inactive
root to `PROCESS_MODE_DISABLED`, which also removes its colliders and areas
from physics. Movement, Blink, the camera spring arm and interaction therefore
only ever touch the active reality, with no per-system special cases. The
portal preview is a reduced-resolution `SubViewport` camera that copies the
main camera and draws only the other reality's layer; it is off on the low
preset and paused while the ring is closed.

## Mobile budget decisions in the slice

* Mobile renderer (Vulkan) with automatic fallback to OpenGL ES 3 on devices
  without usable Vulkan.
* 3D render scale 0.8 by default (setting), FPS cap 60 (setting: 30/60).
* One shadowed directional light, 2 cascades, shadow distance 30/42/60 m by
  preset. No SSAO, SSR, SDFGI or volumetric fog.
* Procedural architecture is batched per material: one mesh per range, so the
  courtyard is a few dozen draw calls rather than thousands of pieces.
* Grass and flowers are MultiMesh with density by preset and a 38 m
  visibility range.
* Textures: 1024 px PBR sets, VRAM-compressed (ETC2 on Android) with mipmaps.
  Foliage cut-outs are kept uncompressed without mipmaps so leaves do not
  disappear at distance.
* Particle counts scale with the quality preset.

## Spec milestones

| Milestone | Status |
|---|---|
| 0 Inspection, architecture, plans | Done (`ARCHITECTURE.md`, `ROADMAP.md`, `PERFORMANCE.md`, `MULTIPLAYER.md`, `RISKS.md`, this file) |
| 1 Vertical slice: courtyard, character, Blink, portal, both orientations | Done on desktop and headless; **device check pending** |
| 2 Combat core | Done on desktop and headless (build 0.2.0); **device feel check pending** |
| 3–9 (academy expansion, NPC AI, missions, progression, more dimensions, multiplayer, polish, release) | Not started |

## How to try it on an Android phone

1. Copy the APK (`afterbell-combat.apk` for 0.2.0) to the phone. It installs over 0.1.0.
2. Allow installs from the app you open it with (Files, Chrome, Drive).
3. Open it and install. The app is called AFTERBELL.
4. Landscape is the main layout; rotating to portrait switches layouts.

Useful feedback: phone model, whether it holds a steady frame rate, whether
the buttons are easy to reach, and anything that feels wrong when blinking or
going through the portal.

## Rebuilding the APK

Requirements (none are in the repository): Godot 4.7 export templates, the
Android SDK (build-tools 35, platform 35+), JDK 17+, and a keystore. Signing
details are passed through environment variables so no password is stored in
`export_presets.cfg`:

```bash
cd afterbell/game && mkdir -p builds
GODOT_ANDROID_KEYSTORE_RELEASE_PATH=/path/to/key.keystore \
GODOT_ANDROID_KEYSTORE_RELEASE_USER=<alias> \
GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=<password> \
godot --headless --path . --export-release "Android" builds/afterbell-slice.apk
```

`builds/`, keystores and `export_credentials.cfg` are git-ignored.
