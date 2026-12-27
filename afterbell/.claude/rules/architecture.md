---
paths:
  - "game/**/*.gd"
  - "game/project.godot"
---
# Architecture and dependencies

Applies to all code under `afterbell/game/`.

## Ownership
- Each system has one owner node or class. Other systems talk to it through
  signals (`Events` autoload for game-wide events) or a small public method,
  never by reaching into its children (`get_parent().get_parent()` chains are debt).
- Pure rules go in pure classes with no scene dependencies, so they are unit
  tested and can run on a multiplayer host: follow `CombatResolver`,
  `WorldClock`, `MoveGuard`, `Firearm`.
- Gameplay state lives in logic classes; nodes that draw it (meshes, HUD, VFX)
  read it and never own it.

## Autoloads
- Current autoloads (7): `Events`, `Settings`, `Screen`, `Campaign`,
  `SceneLoader`, `Net`, `Reactions`. Do not add one without a written reason in
  `docs/claude/DECISIONS.md` and the owner's approval.
- Do not create duplicate managers (no `WeatherManager` beside `WorldClock`;
  `docs/ROJAN_SLICE.md` §1 says the same).

## Shared code
- Player, combat, net, settings, save and UI are shared by free play, the story
  *What Remains* and co-op. A change there needs the tests of all three to pass.
- The map's own code stays in `world/rojan/`.

## Size
- New scripts: aim under 500 lines. Do not grow a file that is already
  longer without extracting what you add.
- Split a large file only as part of an approved task, with tests in place first.

## Dependencies
- The project has no third-party addons. Adding one (GDExtension, plugin, asset
  library addon) needs: why native Godot is not enough, licence, maintenance
  status, Godot 4.7 compatibility, Android and Windows support, a pinned version,
  a row in `docs/claude/DECISIONS.md`, and owner approval.
- Never add code you cannot read (obfuscated, binary-only without source).
