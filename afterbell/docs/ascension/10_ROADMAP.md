# 10. Implementation roadmap

Incremental. Each stage keeps the 12-chapter offline campaign playable and
all existing tests green. A stage is done only when its acceptance tests pass
**in the running game** (headless tests plus a run on a phone), not when its
files exist.

| Stage | Scope | Depends on | Acceptance tests |
|---|---|---|---|
| 0 | Audit and these 10 documents | — | Documents reviewed by the owner. **Done (docs only).** |
| 1 | RPG data layer: attributes (STR/AGI/VIT/INT/Dimensional), level/XP, equipment slots, rarity Common→Mythic, inventory, save v2 with migration | — | Unit tests: stat math, equip rules, rarity rolls, save migration from current saves; in game: equipping a weapon changes damage on the training dummy |
| 2 | Combat depth: block, parry window, heavy and charged attacks, aerial attacks, weapon families (sword, spear, axe, twin blades, staff) | 1 | Tests for parry timing and damage formulas; each family usable in Ch1-2 on a phone |
| 3 | Academy hub and first open region (Greece): settlement, NPCs with schedules, quests, day/night, weather, world-state persistence | 1 | Quest start→finish test; NPC moves by schedule; destroyed object stays destroyed after reload; 30 fps mid-tier |
| 4 | Titan prototype: Stone Titan vs Talos in Greece | 2, 3 | Transform/revert, Stability, cooldown tests; destructibles; no navigation softlock after a Titan smash |
| 5 | Remaining regions, in the order of 04: Echo Realm, then the rest; bestiary, bosses, remaining Titans | 3, 4 | Per region: the 04 checklist passes; each Warden beatable; full campaign playthrough |
| 6 | UI/UX overhaul and icon set (inventory, character, map, quests, Titan HUD) | 1-3 | Every screen usable with touch and gamepad; text fits at 0.85-1.3 UI scale |
| 7 | Backend foundation: Nakama + PostgreSQL, accounts, cloud save, one-time offline import | **Owner decision 1 (hosting)** | Two devices share one account; edited-save import is clamped; offline still works with no network |
| 8 | Roles, owner bootstrap, audit log, admin API | 7, **owner decision 2 (identity)** | Bootstrap tests from 07/08; privilege escalation tests; audit append-only test |
| 9 | Owner dashboard (web) | 8 | Every page shows real data or an empty state; destructive actions audited; security review |
| 10 | Multiplayer M1-M3: hub, co-op 2-4 | 7 | 06 §6.2 gates and §6.5 anti-cheat tests |
| 11 | Social, PvP, ranked (M4-M6) | 10, moderation staffing | 06 gates; moderation flow tested end-to-end |
| 12 | Polish, live ops, world events (M7), store release | all | Performance budget (09) on low and mid devices; store review checklist |

## Owner decisions that block stages

1. Hosting provider and monthly budget → Stage 7.
2. Identity provider (Google, Apple, email) and the owner's immutable
   account ID, set only in the deployment secret store → Stage 8.
3. Art sourcing (CC0 packs, commissioned, or generated with review) → Stage 5.
4. Cultural review of the ten mythologies → Stage 5.
5. Store accounts and the final package name (currently
   `com.afterbell.slice`; changing it later means a new app listing) →
   Stage 12, better decided before Stage 7.
6. Moderation staffing → Stage 11.

## Next step

Stage 1 needs no owner decision and can start now.
