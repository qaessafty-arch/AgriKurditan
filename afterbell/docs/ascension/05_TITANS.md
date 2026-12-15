# 5. Titan transformation design

## 5.1 Intent

Titans are the game's signature spectacle and a puzzle tool, not a
permanent power-up. A Titan lasts tens of seconds, costs the whole
Dimensional Energy bar, and changes how the player moves, fights and
interacts with the world.

## 5.2 The six forms

| Form | Unlock | Role | Signature moves | Weakness |
|---|---|---|---|---|
| Stone | Ch 3 (Greece), after Talos | Tank, breaker | Earthquake stomp, boulder throw, guard stance that reflects projectiles | Slowest; storm damage ×1.5 |
| Infernal | Ch 5 (Norse), from the hall-fire | Area denial | Flame sword sweep, lava trail, fire nova | Drains faster in water and snow regions |
| Frost | Ch 5 (Norse), optional legendary challenge | Control | Freezing breath (slow → freeze), ice wall, frozen shockwave | Fire damage ×1.5; ice walls melt near Infernal |
| Storm | Ch 10 (Maya), from the storm of creation | Mobility, aerial | Lightning dash, thunderclap, aerial slam, chain bolts | Grounding pylons stun it |
| Nature | Ch 7 (Celtic), from the Antlered King | Sustain | Root grab, thorn volley, regeneration field | Fire damage ×1.5 |
| Void | Ch 12 (First Gate) and New Game+ | Endgame | Gravity well, short portal step, space tear | Fastest drain; cannot be healed while active |

All six are original designs; none is a real deity. Silhouettes differ at a
glance: Stone is broad and blocky, Infernal lean with a long blade, Frost
crystalline and spiked, Storm winged, Nature antlered and rooted, Void
fragmented and floating.

## 5.3 Mechanics

| Step | Behaviour |
|---|---|
| Activation | Hold the Titan button 0.4 s (prevents accidents). Requires a full Dimensional Energy bar and the form unlocked |
| Transition | 1.2 s: time slows to 0.3 for enemies, the camera pulls back and up over the transition, scale lerps 1 → form scale (×4-6), a shockwave knocks back nearby enemies. Skippable after first viewing (reduced-motion setting shortens it to 0.3 s) |
| Active state | The player's rig is replaced by the Titan rig; collision capsule, speed, jump, camera distance and input map switch to the form's set. Health becomes **Stability**, a separate pool |
| Duration | Base 20 s, scaled by Dimensional Energy attribute and the Titan tree. Each heavy move costs extra seconds |
| Reversion | When time or Stability runs out, or on demand. Reversion is never in mid-air: the controller waits until grounded or snaps to the nearest navigable point |
| Cooldown | 90 s base after reversion; Titan tree reduces it |
| State preservation | Health, energy, statuses, quest state, inventory and position carry over unchanged. If Stability is broken, the player reverts with 25% health (not killed) |
| Upgrades | Each form has 5 ranks bought with Titan Cores from Titan encounters: duration, Stability, one new move at ranks 3 and 5 |

## 5.4 Giant-world interactions

- **Destructibles** are explicitly tagged (`destructible_titan`) with
  pre-fractured pieces; nothing untagged can break.
- **Quest-critical objects** are tagged `indestructible` and are checked by
  a test that tries to destroy every tagged object in every region.
- **Navigation safety:** a destroyed piece may open a path but never close
  one. Every destructible has a "rubble" state that is walkable or cleared.
- **Persistence:** destroyed objects are written to `WorldState` so they stay
  destroyed; quest-relevant ones restore if a quest is reset.
- **Restricted zones:** settlements and the academy disable Titan activation
  (the button shows a locked state with the reason).
- **Giant obstacles:** sealed doors, fallen colossi and boulders that only a
  Titan can move open optional routes, never the only route.

## 5.5 Titan combat and bosses

- Titan moves: heavy punch chain, weapon sweep, stomp, grab-and-throw (on
  tagged giant enemies and props), charged attack, guard.
- **Titan-versus-Titan** fights: each region's Titan encounter is designed
  so the boss has phases that a normal-sized player can survive but not
  finish; the final phase requires a Titan form, with an energy pickup
  guaranteed in the arena so no player is soft-locked.
- Bosses telegraph at Titan scale (larger decals, longer wind-ups).

## 5.6 Balance rules

- One Titan per encounter window; no stacking with the ultimate.
- Titan damage is scaled so a Titan clears trash quickly but takes roughly
  40-50% of a Titan boss's final phase; the rest is the boss's vulnerability
  windows.
- PvP: Titans disabled in ranked; allowed in designated "colossus" modes.
- Server-authoritative online: activation, duration, damage and cooldown are
  validated by the match handler (see 06).

## 5.7 Prototype scope (Stage 4)

Stone Titan only, in the Greece region against a Talos Titan encounter:
transition, movement, three moves, Stability, reversion, one destructible
wall, one Titan duel. Acceptance tests in `10_ROADMAP.md`. The placeholder
Titan rig is the player rig scaled with procedural stone armour until a model
is sourced, and is labelled as placeholder in the build.
