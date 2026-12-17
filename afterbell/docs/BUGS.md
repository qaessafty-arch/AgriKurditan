# Bug tracker

Move to GitHub Issues once the project has its own repository.

| ID | Status | Found | Description | Resolution |
|---|---|---|---|---|
| B1 | Fixed | Stage 1 | `VirtualJoystick` class name collides with a native class added in Godot 4.7; scripts fail to parse | Renamed to `TouchJoystick` (D10) |
| B2 | Fixed | Stage 1 | `Interactable.priority` shadows `Area2D.priority`; parse error | Renamed to `interact_priority` |
| B3 | Fixed | Stage 1 | Tap buttons used `Input.parse_input_event`, which is not dispatched under the headless display server, so the behaviour could not be tested | Push `InputEventAction` through the viewport (D9) |
| B4 | Fixed | Stage 1 | Minimap blurred by linear filtering | Nearest filter on the minimap control |
| B5 | Fixed | Stage 1 | Lamp post at the quad crossing stood on the path | Moved in `campus.json` |
| B6 | Open | Stage 1 | Building doors are visual only until interiors exist; no prompt is shown at them (intentional, no fake interaction) | Stage 2 interiors |
| B7 | Open | Stage 1 | Default Godot font; Spanish accents render, but the font lacks character | Licensed OFL font (Stage 7) |
| B8 | Open | Stage 1 | Safe-area insets computed but unverified on a notched device | Device test |
- 2026-12-16: Blink could land on the floor of a water basin (Ash cistern), under the water: the player ended up below the surface (reported from a phone). BlinkSolver now refuses landing points under more than 0.9 m of water. The sea's depth map changed from RF to RH, because phones need not filter 32-bit floats.
- 2026-12-16: `test_zz_player_finish:test_downed_falls_and_stays_down_then_revives` failed now and then in full runs: it read the AnimationTree's state after two physics frames, but the tree changes state on render (idle) frames, and under load none had run yet. The test now waits two render frames as well. A test timing bug, not a game bug.
- 2026-12-16: Known: in the screenshot harness (Xvfb + lavapipe) a region scene saves its picture but hangs on quit, on old code as well as new. Wrap `tools/screenshot.sh` in `timeout`. Not seen on device.
- 2026-12-16: After water hit Ash's lava pool, it still looked molten. Only the 5 cells within (radius − 0.4 m) counted as lava, so the drawn 3.2 m disc mostly sampled uncrusted cells, and its light stayed at full strength. Now every cell inside the disc is lava. The crust is carried one cell past the rim for drawing, and the pool's light dims with the crust (tested).
- 2026-12-16: Ash's vault interior lies beyond its western border, which became open land (Hushwood) in 0.11; the border and streamer now stand down while you are in the vault (tested by the vault test).
- 2026-12-16: Known flaky test: `test_zz_player_finish:test_planted_foot_holds_the_ground` measures the sprinting foot's slip at 0.3–1.3 m/s from run to run against a 0.8 limit, on the commit before 0.13's work as well as after (checked by running both: 0.37–1.12 before, 0.30–1.26 after). Walk and jog stay at 0.00. The spread is in the measurement (where the stride starts within the short sample), not the game: it is unchanged by the 0.13 code. To fix: a longer sprint sample, or one aligned to the stride.
- 2026-12-16: A wild pegasus could land on a tree or roof over its grazing spot and stay there; flyers' bodies were centred on their origin, so a mount's hooves never reached the ground. Grazing and landing spots are now checked clear from above, a descent caught on something picks a new spot, and a mount's body sits on its hooves (tested in `test_zz_mount`).
- 2026-12-16: Fixed: co-op crates and boxes could sit in different places on each phone after the host led everyone into a new land (D38; two-process `net_smoke`).
- 2026-12-17: Found while testing the Dire Wolf: a land companion running after you stopped dead at the first ledge or wall between you (the Kingdom of Ash's terrace walls) and never reached you. It now leaps up a ledge it can clear, runs along one it cannot, and when it gains no ground on you for 5 s comes round to you on open ground (tested in `test_zz_mount_land`).
- 2026-12-17: The Dire Wolf's rider first sat on its hindquarters with legs through its back (seen in a screenshot); the saddle point moved forward and up over the shoulders.
- 2026-12-17: Known intermittent test: `test_zz_mount:test_ride_walk_gallop_fly_land_dismount` failed once in five runs at "it carries you along (2.4 m)". The wild pegasus lands at a random clear spot, and the test then walks it straight ahead for 1.5 s; if a wall stands close ahead, the mount stops at it (walls stop mounts, as they should). The ground-riding code a flyer uses did not change in this work. To fix: walk it towards known open ground, as `test_zz_mount_land` does.
