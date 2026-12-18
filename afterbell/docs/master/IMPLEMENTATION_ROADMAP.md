# Implementation Roadmap — Cinematic Realism, AFTERBELL 0.9.0

Companion to the audit. Phases follow the brief. Each step is small, has an
acceptance check, and does not rewrite a working system. Nothing here is done
yet; this is the order to work in.

## Phase 1 — Audit (done in this pass)
- [x] Repo inspected, engine version confirmed, tests run: 303 / 0 failed.
- [x] Documents written: audit, rendering, physics and animation, cross-platform
  performance, this roadmap.
- [ ] Read `character_model.gd`, `player_combat.gd`, `npc.gd` and record what
  exists (animation blends, IK, root motion, hit timing).
- [ ] Find and fix the resource leak reported at test exit (ObjectDB, resources).
- Acceptance: each doc states what was verified and what was not.

## Phase 2 — Rendering pipeline and material standard
- [ ] Add a PC export preset (Linux/Windows) with a separate renderer setting
  (Forward+). Acceptance: preset exports; desktop screenshot renders.
- [ ] Add per-tier `Environment` resources (six profiles). Acceptance: each
  profile loads without error in a headless test.
- [ ] Fix stale export path (`afterbell-0.4.0.apk`). Acceptance: path matches
  the version in `project.godot`.

## Phase 3 — Character movement and animation
- [ ] Read and document the current animation state machine.
- [ ] Measure foot sliding on a walk cycle at two speeds (device or desktop
  video). Acceptance: numbers recorded.
- [ ] Only then choose: IK for feet, or animation fix. Do not add IK without
  the measurement.

## Phase 4 — Combat and physics
- [ ] Verify hitbox timing against animation frames for one attack.
- [ ] Add stagger/knockback only where the current system lacks it.
- [ ] Giant transformation: start only after Phase 3 is measured. It is a
  large new system and is not a fix.

## Phase 5 — Environmental simulation
- [ ] Footprints in mud and snow, only where the surface is that type.
- [ ] Wetness and snow materials reviewed on device.

## Phase 6 — World streaming and AI
- [ ] Measure region load times. The region manager exists (M1); verify it
  unloads distant regions.

## Phase 7 — Multiplayer
- [ ] Decide: keep host-authoritative peer-to-peer (current) or add a
  dedicated server. This is an irreversible architecture choice; **needs
  approval before any server work starts**.
- [ ] Until decided: no changes to `net/net.gd` authority model.

## Phase 8 — Android and PC optimization
- [ ] Device measurements per `CROSS_PLATFORM_PERFORMANCE_PLAN.md`.
- [ ] Choose the Android tier defaults from the numbers, not from guesses.

## Phase 9 — Visual and audio polish
- [ ] Color grade and post pass check against the reference screenshot's mood
  (fog, low sun, cold grade). Use as a mood reference only; do not copy art.

## Phase 10 — Testing and release
- [ ] Headless suite stays at 0 failures after each phase.
- [ ] Device test sheet: movement, swim, combat, co-op join, reconnect.

## Blockers and decisions needed

1. **Target project**: NULL-METHOLOGY is not in this repo. This roadmap assumes
   AFTERBELL. Confirm.
2. **Multiplayer architecture** (Phase 7): peer-to-peer vs dedicated server.
3. **Device access**: no phone or GPU in this container. Phases 2, 3 and 8 need
   a device or a desktop machine to be measured.
