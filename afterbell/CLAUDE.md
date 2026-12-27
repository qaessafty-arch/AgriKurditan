# NULL-METHOLOGY: instructions for Claude Code

You are working on NULL-METHOLOGY's game in `afterbell/` of the repository
`qaessafty-arch/AgriKurditan`. The owner works through Claude Code mobile
and GitHub, one PR per stage.

## Start here

1. Read `afterbell/docs/claude/PROJECT_CONTEXT.md` (what the game is, which docs are current).
2. Check `afterbell/docs/claude/SYSTEM_INVENTORY.md` before claiming anything exists or works.
3. Read `afterbell/docs/PRODUCTION_RULES.md` (the owner's rules for culture, world and performance) before
   any content or performance work; `afterbell/docs/RULES_STATUS.md` says what is met.
4. Run `git status` and `git branch --show-current` before any change.

## Project

- Approved direction (owner, 2026-12-20): cinematic, realistic Kurdish-inspired
  open-world action RPG, **Android and Windows PC**, single-player and multiplayer.
- Built today: **Rojan** (4 x 4 km Kurdish-inspired
  map, Peshmerga and the fictional Varn Militia, firearms, wildlife, co-op PvP/PvE)
  and its story **What Remains**. The older mythology story and its superpowers are
  retired (owner, 2026-12-27, F90): nothing in the game leads to them; their code,
  assets and tests stay until the owner says delete. Do not add to them.
- Never report a planned feature as existing.

## Layout and engine

- Godot project: `afterbell/game/` (Godot **4.7**, GDScript, Mobile renderer on Android and Forward+ on Windows, Jolt).
- Tests: `afterbell/game/tests/unit/test_*.gd`, custom runner (no addons).
- Tools: `afterbell/tools/` (`run_tests.sh`, `net_smoke.sh`, `rojan_net_smoke.sh`,
  `screenshot.sh`, `profile.sh`).
- Docs: `afterbell/docs/` (game), `afterbell/docs/claude/` (this framework).

## Boundaries

- Work only inside `afterbell/`. Never modify `backend.py`, `index.html`,
  `requirements.txt`, `architecture-3d/` or `afterbell/prototype-2d/` unless the
  owner says so in this session.
- Never: force-push, delete a branch, change the default branch, merge into `main`,
  deploy or publish a build, delete assets, migrate engines.
- Use a feature branch (`claude/<topic>`), small logical commits, a draft PR.
  The owner merges.
- Never overwrite uncommitted work you did not make. If the tree is dirty, stop and say so.

## Engineering rules (details in `afterbell/.claude/rules/`)

Read the matching rule file before the work it covers:

| Before you… | Read |
|---|---|
| add a class, autoload, dependency or addon | `afterbell/.claude/rules/architecture.md` |
| write or edit GDScript | `afterbell/.claude/rules/gdscript.md` |
| change anything per-frame, rendering, assets or streaming | `afterbell/.claude/rules/performance.md` |
| touch `net/`, saves, input from peers or files | `afterbell/.claude/rules/security.md` |
| add or import any asset | `afterbell/.claude/rules/assets.md` |
| claim something works | `afterbell/.claude/rules/testing.md` |
| commit, push or open a PR | `afterbell/.claude/rules/git.md` |

Short form: inspect before changing; reuse existing systems; no rewrites without
approval; typed GDScript; logic apart from presentation; signals and clear owners;
no new autoloads or dependencies without a reason in `afterbell/docs/claude/DECISIONS.md`;
measure before optimising; host decides important multiplayer state; every asset
has a licence on record; no fake functionality.

## Verification words

- **TESTED**: automated tests pass (say which, and how many). **VERIFIED**: a person
  played it. **NOT RUN**: say why (for example, Godot is not installed here).
- Keep these apart in every report: static inspection, automated tests, headless
  engine tests, visual check, Android device, Windows PC. Never claim a device test
  you did not run. Never invent a test result.

## Approval needed from the owner

Gameplay features, design changes, deleting or retiring content, engine or renderer
changes, new dependencies, anything touching the unrelated apps, publishing, and any
major ambiguous product or architecture choice: record it in
`afterbell/docs/claude/DECISIONS.md` and ask instead of guessing.

## Specialists, skills and commands

- Skills (`afterbell/.claude/skills/`) hold the workflows: `project-audit`, `godot-development`
  (plan, implement, debug), `world-building`, `combat-systems`, `npc-enemy-ai`,
  `multiplayer-engineering`, `android-optimization`, `visual-quality`,
  `testing-regression`, `release-preparation`. Load the one that fits the task.
- Commands (`afterbell/.claude/commands/`): `/audit`, `/plan`, `/implement`, `/debug`,
  `/optimize`, `/test`, `/release`. Each runs the matching skill.
- Agents (`afterbell/.claude/agents/`): game-director, godot-architect, gameplay-engineer,
  world-designer, combat-engineer, ai-engineer, multiplayer-engineer,
  technical-artist, android-engineer, qa-engineer, security-auditor.

Commands, agents and skills also load when Claude Code starts at the repo
root: the root `.claude/agents`, `.claude/commands` and `.claude/skills` are
links to `afterbell/.claude/` (with a root `CLAUDE.md` that imports this
file; the owner's one approved exception, 2026-12-21). Edit them here, not
through the links. Not linked, so in a root-started session:
- read rule files by hand as the table above says;
- the safety rules above still apply, even though `afterbell/.claude/settings.json`
  (its deny rules) is not loaded.
