---
paths:
  - "game/**/*.gd"
---
# GDScript conventions (Godot 4.7)

Match the existing code style before adding your own.

- Static typing: typed variables, parameters and return types
  (`func f(x: float) -> Vector3:`); typed arrays (`Array[MeshInstance3D]`).
  Assign untyped results into typed arrays with `.assign()`, not `=`
  (`docs/BUGS.md`, the `CharacterModel.meshes()` bug).
- `class_name` for reusable classes. Never reuse a name Godot already has
  (B1 `VirtualJoystick`, D33 `MenuButton`) and never shadow a built-in property
  (B2 `priority`).
- Names: `snake_case` functions and variables, `PascalCase` classes,
  `UPPER_SNAKE` constants, `_private` for internals. Signals in past tense
  (`fired`, `action_played`).
- Doc comments with `##` above classes and public functions, saying why, as the
  existing files do.
- Use `StringName` (`&"player"`) for groups, methods and input actions in hot paths.
- No work in `_process`/`_physics_process` that can run on a signal or a timer.
- Cache node lookups in `_ready` (`@onready`), not every frame.
- Check `is_instance_valid()` before using nodes that can be freed (puppets,
  remote players, streamed chunks).
- Free what you create (`queue_free`), disconnect lambdas captured on autoload
  signals in `_exit_tree`, clear static hooks (see `RojanNet._exit_tree`).
- Input actions are registered in code (D8); add new ones there, not only in
  `project.godot`.
- Every new `.gd` gets its `.uid` committed with it (Godot 4.7 writes them).
- Scenes are mostly built in code. Do not convert a code-built scene to a
  `.tscn` (or the reverse) unless the task asks.
- Preserve resource paths: moving or renaming a file referenced by `res://`
  paths, scenes or `.import` files needs a search for every reference first.
