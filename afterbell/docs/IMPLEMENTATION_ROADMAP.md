# NULL-METHOLOGY: implementation roadmap

The directive's phases, set against the real project. Every phase ends in
a launchable, tested build. Statuses: VERIFIED only after real play;
TESTED when automated tests pass.

| Phase | Work | Depends on | Status |
|---|---|---|---|
| 0 | Audit (`PROJECT_AUDIT.md` and the other docs listed there) | none | DONE (owner: "do everything by yourself") |
| 1 | Stabilisation (below) | approval | TESTED (see `TEST_REPORT.md`) |
| 2 | Character and movement: crouch, vault, ragdolls (the paused Stage 6); male body, customisation slots and crawl wait for assets | 1; body assets | TESTED for crouch, vault and ragdolls (below); the rest BLOCKED on assets |
| 3 | First detailed region (proposed: Old Settlements) | 1, 2; the identity decision; Kurdish architecture assets | not started |
| 4 | Gameplay: equipment generalisation, firearms if approved, factions, missions | 3 | not started |
| 5 | World simulation: heavy rain, storm, wind; regional wildlife | 3 (done first: the weather needs no region) | TESTED for storms and wind (below); regional wildlife BLOCKED on assets |
| 6 | Vehicles and progression | 4 | not started |
| 7 | Multiplayer hardening: host-validated movement, shared missions, relay (needs a server) | 4 | TESTED for host-checked movement (below); shared missions wait on Phase 4's missions; relay BLOCKED (needs a server) |
| 8 | More regions on the same architecture | 3 to 7 | not started |
| 9 | Polish, device profiling, release preparation | all | not started |

## Phase 1: stabilisation

No new gameplay. Goal: a repeatable test gate and the platform base.
Making the tests repeatable turned up six real bugs, which are fixed
(`CHANGELOG.md`). Results are in `TEST_REPORT.md`.

1. Make `test_zz_player_finish:test_planted_foot_holds_the_ground` and
   `test_zz_mount` independent of the random sequence and machine load.
2. Make `tools/net_smoke.sh` wait on conditions rather than fixed frames;
   target three clean runs in a row.
3. Atomic write and backup for `GameState` (as `Campaign` has).
4. Add a Windows Desktop export preset.
5. Localisation groundwork: locale settings, an empty translations list,
   a language setting. No strings moved yet.
6. Write `TEST_REPORT.md`, `ASSET_REQUIREMENTS.md`, `PERFORMANCE_REPORT.md`.

Exit check: full suite green three times in a row; smoke test green
three times in a row; Windows and Android exports build headless.

## Phase 2: character and movement

Built with the clips and rigs the game already has. Results are in
`TEST_REPORT.md`.

1. **Crouch** (Z, gamepad d-pad right, or the new HUD button): a 1.1 m
   capsule instead of 1.72 m, 1.6 m/s, the library's `Crouch_Idle` and
   `Crouch_Fwd` clips. Standing up checks for headroom first. Sprint and
   jump stand you up. Riding, swimming, climbing, the giant form, carrying
   and being down all end or refuse it.
2. **Stealth from crouching**: enemies see a crouching player at 55% of
   their sight range and hear one only within 2.5 m (5 m standing), and
   their line of sight aims at a lower chest, so a chest-high wall hides
   you.
3. **Vault**: JUMP while running at an obstacle 0.45 to 1.25 m high hops
   over it, or up onto it when it is deeper than 1.4 m. The arc is
   scripted (0.42 s) and the path is checked first: a solid top, room
   above it and somewhere to land. Taller walls stay with climbing, lower
   steps with the ordinary jump. It lives in `PlayerTraversal`, beside
   climbing and swimming, not in a new controller.
4. **Ragdolls** (`player/ragdoll.gd`): eleven physical bones built from
   the rig when the body falls, for the hero, every humanoid `Enemy` and
   the Hollow. Both rigs work (library and hero). Medium quality and up;
   at most four at once; the rest play the death clip, as everything does
   on low. The hero gets up where the body came to rest.
5. **Blocked**: the male body, customisation slots and crawl need assets
   that are not in the project (`ASSET_REQUIREMENTS.md`).

