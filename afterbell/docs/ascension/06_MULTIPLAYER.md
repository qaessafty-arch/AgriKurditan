# 6. Multiplayer architecture

> **Shelved (owner decision, 2026-12-14).** The game stays offline; online multiplayer will not be built. Kept for reference only.

Builds on [`../MULTIPLAYER.md`](../MULTIPLAYER.md), which chose Nakama. This
document fixes the authority model, the modes in delivery order and the
anti-cheat rules. Status: **Planned. No networking code exists.**

## 6.1 Authority model

| Data or action | Authority | Client sends | Server does |
|---|---|---|---|
| Movement | Server (match handler) | Inputs at 20 Hz with sequence numbers | Simulates or validates speed/teleport limits; sends snapshots at 15-20 Hz |
| Attacks, damage | Server | "attack pressed", target hint | Resolves hits from server positions and the content tables |
| Powers, Titans, cooldowns | Server | Activation request | Checks unlock, energy, cooldown; applies effect |
| Rewards, loot, XP | Server | Nothing (server-originated) | Rolls loot tables server-side; writes inventory |
| Inventory, equipment | Server storage | Equip/unequip requests | Validates ownership and slot rules |
| Trading | Server RPC | Offer/accept | Two-phase transaction in one DB transaction; both items checked and moved atomically |
| Progression | Server | Nothing | Derives from server events only |
| Cosmetic prediction | Client | — | Client predicts its own movement and animations; reconciles to snapshots |

Clients never send "I hit for N damage" or "I have item X".

## 6.2 Delivery order

| Step | Mode | Players | Gate to next step |
|---|---|---|---|
| M1 | Shared academy hub (presence, movement, emotes, chat) | up to 32 per instance | Two phones on mobile data in one hub for 30 min without desync |
| M2 | Two-player co-op in one region | 2 | Region quest and Warden completed by two devices, both rewarded once |
| M3 | Four-player expeditions and co-op bosses | 4 | Latency 150 ms simulated: still playable; no duplicate rewards |
| M4 | Parties, friends, invites, guilds | — | Moderation tools (07) live first |
| M5 | 1v1 and 2v2 duels | 2-4 | Server-side hit validation passes the cheat tests below |
| M6 | Ranked arenas, seasons, leaderboards | — | Matchmaking rating stable over a test season |
| M7 | Titan boss events, world events | 4 | Load test of N concurrent matches (N set with hosting budget) |

## 6.3 Host/guest progression

- Each player keeps their own story progress. A guest in someone else's
  region earns XP, loot and reputation, and gets main-quest credit only for
  steps they have reached themselves.
- World-state changes from co-op (destroyed walls, freed NPCs) apply to the
  host's world; guests get them when they complete the same quest.
- Loot is per-player (instanced), so there is nothing to steal.

## 6.4 Social systems

Friends, invites, parties, guilds (Nakama groups), chat (Nakama channels with
server-side word filter and rate limits), player profiles, emotes, block
(client hides and server stops delivering), report (stored with context for
moderators, see 07).

## 6.5 Anti-cheat tests (acceptance)

A test client built for QA sends malicious messages; each must be rejected
and logged:

1. Movement faster than the form's max speed or teleporting without blink
   energy.
2. Damage or kill claims from the client.
3. Power or Titan activation during cooldown or without unlock.
4. Equipping an item not in the server inventory.
5. Replaying an old reward message (idempotency keys).
6. Trading the same item twice in parallel (duplication).
7. Modified client version (version check at login).

## 6.6 Offline independence

`net/` is only loaded by online scenes. The single-player campaign has a test
that runs with networking disabled and asserts no `net/` script is loaded.
