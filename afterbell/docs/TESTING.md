# Testing

## How to run

```bash
afterbell/tools/run_tests.sh                  # whole suite, headless, exit code 0 = pass
afterbell/tools/run_tests.sh --filter=collision
afterbell/tools/screenshot.sh /tmp/shot.png 1600x720 -- --touch=on --spawn=27,15
```

Tests live in `game/tests/unit/test_*.gd`, extend `TestCase`, and may await
physics frames, so movement, collision and interaction are tested in a real
physics world, not mocked.

## Stage 1 report (2026-12-14, Godot 4.7 stable, Linux headless)

**45 tests, 0 failures, ~16 s.**

| File | Tests | Covers |
|---|---|---|
| `test_player_movement` | 8 | walk/run/sneak speeds, diagonal normalisation, exhaustion, friction stop, animation state, keyboard path through InputMap |
| `test_collision` | 5 | walls, sliding, prop footprint, building footprint, no tunnelling through a thin wall at run speed |
| `test_interaction` | 4 | gate block/open/close/refuse-when-occupied/walk-through, notice board message, sit + seat occupancy + stand, empty prompt |
| `test_touch_controls` | 5 | floating stick → analogue move actions, zone rejection, multitouch move + RUN, tap button → action event → player, layout offsets |
| `test_map_data` | 6 | parsing, error reporting, dual-grid masks, collision rect merging, campus map validity, spawns clear of buildings |
| `test_world` | 3 | full campus build (layers, buildings, gates, interactables, minimap), world scene + pause + clock lifecycle, tutorial progression |
| `test_settings` | 4 | validation and clamping, save/load roundtrip, corrupt file recovery, deadzone → InputMap |
| `test_stamina` | 3 | drain/exhaust timing, regen delay and recovery threshold, bounds |
| `test_game_clock` | 4 | start time, hour/day signals, fractional accumulation, week wrap |
| `test_character_rig` | 3 | facing and animation switching, art layout ↔ texture sizes, appearance serialisation and validation |

**Visual checks** (screenshots under Xvfb + Mesa OpenGL 3): 1600×720 (20:9
phone), 1280×720 (16:9), 1280×960 (4:3 tablet); title screen, HUD with touch
controls, contextual READ button at the notice board, pause menu, Spanish
locale with keyboard prompts.

### Not yet tested, and why

| Item | Reason | When |
|---|---|---|
| Real Android/iOS devices (feel, FPS, haptics, safe-area insets on notched phones) | No device, Android SDK or export templates in the build environment | First Android test build; Stage 8 matrix |
| Audio | No audio content exists yet (buses and volume settings exist and are tested only for persistence) | Stage 7 |
| Save/load of game progress | Save system is Stage 4 (`GameState.to_dict()` exists) | Stage 4 |
| Multiplayer | Stage 6 | Stage 6 |

## Bug tracker

See `BUGS.md`. Issues found during Stage 1 are listed there with their fixes.
