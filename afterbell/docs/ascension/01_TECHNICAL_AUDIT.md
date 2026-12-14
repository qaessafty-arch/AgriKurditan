# 1. Technical audit

Audited 2026-12-14, branch `claude/brave-allen-kji988`, commit 0f6ba38.
The RPG, open-world, multiplayer, icon and HUD gaps are itemised line by line
in [`../AUDIT_RPG_EXPANSION.md`](../AUDIT_RPG_EXPANSION.md); this document
covers the whole project and the sections that audit did not.

## 1.1 Measured facts

| Item | Value | How measured |
|---|---|---|
| Engine | Godot 4.7 stable, Mobile renderer, Jolt physics, 60 Hz physics | `project.godot` |
| Platforms configured | Android arm64 only (`export_presets.cfg`); no iOS or PC preset | export presets |
| Package / version | `com.afterbell.slice`, 0.4.0, versionCode 4 | `aapt dump badging` on the built APK |
| Scripts | 98 GDScript files, 12,289 lines outside tests | `find`, `wc -l` |
| Scenes | 5 `.tscn` (most scenes are built in code) | `find` |
| Assets | 48 MB: one character body (Quaternius Superhero Female), one animation library (Quaternius UAL1, CC0), one outfit, hair, 8 tiling material sets, a Quaternius nature pack, generated audio | `du`, `ls` |
| Tests | 86 headless tests in 14 files, all passing (70.9 s) | `tools/run_tests.sh` |
| Release APK | 74,245,343 bytes, signed v2+v3, verifies | `apksigner`, `aapt` |
| Autoloads | Events, Settings, Screen, GameState (slice save), Campaign (campaign save) | `project.godot` |
| Saves | Local JSON: `user://afterbell_save.json`, `user://afterbell_campaign.json`, `user://settings.cfg`. Unsigned, unencrypted | `grep user://` |
| Networking | None. No `MultiplayerAPI`, HTTP, WebSocket or RPC code | `grep` |
| Backend, auth, database, admin | None in this project. (The repo's unrelated `backend.py` belongs to the AgriKurdistan crop exchange and is not used.) | repo layout |
| Device performance | **Not measured.** No phone has run a profiled build | — |

## 1.2 Systems, by area

| Area | Status | What exists | Main gap against the directive |
|---|---|---|---|
| Character controller | Built | Third-person controller: run, sprint, jump, dodge, blink (teleport with ledge solver), lock-on, stamina and energy | One fixed protagonist; no creation or customisation screen |
| Animation | Partial | One humanoid rig retargeted to the UAL1 library (locomotion, attacks, hits) | No custom animation; no facial animation; no creature or Titan rigs |
| Environments | Partial | Hand-built academy courtyard and Veil; 11 generated worlds (ten myths + First Gate), each a linear route of 3 arenas and a boss arena | Levels, not open regions; no settlements, interiors, water or day/night |
| Portals | Partial | Ring portal with dimension swap (academy ↔ Veil); chapter exit gates | No portal network, no fast travel, no world map |
| Abilities | Built | 10 powers + ultimate, two slots, cooldowns, energy | No upgrades per power; no Titan forms |
| Enemies | Built | 6 archetypes from procedural meshes (grunt, caster, brute, swarm, stalker, sentinel), statuses, telegraphs | No real creature models; no animation beyond procedural motion |
| Bosses | Partial | One Warden per world: two phases, six attack patterns, boss bar, dialogue | Bosses are scaled archetypes, not unique models; no weak points or cinematics |
| Weapons | Partial | 6 blades with specials (bleed, burn, crit, chain) | Swords only; no parry, block, heavy or charged attacks, aerials, or upgrades |
| RPG progression | Partial | XP, levels, skill points, 16-node skill tree in 3 branches | No attributes, equipment, rarity, loot, crafting, factions or reputation |
| UI | Built | Title, settings, pause, loadout (skills, powers, blades, journal), chapter select, results, ending; portrait and landscape; text scale, high contrast, reduced motion, left-handed | Text-label buttons; no icon family; no inventory, map, social or admin UI |
| Mobile controls | Built | Joystick, look area, touch buttons with cooldown rings, button scale | Not tested by a person on a phone |
| Audio | Partial | Generated SFX, an ambience loop per world, combat and boss music (numpy synthesis) | No recorded or composed audio; no adaptive music layers; no footsteps per surface |
| Save system | Built (local) | Versioned JSON, corrupted-save handling tested | No cloud save, no account binding, no tamper protection (acceptable offline) |
| Multiplayer, backend, auth, database | Out of scope (offline game) | `docs/MULTIPLAYER.md` plan (Nakama) only | Everything |
| Admin / owner | Missing | — | Everything |
| Asset pipeline | Partial | glTF import; procedural `MeshKit` for architecture; audio generator script | No art pipeline for bespoke models, LODs or texture atlases |
| Rendering config | Partial | Mobile renderer, quality presets (shadows, particles, glow), FPS cap | No LOD, no occlusion culling, no streaming |
| Performance | Unknown | Budgets in `docs/PERFORMANCE.md` (partly stale: it describes the 2D prototype's Compatibility renderer) | No device measurements |
| Security | Not applicable yet | Offline only; no secrets in the repo; keystore kept out of git | The whole online threat model (see 08) |

## 1.3 Defects and risks found during the audit

1. `docs/PERFORMANCE.md` describes the 2D prototype (Compatibility renderer,
   TileMaps) and no longer matches the 3D game. Superseded by
   `09_PERFORMANCE_BUDGET.md`.
2. The package name is still `com.afterbell.slice`. Changing it later forces
   every player to reinstall; decide before the first public build.
3. The release keystore was created in this session on 2026-12-14. It exists
   only where the owner saved it. Losing it means no future updates to
   installed copies.
4. Directive section 7 lists the Echo Realm as its own dimension (11) and
   "First Gate and the Curator's Domain" as one dimension (12). Today the
   Echo Realm is only the near shore in Chapter 1, and the Curator's Domain
   is folded into the First Gate. The content plan (04) makes the Echo Realm
   a full region without changing the twelve-chapter story.
5. Saves are plain JSON. That is fine offline, but nothing from a local save
   may ever be trusted by a server (see 06 and 08).
6. Wardens reuse enemy archetype meshes at a larger scale. This is the
   biggest gap between the game today and the directive's "unique model per
   boss" bar, and it is an art-production problem, not a code problem.

## 1.4 What is worth preserving

The directive says not to delete working systems without a documented reason.
These are solid foundations to build on, not replace:

- `ChapterData`, `Arsenal`, `SkillTree`, `DimensionStyles`, `ThemeRegistry`:
  content as data tables, already the pattern a content-management backend
  can feed.
- `DimensionBuilder` + `MeshKit`: batched procedural architecture that keeps
  draw calls low; the base for region generation.
- `CombatResolver`, statuses, telegraphs, lock-on: the combat core.
- The touch-control layer and accessibility settings.
- The headless test runner and screenshot tool, which make every later
  stage's acceptance tests possible.