Not done in this phase: co-op friends see a crouching player walk upright
(the crouch state is not sent yet), and puppet enemies on a client play the
death clip, not a ragdoll.

## Phase 5: storms and wind

Done ahead of Phase 3, which waits on cultural sources; weather needs
none.

1. **Storms**: a third of the rainy six-hour slots are storms
   (`WorldClock.weather_at`, still deterministic per slot; the first day
   stays clear). A storm has 1.6 times the rain, slanted twice as hard,
   a dark slate sky, dimmer and softer sunlight and thicker valley fog.
2. **Lightning and thunder** (`world/storm.gd`): a strike every 5 to 14 s,
   0.3 to 3 km away. The sky flashes twice; the thunder follows at the
   speed of sound, quieter from further away.
3. **Wind**: storm wind (3.0, against 2.2 in rain) bends the trees and
   slants the rain harder. Walking straight into it costs up to 15% speed,
   walking with it gives 5% back. A wind howl loops through the storm.
4. **Sounds**: `thunder.wav` and `amb_wind.wav`, synthesised by the new
   `tools/audiogen/build_storm.py` (seeded, sample-free).
5. Villagers shelter from storms as they do from rain.
6. **Blocked**: regional wildlife (goats, foxes, birds) needs CC0 animal
   models that are not in the project (`ASSET_REQUIREMENTS.md`).

## Phase 7: host-checked movement

The host no longer believes every position a client reports
(`net/move_guard.gd`, `MoveGuard`):

1. **Speed limit**: a report may move a player at most 14 m/s on foot or
   40 m/s riding (with 25% allowance for packet timing and 0.5 m of noise
   per report), plus a 9 m budget for a Blink that refills in 1.5 s.
   A report beyond that is cut back to the limit and counted.
2. **Resync**: a player kept out of reach for 3 s (a long lag spike) is
   taken where they are, once, and that is counted too.
3. **Announced warps**: fast travel, respawn and any teleport longer than
   a Blink are announced by the client (`Player.warped`, sent as a counter
   in the state packet). The host takes the next report where it lands.
   A peer holds 3 such warps and earns one back every 6 s; more are
   refused, counted and cut like any other jump.
4. **Bad numbers**: positions that are not finite or lie outside the world
   are dropped on every peer.
5. The host's hit and pickup checks use the believed position, so a forged
   reach no longer lands a blow.

Limits, stated plainly: the client still moves itself; this stops a
speed hack or a forged position from counting at once, not a patient
cheat inside the speed limits. Real anti-cheat needs a server
(`MULTIPLAYER.md`, "Later").

Not done: **shared missions** need Phase 4's mission system first;
the **relay** needs hosted infrastructure and a budget.

## Decisions taken without the owner

The owner said "do everything by yourself" after the audit. These calls
were made on that basis. Each is reversible, and none deletes anything.

| Decision | Choice | Why |
|---|---|---|
| Identity | Build Rojan alongside the mythology game; nothing is renamed or removed | the directive forbids deleting working features without approval |
| Platforms | Android and Windows Desktop export presets | the directive names both |
| Firearms | In scope, from Phase 4 | the directive asks for them; they come after the first region |
| Pull requests | One PR per phase into `main`, merged once its tests pass | the owner asked for merging ("don't forget merging"); deploying is still theirs |
| Assets | CC0, or original Sculta models | licences stay clean (`ASSET_REQUIREMENTS.md`) |
| Cultural content | Every reference needs a recorded source and a fluent reviewer; unreviewed work is marked as a placeholder | the directive forbids presenting invented history as fact |
| Warp budget | 3 announced warps, one earned back every 6 s | one per 6 s refused a respawn right after fast travel in the co-op smoke test |
| Test gate | Fixed frame time (`--fixed-fps 60`) by default, with `REALTIME=1` available | wall-clock runs varied with machine load and hid a real bug |

## Open items carried in

- The stacked PRs (#8, #11, #12, #13) reached `main` through PR #14;
  #9 and #10 were closed as already contained in it.
- Stage 6 (ragdolls) of the previous plan is done in Phase 2.
