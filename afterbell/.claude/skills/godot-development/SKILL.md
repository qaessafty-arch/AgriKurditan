---
name: godot-development
description: The plan → implement → debug workflow for GDScript work in afterbell/game (Godot 4.7). Use for /plan, /implement and /debug, or any approved code change to the game.
---
# Godot development

Rules that apply throughout: `afterbell/.claude/rules/architecture.md`,
`gdscript.md`, `testing.md`, `git.md`.

## A. Plan (no code changes)
1. Restate the task in one paragraph; name the owner approval it rests on.
2. Check it against `afterbell/docs/claude/PROJECT_CONTEXT.md` and
   `SYSTEM_INVENTORY.md`: what exists, what is missing. Ask the game-director agent
   if the fit is unclear.
3. Find the code to extend (`grep -rn`, read the whole path). List files to change
   and files to add.
4. Ownership: which node/class owns each new piece of state; which machine owns it
   in co-op.
5. Tests: which existing tests cover the area; which new ones prove the task.
6. Risks: shared code touched (both modes), performance, multiplayer trust, assets.
7. Steps: small, each ending in a test run, each a commit.
8. Open questions for the owner.
**Output:** the plan as a markdown list. Stop for approval.

## B. Implement (one approved task)
1. `git status` clean (or only your own changes); create `claude/<topic>` from `main`.
2. Write or extend the failing test first where practical.
3. Make the smallest change that passes; follow existing patterns and names.
4. Typed GDScript, signals, no new autoloads, no unrelated edits.
5. Run the targeted tests, then the full suite (`afterbell/tools/run_tests.sh`);
   net changes also run the smoke scripts. No Godot: NOT RUN.
6. Commit in logical pieces; push the branch; open a draft PR with what, why,
   tests (TESTED / NOT RUN), not done.
**Done when:** the task's tests pass (or are marked NOT RUN with reason), nothing
else changed, the PR describes it honestly.

## C. Debug
1. Reproduce: exact steps, scene, mode (free play/story), solo or co-op, seed. Prefer a
   failing test that shows it.
2. Read `afterbell/docs/BUGS.md` for the same symptom.
3. Narrow: logs, `print_debug`, a probe (`tests/tools/probe.gd`), bisect with
   `git log` on the area.
4. Find the cause, not a symptom patch. Explain it in one sentence.
5. Fix with a regression test that fails before the fix.
6. Record the bug and fix in the PR (and suggest a `docs/BUGS.md` row).
**Done when:** cause known, regression test added, suite result reported.

## Constraints
- No gameplay or design beyond the approved task. No engine migration.
- Never delete assets or content. Never claim a fix works without a run.
