# Testing and verification

## Running
- Whole suite: `afterbell/tools/run_tests.sh` (Godot 4.7 on PATH as `godot`;
  fixed 1/60 s frames, exit 0 = pass). One file: `--filter=test_zz_rojan`.
  Another seed: `--seed=2`. Wall clock: `REALTIME=1`.
- Co-op: `afterbell/tools/net_smoke.sh`, `afterbell/tools/rojan_net_smoke.sh`
  (two Godot processes, several minutes each).
- Before running, check `command -v godot`. If missing, every engine-dependent
  check is **NOT RUN**; say so and do not guess the result.

## Writing tests
- Tests live in `afterbell/game/tests/unit/test_*.gd`, extend `TestCase`, and may
  await physics frames: test movement and collision in a real physics world.
- Every bug fix gets a test that fails without the fix.
- Every new system gets tests for its rules (pure class) and at least one in-scene test.
- Network handlers get a hostile-input test.
- Do not loosen a threshold to make a flaky test pass; find the cause
  (`docs/BUGS.md` has examples) and record it.

## Reporting
State, separately, which of these happened:
1. static inspection;
2. automated tests (command, count passed/failed, seed, time);
3. headless engine or two-process smoke tests;
4. visual check (screenshot path);
5. Android device (model, OS);
6. Windows PC (CPU/GPU).
Anything not done is **NOT RUN**, with the reason. Use TESTED and VERIFIED as
defined in `afterbell/CLAUDE.md`. Never copy an older run's numbers as if new.
