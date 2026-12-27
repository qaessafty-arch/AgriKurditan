# Technical debt register

From the 2026-12-20 audit (`AUDIT_REPORT.md`). Severity: **High** = blocks a
release or is exploitable in multiplayer; **Medium** = slows work or risks
regressions; **Low** = tidy-up. Each item needs an owner-approved task
before anyone fixes it. Paths relative to `afterbell/game/`.

| # | Debt | Severity | Evidence | Suggested direction |
|---|---|---|---|---|
| TD1 | ~~Client reports its own health~~ Partly closed 2026-12-21 (F21): the host keeps a bounded ledger (`net/health_ledger.gd`); rises beyond regen and a heal budget are refused, a hit never paid is charged its unavoidable 40% after 1.5 s, the host downs at 0 | Medium (PvP) | `net/health_ledger.gd`, `net/net.gd` `_state`, `send_damage`, `_health_fix` | Left open by design: the victim still resolves dodge, guard and armour, so a cheat can skip the avoidable part of hits; an honest parry or ward block left unreported can be charged the 40% share; rolls counted at most one per 0.9 s |
| TD2 | ~~Gun shots not checked for line of sight or ammo~~ Partly closed 2026-12-21 (F20): Rojan rounds need a clear world-layer line (`RojanNet.line_of_fire`) and a round left in a host-tracked magazine (`net/shot_guard.gd`) | Medium (PvP) | `net/net.gd` `_request_gun_shot`, `world/rojan/rojan_net.gd` | Still open: gun owned is not checked; story `_request_shot` has a line check but no magazine (it sends no gun id); the line check is lenient where the host has no colliders streamed in |
| TD3 | **Closed 2026-12-21.** Cheats panel always reachable from the pause menu | Was High (release) | `ui/menus/pause_menu.gd` `cheats_allowed()` | Shown only in debug builds (`OS.is_debug_build()`), never in co-op (F18; `test_zz_cheats`) |
| TD4 | No CI; tests only run by hand | Medium | No `.github/workflows` | Headless test job on push once the owner agrees (touches repo root, needs approval) |
| TD5 | `scenes/region/region.gd` is 2,465 lines and owns time and weather | Medium | `wc -l`; `docs/ROJAN_SLICE.md` §1 | Lift time and weather into a shared class (already planned as S1) |
| TD6 | Other very large scripts | Medium | `creatures/creature.gd` 1,847; `world/regions/region_builder.gd` 1,761; `world/dimension_builder.gd` 1,078; `enemies/enemy.gd` 975 | Split only when a task touches them, with tests first |
| TD7 | Rojan load blocks the main thread 7–9 s | Medium | `docs/BUGS.md` B9 | Threaded or staged load (S7) |
| TD8 | `assets/rojan` 232 MB; total assets about 500 MB | Medium (Android) | `du -sh` | Android texture set, package size budget (S7) |
| TD9 | Known intermittent tests | Medium | `docs/BUGS.md` (mount ride test, 2026-12-17) | Fix the test's ground choice, as the note there says |
| TD10 | Dark interiors | Low | `docs/BUGS.md` B10 | Budgeted interior lights |
| TD11 | Planning documents overlap and contradict | Medium (process) | `AUDIT_REPORT.md` C6, C7 | `PROJECT_CONTEXT.md` names the current ones; owner may archive the rest later |
| TD12 | Placeholder art in Rojan: retinted soldier bodies, low-poly deer and hares, no trees, story hero used as Rojan player | Medium (quality) | `docs/ROJAN.md`, `docs/ROJAN_SLICE.md` §1 | Licensed realistic assets, recorded in `ASSETS.md` |
| TD13 | No relay for internet play | Medium (product) | `docs/MULTIPLAYER.md` | Owner decision on hosting costs |
| TD14 | Screenshot harness hangs on quit in region scenes | Low | `docs/BUGS.md` 2026-12-16 | Wrap in `timeout`, as documented |
| TD15 | **Closed 2026-12-27.** Reconnection not covered by a test | Was Low | `tests/tools/rojan_net_smoke.gd` | The friends session of `tools/rojan_net_smoke.sh` cuts the line once; the friend must be back by themselves, with the land and the missions as they were |
| TD16 | **Closed 2026-12-27.** README and `project.godot` description described the fantasy school game and iOS | Was Low | `afterbell/README.md`, `project.godot` | Update after the owner confirms identity (C1, C2) |
| TD17 | Clan and world servers: closed 2026-12-25 (encrypted, certificate remembered, sign-in bound to it). Left over: the first visit is trusted unless the player compares the characters shown | Low | `service/service_seal.gd` | A certificate from a known authority once there is a public address |
| TD18 | A player key cannot be recovered or moved to another device | Medium | `service/service_client.gd` | A platform login, or an export the player keeps |
| TD19 | World prototype: no collision with houses or walls, no riding, no sight across a border | Expected of a prototype | `worldserver/world_server.gd` | `WORLD_CLANS_PLAN.md` section 5 |
