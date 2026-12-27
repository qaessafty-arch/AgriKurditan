# Testing

## How to run

```bash
afterbell/tools/run_tests.sh                  # whole suite, headless, exit code 0 = pass
afterbell/tools/run_tests.sh --filter=collision
afterbell/tools/screenshot.sh /tmp/shot.png 1280x720 --landscape --touch
afterbell/tools/screenshot.sh /tmp/shot.png 720x1280 --portrait --touch --dim=veil
```

Tests live in `game/tests/unit/test_*.gd`, extend `TestCase`, and may await
physics frames, so movement, collision and interaction are tested in a real
physics world, not mocked.

## 3D slice report (2026-12-14, Godot 4.7 stable, Linux headless)

**Transformation Stage 5, combat feel (2026-12-19): 430 tests; this stage's 11 pass.** New: `test_zz_combat_feel` 11 (trail follows the blade and fades; flat trail material; lean direction, peak and settling; enemy, hero and Hollow lean; lighter friction lets a knock carry; poised brute holds; heavy blow lifts; knock capped and scaled). Known at the time: `test_zz_player_finish:test_planted_foot_holds_the_ground` failed in some runs. Stage 5 put this down to the shared random sequence; that was wrong. It was a real foot slide that machine load sometimes hid, fixed in Phase 1 (see `TEST_REPORT.md`).

**Transformation Stage 4, forests and paths (2026-12-19): 419 tests, 0 failed, ~411 s.** New: `test_zz_forests_paths` 8 (Greece has woods of close-set trees; at least five tree kinds and tall grass; undergrowth under the woods; fallen trunks lie on the ground with colliders along them, and stumps; the Sculta log carries wrapped bark with no seam smear; footpaths wear the ground and six metres off it the grass is back; no grass tufts on the trodden line; the Echo Realm gets no green woods). See `TRANSFORMATION.md`, Stage 4.

**Transformation Stage 3, villages (2026-12-19): 411 tests, 0 failed, ~413 s.** New: `test_zz_greek_houses` 7 (the three Sculta house models load with their material roles within a triangle budget; stand on the ground at their size with the door on +Z; end walls face out; the Greek village stays one surface per material with textured stone; doors in Greece and the Echo Realm face the square; each village uses all three types; pergola posts are solid). See `TRANSFORMATION.md`, Stage 3.

> Written for the first game, whose story was deleted on 2026-12-27 (F93): the counts and most files named below are history. The current results are at the top of `TEST_REPORT.md`.

**Transformation Stage 2, HUD (2026-12-19): 404 tests, 403 passing, ~406 s.** The one failure was the known flaky `test_zz_player_finish:test_planted_foot_holds_the_ground` (1.14 m/s against 0.8); it passed when rerun alone. New: `test_zz_hud_stage2` 8 (safe spacing on nine screens from 4:3 to 21:9 and 3:4 to 9:21, button sizes 0.75 to 1.4, both hands; default size never shrunk; four sizes, one primary; icon-only buttons from one line-icon family; contextual icons; one icon per power; potion count chip; portrait and level badge on the player card). See `TRANSFORMATION.md`, Stage 2.

