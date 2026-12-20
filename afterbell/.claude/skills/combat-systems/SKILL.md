---
name: combat-systems
description: Workflow for melee, firearms, hit detection, damage, recoil and hit reactions in afterbell/game, keeping rules in pure classes the multiplayer host can validate. Use for any combat task.
---
# Combat systems

## Map
- Rules: `combat/combat_resolver.gd` (cones, radius, lock, damage), `combat/firearm.gd`
  (magazine, interval, reload, falloff, spread), `combat/combat_director.gd` (attack
  tokens), `combat/difficulty.gd`.
- Player: `player/player_combat.gd`; animation through the shared skeleton.
- Network: `Net.request_hit` (melee, 10/s, cap, 14 m reach), `Net._request_gun_shot`.
- Tests: `test_combat*.gd`, `test_arsenal_combat.gd`, `test_zz_combat_feel.gd`,
  `test_zz_rojan_soldiers.gd`, `test_zz_ragdoll.gd`.

## Workflow
1. Write the rule change as a pure function with unit tests (numbers in, numbers out).
2. Wire it into the player/enemy code; add an in-scene test.
3. Co-op: state how the host validates it (rate, range, cap, line of sight, ammo).
   New paths get a hostile-input test. Never let the client decide damage to others.
4. Feel: telegraph and feedback readable on a 6-inch screen; check with a screenshot
   run if available.
5. Animation: use existing clips; list missing clips rather than faking motion.

## Checklist
- [ ] Rule tables documented (old → new)
- [ ] Unit + scene tests
- [ ] Host validation stated
- [ ] Both modes' combat tests pass

## Done when
Tests pass (or NOT RUN with reason), numbers and multiplayer impact are in the PR.
