---
name: testing-regression
description: Run, write and report automated tests for afterbell/game — unit, scene and two-process co-op tests — with honest TESTED / VERIFIED / NOT RUN reporting. Use for /test, after any change, and when a test is flaky.
---
# Testing and regression

## Commands
| What | Command |
|---|---|
| Find Godot | `command -v godot` (must be 4.7) |
| Whole suite | `afterbell/tools/run_tests.sh` |
| One file/test | `afterbell/tools/run_tests.sh --filter=test_zz_rojan` |
| Another seed | `afterbell/tools/run_tests.sh --seed=2` |
| Wall clock | `REALTIME=1 afterbell/tools/run_tests.sh` |
| Co-op smoke | `afterbell/tools/net_smoke.sh`, `afterbell/tools/rojan_net_smoke.sh` |

## Workflow
1. Find which tests cover the changed files (`grep -ln <ClassName> afterbell/game/tests/unit`).
2. Run those, then the full suite. For `net/` changes, the smoke scripts too.
3. Failure: rerun alone and with `--seed=2`; compare with `main` before calling it flaky;
   check `afterbell/docs/BUGS.md`.
4. Missing coverage: add a test in `tests/unit/test_*.gd` extending `TestCase`,
   awaiting physics frames for movement/collision.
5. Report every verification level separately (see `afterbell/.claude/rules/testing.md`).

## Constraints
Never weaken a threshold to pass; never reuse old numbers as new; never claim
device or PC runs that did not happen.

## Done when
A report lists command, counts, seed and time for what ran, and NOT RUN with a reason
for the rest.
