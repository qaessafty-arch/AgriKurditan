# Claude framework audit report

Audit date: 2026-12-20. Branch audited: `main` at `928d9e3` ("Merge PR #33:
Rojan outside stairs to the roof", 2026-12-20). Framework branch:
`claude/null-methology-claude-framework`.

Method: **static inspection only.** Godot is not installed in the audit
environment (`which godot godot4` found nothing), so no test, headless scene
or export was run. Every "WORKING" in `SYSTEM_INVENTORY.md` rests on the
project's own most recent recorded test run, with its date, not on a run made
during this audit.

| Verification type | Done in this audit? |
|---|---|
| Static inspection (files, code, docs, git history) | Yes |
| Automated tests (`tools/run_tests.sh`) | **NOT RUN** (no Godot) |
| Headless engine tests / two-process co-op smoke | **NOT RUN** (no Godot) |
| Visual verification (screenshots) | **NOT RUN** |
| Real Android device | **NOT RUN** |
| Windows PC | **NOT RUN** |

## 1. Repository facts

| Item | Finding | Evidence |
|---|---|---|
| Repository | `qaessafty-arch/AgriKurditan`, default branch `main`, no `.github/` workflows (no CI) | `git branch -a`; `ls -a .github` fails |
| Other applications | AgriKurdistan (`backend.py`, `index.html`, `requirements.txt`), `architecture-3d/` (Next.js), all unrelated to the game | root `README.md` |
| Game root | `afterbell/game/` (Godot project); `afterbell/prototype-2d/` (old 2D build, reference only); `afterbell/tools/`; `afterbell/docs/` | `afterbell/README.md` |
| Engine | Godot **4.7**, Mobile renderer on all platforms, Jolt physics, 60 ticks | `afterbell/game/project.godot` (`config/features`, `[rendering]`, `[physics]`) |
| Game version | `0.14.0`, name `null-mythology` | `project.godot` `[application]` |
| Code size | 291 `.gd` files, about 57,800 lines; 10 `.tscn` (scenes are mostly built in code) | `find -name '*.gd'` |
| Autoloads | `Events`, `Settings`, `Screen`, `GameState`, `Campaign`, `SceneLoader`, `Net`, `Reactions` (8) | `project.godot` `[autoload]` |
| Tests | Custom runner `tests/run_tests.tscn`; 86 test files, 557 `func test_` functions | `afterbell/game/tests/unit/`, `grep -c '^func test_'` |
| Last recorded full run | 436 tests, 0 failed, 3 runs, fixed frame time, 2026-12-19 (before the Rojan stages added tests) | `afterbell/docs/TEST_REPORT.md` |
| Exports | Android (`arm64-v8a`, package `com.nulltech.nullmythology`, keystore fields empty) and Windows Desktop. No iOS preset | `afterbell/game/export_presets.cfg` |
| Secrets in repo | None found: keystores, `*.jks` and `export_credentials.cfg` are git-ignored; no keystore file is tracked | `.gitignore`; `find -name '*.keystore'` |
| Existing Claude config | None before this branch (no `CLAUDE.md`, `AGENTS.md` or `.claude/` anywhere) | `find` over the repo |
| Assets | ~500 MB under `game/assets`; `assets/rojan` alone 232 MB | `du -sh afterbell/game/assets/*` |

## 2. Approved direction against what exists

The owner's brief of 2026-12-20 sets the approved direction: a cinematic,
realistic Kurdish open-world action RPG for Android and Windows PC,
single-player and multiplayer. The repository holds two games in one
Godot project:

1. **Story mode** (the original *null-mythology* / AFTERBELL): a fantasy
   school-life action-adventure across ten mythological lands, 12 chapters,
   powers, bosses, Titans, mounts. Large and tested.
2. **Rojan mode**: a 4 x 4 km Kurdish-inspired map with Peshmerga and the
   fictional Varn Militia, soldiers, snipers, firearms, wildlife, hunting,
   co-op PvP and PvE, village houses with first interiors. Started
   2026-12-19, tested, not played (`docs/ROJAN.md`, `docs/ROJAN_SLICE.md`).

Rojan is the closest thing to the approved direction. The mythology content
is a separate mode by the owner's earlier choice (`docs/ROJAN.md`, "Answers
given in the session"). Its future (keep, convert, retire) is not decided;
this framework inventories it and changes nothing.

Planned and not built (never to be reported as existing): player classes,
male and female customisation, Kurdish/Arabic text and voice, Rojan
missions and story, time of day and weather on Rojan, seasons, trees on
Rojan, a city, internet play without port forwarding.

## 3. Conflicting specifications

| # | Conflict | Where | Recommended source of truth |
|---|---|---|---|
| C1 | Game identity. `afterbell/README.md` and `project.godot` describe a "school-life fantasy action-adventure"; `MASTER_GAME_DESIGN.md` is marked **PROPOSED** (not approved); the 2026-12-20 brief calls the Kurdish open-world RPG the approved direction | `afterbell/README.md`, `project.godot` `config/description`, `docs/MASTER_GAME_DESIGN.md` line 3 | The 2026-12-20 brief. Owner to confirm that `MASTER_GAME_DESIGN.md` is now approved, then the README can follow (outside this framework's scope) |
| C2 | Platforms: README says **Android and iOS**; the brief, `MASTER_GAME_DESIGN.md` and `export_presets.cfg` say **Android and Windows** | `afterbell/README.md` line 3 | Android + Windows (brief, export presets) |
| C3 | Name: AFTERBELL, null-mythology, NULL-METHOLOGY, folder `afterbell/` | `docs/DECISIONS.md` D34, doc titles | Owner to choose one product name; framework uses "NULL-METHOLOGY" as in the brief |
| C4 | Asset licences: `ROJAN_SLICE.md` says all third-party assets in use are CC0 and nothing needs attribution; `ASSETS.md` lists **CC-BY 4.0** assets that require credit (player hero, mythic creatures, set pieces) | `docs/ROJAN_SLICE.md` §1 "Assets and licences"; `docs/ASSETS.md` lines 11, 17, 18 | `ASSETS.md` plus each folder's `CREDITS.txt`/`SOURCE.txt`. The CC0 sentence is true only for Rojan's own assets |
| C5 | Renderer: D2 says Compatibility, D16 and `project.godot` say Mobile; `ROJAN_SLICE.md` §4 proposes Forward+ on PC, not decided | `docs/DECISIONS.md` D2, D16 | `project.godot` (Mobile) until the owner decides on Forward+ for PC |
| C6 | Roadmaps: `ROADMAP.md`, `IMPLEMENTATION_ROADMAP.md`, `master/IMPLEMENTATION_ROADMAP.md`, `master/04_PRODUCTION_MILESTONES.md`, `ascension/10_ROADMAP.md`, `ROJAN_SLICE.md` §3 all list different next steps | `afterbell/docs/` | `ROJAN_SLICE.md` §3 for the current slice; the others are history |
| C7 | Audits: `PROJECT_AUDIT.md` (12-19), `AUDIT_RPG_EXPANSION.md` (12-14), `ascension/01`, `quality/01`, `master/01`, `ROJAN_SLICE.md` §1 (12-20) | `afterbell/docs/` | `ROJAN_SLICE.md` §1 is newest; `PROJECT_AUDIT.md` §11 still holds the open owner questions |
| C8 | Cultural rule "real places and communities are not used in conflict storylines" against the owner's request for Peshmerga by name; Varn as a playable PvP side awaits owner confirmation | `docs/MASTER_GAME_DESIGN.md` §4; `docs/ROJAN.md` table | Owner decision (recorded in `ROJAN.md`); no story content until confirmed |
| C9 | Test count: `TESTING.md` stage notes say 430, `TEST_REPORT.md` says 436; the tree now has 557 test functions | docs vs `tests/unit` | The tree. The next real run sets the number |
| C10 | Multiplayer: brief says "multiplayer"; built is 2 to 4 player peer-to-peer over ENet, LAN or port-forward only, no relay or server | `docs/MULTIPLAYER.md` "Networks" | `MULTIPLAYER.md` describes what exists; scope of "multiplayer" is an owner decision |

## 4. Risks found

Security and networking (details in `SYSTEM_INVENTORY.md` and `TECHNICAL_DEBT.md`):
- **Self-reported health.** `Net._state` accepts a client's own health (clamped to 0–1); a modified client can report full health. Damage is applied by the victim's own machine (`Net.send_damage`), so it can also be ignored. `afterbell/game/net/net.gd` `_state`.
- **Gun shots are checked for rate, range and damage cap, but not for line of sight, ammo held or the gun owned.** `net/net.gd` `_request_gun_shot`.
- **Cheats panel is always in the pause menu**, not limited to debug builds. `ui/menus/pause_menu.gd` line 50.
- Movement is host-guarded by `MoveGuard` (speed, warps), which its own comment says a patient cheat within limits passes. `net/move_guard.gd` line 25.
- No relay: mobile data players cannot join (`MULTIPLAYER.md`).

Engineering:
- Very large scripts: `scenes/region/region.gd` 2,465 lines, `creatures/creature.gd` 1,847, `world/regions/region_builder.gd` 1,761. Weather and time live inside `region.gd`, which blocks reuse on Rojan (`ROJAN_SLICE.md` §1).
- Rojan map load holds the main thread 7–9 s (B9, mitigated with a longer ENet timeout, not fixed).
- `assets/rojan` 232 MB: Android package size risk.
- No CI: tests only run when someone runs them.
- Known intermittent tests listed in `docs/BUGS.md`.

Process:
- Over 40 overlapping planning and audit documents. A new session can easily follow an outdated plan. `PROJECT_CONTEXT.md` names which ones are current.

## 5. Claude Code loading limits (affects how the framework is used)

Claude Code loads `.claude/agents`, `.claude/commands`, `.claude/rules` and
`.claude/settings.json` from the directory it **starts in** (and rules from
parent directories). Claude Code on the web and mobile start at the
repository root. So with the framework kept inside `afterbell/` as the brief
requires:

- `afterbell/CLAUDE.md` loads when Claude first reads a file under
  `afterbell/` (on demand) or at start when started in `afterbell/`.
- Skills in `afterbell/.claude/skills/` are discovered when Claude works on
  files under `afterbell/`.
- Agents, commands, rules and settings load **only** when Claude Code starts
  in `afterbell/` (a local CLI session started there).

`afterbell/CLAUDE.md` therefore tells a root-started session how to use them
by hand (read the rule files; run a specialist by reading its agent file).
To make `/audit` and the agents load automatically on mobile, a small root
`.claude/` pointer is needed, which the brief does not allow without the
owner's approval. Recorded as decision F3 in `DECISIONS.md`.

## 6. What this audit did not do

- Run any test or the engine (no Godot here).
- Open or play any scene, or build any export.
- Check every asset folder's licence file one by one (spot-checked: the
  environment set pieces share `assets/environment/CREDITS.txt`; the
  Quaternius village kit has `LICENSE_Quaternius_MedievalVillage.txt`;
  `assets/audio` has no licence file and is project-generated per
  `ASSETS.md`).
- Profile performance.

## 7. Framework validation (Phases E and F)

| Check | Result |
|---|---|
| Every agent, skill and command file has valid YAML frontmatter with the fields Claude Code needs (`name` + `description` for agents and skills, skill `name` = folder name; `description` for commands) | Passed (Python `yaml.safe_load` over all files) |
| `afterbell/.claude/settings.json` is valid JSON | Passed |
| File paths written in backticks across the framework resolve to real files or folders | Passed; the only unresolved tokens are bare file names given with their folder in the same sentence, git-ignored folders, planned folders (`.github/workflows`) and command names |
| Agent tool lists use real tool names (`Read`, `Grep`, `Glob`, `Edit`, `Write`, `Bash`) | Passed |
| Instructions consistent: boundaries, verification words and approval rules match across `CLAUDE.md`, rules, agents, skills and commands | Checked by reading; no contradiction found |
| Claude Code actually loading the agents, commands and skills in a live session | **NOT RUN** (needs a Claude Code session started in `afterbell/`; see §5) |
| Game test suite, smoke tests, exports | **NOT RUN** (no Godot in this environment). No game file was changed, so the framework cannot have changed a test result |

## 8. Recommended next milestone

**M-Trust: make Rojan co-op host-authoritative before adding more content.**
Rojan's PvP and PvE already exist, and three gaps let a modified client win
(TD1 self-reported health and self-applied damage, TD2 gun shots without line
of sight or ammo checks, TD3 cheats panel in every build). Fixing them is small
next to the content still to come, changes no design, and every later system
(classes, gear, missions) would otherwise inherit the same trust model.

Scope, each its own PR:
1. Hide the Cheats button outside debug builds and in co-op (TD3).
2. Host-owned health for players in co-op; the client shows it (TD1).
3. Host line-of-sight ray and per-peer magazine for gun shots (TD2).
4. A reconnect phase in `tools/rojan_net_smoke.sh` (TD15).
Each with hostile-input tests, run on a machine with Godot 4.7.

Alternative, if the owner prefers content first: continue `ROJAN_SLICE.md` S1
(shared time and weather on Rojan), which is the next unstarted stage.
