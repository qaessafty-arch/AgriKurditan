---
name: project-audit
description: Evidence-based audit of the NULL-METHOLOGY game in afterbell/ — repository state, systems, tests, assets, exports, security and conflicting docs — producing WORKING / PARTIALLY WORKING / BROKEN / MISSING / UNKNOWN statuses with file evidence. Use for /audit, before a milestone plan, or when asked what state the project is in.
---
# Project audit

Read-only. Changes nothing in the game.

## Workflow
1. **Repo state.** `git status`, `git branch --show-current`, `git log -5 --format='%h %ad %s' --date=short`.
   Note uncommitted changes; do not touch them.
2. **Baseline.** Read `afterbell/docs/claude/AUDIT_REPORT.md` and
   `SYSTEM_INVENTORY.md`. Treat them as dated evidence, not current truth.
3. **Delta since the baseline.** `git log <baseline-commit>..HEAD --stat -- afterbell/`
   (baseline commit is in `AUDIT_REPORT.md`). Inspect each changed area.
4. **Engine facts.** `afterbell/game/project.godot` (version, renderer, autoloads),
   `export_presets.cfg`.
5. **Systems.** For each row you re-check: find the code (`grep -rn class_name`),
   the tests (`afterbell/game/tests/unit/`), and the latest recorded result
   (`docs/TEST_REPORT.md`, stage notes). A script existing is not evidence that it works.
6. **Tests.** `command -v godot`. If present, run `afterbell/tools/run_tests.sh`
   and record counts. If absent: NOT RUN.
7. **Assets.** New asset folders have a licence file and an `ASSETS.md` row.
8. **Security.** List `@rpc("any_peer"` handlers; check each against
   `afterbell/.claude/rules/security.md`.
9. **Docs.** New or changed docs that conflict with others: record the conflict
   and the recommended source of truth.

## Checklist for every finding
- [ ] Status word from the five
- [ ] Evidence: file path, function, test or doc line
- [ ] Date of the evidence if it is a recorded result
- [ ] Planned vs implemented kept apart

## Constraints
- Never mark WORKING from code alone. Never invent test results.
- Do not rewrite existing project docs; update only `afterbell/docs/claude/`.

## Done when
`AUDIT_REPORT.md` and `SYSTEM_INVENTORY.md` (or a dated addendum) reflect the
current commit, conflicts and risks are listed with evidence, and every check
not performed is marked NOT RUN with the reason.
