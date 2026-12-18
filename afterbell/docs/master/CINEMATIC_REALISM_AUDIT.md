# Cinematic Realism Audit — AFTERBELL 0.9.0

Status: audit only. No gameplay or rendering code was changed in this pass.
Scope: the Godot 4.7 project in `afterbell/game/`. The request named
"NULL-METHOLOGY", which is not in this repository; this audit covers the
project that is here. Re-run against any other repo if that is the intended target.

Evidence labels used below:
- **Verified** — checked in this pass (project files, grep, test run).
- **Inherited** — taken from `01`–`06` docs written earlier; not re-measured.
- **Not checked** — not read in this pass; treat as unknown.

## 1. Repository facts (verified)

| Item | Value |
|---|---|
| Engine | Godot 4.7 stable (`/root/.local/bin/godot`, `4.7.stable.official`) |
| Renderer | `renderer/rendering_method="mobile"` for every platform (Forward+ not configured) |
| Physics | Jolt Physics (`3d/physics_engine="Jolt Physics"`), 60 ticks/s |
| 3D scale | `scaling_3d/scale=0.8`, directional shadow 2048, MSAA 3D = 1 |
| Export | One preset: Android (`export_path = builds/afterbell-0.4.0.apk`). **No PC preset.** |
| Version | `config/version="0.9.0"`, but the Android export path says `0.4.0` — stale path |
| GDScript files | ~200 across `player/`, `world/`, `ui/`, `net/`, `scenes/`, `tests/` |
| Shaders | 12 `.gdshader` files: hollow, hollow_skin, abyss, slash, sea, foliage, sky, horizon, art_style, crystal, terrain, portal |
| Autoloads | Events, Settings, Screen, GameState, Campaign, SceneLoader, Net |
| Tests | `tools/run_tests.sh`: **303 tests, 0 failed** (216 s). Exit prints ObjectDB/resource leak warnings. |

## 2. Realism problems, ranked by impact on the playable experience

1. **Mobile renderer on PC (verified).** The project uses the mobile renderer
   everywhere. PC is not given a separate high-quality path, so PC cannot use
   Forward+ features (clustered lights, SDFGI, volumetric fog). This is the
   largest gap between the target and the current build.
2. **No PC export and no quality profiles (verified).** Only the Android preset
   exists. The quality tiers in the brief (PC Ultra/High/Medium, Android
   High/Balanced/Low) do not exist as code or settings.
3. **Performance is unmeasured on a device (inherited, `06_ENGINE_COMPARISON.md`).**
   The container has no GPU and no phone. The Ash coast was never timed. The
   200×200 sea mesh cost is unknown. Any claim of 30 fps or of an improvement is
   unsupported until measured.
4. **Multiplayer is peer-to-peer, not dedicated-server (verified,
   `net/net.gd` header).** The host's device runs the enemies and decides hits.
   This matches the project's "no server, no monthly cost" choice. It does not
   meet the brief's "dedicated authoritative server" requirement. Clients cannot
   be trusted; the host is trusted by everyone else.
5. **Animation system not re-audited (not checked).** `player/character_model.gd`
   (450 lines) and `player/player_combat.gd` (613 lines) exist. This pass did not
   read them, so foot-sliding, blend quality and root motion are unknown.
6. **Combat hit validation (inherited).** Player combat exists with stagger
   checks, but whether hitboxes are timed to animation frames was not verified here.
7. **Leaks at test exit (verified).** The test run ends with "11 ObjectDB
   instances leaked" and "2 resources still in use". Not fatal for the tests, but
   it points to resources not freed on scene teardown, which will matter on
   Android memory.
8. **Stale export path (verified).** `builds/afterbell-0.4.0.apk` does not match
   version 0.9.0. Harmless now; confusing when shipping.

## 3. Feature inventory (status with evidence)

Status key: WORKING = verified by a passing test or an earlier screenshot;
PARTIAL = exists but gaps are documented; PLACEHOLDER = visual or scripted only;
MISSING = not present. Statuses come from the test suite, `03_STATUS_0.9.0.md`,
and file existence. Items marked *unverified* were not run on a device.

| Feature | Status | Evidence |
|---|---|---|
| Third-person movement, swim, dive, breath | PARTIAL | `player/player_traversal.gd`; `test_zz_ocean` 6/6, `test_zz_traversal` 6/6. Untested on phone. |
| Dodge / dive on water | WORKING | Test `test_no_combat_while_swimming` |
| Player melee and hitbox combat | PARTIAL | `player_combat.gd` exists; frame-timed hitboxes not verified |
| Enemy AI (patrol, investigate, retreat) | WORKING | Milestone M1, tests |
| Bosses (Ash dungeon, multi-phase) | WORKING | M2.5 in `04_PRODUCTION_MILESTONES.md` |
| Ocean: swell, swim, underwater tint, splash audio | PARTIAL | `d2302fb`; screenshots in `docs/master/shots`; no device check |
| Rain, fog, night, wetness | WORKING | `test_zz_weather_world` |
| Living village (villagers, hollow reactions) | PARTIAL | `test_zz_village_life` passing; gameplay depth limited |
| Co-op over the internet | PARTIAL | Works only with a router port forward or VPN (`03_STATUS`) |
| Co-op authority | PARTIAL | Host-authoritative peer-to-peer (`net/net.gd`); not dedicated server |
| Quality profiles (PC/Android tiers) | MISSING | No settings or code |
| PC export | MISSING | No preset |
| Giant transformation | MISSING | No code found in the scan of `player/` |
| Riding, flying, creature taming | MISSING | Not in code; defined only in `05_LIVING_WORLD_PLAN.md` |
| Dimension portals | WORKING | `dimension_builder.gd`, portal shader |
| Quest / dialogue branching | WORKING | M1 tests |
| HUD editor | WORKING | P4 |
| Save round-trip (Ash) | WORKING | `0.9.0` test suite |

Giant transformation and creature riding are **MISSING**, not placeholder, and
must not be described as features in release notes.

## 4. Risks

- Shipping on Android with the mobile renderer only is safe for performance but
  limits PC visuals; the two cannot share one "realism" target without tiers.
- The host-authoritative network model is acceptable for friends-only co-op. It
  cannot support anti-cheat or public matchmaking.
- Unmeasured sea and fog cost on mid-range Android is the top performance risk.