**394 tests, ~400 s (0.14.0). Two full runs: the first had 0 failures, but two script errors from `CharacterModel.meshes()` (fixed, BUGS.md). The second, after that fix, had no script errors and 2 failures: `test_zz_mount:test_ride_walk_gallop_fly_land_dismount` (3.1 m against 4 m) and `test_zz_player_finish:test_planted_foot_holds_the_ground` (0.85 m/s against 0.8). Both are the known intermittent tests in BUGS.md, and both passed in the first run and on rerun** (0.14.0: `test_zz_mount_sea` 5, the Tide Orca in Greece. One lives in the deep water and leaves you be. It rests at the surface; you swim to it, an empty hand wins no trust, two smoked fish bond it, and the Region (not the land) keeps it. Ridden, it swims along the surface with your head above water. Its sprint beats a cruise on the full stroke and costs stamina. It breaches over 1 m clear with no dismount mid-air. It dives over 2 m with your breath running and takes you up for air before you drown; you get off into the water swimming, and the buttons read BREACH, DIVE and RISE, then JUMP. Sprinting at the nearest shore, it stops in deep water without ever rising onto the beach. Its bite hurts a reef piranha. Bonded, it swims 25 m to you with a wake and comes round to you from 90 m or more at sea. after 0.13.0: `test_zz_mount_land` 5, the Dire Wolf: one roams the Oak Hills and leaves you be; it rests, an empty hand wins no trust, three river fish bond it; ridden it walks on its walk clip, gallops faster than a trot on its gallop clip at near its own pace, which costs stamina, leaps over 0.9 m with no dismount mid-air and never takes off, and you get off onto the floor; its bite hurts with its attack clip; bonded, it runs to you in the Kingdom of Ash without flying and comes round to you from 90 m or more; it leaps up a 1.6 m shelf by its own legs. That makes 389 tests; the full suite was not rerun for this change, only the mount, creature, wild, player, HUD, co-op, myth and prop suites. 0.13.0: `test_zz_mount` 6: a wild pegasus lands to graze on clear ground, an empty hand wins no trust, three grain bond it; riding: walk, a gallop faster than a trot that costs the mount's stamina, take off, climb, no dismount in the air, a braked dive to a landing, dismount with collision back; the mounted kick lands once per cooldown; the bond follows you into the Kingdom of Ash, kept by the region, and no wild pegasus is placed once tamed; a friend's mount drawn from their messages as an unhittable puppet that follows them into the air with them seated and goes when they stop sending or leave; our own mount kept out of the host's wildlife snapshot. `test_zz_snow_prints` 2: the player and a replicated friend leave prints in the Frostmarch's snow, none standing still or in the air. `test_zz_prop_hands`: another land's prop packets are dropped, an unknown id asks again. `tools/net_smoke.sh` (two processes): the host leads into a new land while its old one still answers; the client's roster arrives after retries, every prop is a host puppet, both agree on every prop and on a crate the client pushed; the client flies its pegasus and the host sees it in the air with the client in the saddle; host and client 0 fails. Earlier, 0.13 stage 1: `test_zz_look` 3: the Ultra preset (four sun cascades to 95 m, 4x MSAA, high values where no ultra value is given) and a land built on ultra with the varied terrain shader; 0.12.0: `test_zz_env_props` 4: the detailed temple stands with a walkable floor and steps, the lighthouse, the Greek ruins' pieces and a wild ruin's tower are built, outskirts rock keeps off roads, places and the sea, and a land's set pieces stay under 160k triangles with textures capped and VRAM-compressed; `test_zz_player_finish` now measures the planted foot on the drawn pose (after `FootLock`); 0.11.0: `test_zz_elements` 11 (the last: what the host sends rebuilds its fire on a fresh copy of the land, other lands' and malformed packets are dropped); `tools/net_smoke.sh` now also has a fire phase: the host's fire burns and chars on the client, a client's fire request is lit by the host and comes back, one far from the client is refused, and the host putting it out puts it out on the client; fire spreads and burns out, charred trees, wind, rain and water put it out in steam, roads, sea and hearths, snow melt and freezing hollows, burning and being put out, blade, lightning and ember beasts, the grid built a slice a frame, lava; `test_zz_wilds` 3: the wild lands between the realms; `test_zz_continent` now streams over a border with no fade, worst swap frame < 120 ms; earlier, 0.10.0: `test_zz_continent` 8: every realm on one continent and linked, passes that meet at the border on dry land and miss every area, far lands drawn where they lie, walking over a border into the next land at the same spot and camera, sealed passes warded and the border holding, waystones kept, the continent map, the land named ahead; and `test_zz_myth` 8: the mythic creatures' clips, auras, roar, charge without an attack clip, topple death, realms and credits; earlier: 0.9.0, the stage 8 physics slice `test_zz_physics_world`, and P3: `test_zz_prop_hands` 6, `test_zz_creatures` 8, `test_zz_frost` 7, `test_zz_quality` 3). The two-process co-op test `tools/net_smoke.sh` now also covers creatures. Every run uses a scratch save file, so tests never overwrite a player save. Project `afterbell/game`. `tools/net_smoke.sh` passes, but does not yet walk over a border in co-op: that path (the host crosses, the client follows to where the host crossed) is covered by code review only.

