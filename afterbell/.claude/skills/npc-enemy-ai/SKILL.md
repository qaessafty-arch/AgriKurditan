---
name: npc-enemy-ai
description: Workflow for NPC, enemy, soldier and wildlife behaviour and world simulation in afterbell/game — explicit states, budgeted perception, host-only AI with client puppets. Use for AI tasks.
---
# NPC and enemy AI

## Map
- Story enemies: `enemies/enemy.gd` (senses, patrol, search, guard, retreat),
  `combat/combat_director.gd` (tokens, max 2 attackers, D26).
- Rojan: `world/rojan/rojan_soldier.gd`, `rojan_forces.gd`, `rojan_animal.gd`,
  `rojan_wildlife.gd`; co-op puppets in `rojan_net.gd`.
- Simulation: `world/sim/` (clock, routines).

## Workflow
1. Draw the state machine (states, transitions, triggers) in the plan.
2. Perception budget: rays/second, update rate by distance to the nearest player,
   sleep far actors.
3. Implement on the host path; clients only animate puppets from snapshots.
4. Seed placement and choices that must match across machines.
5. Tests: each transition, perception limits, a fight that resolves, a herd that
   flees; co-op puppet test if synced.
6. Measure CPU per actor and the actor count the slice needs.

## Checklist
- [ ] Explicit states, tested transitions
- [ ] Budgets stated and measured (or NOT RUN)
- [ ] Host-only logic, puppet sync
- [ ] Content rules: fictional enemy, no harm to civilians, no real events

## Done when
Behaviour tests pass, cost reported, co-op path tested or NOT RUN.
