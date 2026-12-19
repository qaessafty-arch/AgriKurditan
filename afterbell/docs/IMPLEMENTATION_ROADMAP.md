# NULL-METHOLOGY: implementation roadmap

The directive's phases, set against the real project. Every phase ends in
a launchable, tested build. Statuses: VERIFIED only after real play;
TESTED when automated tests pass.

| Phase | Work | Depends on | Status |
|---|---|---|---|
| 0 | Audit (`PROJECT_AUDIT.md` and the other docs listed there) | none | DONE (owner: "do everything by yourself") |
| 1 | Stabilisation (below) | approval | TESTED (see `TEST_REPORT.md`) |
| 2 | Character and movement: male body, customisation slots, crouch, crawl, vault, ragdolls (the paused Stage 6) | 1; body assets | not started |
| 3 | First detailed region (proposed: Old Settlements) | 1, 2; the identity decision; Kurdish architecture assets | not started |
| 4 | Gameplay: equipment generalisation, firearms if approved, factions, missions | 3 | not started |
| 5 | World simulation: heavy rain, storm, wind; regional wildlife | 3 | not started |
| 6 | Vehicles and progression | 4 | not started |
| 7 | Multiplayer hardening: host-validated movement, shared missions, relay (needs a server) | 4 | not started |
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

## Decisions taken without the owner

The owner said "do everything by yourself" after the audit. These calls
were made on that basis. Each is reversible, and none deletes anything.

| Decision | Choice | Why |
|---|---|---|
| Identity | Build Rojan alongside the mythology game; nothing is renamed or removed | the directive forbids deleting working features without approval |
| Platforms | Android and Windows Desktop export presets | the directive names both |
| Firearms | In scope, from Phase 4 | the directive asks for them; they come after the first region |
| Pull requests | Stacked drafts, none merged | merging and deploying stay with the owner |
| Assets | CC0, or original Sculta models | licences stay clean (`ASSET_REQUIREMENTS.md`) |
| Cultural content | Every reference needs a recorded source and a fluent reviewer; unreviewed work is marked as a placeholder | the directive forbids presenting invented history as fact |
| Test gate | Fixed frame time (`--fixed-fps 60`) by default, with `REALTIME=1` available | wall-clock runs varied with machine load and hid a real bug |

## Open items carried in

- Draft PRs #8 (HUD), #9 (villages), #10 (woods and paths) and #11
  (combat feel) are stacked and unmerged.
- Stage 6 (ragdolls) of the previous plan is paused and folded into
  Phase 2.