| File | Tests | Covers |
|---|---|---|
| `test_blink_solver` | 6 | open ground full range, wall stops the blink in front, gap falls back to ground, crossing a gap to a platform, no ground fails, low ceiling |
| `test_player` | 6 | camera-relative walking, jump and land, Blink moves/costs/cools down, fails without energy, one air blink per jump, kill-plane respawn |
| `test_player_stats` | 3 | stamina spend/regen delay, exhaustion threshold, energy and damage floor |
| `test_hud_layout` | 6 | landscape, notched 20.5:9 phone, portrait (incl. tall), left-handed mirror; every control inside the safe area, no overlaps, minimum size; rotation releases held touches and blocks look input |
| `test_combat_resolver` | 8 | cone hits front/not behind, reach and height, nearest first, radius targets, lock picks view direction, soft aim, damage floor and invulnerability, attack tokens |
| `test_combat` | 11 | chain damage, chain reset, soft aim, no hits through walls, Hollow chases and hits, dodge i-frames and perfect dodge, Pulse, death and removal, Hollow stops at ledges, max two attackers, lock-on released on death |
| `test_ui_foundation` | 17 | theme registry (12 dimensions, only Academy built, documented fields), title contents (no unbuilt sections; Continue first with a save), accessibility settings validated and effective (reduced motion, shake, high contrast, primary button), confirm dialog answers; every setting is on a tab, slider readouts, last tab remembered, selected tab highlighted alone |
| `test_save_game` | 9 | save round trip, resume in courtyard, corrupt and invalid saves rejected with state unchanged, no double shard, autosave on objective change, fresh start, resumed main scene restores shards and the open portal |
| `test_zz_slice` | 4 | real main scene: only the Academy is active at start; the dormant ring is just a ring; the full loop (interact, portal, Veil chasm fall and respawn, 3 shards, return, objectives); Hollows only targetable in the Veil, they attack, being downed resets them and respawns the player |

Known log noise: headless runs print `Parameter "material" is null` from the dummy renderer for the Hollow shader; it does not occur with a real renderer.

Visual checks (Xvfb + Mesa lavapipe Vulkan, Mobile renderer): fights in landscape and portrait (lock reticle, health bars, telegraph glow, Pulse); 1280×720
landscape in both realities, 720×1280 portrait, open portal with live view.

Not tested: real Android/iOS hardware (performance, haptics, safe areas,
touch feel), physical gamepads. See `SLICE_3D.md`.

## Stage 1 (2D prototype) report (2026-12-14, Godot 4.7 stable, Linux headless)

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

## Testing the mounts in the game (cheat codes)

Open **Pause > Cheats** and type a code, or tap it in the list (`game/campaign/cheats.gd`). You need to be in a land (Greece for the Pegasus and the Tide Orca; the Oak Hills for the Dire Wolf; any land will do for a summoned Dire Wolf).

| Code | What it does |
|---|---|
| `PEGASUS` | Tames the Pegasus (flyer). A wild one in this land is bonded where it stands; otherwise one is called to you. |
| `DIREWOLF` | Tames the Dire Wolf (land mount) the same way. |
| `TIDEORCA` | Tames the Tide Orca (sea mount). It needs open deep water near you; if there is none, it says so. |
| `MOUNTS` | All three. |

Tamed mounts are saved like normal progress. They come with you to later lands, as a real bond does. Mounts do not turn on with `TESTER`; use the codes above. `RESET` turns the toggles off but keeps the mounts.
