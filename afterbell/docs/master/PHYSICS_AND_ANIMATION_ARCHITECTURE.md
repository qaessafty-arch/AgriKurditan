# Physics and Animation Architecture — AFTERBELL 0.9.0

Companion to the audit. Records what exists and what the target is. The
animation and combat code was **not re-read** in this pass; statements about
it are marked accordingly.

## 1. Physics backend (verified)

- Jolt Physics is the 3D backend (`project.godot`). Switching engines would
  need a benchmark first; none is planned.
- 60 physics ticks/s.
- Collision layers named: world, player, npc, interactable, portal.
- Ocean seabed is a box collider (`region_builder.gd`, `_sea()`); swimmers are
  pushed back by a current beyond `sea_limit` (`player_traversal.gd`).

## 2. Character movement

- `player/player_traversal.gd` handles walk, sprint, jump, swim, dive, breath,
  kick-up and current (verified by `test_zz_ocean` and `test_zz_traversal`).
- Not verified in this pass: foot placement, slope handling, landing blend,
  root motion. Treat as unknown until read and tested.

## 3. Animation (not checked)

- `player/character_model.gd` (450 lines) is the model and presumably the
  animation entry point. It was not read here.
- The brief asks for AnimationTree state machines, IK for feet, and root
  motion. Whether these exist is **unknown**; check `character_model.gd` before
  claiming any of them.

## 4. Combat (partially verified)

- `player/player_combat.gd` (613 lines): not fully read in this pass.
- Hits are applied by the host in multiplayer (`net/net.gd`): the host checks
  range, rate and a damage ceiling before applying a client's claimed hit.
- Target design: hitboxes enabled by animation keyframes (Area3D or shape
  toggled per frame), not by a timer. Verify current behavior before changing.

## 5. Target architecture

| Concern | Node types | Notes |
|---|---|---|
| Player body | CharacterBody3D | Keep. Add slope limits and step-up if missing. |
| Enemies | CharacterBody3D + NavigationAgent3D | Existing AI states stay. |
| Thrown / knocked objects | RigidBody3D | Only where gameplay needs them. |
| Hit detection | Area3D (hitbox/hurtbox) | Enabled per animation frame. |
| Ground / surface type | RayCast3D or ShapeCast3D | Feeds footsteps and wetness. |
| Joints | Generic6DOFJoint3D | Only for rope or bridge props; none exist yet. |

## 6. Giant transformation (not started)

No code exists. When started it needs: separate collision shape, camera
offset, a transform state in the state machine, and server validation of the
transform in multiplayer (the host decides, as with damage).

## 7. Acceptance for any change in this area

- Headless test for the state transition.
- Screenshot or short recording of the animation (Godot's `--write-movie` or
  `tools/screenshot.sh`).
- No foot sliding confirmed on device. Not possible in this container.
